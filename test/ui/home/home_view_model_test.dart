import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/ui/home/view_model/home_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/services/fake_device_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late UserPreferences userPreferences;
  late FakeBackgroundTaskService tasks;
  late StandUpAlertRepository standUpAlert;
  late WaterAlertRepository waterAlert;
  late HomeViewModel viewModel;

  Future<void> createAlertRepositories() async {
    standUpAlert = StandUpAlertRepository(
      notificationService: FakeNotificationService(),
      backgroundTaskService: tasks,
    );
    waterAlert = WaterAlertRepository(
      notificationService: FakeNotificationService(),
      backgroundTaskService: tasks,
    );
    await Future.wait([standUpAlert.ready, waterAlert.ready]);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedPrefsService.NAME_KEY: 'Alex',
      SharedPrefsService.AVATAR_KEY: Avatar.luna.id,
      SharedPrefsService.DURATION_KEY: MeditationDuration.min20.id,
      SharedPrefsService.SOUND_KEY: MeditationSound.ocean.id,
    });
    userPreferences = UserPreferences();
    while (!userPreferences.prefsLoaded) {
      await Future<void>.delayed(Duration.zero);
    }
    tasks = FakeBackgroundTaskService();
    await createAlertRepositories();
    viewModel = HomeViewModel(userPreferences, standUpAlert, waterAlert);
  });

  tearDown(() => viewModel.dispose());

  test('takes its values from the user preferences', () {
    expect(viewModel.name, 'Alex');
    expect(viewModel.selectedAvatar, Avatar.luna);
    expect(viewModel.selectedDuration, MeditationDuration.min20);
    expect(viewModel.selectedSound, MeditationSound.ocean);
  });

  test('session arguments carry the selected duration and sound', () {
    expect(viewModel.sessionArguments, {
      'duration': MeditationDuration.min20,
      'sound': MeditationSound.ocean,
    });
  });

  test('selecting a duration or sound saves it and notifies once each', () {
    var notifications = 0;
    viewModel.addListener(() => notifications++);

    viewModel.selectedDuration = MeditationDuration.min45;
    viewModel.selectedSound = MeditationSound.river;

    expect(userPreferences.duration, MeditationDuration.min45);
    expect(userPreferences.sound, MeditationSound.river);
    expect(notifications, 2);
  });

  test('notifies when the user preferences change on another screen', () {
    var notifications = 0;
    viewModel.addListener(() => notifications++);

    userPreferences.name = 'Sam';
    userPreferences.avatar = Avatar.nova;

    expect(notifications, 2);
    expect(viewModel.name, 'Sam');
    expect(viewModel.selectedAvatar, Avatar.nova);
  });

  test('stops listening to the repositories once disposed', () async {
    final otherViewModel = HomeViewModel(
      userPreferences,
      standUpAlert,
      waterAlert,
    )..dispose();

    // A disposed ChangeNotifier throws when it is notified.
    expect(() => userPreferences.name = 'Sam', returnsNormally);
    await expectLater(standUpAlert.enable(), completion(isTrue));
    await expectLater(waterAlert.enable(), completion(isTrue));
    expect(otherViewModel.name, 'Sam');
  });

  group('alert badges', () {
    test('show no badge while both alerts are off', () {
      expect(viewModel.standUpAlertOn, isFalse);
      expect(viewModel.waterAlertOn, isFalse);
      expect(viewModel.standUpTooltip, 'Stand-up alert');
      expect(viewModel.waterIntakeTooltip, 'Water intake');
    });

    test('show the badges of alerts that were already on', () async {
      tasks.scheduled[StandUpAlertRepository.taskName] = const Duration(
        minutes: 15,
      );
      tasks.scheduled[WaterAlertRepository.taskName] = const Duration(hours: 1);
      await createAlertRepositories();
      final otherViewModel = HomeViewModel(
        userPreferences,
        standUpAlert,
        waterAlert,
      );
      addTearDown(otherViewModel.dispose);

      expect(otherViewModel.standUpAlertOn, isTrue);
      expect(otherViewModel.waterAlertOn, isTrue);
    });

    test('follow the stand-up alert being turned on and off', () async {
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      await standUpAlert.enable();
      expect(viewModel.standUpAlertOn, isTrue);
      expect(viewModel.standUpTooltip, 'Stand-up alert (on)');
      expect(viewModel.waterAlertOn, isFalse);
      expect(notifications, 1);

      await standUpAlert.disable();
      expect(viewModel.standUpAlertOn, isFalse);
      expect(viewModel.standUpTooltip, 'Stand-up alert');
      expect(notifications, 2);
    });

    test('follow the water alert being turned on and off', () async {
      var notifications = 0;
      viewModel.addListener(() => notifications++);

      await waterAlert.enable();
      expect(viewModel.waterAlertOn, isTrue);
      expect(viewModel.waterIntakeTooltip, 'Water intake (water alert on)');
      expect(viewModel.standUpAlertOn, isFalse);
      expect(notifications, 1);

      await waterAlert.disable();
      expect(viewModel.waterAlertOn, isFalse);
      expect(viewModel.waterIntakeTooltip, 'Water intake');
      expect(notifications, 2);
    });
  });
}
