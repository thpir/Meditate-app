import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/services/background_task_service.dart';
import 'package:meditate_app/data/services/logging_service.dart';
import 'package:meditate_app/data/services/notification_service.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/stand_up_interval.dart';

/// Owns the stand-up alert: a notification that reminds the user to stand up
/// every [interval], but only between [startTime] and [endTime].
///
/// The alert is a periodic background task. Each time it fires,
/// [handleBackgroundTask] reads the active window from storage and only shows
/// the notification inside it, so changing the window needs no rescheduling.
/// Whether the alert is on isn't stored: it is whether the task is scheduled.
class StandUpAlertRepository extends ChangeNotifier {
  static const taskName = 'stand-up-alert';
  static const notificationId = 0;
  static const channelId = 'stand_up_channel';
  static const channelName = 'Stand-up alerts';
  static const channelDescription = 'Reminders to stand up and move around';
  static const notificationTitle = 'Time to stand up!';
  static const notificationBody =
      'You have been sitting for a while. Stand up and move around.';
  static const defaultStartTime = TimeOfDay(hour: 8, minute: 0);
  static const defaultEndTime = TimeOfDay(hour: 17, minute: 0);

  final SharedPrefsService _prefsService;
  final NotificationService _notificationService;
  final BackgroundTaskService _backgroundTaskService;
  final _loggingService = LoggingService();

  var _enabled = false;
  StandUpInterval _interval = StandUpInterval.defaultInterval;
  TimeOfDay _startTime = defaultStartTime;
  TimeOfDay _endTime = defaultEndTime;
  var _loaded = false;
  late final Future<void> _ready;

  /// The services can be injected for testing.
  StandUpAlertRepository({
    SharedPrefsService? prefsService,
    NotificationService? notificationService,
    BackgroundTaskService? backgroundTaskService,
  }) : _prefsService = prefsService ?? SharedPrefsService(),
       _notificationService = notificationService ?? NotificationService(),
       _backgroundTaskService =
           backgroundTaskService ?? BackgroundTaskService() {
    _ready = _load();
  }

  bool get enabled => _enabled;
  StandUpInterval get interval => _interval;
  TimeOfDay get startTime => _startTime;
  TimeOfDay get endTime => _endTime;
  bool get loaded => _loaded;

  /// Completes once the stored values have been loaded.
  Future<void> get ready => _ready;

  /// Formats [time] as `HH:mm`, the format the window times are stored in.
  static String timeKey(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  /// Parses an `HH:mm` string, returning [fallback] when [value] is empty or
  /// isn't a valid time.
  static TimeOfDay parseTime(String value, TimeOfDay fallback) {
    final parts = value.split(':');
    if (parts.length != 2) {
      return fallback;
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return fallback;
    }
    return TimeOfDay(hour: hour, minute: minute);
  }

  /// Whether [now] falls inside the window, from [start] (included) up to
  /// [end] (excluded).
  static bool isWithinWindow({
    required TimeOfDay start,
    required TimeOfDay end,
    required DateTime now,
  }) {
    final time = TimeOfDay.fromDateTime(now);
    return !time.isBefore(start) && time.isBefore(end);
  }

  /// Runs in the background isolate every time the periodic task fires: shows
  /// the stand-up notification when [now] is inside the active window.
  /// Returns whether the notification was shown.
  ///
  /// The background isolate doesn't run `main()`, so there are no providers:
  /// this only uses services. It must never request permissions.
  static Future<bool> handleBackgroundTask({
    SharedPrefsService? prefsService,
    NotificationService? notificationService,
    DateTime Function()? now,
  }) async {
    final loggingService = LoggingService();
    var window = (start: defaultStartTime, end: defaultEndTime);
    try {
      window = await _loadWindow(prefsService ?? SharedPrefsService());
    } catch (e) {
      loggingService.e('Error loading the stand-up window, using defaults: $e');
    }
    final currentTime = (now ?? DateTime.now)();
    if (!isWithinWindow(
      start: window.start,
      end: window.end,
      now: currentTime,
    )) {
      loggingService.i('Outside the stand-up window, not showing the alert');
      return false;
    }
    await (notificationService ?? NotificationService()).show(
      id: notificationId,
      channelId: channelId,
      channelName: channelName,
      channelDescription: channelDescription,
      title: notificationTitle,
      body: notificationBody,
    );
    return true;
  }

  /// Reads the active window. Falls back to the default window when a stored
  /// time is invalid or the stored window is empty.
  static Future<({TimeOfDay start, TimeOfDay end})> _loadWindow(
    SharedPrefsService prefsService,
  ) async {
    final start = parseTime(
      await prefsService.getString(SharedPrefsService.STAND_UP_START_KEY),
      defaultStartTime,
    );
    final end = parseTime(
      await prefsService.getString(SharedPrefsService.STAND_UP_END_KEY),
      defaultEndTime,
    );
    if (!start.isBefore(end)) {
      return (start: defaultStartTime, end: defaultEndTime);
    }
    return (start: start, end: end);
  }

  Future<void> _load() async {
    _loggingService.d('Loading the stand-up alert from SharedPreferences');
    try {
      _interval = StandUpInterval.fromMinutes(
        await _prefsService.getInt(SharedPrefsService.STAND_UP_INTERVAL_KEY),
      );
      final window = await _loadWindow(_prefsService);
      _startTime = window.start;
      _endTime = window.end;
    } catch (e) {
      _loggingService.e('Error loading the stand-up alert, using defaults: $e');
      _interval = StandUpInterval.defaultInterval;
      _startTime = defaultStartTime;
      _endTime = defaultEndTime;
    }
    _enabled = await _backgroundTaskService.isScheduled(taskName);
    _loaded = true;
    notifyListeners();
  }

  /// Turns the alert on. Asks for permission to show notifications first:
  /// when the user refuses, the alert stays off and this returns false.
  Future<bool> enable() async {
    if (!_loaded) {
      return false;
    }
    if (!await _notificationService.requestPermission()) {
      _loggingService.i('Notifications not allowed, stand-up alert stays off');
      return false;
    }
    await _schedule();
    _enabled = true;
    notifyListeners();
    return true;
  }

  /// Turns the alert off.
  Future<void> disable() async {
    if (!_loaded) {
      return;
    }
    _enabled = false;
    notifyListeners();
    await _backgroundTaskService.cancel(taskName);
  }

  /// Stores the new interval. While the alert is on, the task is scheduled
  /// again with the new interval.
  Future<void> selectInterval(StandUpInterval interval) async {
    if (!_loaded || interval == _interval) {
      return;
    }
    _interval = interval;
    notifyListeners();
    try {
      await _prefsService.setInt(
        SharedPrefsService.STAND_UP_INTERVAL_KEY,
        interval.minutes,
      );
    } catch (e) {
      _loggingService.e('Error saving the stand-up interval: $e');
    }
    if (_enabled) {
      await _backgroundTaskService.cancel(taskName);
      await _schedule();
    }
  }

  /// Schedules the periodic task. The first reminder comes one interval
  /// later, not right away: the user has only just been on this screen.
  Future<void> _schedule() => _backgroundTaskService.registerPeriodicTask(
    taskName,
    _interval.duration,
    initialDelay: _interval.duration,
  );

  /// Sets the start of the active window. Returns false, and changes nothing,
  /// when [time] isn't before [endTime].
  Future<bool> setStartTime(TimeOfDay time) => _setWindow(time, _endTime);

  /// Sets the end of the active window. Returns false, and changes nothing,
  /// when [time] isn't after [startTime].
  Future<bool> setEndTime(TimeOfDay time) => _setWindow(_startTime, time);

  Future<bool> _setWindow(TimeOfDay start, TimeOfDay end) async {
    if (!_loaded) {
      return false;
    }
    if (!start.isBefore(end)) {
      _loggingService.i(
        'Rejected stand-up window ${timeKey(start)}-${timeKey(end)}: '
        'the start must be before the end',
      );
      return false;
    }
    _startTime = start;
    _endTime = end;
    notifyListeners();
    try {
      await _prefsService.setString(
        SharedPrefsService.STAND_UP_START_KEY,
        timeKey(start),
      );
      await _prefsService.setString(
        SharedPrefsService.STAND_UP_END_KEY,
        timeKey(end),
      );
    } catch (e) {
      _loggingService.e('Error saving the stand-up window: $e');
    }
    return true;
  }
}
