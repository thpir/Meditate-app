import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:meditate_app/data/services/logging_service.dart';

/// Shows local notifications through the `flutter_local_notifications`
/// plugin, and reports which notification the user tapped.
///
/// The plugin is initialized on first use. Call [launchPayload] at app start,
/// so the plugin is initialized in the app's isolate and taps are reported on
/// [taps] from then on. Errors are logged and swallowed, so a notification
/// that fails never blocks the app.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin;
  final _loggingService = LoggingService();
  Future<void>? _initialization;

  /// The payloads of the tapped notifications. Static, because the plugin is
  /// one instance per isolate, shared by every [NotificationService].
  static final _taps = StreamController<String>.broadcast();

  /// [plugin] can be injected for testing.
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// The payloads of the notifications the user taps while the app is
  /// running, in the foreground or in the background. A notification without
  /// a payload isn't reported. A tap that launched the app is reported by
  /// [launchPayload] instead.
  Stream<String> get taps => _taps.stream;

  /// Initializes the plugin and returns the payload of the notification whose
  /// tap launched the app, or null when the app wasn't launched from a
  /// notification or the payload can't be read.
  Future<String?> launchPayload() async {
    try {
      await _initialize();
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) {
        return null;
      }
      final payload = details.notificationResponse?.payload;
      _loggingService.i('App launched from a notification: $payload');
      return payload;
    } catch (e) {
      _loggingService.e('Failed to read the notification launch details: $e');
      return null;
    }
  }

  /// Asks the user for permission to show notifications (Android 13+; older
  /// versions only report whether notifications are turned on).
  ///
  /// Returns true when notifications may be shown. Only call this from the
  /// foreground: a background task has no activity to show the permission
  /// dialog in, and the request throws there.
  Future<bool> requestPermission() async {
    try {
      await _initialize();
      final android =
          _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      final granted = await android?.requestNotificationsPermission() ?? false;
      _loggingService.i('Notification permission granted: $granted');
      return granted;
    } catch (e) {
      _loggingService.e('Failed to request notification permission: $e');
      return false;
    }
  }

  /// Shows a notification right away on the channel [channelId], which is
  /// created the first time it is used.
  ///
  /// [sound] is the name of an Android raw resource (a file in
  /// `android/app/src/main/res/raw/`, without its extension) to play instead
  /// of the default notification sound. Since Android 8 the sound belongs to
  /// the channel and is fixed when the channel is created: a channel keeps
  /// its first sound, so a new sound needs a new [channelId].
  ///
  /// [payload] comes back on [taps] or from [launchPayload] when the user
  /// taps the notification.
  Future<void> show({
    required int id,
    required String channelId,
    required String channelName,
    required String channelDescription,
    required String title,
    required String body,
    String? sound,
    String? payload,
  }) async {
    try {
      await _initialize();
      _loggingService.d('Showing notification $id on channel $channelId');
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.max,
            priority: Priority.high,
            sound:
                sound == null
                    ? null
                    : RawResourceAndroidNotificationSound(sound),
          ),
        ),
        payload: payload,
      );
    } catch (e) {
      _loggingService.e('Failed to show notification $id: $e');
    }
  }

  // Every call to the plugin's initialize replaces its tap callback, and each
  // NotificationService initializes the shared plugin itself. So every
  // instance passes the same callback: otherwise an instance without it would
  // silently stop the taps from being reported.
  Future<void> _initialize() =>
      _initialization ??= _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: _onResponse,
      );

  static void _onResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null) {
      _taps.add(payload);
    }
  }
}
