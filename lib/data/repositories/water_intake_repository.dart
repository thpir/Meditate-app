import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:meditate_app/data/repositories/save_failure_reporter.dart';
import 'package:meditate_app/data/services/database_service.dart';
import 'package:meditate_app/data/services/logging_service.dart';
import 'package:meditate_app/data/services/shared_prefs_service.dart';
import 'package:meditate_app/domain/models/water_goal.dart';
import 'package:meditate_app/domain/models/water_volume.dart';

/// Keeps track of today's water intake, and of the total of every earlier
/// day.
///
/// Today's intake is stored in shared preferences together with the date it
/// belongs to (the background isolate reads it there). As soon as that date
/// is no longer today, the intake switches to the total saved for today (0 for
/// a new day). Every change is also saved as that day's total in the
/// database, which keeps the history.
///
/// A + or −, or a new volume, that can't be saved is reported on
/// [saveFailures].
class WaterIntakeRepository extends ChangeNotifier with SaveFailureReporter {
  final SharedPrefsService _prefsService;
  final DatabaseService _databaseService;
  final _loggingService = LoggingService();
  final DateTime Function() _now;

  var _intakeMl = 0;
  var _intakeDate = '';
  WaterVolume _selectedVolume = WaterVolume.defaultVolume;
  var _loaded = false;
  var _loadFailed = false;
  late final Future<void> _ready;

  /// The day switch in progress, if any (see [refreshDay]).
  Future<void>? _refreshing;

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

  /// Whether the water already logged today couldn't be read, so [intakeMl]
  /// may be too low. Cleared when a later switch to a new day reads that
  /// day's saved total.
  bool get loadFailed => _loadFailed;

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
      // The empty date makes refreshDay read today's total from the
      // history, which clears this again when it succeeds.
      _loadFailed = true;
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

  /// When the stored intake belongs to another day, switches to today: the
  /// intake becomes the total already saved for today, or 0 when today has
  /// none. Saved days are never overwritten, so moving the clock or the time
  /// zone back and forth loses no water.
  ///
  /// Calls that come in while a switch is running wait for that switch, so a
  /// late switch can't undo a + or −.
  Future<void> refreshDay() {
    if (!_loaded) {
      return Future.value();
    }
    return _refreshing ??= _switchDay().whenComplete(() => _refreshing = null);
  }

  Future<void> _switchDay() async {
    final now = _now();
    final today = dateKey(now);
    if (_intakeDate == today) {
      return;
    }
    _loggingService.i(
      'Water intake date $_intakeDate is not today ($today), '
      'switching to today\'s saved intake',
    );
    // Date and ml change together, so the History never shows the old day's
    // ml on today while the saved total loads.
    final savedMl = await _savedIntake(today, now);
    _intakeDate = today;
    _intakeMl = savedMl ?? 0;
    _loadFailed = savedMl == null;
    notifyListeners();
    await _persistIntake();
  }

  /// The total saved for [day] (the date key of [date]), 0 when it has none,
  /// or null when the history can't be read.
  Future<int?> _savedIntake(String day, DateTime date) async {
    try {
      final rows = await _databaseService.waterIntakeDaysBetween(
        day,
        dateKey(_addDays(date, 1)),
      );
      for (final row in rows) {
        if (row.date == day) {
          return row.intakeMl;
        }
      }
    } catch (e) {
      _loggingService.e('Error reading the saved intake of $day: $e');
      return null;
    }
    return 0;
  }

  /// Adds the [selectedVolume] to today's intake.
  Future<void> add() async {
    if (!_loaded) {
      return;
    }
    await refreshDay();
    _intakeMl += _selectedVolume.ml;
    notifyListeners();
    if (!await _persistIntake()) {
      reportSaveFailure();
    }
  }

  /// Removes the [selectedVolume] from today's intake, never going below 0.
  Future<void> subtract() async {
    if (!_loaded) {
      return;
    }
    await refreshDay();
    _intakeMl = max(0, _intakeMl - _selectedVolume.ml);
    notifyListeners();
    if (!await _persistIntake()) {
      reportSaveFailure();
    }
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
      reportSaveFailure();
    }
  }

  /// The water drunk on each of the 7 days from [weekStart] (a Monday at
  /// 00:00), in ml, Monday first. The day of the current intake always shows
  /// [intakeMl], also when saving it in the database failed. Returns null
  /// when the history can't be read.
  Future<List<int>?> dailyTotals(DateTime weekStart) async {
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
      return null;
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

  /// Stores the current intake and saves it as its day's total. Returns
  /// whether both succeeded; a failure is logged.
  Future<bool> _persistIntake() async {
    var saved = true;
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
      saved = false;
    }
    return await _saveDay() && saved;
  }

  /// Saves the current intake as its day's total in the history. Returns
  /// whether that succeeded; a failure is logged.
  Future<bool> _saveDay() async {
    try {
      await _databaseService.saveWaterIntakeDay(
        date: _intakeDate,
        intakeMl: _intakeMl,
      );
      return true;
    } catch (e) {
      _loggingService.e('Error saving the water history: $e');
      return false;
    }
  }
}
