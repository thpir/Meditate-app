import 'package:flutter/foundation.dart';
import 'package:meditate_app/data/repositories/save_failure_reporter.dart';
import 'package:meditate_app/data/services/database_service.dart';
import 'package:meditate_app/data/services/logging_service.dart';

/// The history of meditation sessions: records each session in the database
/// and adds up the minutes per day.
///
/// It keeps nothing in memory and loads nothing at start: it answers queries.
/// It notifies its listeners after recording a session, so a screen showing
/// the history can reload. It is app-wide, so a session that is recorded
/// while its screen closes is still saved. A session that can't be recorded
/// is reported on [saveFailures].
class MeditationHistoryRepository extends ChangeNotifier
    with SaveFailureReporter {
  /// Sessions shorter than this aren't recorded, so opening and closing a
  /// session by accident adds nothing.
  static const minimumDuration = Duration(minutes: 1);

  final DatabaseService _databaseService;
  final _loggingService = LoggingService();

  /// [databaseService] can be injected for testing.
  MeditationHistoryRepository({DatabaseService? databaseService})
    : _databaseService = databaseService ?? DatabaseService();

  /// The Monday at 00:00 of the week that [day] is in, in local time.
  static DateTime weekStart(DateTime day) =>
      DateTime(day.year, day.month, day.day - (day.weekday - DateTime.monday));

  /// The day [days] days after [day], at 00:00 local time. Unlike adding a
  /// `Duration`, this stays at midnight across a daylight-saving change.
  static DateTime addDays(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  /// Records a session that started at [startedAt] and ran for [duration]
  /// (without the time it was paused), out of the [plannedDuration] the user
  /// chose. Does nothing when [duration] is shorter than [minimumDuration].
  ///
  /// A failure is logged and reported on [saveFailures], and never reaches
  /// the caller: a session that can't be recorded must not block the app.
  Future<void> recordSession({
    required DateTime startedAt,
    required Duration duration,
    required Duration plannedDuration,
  }) async {
    if (duration < minimumDuration) {
      _loggingService.d(
        'Not recording a meditation session of ${duration.inSeconds} s',
      );
      return;
    }
    try {
      await _databaseService.insertMeditationSession(
        startedAt: startedAt,
        duration: duration,
        plannedDuration: plannedDuration,
      );
    } catch (e) {
      _loggingService.e('Error recording a meditation session: $e');
      reportSaveFailure();
      return;
    }
    notifyListeners();
  }

  /// The time meditated on each of the 7 days from [weekStart] (see
  /// [MeditationHistoryRepository.weekStart]), Monday first. A session counts
  /// on the local date it started. Returns null when the history can't be
  /// read.
  Future<List<Duration>?> dailyTotals(DateTime weekStart) async {
    final days = [for (var i = 0; i < 7; i++) addDays(weekStart, i)];
    final totals = List.filled(7, Duration.zero);
    try {
      final sessions = await _databaseService.meditationSessionsBetween(
        days.first,
        addDays(weekStart, 7),
      );
      for (final session in sessions) {
        final start = session.startedAt;
        final index = days.indexOf(
          DateTime(start.year, start.month, start.day),
        );
        if (index >= 0) {
          totals[index] += session.duration;
        }
      }
    } catch (e) {
      _loggingService.e('Error reading the meditation history: $e');
      return null;
    }
    return totals;
  }

  /// When the first recorded session started, or null when there is none or
  /// the history can't be read.
  Future<DateTime?> firstSessionStart() async {
    try {
      return await _databaseService.firstMeditationSessionStart();
    } catch (e) {
      _loggingService.e('Error reading the first meditation session: $e');
      return null;
    }
  }
}
