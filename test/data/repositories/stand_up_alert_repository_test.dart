import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/periodic_alert_repository.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/stand_up_interval.dart';
import 'package:meditate_app/domain/models/water_alert_interval.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/fake_device_services.dart';
import '../services/fake_shared_prefs_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const taskName = StandUpAlertRepository.taskName;
  late FakeNotificationService notifications;
  late FakeBackgroundTaskService tasks;

  Future<StandUpAlertRepository> createRepository({
    SharedPrefsService? prefsService,
  }) async {
    final repository = StandUpAlertRepository(
      prefsService: prefsService,
      notificationService: notifications,
      backgroundTaskService: tasks,
    );
    await repository.ready;
    return repository;
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    notifications = FakeNotificationService();
    tasks = FakeBackgroundTaskService();
  });

  group('loading', () {
    test('uses the defaults when nothing is stored', () async {
      final repository = await createRepository();
      expect(repository.loaded, isTrue);
      expect(repository.enabled, isFalse);
      expect(repository.intervals, StandUpInterval.values);
      expect(repository.interval, StandUpInterval.minutes15);
      expect(repository.startTime, const TimeOfDay(hour: 8, minute: 0));
      expect(repository.endTime, const TimeOfDay(hour: 17, minute: 0));
    });

    test(
      'restores the stored values and whether the task is scheduled',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPrefsService.STAND_UP_INTERVAL_KEY: 45,
          SharedPrefsService.STAND_UP_START_KEY: '07:30',
          SharedPrefsService.STAND_UP_END_KEY: '18:15',
        });
        tasks.scheduled[taskName] = const Duration(minutes: 45);

        final repository = await createRepository();
        expect(repository.enabled, isTrue);
        expect(repository.interval, StandUpInterval.minutes45);
        expect(repository.startTime, const TimeOfDay(hour: 7, minute: 30));
        expect(repository.endTime, const TimeOfDay(hour: 18, minute: 15));
      },
    );

    test('falls back to the defaults for invalid values', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsService.STAND_UP_INTERVAL_KEY: 7,
        SharedPrefsService.STAND_UP_START_KEY: '25:00',
        SharedPrefsService.STAND_UP_END_KEY: 'noon',
      });
      final repository = await createRepository();
      expect(repository.interval, StandUpInterval.defaultInterval);
      expect(
        repository.startTime,
        StandUpAlertRepository.config.defaultStartTime,
      );
      expect(repository.endTime, StandUpAlertRepository.config.defaultEndTime);
    });

    test(
      'falls back to the default window when the stored one is empty',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPrefsService.STAND_UP_START_KEY: '18:00',
          SharedPrefsService.STAND_UP_END_KEY: '09:00',
        });
        final repository = await createRepository();
        expect(
          repository.startTime,
          StandUpAlertRepository.config.defaultStartTime,
        );
        expect(
          repository.endTime,
          StandUpAlertRepository.config.defaultEndTime,
        );
      },
    );
  });

  group('load and save problems', () {
    test('stored settings that read are no problem', () async {
      final repository = await createRepository();
      expect(repository.loadFailed, isFalse);
    });

    test(
      'settings that can\'t be read load the defaults, as a problem',
      () async {
        tasks.scheduled[taskName] = const Duration(minutes: 45);
        final repository = await createRepository(
          prefsService: FakeSharedPrefsService(failReads: true),
        );

        expect(repository.loadFailed, isTrue);
        expect(repository.loaded, isTrue);
        expect(repository.enabled, isTrue);
        expect(repository.interval, StandUpInterval.defaultInterval);
        expect(
          repository.startTime,
          StandUpAlertRepository.config.defaultStartTime,
        );
      },
    );

    test('an interval or window that can\'t be stored is reported and still '
        'applies', () async {
      final prefs = FakeSharedPrefsService();
      final repository = await createRepository(prefsService: prefs);
      var failures = 0;
      repository.saveFailures.listen((_) => failures++);

      prefs.failWrites = true;
      await repository.selectInterval(StandUpInterval.minutes30);
      await repository.setEndTime(const TimeOfDay(hour: 19, minute: 0));
      await pumpEventQueue();

      expect(failures, 2);
      expect(repository.interval, StandUpInterval.minutes30);
      expect(repository.endTime, const TimeOfDay(hour: 19, minute: 0));
    });

    test('a rejected window or a saved change reports nothing', () async {
      final repository = await createRepository(
        prefsService: FakeSharedPrefsService(),
      );
      var failures = 0;
      repository.saveFailures.listen((_) => failures++);

      await repository.selectInterval(StandUpInterval.minutes30);
      await repository.setEndTime(const TimeOfDay(hour: 6, minute: 0));
      await pumpEventQueue();

      expect(failures, 0);
    });
  });

  group('turning the alert on and off', () {
    test('enable asks for permission and schedules the task', () async {
      final repository = await createRepository();
      expect(await repository.enable(), isTrue);
      expect(repository.enabled, isTrue);
      expect(notifications.permissionRequests, 1);
      expect(tasks.scheduled, {taskName: const Duration(minutes: 15)});
      // The first reminder comes one interval later, not right away.
      expect(tasks.calls, [
        'register $taskName every 15 min, first after 15 min',
      ]);
    });

    test('enable stays off when notifications are refused', () async {
      notifications.permissionGranted = false;
      final repository = await createRepository();
      expect(await repository.enable(), isFalse);
      expect(repository.enabled, isFalse);
      expect(tasks.scheduled, isEmpty);
    });

    test('disable cancels the task', () async {
      final repository = await createRepository();
      await repository.enable();
      await repository.disable();
      expect(repository.enabled, isFalse);
      expect(tasks.scheduled, isEmpty);
      expect(tasks.calls.last, 'cancel $taskName');
    });

    test('a new instance sees that the alert is on', () async {
      await (await createRepository()).enable();
      final repository = await createRepository();
      expect(repository.enabled, isTrue);
    });

    test('notifies listeners', () async {
      final repository = await createRepository();
      var notified = 0;
      repository.addListener(() => notified++);
      await repository.enable();
      await repository.disable();
      expect(notified, 2);
    });
  });

  group('interval', () {
    test('changing it while on schedules the task again', () async {
      final repository = await createRepository();
      await repository.enable();
      tasks.calls.clear();

      await repository.selectInterval(StandUpInterval.minutes30);
      expect(tasks.calls, [
        'cancel $taskName',
        'register $taskName every 30 min, first after 30 min',
      ]);
      expect(tasks.scheduled, {taskName: const Duration(minutes: 30)});
      expect((await createRepository()).interval, StandUpInterval.minutes30);
    });

    test('changing it while off only stores it', () async {
      final repository = await createRepository();
      await repository.selectInterval(StandUpInterval.hour1);
      expect(tasks.calls, isEmpty);
      expect(repository.interval, StandUpInterval.hour1);
      expect((await createRepository()).interval, StandUpInterval.hour1);
    });

    test('ignores an interval of another alert', () async {
      final repository = await createRepository();
      var notified = 0;
      repository.addListener(() => notified++);
      await repository.selectInterval(WaterAlertInterval.hours2);
      expect(repository.interval, StandUpInterval.defaultInterval);
      expect(notified, 0);
    });
  });

  group('active window', () {
    test('stores a valid start and end time', () async {
      final repository = await createRepository();
      expect(
        await repository.setStartTime(const TimeOfDay(hour: 7, minute: 0)),
        isTrue,
      );
      expect(
        await repository.setEndTime(const TimeOfDay(hour: 20, minute: 30)),
        isTrue,
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(SharedPrefsService.STAND_UP_START_KEY), '07:00');
      expect(prefs.getString(SharedPrefsService.STAND_UP_END_KEY), '20:30');
      final reloaded = await createRepository();
      expect(reloaded.startTime, const TimeOfDay(hour: 7, minute: 0));
      expect(reloaded.endTime, const TimeOfDay(hour: 20, minute: 30));
    });

    test('rejects a window whose start is not before its end', () async {
      final repository = await createRepository();
      expect(
        await repository.setStartTime(const TimeOfDay(hour: 17, minute: 0)),
        isFalse,
      );
      expect(
        await repository.setStartTime(const TimeOfDay(hour: 18, minute: 0)),
        isFalse,
      );
      expect(
        await repository.setEndTime(const TimeOfDay(hour: 8, minute: 0)),
        isFalse,
      );
      expect(
        repository.startTime,
        StandUpAlertRepository.config.defaultStartTime,
      );
      expect(repository.endTime, StandUpAlertRepository.config.defaultEndTime);
    });

    test('changing the window does not reschedule the task', () async {
      final repository = await createRepository();
      await repository.enable();
      tasks.calls.clear();
      await repository.setEndTime(const TimeOfDay(hour: 19, minute: 0));
      expect(tasks.calls, isEmpty);
    });
  });

  group('helpers', () {
    test('timeKey pads hours and minutes', () {
      expect(
        PeriodicAlertRepository.timeKey(const TimeOfDay(hour: 7, minute: 5)),
        '07:05',
      );
    });

    test('parseTime reads HH:mm and falls back otherwise', () {
      const fallback = TimeOfDay(hour: 1, minute: 2);
      expect(
        PeriodicAlertRepository.parseTime('00:00', fallback),
        const TimeOfDay(hour: 0, minute: 0),
      );
      expect(
        PeriodicAlertRepository.parseTime('23:59', fallback),
        const TimeOfDay(hour: 23, minute: 59),
      );
      for (final invalid in ['', '24:00', '12:60', '12', 'ab:cd', '1:2:3']) {
        expect(PeriodicAlertRepository.parseTime(invalid, fallback), fallback);
      }
    });

    test('isWithinWindow includes the start and excludes the end', () {
      bool within(int hour, int minute) =>
          PeriodicAlertRepository.isWithinWindow(
            start: const TimeOfDay(hour: 8, minute: 0),
            end: const TimeOfDay(hour: 17, minute: 0),
            now: DateTime(2026, 12, 1, hour, minute),
          );
      expect(within(7, 59), isFalse);
      expect(within(8, 0), isTrue);
      expect(within(16, 59), isTrue);
      expect(within(17, 0), isFalse);
    });
  });

  group('background task', () {
    Future<bool> runAt(int hour) => StandUpAlertRepository.handleBackgroundTask(
      prefsService: SharedPrefsService(),
      notificationService: notifications,
      now: () => DateTime(2026, 12, 1, hour),
    );

    test('shows the notification inside the default window', () async {
      expect(await runAt(10), isTrue);
      expect(notifications.shown, hasLength(1));
      expect(notifications.shown.single.channelId, 'stand_up_channel');
      expect(notifications.shown.single.title, 'Time to stand up!');
      // The default notification sound.
      expect(notifications.shown.single.sound, isNull);
      expect(
        notifications.shown.single.payload,
        StandUpAlertRepository.taskName,
      );
    });

    test('shows nothing outside the window', () async {
      expect(await runAt(18), isFalse);
      expect(notifications.shown, isEmpty);
    });

    test('uses the stored window', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsService.STAND_UP_START_KEY: '19:00',
        SharedPrefsService.STAND_UP_END_KEY: '22:00',
      });
      expect(await runAt(10), isFalse);
      expect(await runAt(20), isTrue);
      expect(notifications.shown, hasLength(1));
    });
  });
}
