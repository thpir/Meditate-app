import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/main.dart';
import 'package:meditate_app/ui/water_intake/widgets/water_intake_screen.dart';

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
}
