import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/domain/models/water_goal.dart';

import '../services/fake_shared_prefs_service.dart';

void main() {
  Future<UserPreferences> load(FakeSharedPrefsService prefsService) async {
    final userPreferences = UserPreferences(prefsService: prefsService);
    while (!userPreferences.prefsLoaded) {
      await Future<void>.delayed(Duration.zero);
    }
    return userPreferences;
  }

  test('loads the stored values through the prefs service', () async {
    final userPreferences = await load(
      FakeSharedPrefsService(
        values: {
          SharedPrefsService.NAME_KEY: 'Alex',
          SharedPrefsService.AVATAR_KEY: Avatar.kai.id,
          SharedPrefsService.DURATION_KEY: MeditationDuration.min15.id,
          SharedPrefsService.SOUND_KEY: MeditationSound.campfire.id,
          SharedPrefsService.WATER_GOAL_KEY: WaterGoal.ml3000.ml,
        },
      ),
    );

    expect(userPreferences.name, 'Alex');
    expect(userPreferences.avatar, Avatar.kai);
    expect(userPreferences.duration, MeditationDuration.min15);
    expect(userPreferences.sound, MeditationSound.campfire);
    expect(userPreferences.waterGoal, WaterGoal.ml3000);
  });

  test('saves changes through the prefs service', () async {
    final prefsService = FakeSharedPrefsService();
    final userPreferences = await load(prefsService);

    userPreferences.avatar = Avatar.sage;
    userPreferences.waterGoal = WaterGoal.ml1500;
    await Future<void>.delayed(Duration.zero);

    // Avatars are stored by id, water goals by their amount in ml.
    expect(prefsService.values[SharedPrefsService.AVATAR_KEY], Avatar.sage.id);
    expect(prefsService.values[SharedPrefsService.WATER_GOAL_KEY], 1500);
  });

  final storedValues = <String, Object>{
    SharedPrefsService.NAME_KEY: 'Alex',
    SharedPrefsService.AVATAR_KEY: Avatar.kai.id,
    SharedPrefsService.DURATION_KEY: MeditationDuration.min15.id,
    SharedPrefsService.SOUND_KEY: MeditationSound.campfire.id,
    SharedPrefsService.WATER_GOAL_KEY: WaterGoal.ml3000.ml,
  };

  test('first launch uses the defaults without a load problem', () async {
    final userPreferences = await load(FakeSharedPrefsService());

    expect(userPreferences.name, '');
    expect(userPreferences.avatar, Avatar.sofie);
    expect(userPreferences.duration, MeditationDuration.min5);
    expect(userPreferences.sound, MeditationSound.none);
    expect(userPreferences.waterGoal, WaterGoal.defaultGoal);
    expect(userPreferences.hasLoadProblem, isFalse);
  });

  test('falls back to the defaults when reading fails', () async {
    final userPreferences = await load(FakeSharedPrefsService(failReads: true));

    expect(userPreferences.name, '');
    expect(userPreferences.avatar, Avatar.sofie);
    expect(userPreferences.duration, MeditationDuration.min5);
    expect(userPreferences.sound, MeditationSound.none);
    expect(userPreferences.waterGoal, WaterGoal.defaultGoal);
    expect(userPreferences.hasLoadProblem, isTrue);
  });

  test('an unknown sound id resets only the sound', () async {
    final userPreferences = await load(
      FakeSharedPrefsService(
        values: {...storedValues, SharedPrefsService.SOUND_KEY: 999},
      ),
    );

    expect(userPreferences.name, 'Alex');
    expect(userPreferences.avatar, Avatar.kai);
    expect(userPreferences.duration, MeditationDuration.min15);
    expect(userPreferences.sound, MeditationSound.none);
    expect(userPreferences.waterGoal, WaterGoal.ml3000);
    expect(userPreferences.hasLoadProblem, isTrue);
  });

  test('an unknown avatar id resets only the avatar', () async {
    final userPreferences = await load(
      FakeSharedPrefsService(
        values: {...storedValues, SharedPrefsService.AVATAR_KEY: 999},
      ),
    );

    expect(userPreferences.name, 'Alex');
    expect(userPreferences.avatar, Avatar.sofie);
    expect(userPreferences.duration, MeditationDuration.min15);
    expect(userPreferences.hasLoadProblem, isTrue);
  });

  test('an unknown duration id resets only the duration', () async {
    final userPreferences = await load(
      FakeSharedPrefsService(
        values: {...storedValues, SharedPrefsService.DURATION_KEY: 999},
      ),
    );

    expect(userPreferences.name, 'Alex');
    expect(userPreferences.avatar, Avatar.kai);
    expect(userPreferences.duration, MeditationDuration.min5);
    expect(userPreferences.hasLoadProblem, isTrue);
  });

  test('a water goal that is no listed goal resets only the goal', () async {
    final userPreferences = await load(
      FakeSharedPrefsService(
        values: {...storedValues, SharedPrefsService.WATER_GOAL_KEY: 1234},
      ),
    );

    expect(userPreferences.name, 'Alex');
    expect(userPreferences.waterGoal, WaterGoal.defaultGoal);
    expect(userPreferences.hasLoadProblem, isTrue);
  });

  test('a failed read of one key resets only that preference', () async {
    final userPreferences = await load(
      FakeSharedPrefsService(
        values: storedValues,
        failingKeys: {SharedPrefsService.NAME_KEY},
      ),
    );

    expect(userPreferences.name, '');
    expect(userPreferences.avatar, Avatar.kai);
    expect(userPreferences.sound, MeditationSound.campfire);
    expect(userPreferences.waterGoal, WaterGoal.ml3000);
    expect(userPreferences.hasLoadProblem, isTrue);
  });

  test('loading never writes the stored values back', () async {
    final prefsService = FakeSharedPrefsService(
      values: {...storedValues, SharedPrefsService.SOUND_KEY: 999},
    );
    await load(prefsService);

    expect(prefsService.values[SharedPrefsService.SOUND_KEY], 999);
  });

  test('a failed save is reported and the change still applies', () async {
    final prefsService = FakeSharedPrefsService(values: {...storedValues});
    final userPreferences = await load(prefsService);
    var failures = 0;
    userPreferences.saveFailures.listen((_) => failures++);

    prefsService.failWrites = true;
    userPreferences.name = 'Sam';
    userPreferences.avatar = Avatar.sage;
    userPreferences.duration = MeditationDuration.min30;
    userPreferences.sound = MeditationSound.none;
    userPreferences.waterGoal = WaterGoal.ml1500;
    await pumpEventQueue();

    expect(failures, 5);
    expect(userPreferences.name, 'Sam');
    expect(userPreferences.avatar, Avatar.sage);
    expect(userPreferences.waterGoal, WaterGoal.ml1500);
    expect(prefsService.values[SharedPrefsService.NAME_KEY], 'Alex');
  });

  test('a successful save reports nothing', () async {
    final userPreferences = await load(FakeSharedPrefsService());
    var failures = 0;
    userPreferences.saveFailures.listen((_) => failures++);

    userPreferences.name = 'Sam';
    await pumpEventQueue();

    expect(failures, 0);
  });

  test('loadProblemShown clears the load problem', () async {
    final userPreferences = await load(FakeSharedPrefsService(failReads: true));

    userPreferences.loadProblemShown();

    expect(userPreferences.hasLoadProblem, isFalse);
  });
}
