import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/save_failure_reporter.dart';
import 'package:meditate_app/data/services/logging_service.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';
import 'package:meditate_app/domain/models/water_goal.dart';

class UserPreferences extends ChangeNotifier with SaveFailureReporter {
  final SharedPrefsService _prefsService;
  final _loggingService = LoggingService();
  // Each preference starts at its first-launch default (PRD FR-APP-02) and
  // keeps it when its stored value can't be read.
  var _name = '';
  var _avatar = Avatar.sofie;
  var _duration = MeditationDuration.min5;
  var _sound = MeditationSound.none;
  var _waterGoal = WaterGoal.defaultGoal;
  var _prefsLoaded = false;
  var _hasLoadProblem = false;

  /// [prefsService] can be injected for testing.
  UserPreferences({SharedPrefsService? prefsService})
    : _prefsService = prefsService ?? SharedPrefsService() {
    _loadPreferences();
  }

  String get name => _name;
  Avatar get avatar => _avatar;
  MeditationDuration get duration => _duration;
  MeditationSound get sound => _sound;
  WaterGoal get waterGoal => _waterGoal;
  bool get prefsLoaded => _prefsLoaded;

  /// Whether at least one stored preference couldn't be read, or matched no
  /// option, during loading, so it fell back to its default. A missing value
  /// (first launch) doesn't count. The app tells the user once, then calls
  /// [loadProblemShown].
  bool get hasLoadProblem => _hasLoadProblem;

  /// Marks the load problem as shown to the user, so it's shown only once.
  void loadProblemShown() {
    _hasLoadProblem = false;
  }

  set name(String value) {
    _loggingService.i(
      'Setting name to $value, and saving to SharedPreferences',
    );
    _name = value;
    _saveString(SharedPrefsService.NAME_KEY, value);
    notifyListeners();
  }

  set avatar(Avatar value) {
    _loggingService.i(
      'Setting avatar to $value, and saving to SharedPreferences',
    );
    _avatar = value;
    _saveInt(SharedPrefsService.AVATAR_KEY, value.id);
    notifyListeners();
  }

  set duration(MeditationDuration value) {
    _loggingService.i(
      'Setting duration to $value, and saving to SharedPreferences',
    );
    _duration = value;
    _saveInt(SharedPrefsService.DURATION_KEY, value.id);
    notifyListeners();
  }

  set sound(MeditationSound value) {
    _loggingService.i(
      'Setting sound to $value, and saving to SharedPreferences',
    );
    _sound = value;
    _saveInt(SharedPrefsService.SOUND_KEY, value.id);
    notifyListeners();
  }

  set waterGoal(WaterGoal value) {
    _loggingService.i(
      'Setting water goal to $value, and saving to SharedPreferences',
    );
    _waterGoal = value;
    _saveInt(SharedPrefsService.WATER_GOAL_KEY, value.ml);
    notifyListeners();
  }

  set prefsLoaded(bool value) {
    _loggingService.d('Finished loading preferences');
    _prefsLoaded = value;
    notifyListeners();
  }

  /// Loads every preference on its own: one that can't be read, or whose
  /// stored id or amount matches no option, keeps its default and sets
  /// [hasLoadProblem], while the others still load. Nothing is written back,
  /// so a bad stored value stays until the user changes that setting.
  Future<void> _loadPreferences() async {
    _loggingService.d('Loading preferences from SharedPreferences');
    await Future.wait([
      _loadName(),
      _loadAvatar(),
      _loadDuration(),
      _loadSound(),
      _loadWaterGoal(),
    ]);
    prefsLoaded = true;
  }

  Future<void> _loadName() async {
    final name = await _read(SharedPrefsService.NAME_KEY, () {
      return _prefsService.getString(SharedPrefsService.NAME_KEY);
    });
    if (name != null) {
      _name = name;
    }
  }

  Future<void> _loadAvatar() async {
    final avatarId = await _readInt(SharedPrefsService.AVATAR_KEY);
    if (avatarId == null) {
      return;
    }
    // A missing key reads as 0, the id of the default avatar.
    final avatar = Avatar.values.where((a) => a.id == avatarId).firstOrNull;
    if (avatar == null) {
      _reportUnknown(SharedPrefsService.AVATAR_KEY, avatarId);
    } else {
      _avatar = avatar;
    }
  }

  Future<void> _loadDuration() async {
    final durationId = await _readInt(SharedPrefsService.DURATION_KEY);
    if (durationId == null) {
      return;
    }
    final duration =
        MeditationDuration.values.where((d) => d.id == durationId).firstOrNull;
    if (duration == null) {
      _reportUnknown(SharedPrefsService.DURATION_KEY, durationId);
    } else {
      _duration = duration;
    }
  }

  Future<void> _loadSound() async {
    final soundId = await _readInt(SharedPrefsService.SOUND_KEY);
    if (soundId == null) {
      return;
    }
    final sound =
        MeditationSound.values.where((s) => s.id == soundId).firstOrNull;
    if (sound == null) {
      _reportUnknown(SharedPrefsService.SOUND_KEY, soundId);
    } else {
      _sound = sound;
    }
  }

  Future<void> _loadWaterGoal() async {
    // Stored as ml; 0 means nothing was stored yet, so the default is fine.
    final waterGoalMl = await _readInt(SharedPrefsService.WATER_GOAL_KEY);
    if (waterGoalMl == null) {
      return;
    }
    final waterGoal =
        WaterGoal.values.where((g) => g.ml == waterGoalMl).firstOrNull;
    if (waterGoal != null) {
      _waterGoal = waterGoal;
    } else if (waterGoalMl != 0) {
      _reportUnknown(SharedPrefsService.WATER_GOAL_KEY, waterGoalMl);
    }
  }

  /// Saves a changed preference without waiting for it. A failure is
  /// logged and reported on [saveFailures]: the value still applies until
  /// the app closes.
  void _saveString(String key, String value) =>
      _save(key, () => _prefsService.setString(key, value));

  void _saveInt(String key, int value) =>
      _save(key, () => _prefsService.setInt(key, value));

  void _save(String key, Future<void> Function() write) {
    unawaited(() async {
      try {
        await write();
      } catch (e) {
        _loggingService.e('Error saving $key to SharedPreferences: $e');
        reportSaveFailure();
      }
    }());
  }

  Future<int?> _readInt(String key) =>
      _read(key, () => _prefsService.getInt(key));

  /// Runs [read] for [key] and returns its value, or null when it fails.
  Future<T?> _read<T>(String key, Future<T> Function() read) async {
    try {
      final value = await read();
      _loggingService.i('$key from SharedPreferences: $value');
      return value;
    } catch (e) {
      _loggingService.e('Error loading $key from SharedPreferences: $e');
      _hasLoadProblem = true;
      return null;
    }
  }

  void _reportUnknown(String key, int value) {
    _loggingService.e(
      'Stored $key $value matches no option, using the default',
    );
    _hasLoadProblem = true;
  }
}
