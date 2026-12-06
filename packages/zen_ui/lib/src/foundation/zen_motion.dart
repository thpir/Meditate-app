import 'package:flutter/animation.dart';

/// Durations and curves. Motion is slow and gentle: nothing flashes,
/// bounces or shakes. See DESIGN.md › Motion.
///
/// Anything longer than [stateChange] must respect the system setting to
/// remove animations (`MediaQuery.maybeDisableAnimationsOf`).
abstract final class ZenMotion {
  /// A component changing state, such as a chip being selected. Linear.
  static const stateChange = Duration(milliseconds: 200);

  /// A shown value moving to a new one, such as the water level.
  static const valueChange = Duration(milliseconds: 900);

  /// The pressed overlay fading in and out while a finger is down.
  static const press = Duration(milliseconds: 100);

  /// A value appearing the first time a screen opens, after [introDelay].
  static const intro = Duration(milliseconds: 2500);

  /// The wait before an [intro] starts.
  static const introDelay = Duration(milliseconds: 300);

  /// The curve of [valueChange] and [intro]: a soft rise that settles slowly.
  static const Curve rise = Cubic(0.22, 0.8, 0.3, 1);
}
