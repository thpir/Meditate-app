import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/background_task_handler.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/repositories/save_failure_reporter.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/data/repositories/water_intake_repository.dart';
import 'package:meditate_app/data/services/background_task_service.dart';
import 'package:meditate_app/data/services/media_session_service.dart';
import 'package:meditate_app/data/services/notification_service.dart';
import 'package:meditate_app/ui/history/widgets/history_screen.dart';
import 'package:meditate_app/ui/home/widgets/home_screen.dart';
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
        builder: (context, child) => SaveFailureMessenger(child: child!),
        // A route such as '/water-intake' opens on top of '/', the home
        // below, so Back returns to Home.
        initialRoute: initialRoute,
        home: const AppHome(home: HomeScreen()),
        routes: {
          HomeScreen.routeName: (context) => const HomeScreen(),
          MeditationSessionScreen.routeName:
              (context) => const MeditationSessionScreen(),
          UserSettingsScreen.routeName: (context) => const UserSettingsScreen(),
          PickAvatarScreen.routeName: (context) => const PickAvatarScreen(),
          WaterIntakeScreen.routeName: (context) => const WaterIntakeScreen(),
          StandUpAlertScreen.routeName: (context) => const StandUpAlertScreen(),
          WaterAlertScreen.routeName: (context) => const WaterAlertScreen(),
          HistoryScreen.routeName: (context) => const HistoryScreen(),
        },
      ),
    );
  }
}

/// Shows the loading screen until the user preferences have loaded, then
/// [home]. When a stored preference couldn't be loaded and fell back to its
/// default, it tells the user once with a snack bar (PRD FR-APP-04).
class AppHome extends StatelessWidget {
  /// The screen shown once the preferences have loaded.
  final Widget home;

  const AppHome({super.key, required this.home});

  static const loadProblemMessage =
      "Some of your settings couldn't be loaded, so their defaults are used.";

  @override
  Widget build(BuildContext context) {
    final userPreferences = context.watch<UserPreferences>();
    if (!userPreferences.prefsLoaded) {
      return const ZenLoadingScreen();
    }
    if (userPreferences.hasLoadProblem) {
      userPreferences.loadProblemShown();
      // The app's root messenger, so the message also shows when a
      // notification opened another screen on top of Home.
      final messenger = ScaffoldMessenger.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        messenger.showSnackBar(
          const SnackBar(content: Text(loadProblemMessage)),
        );
      });
    }
    return home;
  }
}

/// Tells the user with a snack bar when a change they made, or a meditation
/// session, couldn't be saved (PRD FR-APP-05). It listens to the
/// `saveFailures` of every app-wide repository for as long as the app runs,
/// so the message also shows when the screen that saved has closed. At most
/// one such message shows at a time.
class SaveFailureMessenger extends StatefulWidget {
  /// The app's navigator, which shows the screens.
  final Widget child;

  const SaveFailureMessenger({super.key, required this.child});

  static const changeMessage =
      "Your change couldn't be saved, so it will be lost when the app closes.";
  static const sessionMessage =
      "This session couldn't be saved in your history.";

  @override
  State<SaveFailureMessenger> createState() => _SaveFailureMessengerState();
}

class _SaveFailureMessengerState extends State<SaveFailureMessenger> {
  final _subscriptions = <StreamSubscription<void>>[];

  /// The message on screen, until it closes.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _shown;

  @override
  void initState() {
    super.initState();
    void listen(SaveFailureReporter repository, String message) {
      _subscriptions.add(repository.saveFailures.listen((_) => _show(message)));
    }

    const change = SaveFailureMessenger.changeMessage;
    listen(context.read<UserPreferences>(), change);
    listen(context.read<WaterIntakeRepository>(), change);
    listen(context.read<StandUpAlertRepository>(), change);
    listen(context.read<WaterAlertRepository>(), change);
    listen(
      context.read<MeditationHistoryRepository>(),
      SaveFailureMessenger.sessionMessage,
    );
  }

  void _show(String message) {
    // Every keystroke in the name field saves: one message is enough.
    if (_shown != null || !mounted) {
      return;
    }
    final shown = ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    _shown = shown;
    unawaited(
      shown.closed.whenComplete(() {
        if (identical(_shown, shown)) {
          _shown = null;
        }
      }),
    );
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
