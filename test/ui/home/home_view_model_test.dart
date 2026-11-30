import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/ui/home/view_model/home_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late UserPreferences userPreferences;
  late HomeViewModel viewModel;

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
    viewModel = HomeViewModel(userPreferences);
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

  test('stops listening to the user preferences once disposed', () {
    final otherViewModel = HomeViewModel(userPreferences)..dispose();

    // A disposed ChangeNotifier throws when it is notified.
    expect(() => userPreferences.name = 'Sam', returnsNormally);
    expect(otherViewModel.name, 'Sam');
  });
}
