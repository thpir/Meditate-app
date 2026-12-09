import 'dart:async';

// Prefixed: the plugin's AudioService class has the same name as ours.
import 'package:audio_service/audio_service.dart' as media;
import 'package:meditate_app/data/services/logging_service.dart';

/// A button the user pressed outside the app: in the media notification, on
/// the lock screen, or on a headset or Bluetooth device. [taskRemoved] means
/// the user swiped the app away from the recent apps.
enum MediaCommand { play, pause, stop, taskRemoved }

/// Shows a playing session to Android through the `audio_service` plugin: a
/// media notification with play/pause and stop, which also shows on the lock
/// screen, and the media session that headset and Bluetooth buttons reach.
///
/// While the session is shown, the plugin runs a foreground service, which
/// keeps the app alive in the background, and holds a partial wake lock from
/// the first time [setPlaying] reports playing until [hide], so the CPU
/// doesn't sleep while the screen is locked.
///
/// Call [initialize] once in `main()`. If it failed, every call does nothing.
/// Errors are logged and swallowed, so a media session that fails never
/// blocks a meditation session.
class MediaSessionService {
  final _loggingService = LoggingService();

  /// Null until [initialize] completed.
  static _SessionAudioHandler? _handler;

  /// The buttons the user pressed. Static, because the plugin has one
  /// handler per app, shared by every [MediaSessionService].
  static final _commands = StreamController<MediaCommand>.broadcast();

  /// The buttons the user presses outside the app while a session is shown.
  Stream<MediaCommand> get commands => _commands.stream;

  /// Sets up the plugin and its notification channel. Call it once, before
  /// `runApp`.
  static Future<void> initialize() async {
    try {
      _handler = await media.AudioService.init(
        builder: () => _SessionAudioHandler(_commands.add),
        config: const media.AudioServiceConfig(
          androidNotificationChannelId: 'com.thpir.meditate_app.session',
          androidNotificationChannelName: 'Meditation session',
          androidNotificationChannelDescription:
              'Shows the running meditation session',
          androidNotificationIcon: 'mipmap/ic_launcher',
          // Stay in the foreground while paused, so the session can resume
          // from the background after a phone call (Android 12+ forbids
          // starting a foreground service from the background).
          androidStopForegroundOnPause: false,
          // A media button never starts a session that isn't open.
          androidResumeOnClick: false,
        ),
      );
    } catch (e) {
      LoggingService().e('Failed to initialize the media session: $e');
    }
  }

  /// Shows the session's notification with [title], [subtitle] and a
  /// progress bar up to [duration].
  void show({
    required String title,
    required String subtitle,
    required Duration duration,
  }) {
    _loggingService.d('Showing the media session: $title, $subtitle');
    try {
      _handler?.mediaItem.add(
        media.MediaItem(
          id: 'meditation_session',
          title: title,
          artist: subtitle,
          duration: duration,
        ),
      );
    } catch (e) {
      _loggingService.e('Failed to show the media session: $e');
    }
  }

  /// Reports whether the session is [playing], and the time it played so
  /// far as [position]. While playing, Android moves the progress bar on by
  /// itself.
  void setPlaying(bool playing, {required Duration position}) {
    _loggingService.d('Media session playing: $playing at $position');
    try {
      _handler?.playbackState.add(
        media.PlaybackState(
          processingState: media.AudioProcessingState.ready,
          playing: playing,
          controls: [
            if (playing) media.MediaControl.pause else media.MediaControl.play,
            media.MediaControl.stop,
          ],
          androidCompactActionIndices: const [0, 1],
          updatePosition: position,
          speed: playing ? 1 : 0,
        ),
      );
    } catch (e) {
      _loggingService.e('Failed to update the media session: $e');
    }
  }

  /// Removes the notification, stops the foreground service and releases
  /// the wake lock.
  void hide() {
    _loggingService.d('Hiding the media session');
    try {
      _handler?.playbackState.add(media.PlaybackState());
    } catch (e) {
      _loggingService.e('Failed to hide the media session: $e');
    }
  }
}

/// Passes the buttons the user presses on to [_onCommand]. What they do is
/// up to the app, so it changes no state itself.
class _SessionAudioHandler extends media.BaseAudioHandler {
  final void Function(MediaCommand command) _onCommand;

  _SessionAudioHandler(this._onCommand);

  @override
  Future<void> play() async => _onCommand(MediaCommand.play);

  @override
  Future<void> pause() async => _onCommand(MediaCommand.pause);

  @override
  Future<void> stop() async => _onCommand(MediaCommand.stop);

  @override
  Future<void> onTaskRemoved() async => _onCommand(MediaCommand.taskRemoved);

  /// Swiping the notification away doesn't end the session.
  @override
  Future<void> onNotificationDeleted() async {}
}
