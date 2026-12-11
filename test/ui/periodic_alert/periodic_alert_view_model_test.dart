import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/domain/models/stand_up_interval.dart';
import 'package:meditate_app/domain/models/water_alert_interval.dart';
import 'package:meditate_app/ui/periodic_alert/view_model/periodic_alert_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/services/fake_device_services.dart';
import '../../data/services/fake_shared_prefs_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeNotificationService notifications;
  late StandUpAlertRepository repository;
  late PeriodicAlertViewModel viewModel;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    notifications = FakeNotificationService();
    repository = StandUpAlertRepository(
      notificationService: notifications,
      backgroundTaskService: FakeBackgroundTaskService(),
    );
    await repository.ready;
    viewModel = PeriodicAlertViewModel(
      repository,
      alertName: 'stand-up alerts',
    );
  });

  tearDown(() => viewModel.dispose());

  test('shows the defaults', () {
    expect(viewModel.loaded, isTrue);
    expect(viewModel.enabled, isFalse);
    expect(viewModel.statusLabel, 'Off');
    expect(viewModel.hintLabel, 'Tap to turn stand-up alerts on');
    expect(viewModel.startLabel, '08:00');
    expect(viewModel.endLabel, '17:00');
    expect(viewModel.intervals, StandUpInterval.values);
    expect(viewModel.selectedInterval, StandUpInterval.minutes15);
    expect(viewModel.permissionDenied, isFalse);
    expect(viewModel.loadProblemNote, isNull);
  });

  test('notes settings that could not be loaded', () async {
    final failing = StandUpAlertRepository(
      prefsService: FakeSharedPrefsService(failReads: true),
      notificationService: notifications,
      backgroundTaskService: FakeBackgroundTaskService(),
    );
    await failing.ready;
    final model = PeriodicAlertViewModel(failing, alertName: 'stand-up alerts');
    addTearDown(model.dispose);

    expect(
      model.loadProblemNote,
      "Your saved times and interval couldn't be loaded, so check them.",
    );
  });

  test('the toggle turns the alert on and off', () async {
    await viewModel.toggleButtonPressed();
    expect(viewModel.enabled, isTrue);
    expect(viewModel.statusLabel, 'On');
    expect(viewModel.hintLabel, 'Tap to turn stand-up alerts off');

    await viewModel.toggleButtonPressed();
    expect(viewModel.enabled, isFalse);
    expect(viewModel.statusLabel, 'Off');
  });

  test('flags refused notifications until the alert is on', () async {
    notifications.permissionGranted = false;
    await viewModel.toggleButtonPressed();
    expect(viewModel.enabled, isFalse);
    expect(viewModel.permissionDenied, isTrue);

    notifications.permissionGranted = true;
    await viewModel.toggleButtonPressed();
    expect(viewModel.enabled, isTrue);
    expect(viewModel.permissionDenied, isFalse);
  });

  test('ignores a second tap while the first is still running', () async {
    final first = viewModel.toggleButtonPressed();
    final second = viewModel.toggleButtonPressed();
    await Future.wait([first, second]);
    expect(notifications.permissionRequests, 1);
    expect(viewModel.enabled, isTrue);
  });

  test('only accepts a window whose start is before its end', () async {
    expect(
      await viewModel.endTimeSelected(const TimeOfDay(hour: 7, minute: 0)),
      isFalse,
    );
    expect(viewModel.endLabel, '17:00');

    expect(
      await viewModel.startTimeSelected(const TimeOfDay(hour: 9, minute: 30)),
      isTrue,
    );
    expect(viewModel.startLabel, '09:30');
  });

  test('selecting an interval updates the selection', () async {
    viewModel.intervalSelected(StandUpInterval.minutes45);
    expect(viewModel.selectedInterval, StandUpInterval.minutes45);
  });

  test('notifies when the repository changes', () async {
    var notified = 0;
    viewModel.addListener(() => notified++);
    await repository.selectInterval(StandUpInterval.minutes20);
    await repository.setEndTime(const TimeOfDay(hour: 18, minute: 0));
    expect(notified, greaterThanOrEqualTo(2));
  });

  test('uses the alert name and options of the repository', () async {
    final waterRepository = WaterAlertRepository(
      notificationService: notifications,
      backgroundTaskService: FakeBackgroundTaskService(),
    );
    await waterRepository.ready;
    final waterViewModel = PeriodicAlertViewModel(
      waterRepository,
      alertName: 'water alerts',
    );
    addTearDown(waterViewModel.dispose);

    expect(waterViewModel.hintLabel, 'Tap to turn water alerts on');
    expect(waterViewModel.endLabel, '20:00');
    expect(waterViewModel.intervals, WaterAlertInterval.values);
    expect(waterViewModel.selectedInterval, WaterAlertInterval.hour1);

    await waterViewModel.toggleButtonPressed();
    expect(waterViewModel.hintLabel, 'Tap to turn water alerts off');
  });
}
