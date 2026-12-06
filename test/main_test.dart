import 'package:flutter_test/flutter_test.dart';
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
}
