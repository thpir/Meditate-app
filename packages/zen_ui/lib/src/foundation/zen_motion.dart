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

  /// One view of a screen giving way to another, such as the session's
  /// timer ring cross-fading into its completion view.
  static const viewChange = Duration(milliseconds: 500);

  /// The burst of `ZenConfetti`: how long new particles keep coming. The
  /// particles then take a few seconds to drift down. The one exception to
  /// "nothing flashes, bounces or shakes": only to mark a completed goal,
  /// once.
  static const celebration = Duration(milliseconds: 1500);

  /// The curve of [valueChange], [intro] and [viewChange]: a soft rise that
  /// settles slowly.
  static const Curve rise = Cubic(0.22, 0.8, 0.3, 1);
}
