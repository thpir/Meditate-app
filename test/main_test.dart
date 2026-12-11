import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/data/repositories/water_intake_repository.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/main.dart';
import 'package:meditate_app/ui/water_intake/widgets/water_intake_screen.dart';
import 'package:provider/provider.dart';

import 'data/services/fake_database_service.dart';
import 'data/services/fake_device_services.dart';
import 'data/services/fake_shared_prefs_service.dart';

void main() {
  group('routeForNotification', () {
    test('a water reminder opens Water intake', () {
      expect(
        MainApp.routeForNotification(WaterAlertRepository.taskName),
        WaterIntakeScreen.routeName,
      );
    });

    test('a stand-up reminder only opens the app', () {
      expect(
        MainApp.routeForNotification(StandUpAlertRepository.taskName),
        isNull,
      );
    });

    test('no payload or an unknown one only opens the app', () {
      expect(MainApp.routeForNotification(null), isNull);
      expect(MainApp.routeForNotification('unknown'), isNull);
    });
  });

  group('openFromNotification', () {
    testWidgets('closes the screens above Home and opens the route', (
      tester,
    ) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          home: const Text('Home'),
          routes: {
            '/other': (_) => const Text('Other'),
            WaterIntakeScreen.routeName: (_) => const Text('Water intake'),
          },
        ),
      );
      final navigator = navigatorKey.currentState!;
      unawaited(navigator.pushNamed('/other'));
      await tester.pumpAndSettle();

      MainApp.openFromNotification(navigator, WaterIntakeScreen.routeName);
      await tester.pumpAndSettle();
      expect(find.text('Water intake'), findsOneWidget);

      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(navigator.canPop(), isFalse);
    });

    testWidgets('asks a screen that guards leaving, with the route', (
      tester,
    ) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      final requests = <Object?>[];
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          home: const Text('Home'),
          routes: {
            '/guarded':
                (_) => PopScope<Object?>(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, result) {
                    if (!didPop) {
                      requests.add(result);
                    }
                  },
                  child: const Text('Guarded'),
                ),
            WaterIntakeScreen.routeName: (_) => const Text('Water intake'),
          },
        ),
      );
      unawaited(navigatorKey.currentState!.pushNamed('/guarded'));
      await tester.pumpAndSettle();

      MainApp.openFromNotification(
        navigatorKey.currentState!,
        WaterIntakeScreen.routeName,
      );
      await tester.pumpAndSettle();

      expect(requests, [WaterIntakeScreen.routeName]);
      expect(find.text('Guarded'), findsOneWidget);
      expect(find.text('Water intake'), findsNothing);
    });
  });

  group('AppHome', () {
    Future<void> pumpAppHome(
      WidgetTester tester,
      Map<String, Object> values,
    ) async {
      final userPreferences = UserPreferences(
        prefsService: FakeSharedPrefsService(values: values),
      );
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: userPreferences,
          child: const MaterialApp(
            home: AppHome(home: Scaffold(body: Text('Home'))),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('tells the user once when a preference could not load', (
      tester,
    ) async {
      await pumpAppHome(tester, {
        SharedPrefsService.NAME_KEY: 'Alex',
        SharedPrefsService.SOUND_KEY: 999,
      });

      expect(find.text('Home'), findsOneWidget);
      expect(find.text(AppHome.loadProblemMessage), findsOneWidget);
    });

    testWidgets('shows no message when the preferences load', (tester) async {
      await pumpAppHome(tester, {SharedPrefsService.NAME_KEY: 'Alex'});

      expect(find.text('Home'), findsOneWidget);
      expect(find.text(AppHome.loadProblemMessage), findsNothing);
    });
  });

  group('SaveFailureMessenger', () {
    late FakeSharedPrefsService prefs;
    late FakeDatabaseService database;
    late UserPreferences userPreferences;
    late MeditationHistoryRepository history;

    Future<void> pumpApp(WidgetTester tester) async {
      prefs = FakeSharedPrefsService();
      database = FakeDatabaseService();
      userPreferences = UserPreferences(prefsService: prefs);
      history = MeditationHistoryRepository(databaseService: database);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: userPreferences),
            ChangeNotifierProvider(
              create:
                  (_) => WaterIntakeRepository(
                    prefsService: prefs,
                    databaseService: database,
                  ),
            ),
            ChangeNotifierProvider(
              create:
                  (_) => StandUpAlertRepository(
                    prefsService: prefs,
                    notificationService: FakeNotificationService(),
                    backgroundTaskService: FakeBackgroundTaskService(),
                  ),
            ),
            ChangeNotifierProvider(
              create:
                  (_) => WaterAlertRepository(
                    prefsService: prefs,
                    notificationService: FakeNotificationService(),
                    backgroundTaskService: FakeBackgroundTaskService(),
                  ),
            ),
            ChangeNotifierProvider.value(value: history),
          ],
          child: MaterialApp(
            builder: (context, child) => SaveFailureMessenger(child: child!),
            home: const Scaffold(body: Text('Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows one message at a time for changes not saved', (
      tester,
    ) async {
      await pumpApp(tester);
      prefs.failWrites = true;

      userPreferences.name = 'A';
      userPreferences.name = 'Al';
      await tester.pump();
      await tester.pump();
      expect(find.text(SaveFailureMessenger.changeMessage), findsOneWidget);

      // Gone after the snack bar's 4 seconds, with nothing queued behind it.
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text(SaveFailureMessenger.changeMessage), findsNothing);

      userPreferences.name = 'Ali';
      await tester.pump();
      await tester.pump();
      expect(find.text(SaveFailureMessenger.changeMessage), findsOneWidget);
    });

    testWidgets('tells the user when a session could not be saved', (
      tester,
    ) async {
      await pumpApp(tester);
      database.failing = true;

      await history.recordSession(
        startedAt: DateTime(2026, 12, 1, 8),
        duration: const Duration(minutes: 5),
        plannedDuration: const Duration(minutes: 5),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text(SaveFailureMessenger.sessionMessage), findsOneWidget);
    });

    testWidgets('shows nothing when saving works', (tester) async {
      await pumpApp(tester);

      userPreferences.name = 'Alex';
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
