import 'package:meditate_app/data/services/database_service.dart';

/// Keeps the meditation sessions in memory instead of in SQLite.
class FakeDatabaseService implements DatabaseService {
  /// The stored sessions, in the order they were inserted.
  final sessions = <MeditationSessionRow>[];

  /// When true, every call throws, as when the database can't be opened.
  var failing = false;

  /// Calls to [meditationSessionsBetween], as `(from, to)`.
  final queries = <(DateTime, DateTime)>[];

  void _throwIfFailing() {
    if (failing) {
      throw Exception('database unavailable');
    }
  }

  @override
  Future<void> insertMeditationSession({
    required DateTime startedAt,
    required Duration duration,
    required Duration plannedDuration,
  }) async {
    _throwIfFailing();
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
}
