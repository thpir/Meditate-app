/// How often the stand-up alert reminds the user to stand up.
///
/// 15 minutes is the shortest interval: it is the minimum period of a
/// periodic background task on Android.
enum StandUpInterval {
  minutes15(id: 0, label: '15 min', minutes: 15),
  minutes20(id: 1, label: '20 min', minutes: 20),
  minutes30(id: 2, label: '30 min', minutes: 30),
  minutes45(id: 3, label: '45 min', minutes: 45),
  hour1(id: 4, label: '1 hour', minutes: 60);

  final int id;
  final String label;
  final int minutes;

  const StandUpInterval({
    required this.id,
    required this.label,
    required this.minutes,
  });

  static const StandUpInterval defaultInterval = StandUpInterval.minutes15;

  Duration get duration => Duration(minutes: minutes);

  /// Looks up an interval by its length in minutes, falling back to
  /// [defaultInterval] (e.g. when nothing was stored yet and shared prefs
  /// returns 0).
  static StandUpInterval fromMinutes(int minutes) =>
      StandUpInterval.values.firstWhere(
        (interval) => interval.minutes == minutes,
        orElse: () => defaultInterval,
      );
}
