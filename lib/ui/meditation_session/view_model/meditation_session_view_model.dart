import 'package:flutter/foundation.dart';
import 'package:meditate_app/data/repositories/meditation_session_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/services/logging_service.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';

class MeditationSessionViewModel extends ChangeNotifier {
  final _loggingService = LoggingService();
  final UserPreferences _userPreferences;
  final MeditationSessionRepository _session;
  final MeditationDuration duration;
  var _isPlaying = false;
  var _timePassed = 0;
  var _disposed = false;

  MeditationSessionViewModel(
    this._userPreferences,
    this._session, {
    required this.duration,
  }) {
    _loggingService.d('constructing MeditationSessionViewModel');
    _initSession();
  }

  @override
  Future<void> dispose() async {
    _loggingService.d('disposing MeditationSessionViewModel');
    _disposed = true;
    _isPlaying = false;
    await _session.close();
    super.dispose();
  }

  Avatar get selectedAvatar => _userPreferences.avatar;
  double get progress => _timePassed / duration.duration.inSeconds;
  String get timePassed {
    final minutes = (_timePassed ~/ 60).toString().padLeft(2, '0');
    final seconds = (_timePassed % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get durationText {
    final minutes = (duration.duration.inSeconds ~/ 60).toString().padLeft(
      2,
      '0',
    );
    final seconds = (duration.duration.inSeconds % 60).toString().padLeft(
      2,
      '0',
    );
    return '$minutes:$seconds';
  }

  bool get isPlaying => _isPlaying;

  /// The tooltip and screen-reader label of the play/pause button: what
  /// tapping it does.
  String get playButtonTooltip => _isPlaying ? 'Pause' : 'Play';

  void playButtonPressed() {
    if (_isPlaying) {
      _pauseSession();
    } else {
      _startSession();
    }
  }

  Future<void> _initSession() async {
    await _session.open();
    // The user may have left the screen while the sound was loading.
    if (_disposed) {
      return;
    }
    await _startSession();
  }

  Future<void> _startSession() async {
    _isPlaying = true;
    _session.play();
    notifyListeners();
    await _timerTick();
  }

  Future<void> _timerTick() async {
    while (_isPlaying) {
      await Future.delayed(const Duration(seconds: 1));
      if (_isPlaying) {
        _timePassed++;
        notifyListeners();
      }
      if (_sessionIsOver()) {
        _pauseSession();
        _stopSession();
        await _session.signalEnd();
        break;
      }
    }
  }

  bool _sessionIsOver() => _timePassed >= duration.duration.inSeconds;

  void _pauseSession() {
    _isPlaying = false;
    _session.pause();
    notifyListeners();
  }

  void _stopSession() {
    _timePassed = 0;
    _session.stop();
    notifyListeners();
  }
}
