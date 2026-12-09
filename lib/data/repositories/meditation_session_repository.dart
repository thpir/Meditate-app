import 'dart:async';

import 'package:meditate_app/data/services/audio_focus_service.dart';
import 'package:meditate_app/data/services/audio_service.dart';
import 'package:meditate_app/data/services/logging_service.dart';
import 'package:meditate_app/data/services/media_session_service.dart';
import 'package:meditate_app/data/services/screen_wake_service.dart';
import 'package:meditate_app/data/services/vibration_service.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';

/// Something outside the session screen that asks the session to change.
enum SessionCommand {
  /// Play in the notification, on the lock screen or on a headset.
  play,

  /// Pause in the notification, on the lock screen or on a headset.
  pause,

  /// Stop in the notification.
  stop,

  /// The user swiped the app away from the recent apps.
  appRemoved,

  /// Another app, such as a phone call, took the audio.
  interruptionBegan,

  /// The audio came back after a temporary interruption.
  interruptionEnded,

  /// Headphones were unplugged or a Bluetooth device disconnected.
  outputLost,
}

/// Handles the device side of one meditation session: it plays the session's
/// background sound, keeps the screen awake while the session is open, sounds
/// a gong and vibrates when the session ends, and shows the session to
/// Android as a media session (notification, lock screen, headset buttons),
/// which also keeps it running in the background.
///
/// A session with a background sound takes the audio focus while it plays,
/// and reports on [commands] when another app takes it or the audio output
/// goes away. A session with the "None" sound leaves the audio focus alone,
/// so the user's own music keeps playing.
///
/// Unlike the app-wide repositories that `main.dart` creates once,
/// `MeditationSessionScreen` creates one instance per session, and the
/// session's view model closes it. That way a session that is still closing
/// can never stop the next session's sound. It holds no state the UI watches,
/// so it isn't a `ChangeNotifier`.
class MeditationSessionRepository {
  /// Vibration pattern at the end of a session, in ms: wait 0, vibrate 400,
  /// wait 200, vibrate 400, wait 200, vibrate 800.
  static const endOfSessionVibrationPattern = [0, 400, 200, 400, 200, 800];

  /// The sound that plays once at the end of every session, also with the
  /// "None" background sound.
  static const endSoundPath = 'assets/audio/gong.wav';

  final MeditationSound sound;

  /// `null` when [sound] has no audio (the "None" sound).
  final AudioService? _audioService;
  final AudioService _endSoundService;
  final ScreenWakeService _screenWakeService;
  final VibrationService _vibrationService;
  final MediaSessionService _mediaSessionService;
  final AudioFocusService _audioFocusService;
  final _loggingService = LoggingService();

  final _commands = StreamController<SessionCommand>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];
  var _closed = false;

  /// The services can be injected for testing.
  MeditationSessionRepository({
    required this.sound,
    AudioService? audioService,
    AudioService? endSoundService,
    ScreenWakeService? screenWakeService,
    VibrationService? vibrationService,
    MediaSessionService? mediaSessionService,
    AudioFocusService? audioFocusService,
  }) : _audioService =
           sound.audioPath == null ? null : audioService ?? AudioService(),
       _endSoundService = endSoundService ?? AudioService(),
       _screenWakeService = screenWakeService ?? ScreenWakeService(),
       _vibrationService = vibrationService ?? VibrationService(),
       _mediaSessionService = mediaSessionService ?? MediaSessionService(),
       _audioFocusService = audioFocusService ?? AudioFocusService();

  /// What the user or the device asks of the session from outside its
  /// screen. Nothing is reported after [close].
  Stream<SessionCommand> get commands => _commands.stream;

  bool get _hasAudio => _audioService != null;

  /// Keeps the screen awake, loads the background sound and the end sound,
  /// and shows the session's notification with [title], [subtitle] and a
  /// progress bar up to [duration].
  Future<void> open({
    required String title,
    required String subtitle,
    required Duration duration,
  }) async {
    _loggingService.d('Opening a meditation session with sound ${sound.name}');
    await _screenWakeService.turnOn();
    // The user may have left the screen already: show nothing then.
    if (_closed) {
      return;
    }
    _mediaSessionService.show(
      title: title,
      subtitle: subtitle,
      duration: duration,
    );
    _subscriptions.add(
      _mediaSessionService.commands.listen(
        (command) => _report(switch (command) {
          MediaCommand.play => SessionCommand.play,
          MediaCommand.pause => SessionCommand.pause,
          MediaCommand.stop => SessionCommand.stop,
          MediaCommand.taskRemoved => SessionCommand.appRemoved,
        }),
      ),
    );
    if (_hasAudio) {
      _subscriptions.add(
        _audioFocusService.events.listen(
          (event) => _report(switch (event) {
            AudioFocusEvent.lost => SessionCommand.interruptionBegan,
            AudioFocusEvent.regained => SessionCommand.interruptionEnded,
            AudioFocusEvent.outputLost => SessionCommand.outputLost,
          }),
        ),
      );
    }
    final audioPath = sound.audioPath;
    await Future.wait([
      if (audioPath != null && _audioService != null)
        _audioService.initiateAudio(audioPath),
      _endSoundService.initiateAudio(endSoundPath, loop: false),
    ]);
  }

  /// Plays the background sound and reports the session as playing from
  /// [position], the time it played so far. A sound takes the audio focus
  /// first.
  void play({Duration position = Duration.zero}) {
    if (_hasAudio) {
      unawaited(_audioFocusService.activate());
    }
    _audioService?.playAudio();
    _mediaSessionService.setPlaying(true, position: position);
  }

  /// Pauses the background sound and reports the session as paused at
  /// [position]. The audio focus is kept, so the session hears when an
  /// interruption ends.
  void pause({Duration position = Duration.zero}) {
    _audioService?.pauseAudio();
    _mediaSessionService.setPlaying(false, position: position);
  }

  void stop() => _audioService?.stopAudio();

  /// Tells the user the session is over: the gong sounds once while the
  /// device vibrates. Then the session's notification goes away.
  Future<void> signalEnd() async {
    await Future.wait([
      _endSoundService.playAudioFromStart(),
      _vibrationService.vibrate(endOfSessionVibrationPattern),
    ]);
    _mediaSessionService.hide();
  }

  /// Lets the screen turn off again, removes the notification, gives the
  /// audio focus back and releases the sounds. A gong that is still
  /// sounding stops.
  Future<void> close() async {
    _loggingService.d('Closing the meditation session');
    _closed = true;
    // Nothing to wait for: [_closed] already keeps commands from being
    // reported.
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    unawaited(_commands.close());
    _mediaSessionService.hide();
    await _screenWakeService.turnOff();
    if (_hasAudio) {
      await _audioFocusService.deactivate();
    }
    await _audioService?.dispose();
    await _endSoundService.dispose();
  }

  void _report(SessionCommand command) {
    if (_closed) {
      return;
    }
    _loggingService.d('Session command: $command');
    _commands.add(command);
  }
}
