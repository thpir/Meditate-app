import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/stand_up_alert_repository.dart';
import 'package:meditate_app/domain/models/stand_up_interval.dart';

class StandUpAlertViewModel extends ChangeNotifier {
  final StandUpAlertRepository _repository;
  var _permissionDenied = false;
  var _toggling = false;
  var _disposed = false;

  StandUpAlertViewModel(this._repository) {
    _repository.addListener(notifyListeners);
  }

  bool get loaded => _repository.loaded;
  bool get enabled => _repository.enabled;

  /// `On` or `Off`, shown inside the toggle button.
  String get statusLabel => enabled ? 'On' : 'Off';

  /// What tapping the toggle button does.
  String get hintLabel =>
      enabled
          ? 'Tap to turn stand-up alerts off'
          : 'Tap to turn stand-up alerts on';

  /// True after the user refused notifications while turning the alert on.
  bool get permissionDenied => _permissionDenied && !enabled;

  TimeOfDay get startTime => _repository.startTime;
  TimeOfDay get endTime => _repository.endTime;

  /// E.g. `08:00`.
  String get startLabel => StandUpAlertRepository.timeKey(startTime);

  /// E.g. `17:00`.
  String get endLabel => StandUpAlertRepository.timeKey(endTime);

  List<StandUpInterval> get intervals => StandUpInterval.values;
  StandUpInterval get selectedInterval => _repository.interval;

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

  void intervalSelected(StandUpInterval interval) =>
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
