import 'package:flutter/foundation.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/domain/models/meditation_duration.dart';
import 'package:meditate_app/domain/models/meditation_sound.dart';

class HomeViewModel extends ChangeNotifier {
  final UserPreferences _userPreferences;

  HomeViewModel(this._userPreferences) {
    // Home stays open below User settings and Pick an avatar, so the name and
    // avatar can change while it is open.
    _userPreferences.addListener(notifyListeners);
  }

  @override
  void dispose() {
    _userPreferences.removeListener(notifyListeners);
    super.dispose();
  }

  MeditationDuration get selectedDuration => _userPreferences.duration;
  MeditationSound get selectedSound => _userPreferences.sound;
  Avatar get selectedAvatar => _userPreferences.avatar;
  String get name => _userPreferences.name;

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
