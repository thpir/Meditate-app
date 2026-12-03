/// How often a periodic alert reminds the user. Each alert has its own enum
/// that implements this (`StandUpInterval`, `WaterAlertInterval`).
///
/// An interval is stored as its [minutes].
abstract interface class AlertInterval {
  int get id;
  String get label;
  int get minutes;
  Duration get duration;
}
