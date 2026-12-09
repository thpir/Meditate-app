import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/background_task_handler.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/data/repositories/water_intake_repository.dart';
import 'package:meditate_app/data/services/background_task_service.dart';
import 'package:meditate_app/data/services/media_session_service.dart';
import 'package:meditate_app/data/services/notification_service.dart';
import 'package:meditate_app/ui/home/widgets/home_screen.dart';
import 'package:meditate_app/ui/meditation_history/widgets/meditation_history_screen.dart';
import 'package:meditate_app/ui/meditation_session/widgets/meditation_session_screen.dart';
import 'package:meditate_app/ui/pick_avatar/widgets/pick_avatar_screen.dart';
import 'package:meditate_app/ui/stand_up_alert/widgets/stand_up_alert_screen.dart';
import 'package:meditate_app/ui/user_settings/widgets/user_settings_screen.dart';
import 'package:meditate_app/ui/water_alert/widgets/water_alert_screen.dart';
import 'package:meditate_app/ui/water_intake/widgets/water_intake_screen.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

/// Opens the screen of a tapped notification while the app is running, where
/// no `BuildContext` is at hand.
final _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await BackgroundTaskService().initialize(callbackDispatcher);
  // Before runApp: the session's notification and lock-screen controls.
  await MediaSessionService.initialize();
  final notificationService = NotificationService();
  notificationService.taps.listen(_openNotificationScreen);
  final launchPayload = await notificationService.launchPayload();
  runApp(MainApp(initialRoute: MainApp.routeForNotification(launchPayload)));
}

/// Opens the screen of a notification tapped while the app is running.
void _openNotificationScreen(String payload) {
  final routeName = MainApp.routeForNotification(payload);
  final navigator = _navigatorKey.currentState;
  if (routeName == null || navigator == null) {
    return;
  }
  MainApp.openFromNotification(navigator, routeName);
}

class MainApp extends StatelessWidget {
  /// The route to open on top of Home at start, e.g. the screen of the
  /// notification that launched the app. Null opens Home.
  final String? initialRoute;

  const MainApp({super.key, this.initialRoute});

  /// The route of the screen that a tap on the notification with [payload]
  /// opens, or null when the tap only opens the app. The payload is the task
  /// name of the alert that showed the notification.
  static String? routeForNotification(String? payload) => switch (payload) {
    WaterAlertRepository.taskName => WaterIntakeScreen.routeName,
    _ => null,
  };

  /// Opens [routeName] with only Home below it: the screens above Home are
  /// closed first. When the screen on top asks before it is left (a running
  /// meditation session, whose `PopScope` can't pop), it is asked instead,
  /// with [routeName] as the pop request's result: that screen opens the
  /// route itself once the user agrees, and nothing changes otherwise.
  static void openFromNotification(NavigatorState navigator, String routeName) {
    Route<Object?>? top;
    // A predicate that holds at once pops nothing: it only finds the top.
    navigator.popUntil((route) {
      top = route;
      return true;
    });
    if (top?.popDisposition == RoutePopDisposition.doNotPop) {
      unawaited(navigator.maybePop(routeName));
      return;
    }
    unawaited(navigator.pushNamedAndRemoveUntil(routeName, (r) => r.isFirst));
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserPreferences()),
        ChangeNotifierProvider(create: (_) => WaterIntakeRepository()),
        ChangeNotifierProvider(create: (_) => StandUpAlertRepository()),
        ChangeNotifierProvider(create: (_) => WaterAlertRepository()),
        ChangeNotifierProvider(create: (_) => MeditationHistoryRepository()),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: ZenTheme.materialTheme(),
        // A route such as '/water-intake' opens on top of '/', the home
        // below, so Back returns to Home.
        initialRoute: initialRoute,
        home: Consumer<UserPreferences>(
          builder: (context, userPreferences, _) {
            if (!userPreferences.prefsLoaded) {
              return const ZenLoadingScreen();
            }
            return const HomeScreen();
          },
        ),
        routes: {
          HomeScreen.routeName: (context) => const HomeScreen(),
          MeditationSessionScreen.routeName:
              (context) => const MeditationSessionScreen(),
          UserSettingsScreen.routeName: (context) => const UserSettingsScreen(),
          PickAvatarScreen.routeName: (context) => const PickAvatarScreen(),
          WaterIntakeScreen.routeName: (context) => const WaterIntakeScreen(),
          StandUpAlertScreen.routeName: (context) => const StandUpAlertScreen(),
          WaterAlertScreen.routeName: (context) => const WaterAlertScreen(),
          MeditationHistoryScreen.routeName:
              (context) => const MeditationHistoryScreen(),
        },
      ),
    );
  }
}
