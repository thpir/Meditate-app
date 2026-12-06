import 'package:material_ui/material_ui.dart';

import 'zen_colors.dart';
import 'zen_typography.dart';

/// The Zen theme: the [colors] and [typography] of the design system.
///
/// It travels with Material's theme as a [ThemeExtension], so
/// `ZenTheme.materialTheme()` puts it in place and `ZenTheme.of(context)`
/// reads it. Spacing, radii, motion and sizes are the same in every theme,
/// so they are constants instead (`ZenSpacing`, `ZenRadii`, `ZenMotion`,
/// `ZenSizes`).
@immutable
class ZenThemeData extends ThemeExtension<ZenThemeData> {
  /// Creates a theme. Use [light] unless you're defining a new theme.
  const ZenThemeData({required this.colors, required this.typography});

  /// The app's light theme. It's the only theme for now (no dark mode).
  static const light = ZenThemeData(
    colors: ZenColors.light,
    typography: ZenTypography.light,
  );

  /// The palette.
  final ZenColors colors;

  /// The type roles.
  final ZenTypography typography;

  @override
  ZenThemeData copyWith({ZenColors? colors, ZenTypography? typography}) =>
      ZenThemeData(
        colors: colors ?? this.colors,
        typography: typography ?? this.typography,
      );

  @override
  ZenThemeData lerp(covariant ZenThemeData? other, double t) {
    if (other == null) {
      return this;
    }
    return ZenThemeData(
      colors: ZenColors.lerp(colors, other.colors, t),
      typography: ZenTypography.lerp(typography, other.typography, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ZenThemeData &&
      other.colors == colors &&
      other.typography == typography;

  @override
  int get hashCode => Object.hash(colors, typography);
}
