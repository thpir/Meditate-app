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

  /// Whether the session was left: its screen closed, or Stop was pressed in
  /// the notification. Nothing starts after that.
  var _left = false;

  /// Whether an interruption, such as a phone call, paused the session, so
  /// it resumes when the interruption ends. The user pressing play or pause
  /// clears it.
  var _pausedByInterruption = false;
  var _closeRequested = false;
  StreamSubscription<SessionCommand>? _commandSubscription;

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
    _commandSubscription = _session.commands.listen(_onSessionCommand);
    _initSession();
  }

  @override
  Future<void> dispose() async {
    _loggingService.d('disposing MeditationSessionViewModel');
    await _leaveSession();
    super.dispose();
  }

  /// Stops the session for good, records the time that went by and closes
  /// the repository, so the notification goes away. Runs once: when the
  /// screen closes, or earlier when Stop is pressed in the notification,
  /// since the screen can't close while the app is in the background.
  Future<void> _leaveSession() async {
    if (_left) {
      return;
    }
    _left = true;
    _isPlaying = false;
    _stopTicker();
    _updateTimePassed();
    unawaited(_commandSubscription?.cancel());
    // Leaving early records the time that went by. The history is app-wide,
    // so the write finishes after this screen is gone.
    if (_timePassed > 0) {
      unawaited(_recordRun());
    }
    await _session.close();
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

  /// Whether leaving the session asks for confirmation first: until it runs
  /// to its end. From the completion view nothing is lost, so it doesn't
  /// ask. A session that is left can't be resumed.
  bool get confirmsLeaving => !_isCompleted && !_left;

  /// The question of the dialog that confirms leaving the session.
  String get leaveDialogTitle => 'Leave this session?';

  /// What leaving does, such as "Your session stops and can't be continued.
  /// The 7 minutes so far are saved in your history.", or that it is too
  /// short to be saved.
  String get leaveDialogMessage {
    const stops = "Your session stops and can't be continued.";
    final seconds = min(
      _stopwatch.elapsed.inSeconds,
      duration.duration.inSeconds,
    );
    if (seconds < MeditationHistoryRepository.minimumDuration.inSeconds) {
      return "$stops It's too short to be saved in your history.";
    }
    final minutes = seconds ~/ 60;
    final soFar =
        minutes == 1
            ? 'The 1 minute so far is saved'
            : 'The $minutes minutes so far are saved';
    return '$stops $soFar in your history.';
  }

  /// The action of the dialog that leaves the session.
  String get leaveDialogConfirmLabel => 'Leave';

  /// The action of the dialog that stays in the session.
  String get leaveDialogCancelLabel => 'Keep meditating';

  /// The title of the session's notification and lock-screen player.
  String get mediaTitle => 'Meditation';

  /// The subtitle of the session's notification: the duration, and the
  /// sound unless it is "None", such as "15 minutes · Rain".
  String get mediaSubtitle {
    final minutes = duration.duration.inMinutes;
    final durationLabel = '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
    final sound = _session.sound;
    return sound.audioPath == null
        ? durationLabel
        : '$durationLabel · ${sound.name}';
  }

  /// Whether the session asks its screen to close: Stop was pressed in the
  /// notification, or the app was swiped away while paused. Closing the
  /// screen records the run, as leaving it does.
  bool get closeRequested => _closeRequested;

  void playButtonPressed() {
    _pausedByInterruption = false;
    if (_isPlaying) {
      _pauseSession();
    } else {
      _startSession();
    }
  }

  /// Starts a new run with the same duration and sound, from the
  /// completion view.
  void startAgainButtonPressed() {
    _pausedByInterruption = false;
    _startSession();
  }

  /// Handles what the user or the device asks from outside the screen.
  void _onSessionCommand(SessionCommand command) {
    if (_left) {
      return;
    }
    switch (command) {
      case SessionCommand.play:
        _pausedByInterruption = false;
        // Also starts a new run from the completion view.
        if (!_isPlaying) {
          _startSession();
        }
      case SessionCommand.pause:
        _pausedByInterruption = false;
        if (_isPlaying) {
          _pauseSession();
        }
      case SessionCommand.stop:
        _requestClose();
      case SessionCommand.appRemoved:
        // A running session keeps going in the background.
        if (!_isPlaying) {
          _requestClose();
        }
      case SessionCommand.interruptionBegan:
        if (_isPlaying) {
          _pauseSession();
          _pausedByInterruption = true;
        }
      case SessionCommand.interruptionEnded:
        if (_pausedByInterruption && !_isPlaying && !_isCompleted) {
          _startSession();
        }
        _pausedByInterruption = false;
      case SessionCommand.outputLost:
        _pausedByInterruption = false;
        if (_isPlaying) {
          _pauseSession();
        }
    }
  }

  void _requestClose() {
    if (_closeRequested) {
      return;
    }
    _closeRequested = true;
    notifyListeners();
    unawaited(_leaveSession());
  }

  Future<void> _initSession() async {
    await _session.open(
      title: mediaTitle,
      subtitle: mediaSubtitle,
      duration: duration.duration,
    );
    // The user may have left the session while the sound was loading.
    if (_left) {
      return;
    }
    await _startSession();
  }

  Future<void> _startSession() async {
    if (_left) {
      return;
    }
    if (_timePassed == 0) {
      _runStartedAt = _now();
    }
    _isCompleted = false;
    _isPlaying = true;
    _stopwatch.start();
    _session.play(position: _stopwatch.elapsed);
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
    _session.pause(position: _stopwatch.elapsed);
    notifyListeners();
  }

  void _stopSession() {
    _stopwatch.reset();
    _timePassed = 0;
    _session.stop();
    notifyListeners();
  }
}
