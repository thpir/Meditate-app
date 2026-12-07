import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/services/database_service.dart';
import 'package:meditate_app/ui/meditation_history/view_model/meditation_history_view_model.dart';

import '../../data/services/fake_database_service.dart';

/// Holds each week's sessions back until the test completes its gate.
class GatedDatabaseService extends FakeDatabaseService {
  final gates = <Completer<void>>[];

  @override
  Future<List<MeditationSessionRow>> meditationSessionsBetween(
    DateTime from,
    DateTime to,
  ) async {
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    return super.meditationSessionsBetween(from, to);
  }
}

/// Lets pending loads finish.
Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late FakeDatabaseService database;
  late MeditationHistoryRepository history;
  late DateTime now;

  /// Thursday 3 December 2026, in the week of Monday 30 November.
  final thursday = DateTime(2026, 12, 3, 10);

  Future<void> record(DateTime startedAt, int seconds) => history.recordSession(
    startedAt: startedAt,
    duration: Duration(seconds: seconds),
    plannedDuration: const Duration(minutes: 10),
  );

  Future<MeditationHistoryViewModel> open() async {
    final viewModel = MeditationHistoryViewModel(history, now: () => now);
    addTearDown(viewModel.dispose);
    await settle();
    return viewModel;
  }

  setUp(() {
    database = FakeDatabaseService();
    history = MeditationHistoryRepository(databaseService: database);
    now = thursday;
  });

  test('opens on the current week once it has loaded', () async {
    final viewModel = MeditationHistoryViewModel(history, now: () => now);
    addTearDown(viewModel.dispose);
    expect(viewModel.loaded, isFalse);

    await settle();

    expect(viewModel.loaded, isTrue);
    expect(viewModel.weekLabel, '30 Nov – 6 Dec');
    expect(MeditationHistoryViewModel.dayLabels.first, 'Mon');
  });

  test('shows the minutes per day, rounded, and their total', () async {
    await record(DateTime(2026, 11, 30, 7), 600); // Monday, 10 minutes
    await record(DateTime(2026, 11, 30, 21), 90); // Monday, 1.5 minutes
    await record(DateTime(2026, 12, 2, 8), 60); // Wednesday, 1 minute

    final viewModel = await open();

    expect(viewModel.values, [12.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0]);
    expect(viewModel.valueLabels, ['12', '', '1', '', '', '', '']);
    expect(viewModel.totalLabel, '13 minutes in total');
  });

  test(
    'the total says "1 minute", and "0 minutes" for an empty week',
    () async {
      final viewModel = await open();
      expect(viewModel.totalLabel, '0 minutes in total');

      await record(DateTime(2026, 12, 1, 8), 60);
      await settle();
      expect(viewModel.totalLabel, '1 minute in total');
    },
  );

  test('labels each day for a screen reader, with today', () async {
    await record(DateTime(2026, 11, 30, 7), 60);
    await record(DateTime(2026, 12, 3, 7), 720);

    final viewModel = await open();

    expect(viewModel.semanticLabels, [
      'Monday 30 November: 1 minute',
      'Tuesday 1 December: 0 minutes',
      'Wednesday 2 December: 0 minutes',
      'Thursday 3 December, today: 12 minutes',
      'Friday 4 December: 0 minutes',
      'Saturday 5 December: 0 minutes',
      'Sunday 6 December: 0 minutes',
    ]);
  });

  group('today', () {
    test('is highlighted once it has minutes', () async {
      await record(DateTime(2026, 12, 3, 7), 300);

      final viewModel = await open();

      expect(viewModel.highlightedIndex, 3);
    });

    test('is not highlighted without minutes', () async {
      await record(DateTime(2026, 12, 1, 7), 300);

      final viewModel = await open();

      expect(viewModel.highlightedIndex, isNull);

      await record(DateTime(2026, 12, 3, 9), 300);
      await settle();
      expect(viewModel.highlightedIndex, 3);
    });

    test('is not highlighted in an earlier week', () async {
      await record(DateTime(2026, 11, 26, 7), 300); // Thursday a week ago
      await record(DateTime(2026, 12, 3, 7), 300);

      final viewModel = await open();
      viewModel.previousWeekButtonPressed();
      await settle();

      expect(viewModel.weekLabel, '23 Nov – 29 Nov');
      expect(viewModel.highlightedIndex, isNull);
      expect(viewModel.semanticLabels[3], 'Thursday 26 November: 5 minutes');
    });
  });

  group('switching weeks', () {
    test('neither way without sessions', () async {
      final viewModel = await open();

      expect(viewModel.canGoToPreviousWeek, isFalse);
      expect(viewModel.canGoToNextWeek, isFalse);
    });

    test('back to the week of the first session, then forward', () async {
      await record(DateTime(2026, 11, 18, 7), 300); // Two weeks back

      final viewModel = await open();
      expect(viewModel.canGoToPreviousWeek, isTrue);
      expect(viewModel.canGoToNextWeek, isFalse);

      viewModel.previousWeekButtonPressed();
      await settle();
      expect(viewModel.weekLabel, '23 Nov – 29 Nov');
      expect(viewModel.canGoToNextWeek, isTrue);

      viewModel.previousWeekButtonPressed();
      await settle();
      expect(viewModel.weekLabel, '16 Nov – 22 Nov');
      expect(viewModel.values[2], 5);
      expect(viewModel.canGoToPreviousWeek, isFalse);

      // Ignored at the first week.
      viewModel.previousWeekButtonPressed();
      await settle();
      expect(viewModel.weekLabel, '16 Nov – 22 Nov');

      viewModel.nextWeekButtonPressed();
      viewModel.nextWeekButtonPressed();
      viewModel.nextWeekButtonPressed(); // Ignored at the current week.
      await settle();
      expect(viewModel.weekLabel, '30 Nov – 6 Dec');
      expect(viewModel.canGoToNextWeek, isFalse);
    });

    test('shows only the last week asked for', () async {
      final gated = GatedDatabaseService();
      database = gated;
      history = MeditationHistoryRepository(databaseService: gated);
      await record(DateTime(2026, 11, 2, 7), 300); // The first session
      await record(DateTime(2026, 11, 18, 7), 600); // Two weeks back

      final viewModel = MeditationHistoryViewModel(history, now: () => now);
      addTearDown(viewModel.dispose);
      gated.gates.last.complete();
      await settle();

      viewModel.previousWeekButtonPressed();
      viewModel.previousWeekButtonPressed();
      await settle();
      // The second load finishes first; the first one finishes late.
      gated.gates.last.complete();
      await settle();
      gated.gates[gated.gates.length - 2].complete();
      await settle();

      expect(viewModel.weekLabel, '16 Nov – 22 Nov');
      expect(viewModel.values[2], 10);
    });
  });

  group('week label', () {
    test('adds the year to a week in an earlier year', () async {
      now = DateTime(2027, 1, 14);
      await record(DateTime(2026, 12, 15, 7), 300);

      final viewModel = await open();
      expect(viewModel.weekLabel, '11 Jan – 17 Jan');

      for (var i = 0; i < 4; i++) {
        viewModel.previousWeekButtonPressed();
      }
      await settle();
      expect(viewModel.weekLabel, '14 Dec – 20 Dec 2026');
    });

    test('adds both years to a week that spans two years', () async {
      now = DateTime(2027, 1, 2);

      final viewModel = await open();

      expect(viewModel.weekLabel, '28 Dec 2026 – 3 Jan 2027');
    });
  });

  test('reloads when a session is recorded', () async {
    final viewModel = await open();
    var notifications = 0;
    viewModel.addListener(() => notifications++);

    await record(DateTime(2026, 12, 3, 9), 600);
    await settle();

    expect(viewModel.values[3], 10);
    expect(notifications, greaterThan(0));
  });

  test('stops listening once disposed', () async {
    final viewModel = MeditationHistoryViewModel(history, now: () => now);
    await settle();
    viewModel.dispose();

    await record(DateTime(2026, 12, 3, 9), 600);
    await settle();

    expect(database.queries, hasLength(1));
  });
}
