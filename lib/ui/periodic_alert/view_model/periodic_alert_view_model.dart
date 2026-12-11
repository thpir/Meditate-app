import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/periodic_alert_repository.dart';
import 'package:meditate_app/domain/models/alert_interval.dart';

/// View model of a periodic alert screen (Stand-up alert, Water alert).
class PeriodicAlertViewModel extends ChangeNotifier {
  final PeriodicAlertRepository _repository;

  /// The alert in the hint, e.g. `stand-up alerts`.
  final String _alertName;
  var _permissionDenied = false;
  var _toggling = false;
  var _disposed = false;

  PeriodicAlertViewModel(this._repository, {required String alertName})
    : _alertName = alertName {
    _repository.addListener(notifyListeners);
  }

  bool get loaded => _repository.loaded;
  bool get enabled => _repository.enabled;

  /// `On` or `Off`, shown inside the toggle button.
  String get statusLabel => enabled ? 'On' : 'Off';

  /// What tapping the toggle button does, e.g. `Tap to turn water alerts on`.
  String get hintLabel =>
      enabled ? 'Tap to turn $_alertName off' : 'Tap to turn $_alertName on';

  /// True after the user refused notifications while turning the alert on.
  bool get permissionDenied => _permissionDenied && !enabled;

  /// The note under the settings when the stored times and interval couldn't
  /// be read, so the defaults were loaded; null otherwise.
  String? get loadProblemNote =>
      _repository.loadFailed
          ? "Your saved times and interval couldn't be loaded, so check them."
          : null;

  TimeOfDay get startTime => _repository.startTime;
  TimeOfDay get endTime => _repository.endTime;

  /// E.g. `08:00`.
  String get startLabel => PeriodicAlertRepository.timeKey(startTime);

  /// E.g. `17:00`.
  String get endLabel => PeriodicAlertRepository.timeKey(endTime);

  List<AlertInterval> get intervals => _repository.intervals;
  AlertInterval get selectedInterval => _repository.interval;

  Future<void> toggleButtonPressed() async {
    // Ignore taps while the permission dialog is still open.
    if (_toggling) {
      return;
    }
    _toggling = true;
    try {
      if (enabled) {
        await _repository.disable();
      } else {
        _setPermissionDenied(!await _repository.enable());
      }
    } finally {
      _toggling = false;
    }
  }

  void intervalSelected(AlertInterval interval) =>
      _repository.selectInterval(interval);

  /// Returns false when [time] isn't before the end time; nothing changes
  /// then.
  Future<bool> startTimeSelected(TimeOfDay time) =>
      _repository.setStartTime(time);

  /// Returns false when [time] isn't after the start time; nothing changes
  /// then.
  Future<bool> endTimeSelected(TimeOfDay time) => _repository.setEndTime(time);

  void _setPermissionDenied(bool value) {
    // The user may have left the screen while the permission dialog was open.
    if (_disposed || value == _permissionDenied) {
      return;
    }
    _permissionDenied = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _repository.removeListener(notifyListeners);
    super.dispose();
  }
}
