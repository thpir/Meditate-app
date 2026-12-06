import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/stand_up_interval.dart';
import 'package:meditate_app/domain/models/water_alert_interval.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/fake_device_services.dart';

// The behaviour the water alert shares with the stand-up alert is tested in
// stand_up_alert_repository_test.dart. These tests cover what differs.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const taskName = WaterAlertRepository.taskName;
  late FakeNotificationService notifications;
  late FakeBackgroundTaskService tasks;

  Future<WaterAlertRepository> createRepository() async {
    final repository = WaterAlertRepository(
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
    test('uses the water defaults when nothing is stored', () async {
      final repository = await createRepository();
      expect(repository.enabled, isFalse);
      expect(repository.intervals, WaterAlertInterval.values);
      expect(repository.interval, WaterAlertInterval.hour1);
      expect(repository.startTime, const TimeOfDay(hour: 8, minute: 0));
      expect(repository.endTime, const TimeOfDay(hour: 20, minute: 0));
    });

    test('reads its own keys, not the stand-up keys', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsService.STAND_UP_INTERVAL_KEY: 45,
        SharedPrefsService.STAND_UP_START_KEY: '09:00',
        SharedPrefsService.WATER_ALERT_INTERVAL_KEY: 90,
        SharedPrefsService.WATER_ALERT_START_KEY: '07:00',
        SharedPrefsService.WATER_ALERT_END_KEY: '22:00',
      });
      final repository = await createRepository();
      expect(repository.interval, WaterAlertInterval.minutes90);
      expect(repository.startTime, const TimeOfDay(hour: 7, minute: 0));
      expect(repository.endTime, const TimeOfDay(hour: 22, minute: 0));
    });

    test('falls back to 1 hour for an interval it does not offer', () async {
      SharedPreferences.setMockInitialValues({
        // 15 minutes is a stand-up interval, not a water interval.
        SharedPrefsService.WATER_ALERT_INTERVAL_KEY: 15,
      });
      final repository = await createRepository();
      expect(repository.interval, WaterAlertInterval.defaultInterval);
    });
  });

  group('scheduling', () {
    test('enable schedules its own task every hour', () async {
      final repository = await createRepository();
      expect(await repository.enable(), isTrue);
      expect(tasks.scheduled, {taskName: const Duration(hours: 1)});
      expect(tasks.calls, [
        'register $taskName every 60 min, first after 60 min',
      ]);
    });

    test('runs next to the stand-up alert', () async {
      tasks.scheduled[StandUpAlertRepository.taskName] = const Duration(
        minutes: 15,
      );
      final repository = await createRepository();
      await repository.enable();
      await repository.selectInterval(WaterAlertInterval.hours2);
      await repository.disable();
      expect(tasks.scheduled, {
        StandUpAlertRepository.taskName: const Duration(minutes: 15),
      });
    });

    test('stores the interval and window under its own keys', () async {
      final repository = await createRepository();
      await repository.selectInterval(WaterAlertInterval.minutes45);
      await repository.setEndTime(const TimeOfDay(hour: 21, minute: 30));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(SharedPrefsService.WATER_ALERT_INTERVAL_KEY), 45);
      expect(prefs.getString(SharedPrefsService.WATER_ALERT_END_KEY), '21:30');
      expect(prefs.getInt(SharedPrefsService.STAND_UP_INTERVAL_KEY), isNull);
      expect(prefs.getString(SharedPrefsService.STAND_UP_END_KEY), isNull);
    });

    test('ignores a stand-up interval', () async {
      final repository = await createRepository();
      await repository.selectInterval(StandUpInterval.minutes15);
      expect(repository.interval, WaterAlertInterval.defaultInterval);
    });
  });

  group('background task', () {
    final today = DateTime(2026, 12, 3);

    Future<bool> runAt(int hour) => WaterAlertRepository.handleBackgroundTask(
      prefsService: SharedPrefsService(),
      notificationService: notifications,
      now: () => DateTime(today.year, today.month, today.day, hour),
    );

    test('shows the water notification with the water-drop sound', () async {
      expect(await runAt(10), isTrue);
      final shown = notifications.shown.single;
      expect(shown.id, 1);
      expect(shown.channelId, 'water_alert_channel');
      expect(shown.title, 'Time for some water!');
      expect(shown.sound, 'water_drop');
      // A tap on it opens Water intake (see MainApp.routeForNotification).
      expect(shown.payload, WaterAlertRepository.taskName);
    });

    test('shows nothing outside the window', () async {
      expect(await runAt(7), isFalse);
      expect(await runAt(20), isFalse);
      expect(notifications.shown, isEmpty);
    });

    test('reminds while today\'s goal has not been reached', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-12-03',
        SharedPrefsService.WATER_INTAKE_KEY: 1800,
      });
      expect(await runAt(10), isTrue);
    });

    test('shows nothing once today\'s goal has been reached', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-12-03',
        SharedPrefsService.WATER_INTAKE_KEY: 2000,
      });
      expect(await runAt(10), isFalse);
      expect(notifications.shown, isEmpty);
    });

    test('reminds again on a new day, even after reaching the goal', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-12-02',
        SharedPrefsService.WATER_INTAKE_KEY: 3000,
      });
      expect(await runAt(10), isTrue);
    });

    test('uses the stored goal', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsService.WATER_GOAL_KEY: 3000,
        SharedPrefsService.WATER_INTAKE_DATE_KEY: '2026-12-03',
        SharedPrefsService.WATER_INTAKE_KEY: 2500,
      });
      expect(await runAt(10), isTrue);
    });
  });
}
