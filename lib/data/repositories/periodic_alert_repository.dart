import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/save_failure_reporter.dart';
import 'package:meditate_app/data/services/background_task_service.dart';
import 'package:meditate_app/data/services/logging_service.dart';
import 'package:meditate_app/data/services/notification_service.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/alert_interval.dart';

/// Everything that differs between two periodic alerts: the background task,
/// the notification, the storage keys and the options with their defaults.
class PeriodicAlertConfig {
  /// The unique name of the background task, also used to dispatch it in
  /// `callbackDispatcher`. It is also the payload of the alert's
  /// notification, so the app can tell which alert's notification was tapped.
  final String taskName;
  final int notificationId;
  final String channelId;
  final String channelName;
  final String channelDescription;
  final String notificationTitle;
  final String notificationBody;

  /// The Android raw resource played as the notification sound, or null for
  /// the default sound. See [NotificationService.show].
  final String? sound;
  final String intervalKey;
  final String startKey;
  final String endKey;
  final TimeOfDay defaultStartTime;
  final TimeOfDay defaultEndTime;
  final List<AlertInterval> intervals;
  final AlertInterval defaultInterval;

  const PeriodicAlertConfig({
    required this.taskName,
    required this.notificationId,
    required this.channelId,
    required this.channelName,
    required this.channelDescription,
    required this.notificationTitle,
    required this.notificationBody,
    this.sound,
    required this.intervalKey,
    required this.startKey,
    required this.endKey,
    required this.defaultStartTime,
    required this.defaultEndTime,
    required this.intervals,
    required this.defaultInterval,
  });

  /// Looks up an interval by its length in minutes, falling back to
  /// [defaultInterval] (e.g. when nothing was stored yet and shared prefs
  /// returns 0).
  AlertInterval intervalFromMinutes(int minutes) {
    // No firstWhere(orElse:): [intervals] is a list of one enum at runtime
    // (e.g. List<StandUpInterval>), so an orElse returning an AlertInterval
    // would throw a TypeError.
    for (final interval in intervals) {
      if (interval.minutes == minutes) {
        return interval;
      }
    }
    return defaultInterval;
  }
}

/// Owns a periodic alert: a notification that reminds the user every
/// [interval], but only between [startTime] and [endTime]. Each alert is a
/// subclass that passes its own [PeriodicAlertConfig].
///
/// The alert is a periodic background task. Each time it fires,
/// [runBackgroundCheck] reads the active window from storage and only shows
/// the notification inside it, so changing the window needs no rescheduling.
/// Whether the alert is on isn't stored: it is whether the task is scheduled.
/// A new interval or window that can't be saved is reported on
/// [saveFailures].
abstract class PeriodicAlertRepository extends ChangeNotifier
    with SaveFailureReporter {
  final PeriodicAlertConfig _config;
  final SharedPrefsService _prefsService;
  final NotificationService _notificationService;
  final BackgroundTaskService _backgroundTaskService;
  final _loggingService = LoggingService();

  var _enabled = false;
  late AlertInterval _interval = _config.defaultInterval;
  late TimeOfDay _startTime = _config.defaultStartTime;
  late TimeOfDay _endTime = _config.defaultEndTime;
  var _loaded = false;
  var _loadFailed = false;
  late final Future<void> _ready;

  /// The services can be injected for testing.
  PeriodicAlertRepository(
    this._config, {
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
  AlertInterval get interval => _interval;
  List<AlertInterval> get intervals => _config.intervals;
  TimeOfDay get startTime => _startTime;
  TimeOfDay get endTime => _endTime;
  bool get loaded => _loaded;

  /// Whether the stored interval and window couldn't be read, so the
  /// defaults were loaded instead. The settings load once, so this lasts
  /// until the app restarts.
  bool get loadFailed => _loadFailed;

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

  /// Runs in the background isolate every time the periodic task of the alert
  /// described by [config] fires: shows its notification when [now] is inside
  /// the active window, unless [skipWhen] returns true. Returns whether the
  /// notification was shown.
  ///
  /// When [skipWhen] fails, the error is logged and the notification is shown
  /// anyway: a reminder too many is better than a missed one.
  ///
  /// The background isolate doesn't run `main()`, so there are no providers:
  /// this only uses services. It must never request permissions.
  static Future<bool> runBackgroundCheck(
    PeriodicAlertConfig config, {
    SharedPrefsService? prefsService,
    NotificationService? notificationService,
    DateTime Function()? now,
    Future<bool> Function(SharedPrefsService prefsService, DateTime now)?
    skipWhen,
  }) async {
    final loggingService = LoggingService();
    final prefs = prefsService ?? SharedPrefsService();
    var window = (start: config.defaultStartTime, end: config.defaultEndTime);
    try {
      window = await _loadWindow(prefs, config);
    } catch (e) {
      loggingService.e(
        'Error loading the window of ${config.taskName}, using defaults: $e',
      );
    }
    final currentTime = (now ?? DateTime.now)();
    if (!isWithinWindow(
      start: window.start,
      end: window.end,
      now: currentTime,
    )) {
      loggingService.i(
        'Outside the window of ${config.taskName}, not showing the alert',
      );
      return false;
    }
    if (skipWhen != null) {
      try {
        if (await skipWhen(prefs, currentTime)) {
          loggingService.i('Skipping ${config.taskName}: nothing to remind of');
          return false;
        }
      } catch (e) {
        loggingService.e(
          'Error checking whether to skip ${config.taskName}, '
          'showing the alert: $e',
        );
      }
    }
    await (notificationService ?? NotificationService()).show(
      id: config.notificationId,
      channelId: config.channelId,
      channelName: config.channelName,
      channelDescription: config.channelDescription,
      title: config.notificationTitle,
      body: config.notificationBody,
      sound: config.sound,
      payload: config.taskName,
    );
    return true;
  }

  /// Reads the active window. Falls back to the default window when a stored
  /// time is invalid or the stored window is empty.
  static Future<({TimeOfDay start, TimeOfDay end})> _loadWindow(
    SharedPrefsService prefsService,
    PeriodicAlertConfig config,
  ) async {
    final start = parseTime(
      await prefsService.getString(config.startKey),
      config.defaultStartTime,
    );
    final end = parseTime(
      await prefsService.getString(config.endKey),
      config.defaultEndTime,
    );
    if (!start.isBefore(end)) {
      return (start: config.defaultStartTime, end: config.defaultEndTime);
    }
    return (start: start, end: end);
  }

  Future<void> _load() async {
    _loggingService.d('Loading ${_config.taskName} from SharedPreferences');
    try {
      _interval = _config.intervalFromMinutes(
        await _prefsService.getInt(_config.intervalKey),
      );
      final window = await _loadWindow(_prefsService, _config);
      _startTime = window.start;
      _endTime = window.end;
    } catch (e) {
      _loggingService.e(
        'Error loading ${_config.taskName}, using defaults: $e',
      );
      _loadFailed = true;
      _interval = _config.defaultInterval;
      _startTime = _config.defaultStartTime;
      _endTime = _config.defaultEndTime;
    }
    _enabled = await _backgroundTaskService.isScheduled(_config.taskName);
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
      _loggingService.i(
        'Notifications not allowed, ${_config.taskName} stays off',
      );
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
    await _backgroundTaskService.cancel(_config.taskName);
  }

  /// Stores the new interval. While the alert is on, the task is scheduled
  /// again with the new interval. An interval of another alert is ignored.
  Future<void> selectInterval(AlertInterval interval) async {
    if (!_loaded ||
        interval == _interval ||
        !_config.intervals.contains(interval)) {
      return;
    }
    _interval = interval;
    notifyListeners();
    try {
      await _prefsService.setInt(_config.intervalKey, interval.minutes);
    } catch (e) {
      _loggingService.e('Error saving the interval of ${_config.taskName}: $e');
      reportSaveFailure();
    }
    if (_enabled) {
      await _backgroundTaskService.cancel(_config.taskName);
      await _schedule();
    }
  }

  /// Schedules the periodic task. The first reminder comes one interval
  /// later, not right away: the user has only just been on this screen.
  Future<void> _schedule() => _backgroundTaskService.registerPeriodicTask(
    _config.taskName,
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
        'Rejected window ${timeKey(start)}-${timeKey(end)} of '
        '${_config.taskName}: the start must be before the end',
      );
      return false;
    }
    _startTime = start;
    _endTime = end;
    notifyListeners();
    try {
      await _prefsService.setString(_config.startKey, timeKey(start));
      await _prefsService.setString(_config.endKey, timeKey(end));
    } catch (e) {
      _loggingService.e('Error saving the window of ${_config.taskName}: $e');
      reportSaveFailure();
    }
    return true;
  }
}
