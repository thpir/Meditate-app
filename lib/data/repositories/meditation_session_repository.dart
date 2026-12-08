import 'package:meditate_app/data/services/audio_service.dart';
import 'package:meditate_app/data/services/logging_service.dart';
import 'package:meditate_app/data/services/screen_wake_service.dart';
import 'package:meditate_app/data/services/vibration_service.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';

/// Handles the device side of one meditation session: it plays the session's
/// background sound, keeps the screen awake while the session is open and
/// sounds a gong and vibrates when the session ends.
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
  final _loggingService = LoggingService();

  /// The services can be injected for testing.
  MeditationSessionRepository({
    required this.sound,
    AudioService? audioService,
    AudioService? endSoundService,
    ScreenWakeService? screenWakeService,
    VibrationService? vibrationService,
  }) : _audioService =
           sound.audioPath == null ? null : audioService ?? AudioService(),
       _endSoundService = endSoundService ?? AudioService(),
       _screenWakeService = screenWakeService ?? ScreenWakeService(),
       _vibrationService = vibrationService ?? VibrationService();

  /// Keeps the screen awake and loads the background sound and the end
  /// sound.
  Future<void> open() async {
    _loggingService.d('Opening a meditation session with sound ${sound.name}');
    await _screenWakeService.turnOn();
    final audioPath = sound.audioPath;
    await Future.wait([
      if (audioPath != null && _audioService != null)
        _audioService.initiateAudio(audioPath),
      _endSoundService.initiateAudio(endSoundPath, loop: false),
    ]);
  }

  void play() => _audioService?.playAudio();

  void pause() => _audioService?.pauseAudio();

  void stop() => _audioService?.stopAudio();

  /// Tells the user the session is over: the gong sounds once while the
  /// device vibrates.
  Future<void> signalEnd() async {
    await Future.wait([
      _endSoundService.playAudioFromStart(),
      _vibrationService.vibrate(endOfSessionVibrationPattern),
    ]);
  }

  /// Lets the screen turn off again and releases the sounds. A gong that is
  /// still sounding stops.
  Future<void> close() async {
    _loggingService.d('Closing the meditation session');
    await _screenWakeService.turnOff();
    await _audioService?.dispose();
    await _endSoundService.dispose();
  }
}
