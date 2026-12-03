import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/periodic_alert_repository.dart';
import 'package:meditate_app/data/repositories/water_intake_repository.dart';
import 'package:meditate_app/data/services/notification_service.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/water_alert_interval.dart';

/// Owns the water alert: a notification with a water-drop sound that reminds
/// the user to drink water every [interval], but only between [startTime] and
/// [endTime], and only until today's water goal has been reached.
///
/// All the behaviour comes from [PeriodicAlertRepository]; this class only
/// describes the alert in [config] and adds the goal check to
/// [handleBackgroundTask].
class WaterAlertRepository extends PeriodicAlertRepository {
  /// A constant, so `callbackDispatcher` can switch on it.
  static const taskName = 'water-alert';

  static const config = PeriodicAlertConfig(
    taskName: taskName,
    notificationId: 1,
    channelId: 'water_alert_channel',
    channelName: 'Water alerts',
    channelDescription: 'Reminders to drink water',
    notificationTitle: 'Time for some water!',
    notificationBody: 'Have a glass of water to stay hydrated.',
    // android/app/src/main/res/raw/water_drop.mp3. The channel keeps the
    // sound it was created with: a new sound needs a new channelId.
    sound: 'water_drop',
    intervalKey: SharedPrefsService.WATER_ALERT_INTERVAL_KEY,
    startKey: SharedPrefsService.WATER_ALERT_START_KEY,
    endKey: SharedPrefsService.WATER_ALERT_END_KEY,
    defaultStartTime: TimeOfDay(hour: 8, minute: 0),
    defaultEndTime: TimeOfDay(hour: 20, minute: 0),
    intervals: WaterAlertInterval.values,
    defaultInterval: WaterAlertInterval.defaultInterval,
  );

  /// The services can be injected for testing.
  WaterAlertRepository({
    super.prefsService,
    super.notificationService,
    super.backgroundTaskService,
  }) : super(config);

  /// Runs in the background isolate every time the periodic task fires: shows
  /// the water notification when [now] is inside the active window and
  /// today's water goal hasn't been reached yet. Returns whether the
  /// notification was shown.
  static Future<bool> handleBackgroundTask({
    SharedPrefsService? prefsService,
    NotificationService? notificationService,
    DateTime Function()? now,
  }) => PeriodicAlertRepository.runBackgroundCheck(
    config,
    prefsService: prefsService,
    notificationService: notificationService,
    now: now,
    skipWhen: WaterIntakeRepository.isGoalReached,
  );
}
