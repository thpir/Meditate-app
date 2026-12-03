import 'package:flutter/foundation.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/data/repositories/water_alert_repository.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';

class HomeViewModel extends ChangeNotifier {
  final UserPreferences _userPreferences;
  final StandUpAlertRepository _standUpAlert;
  final WaterAlertRepository _waterAlert;

  HomeViewModel(this._userPreferences, this._standUpAlert, this._waterAlert) {
    // Home stays open below User settings, Pick an avatar and the alert
    // screens, so the name, the avatar and whether an alert is on can change
    // while it is open.
    _userPreferences.addListener(notifyListeners);
    _standUpAlert.addListener(notifyListeners);
    _waterAlert.addListener(notifyListeners);
  }

  @override
  void dispose() {
    _userPreferences.removeListener(notifyListeners);
    _standUpAlert.removeListener(notifyListeners);
    _waterAlert.removeListener(notifyListeners);
    super.dispose();
  }

  MeditationDuration get selectedDuration => _userPreferences.duration;
  MeditationSound get selectedSound => _userPreferences.sound;
  Avatar get selectedAvatar => _userPreferences.avatar;
  String get name => _userPreferences.name;

  /// Whether the stand-up alert is on: its shortcut then shows a badge.
  bool get standUpAlertOn => _standUpAlert.enabled;

  /// Whether the water alert is on: the water intake shortcut then shows a
  /// badge.
  bool get waterAlertOn => _waterAlert.enabled;

  /// Tooltip and screen-reader label of the stand-up alert shortcut.
  String get standUpTooltip =>
      standUpAlertOn ? 'Stand-up alert (on)' : 'Stand-up alert';

  /// Tooltip and screen-reader label of the water intake shortcut.
  String get waterIntakeTooltip =>
      waterAlertOn ? 'Water intake (water alert on)' : 'Water intake';

  /// The route arguments that `MeditationSessionScreen` reads at start.
  Map<String, Object> get sessionArguments => {
    'duration': selectedDuration,
    'sound': selectedSound,
  };

  set selectedDuration(MeditationDuration value) {
    _userPreferences.duration = value;
  }

  set selectedSound(MeditationSound value) {
    _userPreferences.sound = value;
  }
}
