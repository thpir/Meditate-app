import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';
import 'package:meditate_app/data/repositories/water_intake_repository.dart';
import 'package:meditate_app/domain/models/history_category.dart';

/// The History screen: for the chosen habit (meditation or hydration), the
/// amount of each day of one week, Monday to Sunday, and switching to
/// earlier weeks.
///
/// It opens on meditation and on the current week. It can go back to the
/// week of the habit's first recorded day, and forward to the current week.
/// Choosing another habit keeps the week shown. It reloads when the shown
/// habit's history changes while the screen is open.
class HistoryViewModel extends ChangeNotifier {
  static const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _dayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  final MeditationHistoryRepository _meditation;
  final WaterIntakeRepository _water;
  final DateTime Function() _now;

  /// The habit and the Monday of the week shown.
  var _category = HistoryCategory.meditation;
  late DateTime _weekStart;

  /// The habit chosen and the week asked for, which are shown once they
  /// have loaded. The limits are checked against this week, so quick taps
  /// can't go past them.
  var _targetCategory = HistoryCategory.meditation;
  late DateTime _targetWeekStart;

  /// The Monday of the week of the shown habit's first recorded day; null
  /// without any.
  DateTime? _firstWeekStart;

  /// Minutes for meditation, ml for hydration.
  List<int> _amounts = List.filled(7, 0);

  /// Whether the week shown couldn't be read, so its amounts are 0.
  var _loadFailed = false;
  var _loaded = false;
  var _loadCount = 0;
  var _disposed = false;

  /// [now] can be injected for testing.
  HistoryViewModel(this._meditation, this._water, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _weekStart =
        _targetWeekStart = MeditationHistoryRepository.weekStart(_now());
    _meditation.addListener(_meditationChanged);
    _water.addListener(_waterChanged);
    unawaited(_load());
  }

  /// Whether the first week has loaded.
  bool get loaded => _loaded;

  /// The habits to choose from.
  List<HistoryCategory> get categories => HistoryCategory.values;

  /// The habit chosen in the dropdown.
  HistoryCategory get category => _targetCategory;

  /// The screen title: "Meditation history" or "Hydration history".
  String get title => '${_targetCategory.label} history';

  /// The week shown, such as "30 Nov – 6 Dec". The year is added when the
  /// week isn't in the current year: "1 Dec – 7 Dec 2025", or
  /// "29 Dec 2025 – 4 Jan 2026" for a week that spans two years.
  String get weekLabel {
    final first = _weekStart;
    final last = MeditationHistoryRepository.addDays(_weekStart, 6);
    final year = _now().year;
    String day(DateTime date) =>
        '${date.day} ${_monthNames[date.month - 1].substring(0, 3)}';
    if (first.year == year && last.year == year) {
      return '${day(first)} – ${day(last)}';
    }
    if (first.year == last.year) {
      return '${day(first)} – ${day(last)} ${last.year}';
    }
    return '${day(first)} ${first.year} – ${day(last)} ${last.year}';
  }

  /// The amount of each day of the week, Monday first: minutes meditated,
  /// or ml of water.
  List<double> get values => [for (final a in _amounts) a.toDouble()];

  /// The unit above the chart's axis.
  String get axisLabel => switch (_category) {
    HistoryCategory.meditation => 'min',
    HistoryCategory.hydration => 'ml',
  };

  /// The amount above each bar, in the axis' unit: nothing for an empty day.
  List<String> get valueLabels => [
    for (final a in _amounts) a == 0 ? '' : '$a',
  ];

  /// What a screen reader reads for each day, such as "Monday 30 November:
  /// 15 minutes" or "Monday 30 November: 1250 millilitres", with "today"
  /// for today.
  List<String> get semanticLabels => [
    for (var i = 0; i < 7; i++)
      '${_dayNames[i]} ${_dateLabel(MeditationHistoryRepository.addDays(_weekStart, i))}'
          '${i == _todayIndex ? ', today' : ''}: ${_amountInWords(_amounts[i])}',
  ];

  /// Today's bar, when the current week is shown and today has an amount.
  int? get highlightedIndex {
    final today = _todayIndex;
    return today != null && _amounts[today] > 0 ? today : null;
  }

  /// The week's total, such as "85 minutes in total" or "8.40 L in total".
  /// The sum of the day values, so it always matches the bars.
  String get totalLabel {
    final total = _amounts.fold(0, (sum, a) => sum + a);
    return switch (_category) {
      HistoryCategory.meditation => '${_minutesLabel(total)} in total',
      HistoryCategory.hydration =>
        '${(total / 1000).toStringAsFixed(2)} L in total',
    };
  }

  /// The note under the total when the week shown couldn't be read, so its
  /// days show 0; null otherwise.
  String? get loadProblemNote =>
      _loadFailed ? "This week couldn't be loaded." : null;

  /// Whether an earlier week has a recorded day: false at the week of the
  /// first one, and without any.
  bool get canGoToPreviousWeek {
    final first = _firstWeekStart;
    return first != null && _targetWeekStart.isAfter(first);
  }

  /// Whether a later week can be shown: false at the current week.
  bool get canGoToNextWeek => _targetWeekStart.isBefore(_currentWeekStart);

  void categorySelected(HistoryCategory? category) {
    if (category == null || category == _targetCategory) {
      return;
    }
    _targetCategory = category;
    notifyListeners();
    unawaited(_load());
  }

  void previousWeekButtonPressed() {
    if (!canGoToPreviousWeek) {
      return;
    }
    _targetWeekStart = MeditationHistoryRepository.addDays(
      _targetWeekStart,
      -7,
    );
    notifyListeners();
    unawaited(_load());
  }

  void nextWeekButtonPressed() {
    if (!canGoToNextWeek) {
      return;
    }
    _targetWeekStart = MeditationHistoryRepository.addDays(_targetWeekStart, 7);
    notifyListeners();
    unawaited(_load());
  }

  DateTime get _currentWeekStart =>
      MeditationHistoryRepository.weekStart(_now());

  /// The index of today in the week shown, or null when that isn't the
  /// current week.
  int? get _todayIndex =>
      _weekStart == _currentWeekStart ? _now().weekday - DateTime.monday : null;

  void _meditationChanged() {
    if (_targetCategory == HistoryCategory.meditation) {
      unawaited(_load());
    }
  }

  void _waterChanged() {
    if (_targetCategory == HistoryCategory.hydration) {
      unawaited(_load());
    }
  }

  /// Loads [_targetCategory] for [_targetWeekStart], then shows it. When
  /// another load started in the meantime, its result is dropped: only the
  /// last request is shown.
  Future<void> _load() async {
    final load = ++_loadCount;
    final category = _targetCategory;
    final week = _targetWeekStart;
    // Null when the week can't be read.
    final List<int>? amounts;
    final DateTime? first;
    switch (category) {
      case HistoryCategory.meditation:
        final totals = await _meditation.dailyTotals(week);
        amounts =
            totals == null
                ? null
                : [for (final total in totals) (total.inSeconds / 60).round()];
        first = await _meditation.firstSessionStart();
      case HistoryCategory.hydration:
        amounts = await _water.dailyTotals(week);
        first = await _water.firstDay();
    }
    if (_disposed || load != _loadCount) {
      return;
    }
    _category = category;
    _weekStart = week;
    _amounts = amounts ?? List.filled(7, 0);
    _loadFailed = amounts == null;
    _firstWeekStart =
        first == null ? null : MeditationHistoryRepository.weekStart(first);
    _loaded = true;
    notifyListeners();
  }

  String _dateLabel(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]}';

  String _amountInWords(int amount) => switch (_category) {
    HistoryCategory.meditation => _minutesLabel(amount),
    HistoryCategory.hydration =>
      '$amount ${amount == 1 ? 'millilitre' : 'millilitres'}',
  };

  static String _minutesLabel(int minutes) =>
      '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';

  @override
  void dispose() {
    _disposed = true;
    _meditation.removeListener(_meditationChanged);
    _water.removeListener(_waterChanged);
    super.dispose();
  }
}
