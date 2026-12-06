/// Fixed sizes shared by components and screens. See DESIGN.md › Sizes.
abstract final class ZenSizes {
  /// The maximum width of a control, or of a column of controls.
  static const double maxContentWidth = 400;

  /// The minimum width and height of anything tappable.
  static const double minTapTarget = 48;

  /// The width of every border.
  static const double border = 1;

  /// The width of the inner border of a control that has keyboard focus:
  /// twice [border].
  static const double focusBorder = 2;

  /// The diameter of the dot of a [ZenBadge].
  static const double badgeDot = 6;
}
