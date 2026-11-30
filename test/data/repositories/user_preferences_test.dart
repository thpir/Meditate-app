import 'package:flutter_test/flutter_test.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/domain/models/water_goal.dart';

/// Keeps the values in a map, and can fail every read.
class FakeSharedPrefsService implements SharedPrefsService {
  final Map<String, Object> values;
  final bool failReads;

  FakeSharedPrefsService({Map<String, Object>? values, this.failReads = false})
    : values = values ?? {};

  @override
  Future<String> getString(String key) async {
    _checkRead();
    return values[key] as String? ?? '';
  }

  @override
  Future<int> getInt(String key) async {
    _checkRead();
    return values[key] as int? ?? 0;
  }

  @override
  Future<void> setString(String key, String value) async => values[key] = value;

  @override
  Future<void> setInt(String key, int value) async => values[key] = value;

  void _checkRead() {
    if (failReads) {
      throw Exception('read failed');
    }
  }
}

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

  test('falls back to the defaults when reading fails', () async {
    final userPreferences = await load(FakeSharedPrefsService(failReads: true));

    expect(userPreferences.name, '');
    expect(userPreferences.avatar, Avatar.sofie);
    expect(userPreferences.duration, MeditationDuration.min5);
    expect(userPreferences.sound, MeditationSound.none);
    expect(userPreferences.waterGoal, WaterGoal.defaultGoal);
  });

  test(
    'one unknown stored id resets all preferences to the defaults',
    () async {
      final userPreferences = await load(
        FakeSharedPrefsService(
          values: {
            SharedPrefsService.NAME_KEY: 'Alex',
            SharedPrefsService.SOUND_KEY: 999,
          },
        ),
      );

      expect(userPreferences.name, '');
      expect(userPreferences.sound, MeditationSound.none);
    },
  );
}
