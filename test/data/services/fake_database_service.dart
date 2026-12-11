import 'package:meditate_app/data/services/database_service.dart';

/// Keeps the meditation sessions and water intake days in memory instead of
/// in SQLite.
class FakeDatabaseService implements DatabaseService {
  /// The stored sessions, in the order they were inserted.
  final sessions = <MeditationSessionRow>[];

  /// The stored water intake per day (`yyyy-MM-dd` → ml).
  final waterDays = <String, int>{};

  /// When true, every call throws, as when the database can't be opened.
  var failing = false;

  /// When true, every write throws, while reads still work.
  var failWrites = false;

  /// Calls to [meditationSessionsBetween], as `(from, to)`.
  final queries = <(DateTime, DateTime)>[];

  void _throwIfFailing() {
    if (failing) {
      throw Exception('database unavailable');
    }
  }

  void _throwIfWriteFails() {
    _throwIfFailing();
    if (failWrites) {
      throw Exception('write failed');
    }
  }

  @override
  Future<void> insertMeditationSession({
    required DateTime startedAt,
    required Duration duration,
    required Duration plannedDuration,
  }) async {
    _throwIfWriteFails();
    sessions.add((
      startedAt: startedAt,
      duration: duration,
      plannedDuration: plannedDuration,
    ));
  }

  @override
  Future<List<MeditationSessionRow>> meditationSessionsBetween(
    DateTime from,
    DateTime to,
  ) async {
    queries.add((from, to));
    _throwIfFailing();
    return [
      for (final session in sessions)
        if (!session.startedAt.isBefore(from) && session.startedAt.isBefore(to))
          session,
    ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  }

  @override
  Future<DateTime?> firstMeditationSessionStart() async {
    _throwIfFailing();
    if (sessions.isEmpty) {
      return null;
    }
    return sessions
        .map((session) => session.startedAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }

  @override
  Future<void> saveWaterIntakeDay({
    required String date,
    required int intakeMl,
  }) async {
    _throwIfWriteFails();
    waterDays[date] = intakeMl;
  }

  @override
  Future<List<WaterIntakeDayRow>> waterIntakeDaysBetween(
    String from,
    String to,
  ) async {
    _throwIfFailing();
    final dates =
        waterDays.keys
            .where((d) => d.compareTo(from) >= 0 && d.compareTo(to) < 0)
            .toList()
          ..sort();
    return [for (final d in dates) (date: d, intakeMl: waterDays[d]!)];
  }

  @override
  Future<String?> firstWaterIntakeDay() async {
    _throwIfFailing();
    final dates = [
      for (final entry in waterDays.entries)
        if (entry.value > 0) entry.key,
    ]..sort();
    return dates.isEmpty ? null : dates.first;
  }
}
