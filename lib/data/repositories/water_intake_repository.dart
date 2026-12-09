import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:meditate_app/data/services/database_service.dart';
import 'package:meditate_app/data/services/logging_service.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/water_goal.dart';
import 'package:meditate_app/domain/models/water_volume.dart';

/// Keeps track of today's water intake, and of the total of every earlier
/// day.
///
/// Today's intake is stored in shared preferences together with the date it
/// belongs to (the background isolate reads it there), and it is reset to 0
/// as soon as that date is no longer today. Every change is also saved as
/// that day's total in the database, which keeps the history.
class WaterIntakeRepository extends ChangeNotifier {
  final SharedPrefsService _prefsService;
  final DatabaseService _databaseService;
  final _loggingService = LoggingService();
  final DateTime Function() _now;

  var _intakeMl = 0;
  var _intakeDate = '';
  WaterVolume _selectedVolume = WaterVolume.defaultVolume;
  var _loaded = false;
  late final Future<void> _ready;

  /// [prefsService], [databaseService] and [now] can be injected for testing.
  WaterIntakeRepository({
    SharedPrefsService? prefsService,
    DatabaseService? databaseService,
    DateTime Function()? now,
  }) : _prefsService = prefsService ?? SharedPrefsService(),
       _databaseService = databaseService ?? DatabaseService(),
       _now = now ?? DateTime.now {
    _ready = _load();
  }

  int get intakeMl => _intakeMl;
  WaterVolume get selectedVolume => _selectedVolume;
  bool get loaded => _loaded;

  /// Completes once the stored values have been loaded.
  Future<void> get ready => _ready;

  /// Formats [date] as `yyyy-MM-dd`, the format the intake date is stored in.
  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  /// Whether the intake stored for [now]'s date has reached the stored daily
  /// goal. An intake stored for another day counts as 0 ml, as after a reset.
  ///
  /// Reads storage directly, so the background isolate (which has no
  /// repository instances) can use it. Errors are passed on to the caller.
  static Future<bool> isGoalReached(
    SharedPrefsService prefsService,
    DateTime now,
  ) async {
    final intakeDate = await prefsService.getString(
      SharedPrefsService.WATER_INTAKE_DATE_KEY,
    );
    if (intakeDate != dateKey(now)) {
      return false;
    }
    final intakeMl = await prefsService.getInt(
      SharedPrefsService.WATER_INTAKE_KEY,
    );
    final goal = WaterGoal.fromMl(
      await prefsService.getInt(SharedPrefsService.WATER_GOAL_KEY),
    );
    return intakeMl >= goal.ml;
  }

  Future<void> _load() async {
    _loggingService.d('Loading water intake from SharedPreferences');
    try {
      _intakeDate = await _prefsService.getString(
        SharedPrefsService.WATER_INTAKE_DATE_KEY,
      );
      _intakeMl = await _prefsService.getInt(
        SharedPrefsService.WATER_INTAKE_KEY,
      );
      _selectedVolume = WaterVolume.fromMl(
        await _prefsService.getInt(SharedPrefsService.WATER_VOLUME_KEY),
      );
    } catch (e) {
      _loggingService.e('Error loading water intake, using defaults: $e');
      _intakeDate = '';
      _intakeMl = 0;
      _selectedVolume = WaterVolume.defaultVolume;
    }
    // The stored day may predate the history, or its last save may have
    // failed: save it before a reset replaces it.
    if (_intakeDate.isNotEmpty) {
      await _saveDay();
    }
    _loaded = true;
    await refreshDay();
    notifyListeners();
  }

  /// Resets the intake to 0 when the stored intake belongs to another day.
  Future<void> refreshDay() async {
    if (!_loaded) {
      return;
    }
    final today = dateKey(_now());
    if (_intakeDate == today) {
      return;
    }
    _loggingService.i(
      'Water intake date $_intakeDate is not today ($today), resetting intake',
    );
    _intakeDate = today;
    _intakeMl = 0;
    notifyListeners();
    await _persistIntake();
  }

  /// Adds the [selectedVolume] to today's intake.
  Future<void> add() async {
    if (!_loaded) {
      return;
    }
    await refreshDay();
    _intakeMl += _selectedVolume.ml;
    notifyListeners();
    await _persistIntake();
  }

  /// Removes the [selectedVolume] from today's intake, never going below 0.
  Future<void> subtract() async {
    if (!_loaded) {
      return;
    }
    await refreshDay();
    _intakeMl = max(0, _intakeMl - _selectedVolume.ml);
    notifyListeners();
    await _persistIntake();
  }

  Future<void> selectVolume(WaterVolume volume) async {
    _selectedVolume = volume;
    notifyListeners();
    try {
      await _prefsService.setInt(
        SharedPrefsService.WATER_VOLUME_KEY,
        volume.ml,
      );
    } catch (e) {
      _loggingService.e('Error saving selected water volume: $e');
    }
  }

  /// The water drunk on each of the 7 days from [weekStart] (a Monday at
  /// 00:00), in ml, Monday first. The day of the current intake always shows
  /// [intakeMl], also when saving it in the database failed. The other days
  /// are 0 when the history can't be read.
  Future<List<int>> dailyTotals(DateTime weekStart) async {
    final days = [for (var i = 0; i < 7; i++) dateKey(_addDays(weekStart, i))];
    final totals = List.filled(7, 0);
    try {
      final rows = await _databaseService.waterIntakeDaysBetween(
        days.first,
        dateKey(_addDays(weekStart, 7)),
      );
      for (final row in rows) {
        final index = days.indexOf(row.date);
        if (index >= 0) {
          totals[index] = row.intakeMl;
        }
      }
    } catch (e) {
      _loggingService.e('Error reading the water history: $e');
    }
    final current = days.indexOf(_intakeDate);
    if (_loaded && current >= 0) {
      totals[current] = _intakeMl;
    }
    return totals;
  }

  /// The first day with water, at 00:00, or null when there is none. Without
  /// the database, only the current intake counts.
  Future<DateTime?> firstDay() async {
    final current = _loaded && _intakeMl > 0 ? _intakeDate : null;
    String? first;
    try {
      first = await _databaseService.firstWaterIntakeDay();
    } catch (e) {
      _loggingService.e('Error reading the first day with water: $e');
    }
    // The current intake is the latest day, so it only counts on its own.
    final day = first ?? current;
    return day == null ? null : DateTime.tryParse(day);
  }

  /// The day [days] days after [day], at 00:00 local time, also across a
  /// daylight-saving change.
  static DateTime _addDays(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  Future<void> _persistIntake() async {
    try {
      await _prefsService.setString(
        SharedPrefsService.WATER_INTAKE_DATE_KEY,
        _intakeDate,
      );
      await _prefsService.setInt(
        SharedPrefsService.WATER_INTAKE_KEY,
        _intakeMl,
      );
    } catch (e) {
      _loggingService.e('Error saving water intake: $e');
    }
    await _saveDay();
  }

  /// Saves the current intake as its day's total in the history. A failure
  /// is only logged.
  Future<void> _saveDay() async {
    try {
      await _databaseService.saveWaterIntakeDay(
        date: _intakeDate,
        intakeMl: _intakeMl,
      );
    } catch (e) {
      _loggingService.e('Error saving the water history: $e');
    }
  }
}
