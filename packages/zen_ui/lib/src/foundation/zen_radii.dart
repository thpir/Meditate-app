import 'package:flutter/widgets.dart';

/// Corner radii. Everything is a circle or a pill: never use square corners
/// or small radii. See DESIGN.md › Shape and elevation.
abstract final class ZenRadii {
  /// The outer ring of a pill.
  static const pillOuter = BorderRadius.all(Radius.circular(40));

  /// The inner shape of a pill.
  static const pillInner = BorderRadius.all(Radius.circular(30));

  /// Menus and dropdown lists.
  static const menu = BorderRadius.all(Radius.circular(30));
}
