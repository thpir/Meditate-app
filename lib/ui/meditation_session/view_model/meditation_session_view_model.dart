import 'dart:async';
import 'dart:math';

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

  /// Measures the time the current run has been playing, without the time
  /// it was paused. A [Stopwatch] uses the monotonic clock, so a late timer
  /// or a change of the device's clock doesn't make it drift.
  final Stopwatch _stopwatch;

  /// Fires at the next whole second of [_stopwatch], to update the display.
  Timer? _ticker;
  var _isPlaying = false;

  /// The whole seconds the current run has been playing, as shown.
  var _timePassed = 0;
  var _isCompleted = false;
  var _disposed = false;

  /// When the current run started: set when the timer starts from `00:00`,
  /// and kept while the session is paused and resumed.
  DateTime? _runStartedAt;

  /// [now] and [stopwatch] can be injected for testing.
  MeditationSessionViewModel(
    this._userPreferences,
    this._session,
    this._history, {
    required this.duration,
    DateTime Function()? now,
    Stopwatch Function()? stopwatch,
  }) : _now = now ?? DateTime.now,
       _stopwatch = (stopwatch ?? Stopwatch.new)() {
    _loggingService.d('constructing MeditationSessionViewModel');
    _initSession();
  }

  @override
  Future<void> dispose() async {
    _loggingService.d('disposing MeditationSessionViewModel');
    _disposed = true;
    _isPlaying = false;
    _stopTicker();
    _updateTimePassed();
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

  /// Whether the session ran to its end and the completion view shows,
  /// until the user starts again.
  bool get isCompleted => _isCompleted;

  /// The title of the completion view: "Well done, Alex", or "Well done"
  /// without a name.
  String get completionTitle {
    final name = _userPreferences.name.trim();
    return name.isEmpty ? 'Well done' : 'Well done, $name';
  }

  /// The summary of the completion view, such as "You meditated for 15
  /// minutes".
  String get completionSummary {
    final minutes = duration.duration.inMinutes;
    return 'You meditated for $minutes ${minutes == 1 ? 'minute' : 'minutes'}';
  }

  /// The screen-reader label of the button that starts the session again.
  String get startAgainButtonLabel => 'Start again';

  void playButtonPressed() {
    if (_isPlaying) {
      _pauseSession();
    } else {
      _startSession();
    }
  }

  /// Starts a new run with the same duration and sound, from the
  /// completion view.
  void startAgainButtonPressed() {
    _startSession();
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
    _isCompleted = false;
    _isPlaying = true;
    _stopwatch.start();
    _session.play();
    notifyListeners();
    _scheduleTick();
  }

  /// Schedules the next tick at the next whole second of the stopwatch, so
  /// ticks that fire late never add up.
  void _scheduleTick() {
    _ticker?.cancel();
    final untilNextSecond = 1000 - _stopwatch.elapsedMilliseconds % 1000;
    _ticker = Timer(Duration(milliseconds: untilNextSecond), _tick);
  }

  void _tick() {
    if (!_isPlaying) {
      return;
    }
    if (_updateTimePassed()) {
      notifyListeners();
    }
    if (_sessionIsOver()) {
      _endSession();
    } else {
      _scheduleTick();
    }
  }

  /// Sets [_timePassed] to the whole seconds the stopwatch measured, at most
  /// the session's duration. Returns whether it changed.
  bool _updateTimePassed() {
    final seconds = min(
      _stopwatch.elapsed.inSeconds,
      duration.duration.inSeconds,
    );
    final changed = seconds != _timePassed;
    _timePassed = seconds;
    return changed;
  }

  Future<void> _endSession() async {
    _pauseSession();
    unawaited(_recordRun());
    // _stopSession() notifies, so the screen shows the completion view.
    _isCompleted = true;
    _stopSession();
    await _session.signalEnd();
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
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
    _stopwatch.stop();
    _stopTicker();
    _updateTimePassed();
    _session.pause();
    notifyListeners();
  }

  void _stopSession() {
    _stopwatch.reset();
    _timePassed = 0;
    _session.stop();
    notifyListeners();
  }
}
