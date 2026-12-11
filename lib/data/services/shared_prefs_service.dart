// ignore_for_file: constant_identifier_names

import 'package:meditate_app/data/services/logging_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsService {
  static const NAME_KEY = 'name';
  static const AVATAR_KEY = 'avatar';
  static const DURATION_KEY = 'duration';
  static const SOUND_KEY = 'sound';
  static const WATER_GOAL_KEY = 'water_goal_ml';
  static const WATER_VOLUME_KEY = 'water_volume_ml';
  static const WATER_INTAKE_KEY = 'water_intake_ml';
  static const WATER_INTAKE_DATE_KEY = 'water_intake_date';
  static const STAND_UP_INTERVAL_KEY = 'stand_up_interval_minutes';
  static const STAND_UP_START_KEY = 'stand_up_start_time';
  static const STAND_UP_END_KEY = 'stand_up_end_time';
  static const WATER_ALERT_INTERVAL_KEY = 'water_alert_interval_minutes';
  static const WATER_ALERT_START_KEY = 'water_alert_start_time';
  static const WATER_ALERT_END_KEY = 'water_alert_end_time';
  final _loggingService = LoggingService();
  late SharedPreferences _prefs;

  Future<void> setString(String key, String value) async {
    try {
      _loggingService.i('Saving string to SharedPreferences: $key = $value');
      _prefs = await SharedPreferences.getInstance();
      if (!await _prefs.setString(key, value)) {
        throw Exception('the platform did not save it');
      }
    } catch (e) {
      _loggingService.e('Error saving string to SharedPreferences: $e');
      throw Exception('Error saving string to SharedPreferences: $e');
    }
  }

  Future<String> getString(String key) async {
    try {
      _loggingService.i('Retrieving string from SharedPreferences: $key');
      _prefs = await SharedPreferences.getInstance();
      return _prefs.getString(key) ?? '';
    } catch (e) {
      _loggingService.e('Error retrieving string from SharedPreferences: $e');
      throw Exception('Error retrieving string from SharedPreferences: $e');
    }
  }

  Future<void> setInt(String key, int value) async {
    try {
      _loggingService.i('Saving int to SharedPreferences: $key = $value');
      _prefs = await SharedPreferences.getInstance();
      if (!await _prefs.setInt(key, value)) {
        throw Exception('the platform did not save it');
      }
    } catch (e) {
      _loggingService.e('Error saving int to SharedPreferences: $e');
      throw Exception('Error saving int to SharedPreferences: $e');
    }
  }

  Future<int> getInt(String key) async {
    try {
      _loggingService.i('Retrieving int from SharedPreferences: $key');
      _prefs = await SharedPreferences.getInstance();
      return _prefs.getInt(key) ?? 0;
    } catch (e) {
      _loggingService.e('Error retrieving int from SharedPreferences: $e');
      throw Exception('Error retrieving int from SharedPreferences: $e');
    }
  }
}
