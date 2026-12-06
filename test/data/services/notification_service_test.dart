import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/services/notification_service.dart';

/// Stands in for the plugin, which is one instance per isolate: like the
/// plugin, every [initialize] replaces the tap callback.
class FakePlugin implements FlutterLocalNotificationsPlugin {
  DidReceiveNotificationResponseCallback? onResponse;
  var initializations = 0;
  final payloads = <String?>[];

  /// What [getNotificationAppLaunchDetails] returns.
  NotificationAppLaunchDetails? launchDetails;
  var failLaunchDetails = false;

  /// Simulates the user tapping a notification while the app runs.
  void tap(String? payload) => onResponse?.call(
    NotificationResponse(
      notificationResponseType: NotificationResponseType.selectedNotification,
      payload: payload,
    ),
  );

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async {
    initializations++;
    onResponse = onDidReceiveNotificationResponse;
    return true;
  }

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async => payloads.add(payload);

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async {
    if (failLaunchDetails) {
      throw Exception('no launch details');
    }
    return launchDetails;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakePlugin plugin;
  late NotificationService service;

  setUp(() {
    plugin = FakePlugin();
    service = NotificationService(plugin: plugin);
  });

  Future<void> showOne(NotificationService service, {String? payload}) =>
      service.show(
        id: 1,
        channelId: 'channel',
        channelName: 'Channel',
        channelDescription: 'A channel',
        title: 'Title',
        body: 'Body',
        payload: payload,
      );

  test('show passes the payload to the plugin', () async {
    await showOne(service, payload: 'water-alert');
    await showOne(service);
    expect(plugin.payloads, ['water-alert', null]);
    expect(plugin.initializations, 1);
  });

  group('launchPayload', () {
    test('is the payload of the notification that launched the app', () async {
      plugin.launchDetails = const NotificationAppLaunchDetails(
        true,
        notificationResponse: NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          payload: 'water-alert',
        ),
      );
      expect(await service.launchPayload(), 'water-alert');
    });

    test('is null when no notification launched the app', () async {
      plugin.launchDetails = const NotificationAppLaunchDetails(false);
      expect(await service.launchPayload(), isNull);
    });

    test('is null when the plugin has no launch details', () async {
      expect(await service.launchPayload(), isNull);
    });

    test('is null when reading the launch details fails', () async {
      plugin.failLaunchDetails = true;
      expect(await service.launchPayload(), isNull);
    });

    test('initializes the plugin, so taps are reported from then on', () async {
      await service.launchPayload();
      expect(plugin.initializations, 1);
      expect(plugin.onResponse, isNotNull);
    });
  });

  group('taps', () {
    test('reports the payload of a tapped notification', () async {
      await service.launchPayload();
      final tapped = expectLater(service.taps, emits('water-alert'));
      plugin.tap('water-alert');
      await tapped;
    });

    test('skips a tapped notification without a payload', () async {
      await service.launchPayload();
      final tapped = <String>[];
      final subscription = service.taps.listen(tapped.add);
      addTearDown(subscription.cancel);
      plugin.tap(null);
      plugin.tap('water-alert');
      await Future<void>.delayed(Duration.zero);
      expect(tapped, ['water-alert']);
    });

    test('are still reported after another instance initialized the '
        'plugin', () async {
      await service.launchPayload();
      // E.g. an alert repository's own service, when an alert is turned on.
      await showOne(NotificationService(plugin: plugin));
      expect(plugin.initializations, 2);

      final tapped = expectLater(service.taps, emits('water-alert'));
      plugin.tap('water-alert');
      await tapped;
    });
  });
}
