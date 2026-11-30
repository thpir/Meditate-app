import 'package:meditate_app/data/services/logging_service.dart';
import 'package:vibration/vibration.dart';

/// Vibrates the device through the `vibration` plugin.
///
/// Errors are logged and swallowed, so a failure never blocks a session.
class VibrationService {
  final _loggingService = LoggingService();

  /// Vibrates with [pattern]: alternating wait and vibrate durations in ms,
  /// starting with a wait. Does nothing on a device without a vibrator.
  Future<void> vibrate(List<int> pattern) async {
    try {
      if (await Vibration.hasVibrator()) {
        _loggingService.d('Vibrating with pattern $pattern');
        await Vibration.vibrate(pattern: pattern);
      } else {
        _loggingService.i('Device has no vibrator, not vibrating');
      }
    } catch (e) {
      _loggingService.e('Failed to vibrate: $e');
    }
  }
}
