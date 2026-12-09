import 'package:material_ui/material_ui.dart';

import '../foundation/zen_radii.dart';
import '../foundation/zen_sizes.dart';
import '../foundation/zen_spacing.dart';
import 'zen_theme_data.dart';
import 'zen_typography.dart';

/// Access to the Zen theme, and the Material theme built from it.
///
/// ```dart
/// MaterialApp(theme: ZenTheme.materialTheme(), ...);
///
/// final zen = ZenTheme.of(context);
/// Text('Welcome', style: zen.typography.display);
/// ```
abstract final class ZenTheme {
  /// The Zen theme of the nearest Material [Theme], or [ZenThemeData.light]
  /// when there is none (for example in a test without a theme).
  static ZenThemeData of(BuildContext context) =>
      Theme.of(context).extension<ZenThemeData>() ?? ZenThemeData.light;

  /// The Material theme for an app that uses Zen.
  ///
  /// It holds [data] as an extension, sets the Nunito font, and styles the
  /// Material widgets Zen doesn't wrap, so they match without extra code:
  /// app bars stay flat on the canvas, text and icons are ink, and snack
  /// bars, popup menus, progress indicators, the time picker and dialogs use
  /// the palette.
  static ThemeData materialTheme([ZenThemeData data = ZenThemeData.light]) {
    final colors = data.colors;
    final scheme = ColorScheme.fromSeed(seedColor: colors.canvas).copyWith(
      primary: colors.ink,
      onPrimary: colors.onInk,
      onSurface: colors.ink,
      onSurfaceVariant: colors.ink,
      surfaceTint: const Color(0x00000000),
      error: colors.attention,
      onError: colors.menuSurface,
      errorContainer: colors.attentionSurface,
      onErrorContainer: colors.attention,
      inverseSurface: colors.ink,
      onInverseSurface: colors.onInk,
    );
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: ZenTypography.fontFamily,
      package: ZenTypography.fontPackage,
    );
    final textTheme = base.textTheme.apply(
      bodyColor: colors.ink,
      displayColor: colors.ink,
    );
    Color selectedOr(Color selected, Color other) =>
        WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? selected : other,
        );
    return base.copyWith(
      primaryColor: colors.canvas,
      scaffoldBackgroundColor: colors.canvas,
      canvasColor: colors.canvas,
      textTheme: textTheme,
      iconTheme: IconThemeData(color: colors.ink),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.canvas,
        foregroundColor: colors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: const Color(0x00000000),
        titleTextStyle: textTheme.titleLarge?.merge(data.typography.title),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.ink),
      snackBarTheme: SnackBarThemeData(backgroundColor: colors.ink),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.menuSurface,
        shape: const RoundedRectangleBorder(borderRadius: ZenRadii.menu),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: colors.menuSurface,
        shape: const RoundedRectangleBorder(borderRadius: ZenRadii.menu),
        hourMinuteColor: selectedOr(colors.ink, colors.frame),
        hourMinuteTextColor: selectedOr(colors.onInk, colors.ink),
        dayPeriodColor: selectedOr(colors.ink, colors.menuSurface),
        dayPeriodTextColor: selectedOr(colors.onInk, colors.ink),
        dialBackgroundColor: colors.frame,
        dialHandColor: colors.ink,
        dialTextColor: selectedOr(colors.onInk, colors.ink),
        entryModeIconColor: colors.ink,
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: colors.ink),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: colors.ink),
      ),
      // Dialogs on the menu surface, flat, with the menu's radius and a thin
      // canvas border (see ZenConfirmDialog).
      dialogTheme: DialogThemeData(
        backgroundColor: colors.menuSurface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: ZenRadii.menu,
          side: BorderSide(color: colors.canvas, width: ZenSizes.border),
        ),
        titleTextStyle: data.typography.heading,
        contentTextStyle: data.typography.body,
        actionsPadding: const EdgeInsets.fromLTRB(
          ZenSpacing.s16,
          0,
          ZenSpacing.s16,
          ZenSpacing.s16,
        ),
        constraints: const BoxConstraints(
          minWidth: 280,
          maxWidth: ZenSizes.maxContentWidth,
        ),
      ),
      extensions: [data],
    );
  }
}
