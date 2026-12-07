import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:meditate_app/data/repositories/meditation_history_repository.dart';

/// The Meditation history screen: the minutes meditated on each day of one
/// week, Monday to Sunday, and switching to earlier weeks.
///
/// It opens on the current week. It can go back to the week of the first
/// recorded session, and forward to the current week. It reloads when a
/// session is recorded while the screen is open.
class MeditationHistoryViewModel extends ChangeNotifier {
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

  final MeditationHistoryRepository _repository;
  final DateTime Function() _now;

  /// The Monday of the week shown.
  late DateTime _weekStart;

  /// The Monday of the week shown, or of the week being loaded after a tap
  /// on previous or next. The limits are checked against this week, so
  /// quick taps can't go past them.
  late DateTime _targetWeekStart;

  /// The Monday of the week of the first recorded session; null without
  /// sessions.
  DateTime? _firstWeekStart;
  List<int> _minutes = List.filled(7, 0);
  var _loaded = false;
  var _loadCount = 0;
  var _disposed = false;

  /// [now] can be injected for testing.
  MeditationHistoryViewModel(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _weekStart =
        _targetWeekStart = MeditationHistoryRepository.weekStart(_now());
    _repository.addListener(_reload);
    unawaited(_load());
  }

  /// Whether the first week has loaded.
  bool get loaded => _loaded;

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

  /// The minutes meditated on each day of the week, Monday first.
  List<double> get values => [for (final m in _minutes) m.toDouble()];

  /// The minutes above each bar: nothing for a day without minutes.
  List<String> get valueLabels => [
    for (final m in _minutes) m == 0 ? '' : '$m',
  ];

  /// What a screen reader reads for each day, such as "Monday 30 November:
  /// 15 minutes", with "today" for today.
  List<String> get semanticLabels => [
    for (var i = 0; i < 7; i++)
      '${_dayNames[i]} ${_dateLabel(MeditationHistoryRepository.addDays(_weekStart, i))}'
          '${i == _todayIndex ? ', today' : ''}: ${_minutesLabel(_minutes[i])}',
  ];

  /// Today's bar, when the current week is shown and today has minutes.
  int? get highlightedIndex {
    final today = _todayIndex;
    return today != null && _minutes[today] > 0 ? today : null;
  }

  /// The minutes of the week, such as "85 minutes in total". The sum of the
  /// day values, so it always matches the bars.
  String get totalLabel {
    final total = _minutes.fold(0, (sum, m) => sum + m);
    return '${_minutesLabel(total)} in total';
  }

  /// Whether an earlier week has sessions: false at the week of the first
  /// session, and without sessions.
  bool get canGoToPreviousWeek {
    final first = _firstWeekStart;
    return first != null && _targetWeekStart.isAfter(first);
  }

  /// Whether a later week can be shown: false at the current week.
  bool get canGoToNextWeek => _targetWeekStart.isBefore(_currentWeekStart);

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

  void _reload() => unawaited(_load());

  /// Loads [_targetWeekStart], then shows it. When another load started in
  /// the meantime, its result is dropped: only the last requested week is
  /// shown.
  Future<void> _load() async {
    final load = ++_loadCount;
    final week = _targetWeekStart;
    final totals = await _repository.dailyTotals(week);
    final first = await _repository.firstSessionStart();
    if (_disposed || load != _loadCount) {
      return;
    }
    _weekStart = week;
    _minutes = [for (final total in totals) (total.inSeconds / 60).round()];
    _firstWeekStart =
        first == null ? null : MeditationHistoryRepository.weekStart(first);
    _loaded = true;
    notifyListeners();
  }

  String _dateLabel(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]}';

  static String _minutesLabel(int minutes) =>
      '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';

  @override
  void dispose() {
    _disposed = true;
    _repository.removeListener(_reload);
    super.dispose();
  }
}
