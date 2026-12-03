import 'package:meditate_app/domain/models/alert_interval.dart';

/// How often the water alert reminds the user to drink water.
enum WaterAlertInterval implements AlertInterval {
  minutes30(id: 0, label: '30 min', minutes: 30),
  minutes45(id: 1, label: '45 min', minutes: 45),
  hour1(id: 2, label: '1 hour', minutes: 60),
  minutes90(id: 3, label: '1.5 hours', minutes: 90),
  hours2(id: 4, label: '2 hours', minutes: 120);

  @override
  final int id;
  @override
  final String label;
  @override
  final int minutes;

  const WaterAlertInterval({
    required this.id,
    required this.label,
    required this.minutes,
  });

  static const WaterAlertInterval defaultInterval = WaterAlertInterval.hour1;

  @override
  Duration get duration => Duration(minutes: minutes);
}
