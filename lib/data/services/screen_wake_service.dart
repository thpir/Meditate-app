import 'package:keep_screen_on/keep_screen_on.dart';
import 'package:meditate_app/data/services/logging_service.dart';

/// Keeps the screen from turning off, through the `keep_screen_on` plugin.
///
/// Errors are logged and swallowed, so a failure never blocks a session.
class ScreenWakeService {
  final _loggingService = LoggingService();

  Future<void> turnOn() async {
    _loggingService.d('Keeping the screen on');
    try {
      await KeepScreenOn.turnOn();
    } catch (e) {
      _loggingService.e('Failed to keep the screen on: $e');
    }
  }

  Future<void> turnOff() async {
    _loggingService.d('Allowing the screen to turn off');
    try {
      await KeepScreenOn.turnOff();
    } catch (e) {
      _loggingService.e('Failed to allow the screen to turn off: $e');
    }
  }
}
