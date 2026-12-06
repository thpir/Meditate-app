/// The spacing scale: the only values used for padding and gaps.
///
/// Use a named alias when one describes what you're spacing, and a scale
/// value (`s4` to `s48`) otherwise. See DESIGN.md › Spacing.
abstract final class ZenSpacing {
  /// 4: the outer ring of a compact pill ([ZenRingedPill.compact]).
  static const double s4 = 4;

  /// 8: between chips, a label and its control, vertical padding in a pill.
  static const double s8 = 8;

  /// 12: two controls side by side, an icon and its text inside a pill.
  static const double s12 = 12;

  /// 16: horizontal padding in a pill, the padding of scrolling screens.
  static const double s16 = 16;

  /// 20: stacked full-width controls, the gap between avatars in a grid.
  static const double s20 = 20;

  /// 24: a main element and its label, sections of controls.
  static const double s24 = 24;

  /// 32: the padding of focused screens, a main element and its controls.
  static const double s32 = 32;

  /// 48: a pair of round buttons.
  static const double s48 = 48;

  /// Padding of a focused screen with one main element (Home, Water intake,
  /// the alerts).
  static const double screenPadding = s32;

  /// Padding of a scrolling list or grid (User settings, Pick an avatar).
  static const double listScreenPadding = s16;

  /// Between the main element of a screen and its controls, in both
  /// orientations.
  static const double mainGap = s32;

  /// Between sections of controls, and between a main element and its label.
  static const double sectionGap = s24;

  /// Between stacked full-width controls.
  static const double stackGap = s20;

  /// Between two controls side by side.
  static const double pairGap = s12;

  /// Between chips in a `Wrap`, and between a section label and its control.
  static const double chipGap = s8;

  /// The `runSpacing` of a `Wrap` of chips: off the scale on purpose. A
  /// [ZenChip] is centred in a 48-tall tap area, 3 px taller than the pill,
  /// so 5 shows the same 8 px gap between rows as [chipGap].
  static const double chipRunSpacing = 5;

  /// Between a pair of round buttons, such as − and +.
  static const double buttonPairGap = s48;
}
