import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';

import '../services/fake_database_service.dart';

void main() {
  late FakeDatabaseService database;
  late MeditationHistoryRepository history;

  /// Monday 30 November 2026.
  final monday = DateTime(2026, 11, 30);

  Future<void> record(DateTime startedAt, int seconds) => history.recordSession(
    startedAt: startedAt,
    duration: Duration(seconds: seconds),
    plannedDuration: const Duration(minutes: 10),
  );

  setUp(() {
    database = FakeDatabaseService();
    history = MeditationHistoryRepository(databaseService: database);
  });

  group('weekStart', () {
    test('is the Monday at midnight of the same week', () {
      expect(
        MeditationHistoryRepository.weekStart(DateTime(2026, 11, 30, 7, 15)),
        monday,
      );
      expect(
        MeditationHistoryRepository.weekStart(DateTime(2026, 12, 3, 23, 59)),
        monday,
      );
    });

    test('a Sunday belongs to the week that started on the Monday before', () {
      expect(
        MeditationHistoryRepository.weekStart(DateTime(2026, 12, 6, 12)),
        monday,
      );
    });

    test('crosses month and year boundaries', () {
      expect(
        MeditationHistoryRepository.weekStart(DateTime(2027, 1, 2)),
        DateTime(2026, 12, 28),
      );
    });

    test('stays at midnight across a daylight-saving change', () {
      // In Europe, summer time starts on Sunday 29 March 2026.
      final week = MeditationHistoryRepository.weekStart(DateTime(2026, 3, 29));
      expect(week, DateTime(2026, 3, 23));
      expect(
        MeditationHistoryRepository.addDays(week, 7),
        DateTime(2026, 3, 30),
      );
    });
  });

  group('recordSession', () {
    test('stores a session of at least a minute', () async {
      await record(DateTime(2026, 12, 1, 8), 60);

      expect(database.sessions, [
        (
          startedAt: DateTime(2026, 12, 1, 8),
          duration: const Duration(seconds: 60),
          plannedDuration: const Duration(minutes: 10),
        ),
      ]);
    });

    test('skips a session shorter than a minute', () async {
      await record(DateTime(2026, 12, 1, 8), 59);

      expect(database.sessions, isEmpty);
    });

    test('notifies its listeners only when a session is stored', () async {
      var notifications = 0;
      history.addListener(() => notifications++);

      await record(DateTime(2026, 12, 1, 8), 30);
      expect(notifications, 0);

      await record(DateTime(2026, 12, 1, 9), 300);
      expect(notifications, 1);
    });

    test('a failed save is reported, and does not throw or notify', () async {
      database.failing = true;
      var notifications = 0;
      history.addListener(() => notifications++);
      var failures = 0;
      history.saveFailures.listen((_) => failures++);

      await record(DateTime(2026, 12, 1, 8), 300);
      await pumpEventQueue();

      expect(notifications, 0);
      expect(failures, 1);
    });

    test('reports no failure for a saved or too short session', () async {
      var failures = 0;
      history.saveFailures.listen((_) => failures++);

      await record(DateTime(2026, 12, 1, 8), 300);
      database.failing = true;
      await record(DateTime(2026, 12, 1, 9), 30);
      await pumpEventQueue();

      expect(failures, 0);
    });
  });

  group('dailyTotals', () {
    test('adds up the sessions per day, Monday first', () async {
      await record(DateTime(2026, 11, 30, 7), 600); // Monday
      await record(DateTime(2026, 11, 30, 21), 300); // Monday
      await record(DateTime(2026, 12, 2, 12), 900); // Wednesday
      await record(DateTime(2026, 12, 6, 23, 59), 120); // Sunday

      final totals = await history.dailyTotals(monday);

      expect(totals, [
        const Duration(seconds: 900),
        Duration.zero,
        const Duration(seconds: 900),
        Duration.zero,
        Duration.zero,
        Duration.zero,
        const Duration(seconds: 120),
      ]);
    });

    test('reads only the sessions of that week', () async {
      await record(DateTime(2026, 11, 29, 23, 59), 600); // Sunday before
      await record(DateTime(2026, 12, 7), 600); // Monday after
      await record(DateTime(2026, 12, 1, 8), 300);

      final totals = await history.dailyTotals(monday);

      expect(database.queries.last, (monday, DateTime(2026, 12, 7)));
      expect(
        totals!.fold(Duration.zero, (a, b) => a + b),
        const Duration(minutes: 5),
      );
    });

    test(
      'a session counts on the day it started, also past midnight',
      () async {
        await record(DateTime(2026, 12, 1, 23, 50), 1200);

        final totals = await history.dailyTotals(monday);

        expect(totals![1], const Duration(minutes: 20));
        expect(totals[2], Duration.zero);
      },
    );

    test('is 7 zeros without sessions', () async {
      expect(await history.dailyTotals(monday), List.filled(7, Duration.zero));
    });

    test('is null when the history cannot be read', () async {
      await record(DateTime(2026, 12, 1, 8), 300);
      database.failing = true;

      expect(await history.dailyTotals(monday), isNull);
    });
  });

  group('firstSessionStart', () {
    test('is null without sessions', () async {
      expect(await history.firstSessionStart(), isNull);
    });

    test('is the start of the oldest session', () async {
      await record(DateTime(2026, 12, 1, 8), 300);
      await record(DateTime(2026, 11, 12, 18), 300);

      expect(await history.firstSessionStart(), DateTime(2026, 11, 12, 18));
    });

    test('is null when the history cannot be read', () async {
      await record(DateTime(2026, 12, 1, 8), 300);
      database.failing = true;

      expect(await history.firstSessionStart(), isNull);
    });
  });
}
