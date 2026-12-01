import 'package:meditate_app/data/services/logging_service.dart';
import 'package:workmanager/workmanager.dart';

/// Runs periodic background tasks through the `workmanager` plugin (Android
/// WorkManager).
///
/// Errors are logged and swallowed, so a failing background task never
/// blocks the app.
class BackgroundTaskService {
  final _loggingService = LoggingService();

  /// Connects the plugin to [callbackDispatcher], the top-level entry point
  /// that runs the tasks in a background isolate. Call once, before
  /// `runApp`.
  Future<void> initialize(Function callbackDispatcher) async {
    try {
      await Workmanager().initialize(callbackDispatcher);
    } catch (e) {
      _loggingService.e('Failed to initialize background tasks: $e');
    }
  }

  /// Runs [handler] for every task that fires. Call from the
  /// `callbackDispatcher` passed to [initialize]. [handler] receives the
  /// task's name and returns true when the task succeeded.
  void executeTask(Future<bool> Function(String taskName) handler) {
    Workmanager().executeTask((taskName, _) async {
      try {
        return await handler(taskName);
      } catch (e) {
        _loggingService.e('Background task $taskName failed: $e');
        // Retrying would only repeat a missed reminder later on.
        return true;
      }
    });
  }

  /// Runs the task [name] every [frequency] (at least 15 minutes), as long as
  /// the battery isn't low. The first run waits [initialDelay]; without it,
  /// the task runs right away. Android decides the exact moment.
  Future<void> registerPeriodicTask(
    String name,
    Duration frequency, {
    Duration initialDelay = Duration.zero,
  }) async {
    try {
      _loggingService.i(
        'Registering periodic task $name every $frequency, '
        'first run after $initialDelay',
      );
      await Workmanager().registerPeriodicTask(
        name,
        name,
        frequency: frequency,
        initialDelay: initialDelay,
        constraints: Constraints(requiresBatteryNotLow: true),
      );
    } catch (e) {
      _loggingService.e('Failed to register periodic task $name: $e');
    }
  }

  Future<void> cancel(String name) async {
    try {
      _loggingService.i('Cancelling task $name');
      await Workmanager().cancelByUniqueName(name);
    } catch (e) {
      _loggingService.e('Failed to cancel task $name: $e');
    }
  }

  /// Whether the task [name] is registered and hasn't been cancelled.
  Future<bool> isScheduled(String name) async {
    try {
      return await Workmanager().isScheduledByUniqueName(name);
    } catch (e) {
      _loggingService.e('Failed to check whether task $name is scheduled: $e');
      return false;
    }
  }
}
