import 'package:flutter/widgets.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/data/services/background_task_service.dart';
import 'package:meditate_app/data/services/logging_service.dart';

/// Entry point of the background isolate that runs the periodic tasks
/// registered through [BackgroundTaskService].
///
/// This isolate doesn't run `main()`: there are no providers and no UI, so
/// only services and static repository code can be used here.
@pragma('vm:entry-point')
void callbackDispatcher() {
  // Plugins need the binding, and main() didn't create it in this isolate.
  WidgetsFlutterBinding.ensureInitialized();
  BackgroundTaskService().executeTask((taskName) async {
    switch (taskName) {
      case StandUpAlertRepository.taskName:
        await StandUpAlertRepository.handleBackgroundTask();
      case WaterAlertRepository.taskName:
        await WaterAlertRepository.handleBackgroundTask();
      default:
        LoggingService().w('No handler for background task $taskName');
    }
    return true;
  });
}
