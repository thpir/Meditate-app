import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/repositories/meditation_session_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/services/logging_service.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';

class MeditationSessionViewModel extends ChangeNotifier {
  final _loggingService = LoggingService();
  final UserPreferences _userPreferences;
  final MeditationSessionRepository _session;
  final MeditationHistoryRepository _history;
  final DateTime Function() _now;
  final MeditationDuration duration;
  var _isPlaying = false;
  var _timePassed = 0;
  var _disposed = false;

  /// When the current run started: set when the timer starts from `00:00`,
  /// and kept while the session is paused and resumed.
  DateTime? _runStartedAt;

  /// [now] can be injected for testing.
  MeditationSessionViewModel(
    this._userPreferences,
    this._session,
    this._history, {
    required this.duration,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _loggingService.d('constructing MeditationSessionViewModel');
    _initSession();
  }

  @override
  Future<void> dispose() async {
    _loggingService.d('disposing MeditationSessionViewModel');
    _disposed = true;
    _isPlaying = false;
    // Leaving early records the time that went by. The history is app-wide,
    // so the write finishes after this screen is gone.
    if (_timePassed > 0) {
      unawaited(_recordRun());
    }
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
    if (_timePassed == 0) {
      _runStartedAt = _now();
    }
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
        unawaited(_recordRun());
        _stopSession();
        await _session.signalEnd();
        break;
      }
    }
  }

  bool _sessionIsOver() => _timePassed >= duration.duration.inSeconds;

  /// Records the current run in the history, with the time it ran so far.
  /// The history skips runs shorter than a minute.
  Future<void> _recordRun() async {
    final startedAt = _runStartedAt;
    if (startedAt == null) {
      return;
    }
    await _history.recordSession(
      startedAt: startedAt,
      duration: Duration(seconds: _timePassed),
      plannedDuration: duration.duration,
    );
  }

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
