import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/periodic_alert_repository.dart';
import 'package:meditate_app/data/services/notification_service.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/stand_up_interval.dart';

/// Owns the stand-up alert: a notification that reminds the user to stand up
/// every [interval], but only between [startTime] and [endTime].
///
/// All the behaviour comes from [PeriodicAlertRepository]; this class only
/// describes the alert in [config].
class StandUpAlertRepository extends PeriodicAlertRepository {
  /// A constant, so `callbackDispatcher` can switch on it.
  static const taskName = 'stand-up-alert';

  static const config = PeriodicAlertConfig(
    taskName: taskName,
    notificationId: 0,
    channelId: 'stand_up_channel',
    channelName: 'Stand-up alerts',
    channelDescription: 'Reminders to stand up and move around',
    notificationTitle: 'Time to stand up!',
    notificationBody:
        'You have been sitting for a while. Stand up and move around.',
    intervalKey: SharedPrefsService.STAND_UP_INTERVAL_KEY,
    startKey: SharedPrefsService.STAND_UP_START_KEY,
    endKey: SharedPrefsService.STAND_UP_END_KEY,
    defaultStartTime: TimeOfDay(hour: 8, minute: 0),
    defaultEndTime: TimeOfDay(hour: 17, minute: 0),
    intervals: StandUpInterval.values,
    defaultInterval: StandUpInterval.defaultInterval,
  );

  /// The services can be injected for testing.
  StandUpAlertRepository({
    super.prefsService,
    super.notificationService,
    super.backgroundTaskService,
  }) : super(config);

  /// Runs in the background isolate every time the periodic task fires: shows
  /// the stand-up notification when [now] is inside the active window.
  /// Returns whether the notification was shown.
  static Future<bool> handleBackgroundTask({
    SharedPrefsService? prefsService,
    NotificationService? notificationService,
    DateTime Function()? now,
  }) => PeriodicAlertRepository.runBackgroundCheck(
    config,
    prefsService: prefsService,
    notificationService: notificationService,
    now: now,
  );
}
