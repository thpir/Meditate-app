import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/water_intake_repository.dart';
import 'package:meditate_app/data/services/database_service.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/water_volume.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/fake_database_service.dart';
import '../services/fake_shared_prefs_service.dart';

/// Holds back reading the water days while [gate] is set, as a slow database.
class GatedDatabaseService extends FakeDatabaseService {
  Completer<void>? gate;

  @override
  Future<List<WaterIntakeDayRow>> waterIntakeDaysBetween(
    String from,
    String to,
  ) async {
    await gate?.future;
    return super.waterIntakeDaysBetween(from, to);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late FakeDatabaseService database;

  Future<WaterIntakeRepository> createRepository({
    SharedPrefsService? prefsService,
  }) async {
    final repository = WaterIntakeRepository(
      prefsService: prefsService,
      databaseService: database,
      now: () => now,
    );
    await repository.ready;
    return repository;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    database = FakeDatabaseService();
    now = DateTime(2026, 11, 23, 9, 30); // A Monday
  });

  test('starts empty with the default volume of 200 ml', () async {
    final repository = await createRepository();

    expect(repository.loaded, isTrue);
    expect(repository.intakeMl, 0);
    expect(repository.selectedVolume, WaterVolume.ml200);
  });

  test('add accumulates the selected volume', () async {
    final repository = await createRepository();

    await repository.add();
    await repository.selectVolume(WaterVolume.ml500);
    await repository.add();

    expect(repository.intakeMl, 700);
  });

  test('subtract never goes below 0', () async {
    final repository = await createRepository();
    await repository.selectVolume(WaterVolume.ml300);
    await repository.add(); // 300

    await repository.selectVolume(WaterVolume.ml500);
    await repository.subtract();
    expect(repository.intakeMl, 0);

    await repository.subtract();
    expect(repository.intakeMl, 0);
  });

  test('intake and selected volume persist across instances', () async {
    final first = await createRepository();
    await first.selectVolume(WaterVolume.ml100);
    await first.add();
    await first.add();

    final second = await createRepository();

    expect(second.intakeMl, 200);
    expect(second.selectedVolume, WaterVolume.ml100);
  });

  test('stores the intake together with today\'s date', () async {
    final repository = await createRepository();
    await repository.add();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(SharedPrefsService.WATER_INTAKE_KEY), 200);
    expect(
      prefs.getString(SharedPrefsService.WATER_INTAKE_DATE_KEY),
      '2026-11-23',
    );
  });

  test('resets the intake when loaded on a later day', () async {
    SharedPreferences.setMockInitialValues({
      SharedPrefsService.WATER_INTAKE_KEY: 1500,
      SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-11-22',
      SharedPrefsService.WATER_VOLUME_KEY: 300,
    });

    final repository = await createRepository();

    expect(repository.intakeMl, 0);
    expect(repository.selectedVolume, WaterVolume.ml300); // volume is kept
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(SharedPrefsService.WATER_INTAKE_KEY), 0);
    expect(
      prefs.getString(SharedPrefsService.WATER_INTAKE_DATE_KEY),
      '2026-11-23',
    );
  });

  test('resets when the day changes while the app is running', () async {
    final repository = await createRepository();
    await repository.add();
    await repository.add(); // 400 on the 23rd

    now = DateTime(2026, 11, 24, 0, 5);
    await repository.add(); // first glass of the 24th

    expect(repository.intakeMl, 200);
  });

  group('clock and time-zone changes', () {
    test(
      'continues the saved total when loaded on a day that has one',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPrefsService.WATER_INTAKE_KEY: 1500,
          SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-11-24',
        });
        database.waterDays['2026-11-23'] = 800;

        final repository = await createRepository();

        expect(repository.intakeMl, 800);
        expect(database.waterDays, {'2026-11-23': 800, '2026-11-24': 1500});
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getInt(SharedPrefsService.WATER_INTAKE_KEY), 800);
      },
    );

    test('going back a day continues that day without touching the later '
        'one', () async {
      database.waterDays['2026-11-22'] = 900;
      final repository = await createRepository();
      await repository.add();
      await repository.add(); // 400 on the 23rd

      now = DateTime(2026, 11, 22, 21);
      await repository.refreshDay();

      expect(repository.intakeMl, 900);
      expect(database.waterDays, {'2026-11-22': 900, '2026-11-23': 400});
    });

    test('going back and forward again keeps both days', () async {
      final repository = await createRepository();
      await repository.add(); // 200 on the 23rd

      now = DateTime(2026, 11, 22, 21);
      await repository.add(); // 200 on the 22nd

      now = DateTime(2026, 11, 23, 9, 45);
      await repository.add(); // 400 on the 23rd

      expect(repository.intakeMl, 400);
      expect(database.waterDays, {'2026-11-22': 200, '2026-11-23': 400});
    });

    test('a jump to a day without water starts at 0', () async {
      final repository = await createRepository();
      await repository.add();

      now = DateTime(2026, 11, 25, 3);
      await repository.refreshDay();

      expect(repository.intakeMl, 0);
      expect(database.waterDays['2026-11-23'], 200);
    });

    test('starts at 0 when the saved total can\'t be read', () async {
      final repository = await createRepository();
      await repository.add();

      database.failing = true;
      now = DateTime(2026, 11, 22, 21);
      await repository.refreshDay();

      expect(repository.intakeMl, 0);
      expect(repository.loadFailed, isTrue);

      // The next day switch that reads its total clears the problem.
      database.failing = false;
      now = DateTime(2026, 11, 23, 9);
      await repository.refreshDay();

      expect(repository.intakeMl, 200);
      expect(repository.loadFailed, isFalse);
    });

    test('a + during a day switch is added after the switch', () async {
      final gated = database = GatedDatabaseService();
      database.waterDays['2026-11-24'] = 600;
      final repository = await createRepository();

      // The switch's read of the saved total is still running when + is
      // tapped.
      final gate = gated.gate = Completer<void>();
      now = DateTime(2026, 11, 24, 8);
      final refresh = repository.refreshDay();
      final add = repository.add();
      await pumpEventQueue();
      gate.complete();
      await Future.wait([refresh, add]);

      expect(repository.intakeMl, 800);
      expect(database.waterDays['2026-11-24'], 800);
    });
  });

  test('refreshDay keeps the intake on the same day', () async {
    final repository = await createRepository();
    await repository.add();

    now = DateTime(2026, 11, 23, 23, 59);
    await repository.refreshDay();

    expect(repository.intakeMl, 200);
  });

  group('history', () {
    /// Monday 23 November 2026.
    final weekStart = DateTime(2026, 11, 23);

    test('saves every change as the day\'s total', () async {
      final repository = await createRepository();
      await repository.add();
      await repository.add();
      await repository.subtract();

      expect(database.waterDays['2026-11-23'], 200);

      now = DateTime(2026, 11, 24, 8);
      await repository.add();

      expect(database.waterDays, {'2026-11-23': 200, '2026-11-24': 200});
    });

    test('saves the stored day at start, before resetting it', () async {
      // An intake stored before the history existed.
      SharedPreferences.setMockInitialValues({
        SharedPrefsService.WATER_INTAKE_KEY: 1500,
        SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-11-22',
      });

      final repository = await createRepository();

      expect(repository.intakeMl, 0);
      expect(database.waterDays['2026-11-22'], 1500);
      expect(database.waterDays['2026-11-23'], 0);
    });

    test('gives the ml per day of a week', () async {
      database.waterDays.addAll({
        '2026-11-22': 900, // The Sunday before
        '2026-11-24': 1200,
        '2026-11-29': 400, // Sunday
        '2026-11-30': 700, // The Monday after
      });
      final repository = await createRepository();
      await repository.add();

      expect(await repository.dailyTotals(weekStart), [
        200,
        1200,
        0,
        0,
        0,
        0,
        400,
      ]);
    });

    test('shows the current intake also when saving it failed', () async {
      final repository = await createRepository();
      database.failWrites = true;
      await repository.add();

      expect(await repository.dailyTotals(weekStart), [200, 0, 0, 0, 0, 0, 0]);
      expect(await repository.firstDay(), DateTime(2026, 11, 23));
    });

    test('a week that can\'t be read is null', () async {
      final repository = await createRepository();
      await repository.add();
      database.failing = true;

      expect(await repository.dailyTotals(weekStart), isNull);
      // Only the current intake is known.
      expect(await repository.firstDay(), DateTime(2026, 11, 23));
    });

    test('the first day is the oldest day with water', () async {
      final repository = await createRepository();
      expect(await repository.firstDay(), isNull);

      database.waterDays.addAll({'2026-11-10': 0, '2026-11-12': 300});
      expect(await repository.firstDay(), DateTime(2026, 11, 12));
    });
  });

  group('load problems', () {
    test('a stored intake that reads is no problem', () async {
      final repository = await createRepository();

      expect(repository.loadFailed, isFalse);
    });

    test('when the stored intake can\'t be read, today\'s saved total is '
        'used instead', () async {
      database.waterDays['2026-11-23'] = 700;
      final repository = await createRepository(
        prefsService: FakeSharedPrefsService(failReads: true),
      );

      expect(repository.intakeMl, 700);
      expect(repository.loadFailed, isFalse);
    });

    test(
      'is a problem when neither the intake nor the history reads',
      () async {
        database.failing = true;
        final repository = await createRepository(
          prefsService: FakeSharedPrefsService(failReads: true),
        );

        expect(repository.loaded, isTrue);
        expect(repository.intakeMl, 0);
        expect(repository.loadFailed, isTrue);
      },
    );
  });

  group('save failures', () {
    late FakeSharedPrefsService prefs;
    late WaterIntakeRepository repository;
    late int failures;

    setUp(() async {
      prefs = FakeSharedPrefsService();
      repository = await createRepository(prefsService: prefs);
      failures = 0;
      repository.saveFailures.listen((_) => failures++);
    });

    test(
      'a + or − that can\'t be stored is reported and still applies',
      () async {
        prefs.failWrites = true;
        await repository.add();
        await repository.add();
        await repository.subtract();
        await pumpEventQueue();

        expect(failures, 3);
        expect(repository.intakeMl, 200);
      },
    );

    test('a + whose day can\'t be saved in the history is reported', () async {
      database.failWrites = true;
      await repository.add();
      await pumpEventQueue();

      expect(failures, 1);
      expect(prefs.values[SharedPrefsService.WATER_INTAKE_KEY], 200);
    });

    test('a volume that can\'t be stored is reported', () async {
      prefs.failWrites = true;
      await repository.selectVolume(WaterVolume.ml500);
      await pumpEventQueue();

      expect(failures, 1);
      expect(repository.selectedVolume, WaterVolume.ml500);
    });

    test('a day switch that can\'t be stored isn\'t reported', () async {
      prefs.failWrites = true;
      database.failWrites = true;
      now = DateTime(2026, 11, 24, 8);
      await repository.refreshDay();
      await pumpEventQueue();

      expect(failures, 0);
    });

    test('saved changes report nothing', () async {
      await repository.add();
      await repository.selectVolume(WaterVolume.ml100);
      await pumpEventQueue();

      expect(failures, 0);
    });
  });

  test('dateKey formats as yyyy-MM-dd', () {
    expect(WaterIntakeRepository.dateKey(DateTime(2026, 3, 7)), '2026-03-07');
  });

  group('isGoalReached', () {
    Future<bool> goalReached(Map<String, Object> stored) {
      SharedPreferences.setMockInitialValues(stored);
      return WaterIntakeRepository.isGoalReached(SharedPrefsService(), now);
    }

    test('is false below the default goal of 2000 ml', () async {
      expect(
        await goalReached({
          SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-11-23',
          SharedPrefsService.WATER_INTAKE_KEY: 1950,
        }),
        isFalse,
      );
    });

    test('is true at and above the goal', () async {
      for (final ml in [2000, 2500]) {
        expect(
          await goalReached({
            SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-11-23',
            SharedPrefsService.WATER_INTAKE_KEY: ml,
          }),
          isTrue,
        );
      }
    });

    test('is false for an intake from another day', () async {
      expect(
        await goalReached({
          SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-11-22',
          SharedPrefsService.WATER_INTAKE_KEY: 4000,
        }),
        isFalse,
      );
    });

    test('is false when nothing is stored', () async {
      expect(await goalReached({}), isFalse);
    });

    test('uses the stored goal', () async {
      final stored = {
        SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-11-23',
        SharedPrefsService.WATER_INTAKE_KEY: 1250,
      };
      expect(
        await goalReached({...stored, SharedPrefsService.WATER_GOAL_KEY: 1250}),
        isTrue,
      );
      expect(
        await goalReached({...stored, SharedPrefsService.WATER_GOAL_KEY: 1500}),
        isFalse,
      );
    });
  });
}
