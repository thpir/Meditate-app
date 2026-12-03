import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:meditate_app/data/services/logging_service.dart';

/// Shows local notifications through the `flutter_local_notifications`
/// plugin.
///
/// The plugin is initialized on first use. Errors are logged and swallowed,
/// so a notification that fails never blocks the app.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin;
  final _loggingService = LoggingService();
  Future<void>? _initialization;

  /// [plugin] can be injected for testing.
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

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
  Future<void> show({
    required int id,
    required String channelId,
    required String channelName,
    required String channelDescription,
    required String title,
    required String body,
    String? sound,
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
      );
    } catch (e) {
      _loggingService.e('Failed to show notification $id: $e');
    }
  }

  Future<void> _initialize() =>
      _initialization ??= _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
}
