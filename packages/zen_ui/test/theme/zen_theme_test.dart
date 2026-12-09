import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

void main() {
  group('ZenTheme.of', () {
    testWidgets('reads the extension of the Material theme', (tester) async {
      final custom = ZenThemeData.light.copyWith(
        colors: ZenColors.light.copyWith(ink: const Color(0xFF000000)),
      );
      late ZenThemeData found;
      await tester.pumpWidget(
        Theme(
          data: ZenTheme.materialTheme(custom),
          child: Builder(
            builder: (context) {
              found = ZenTheme.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(found, custom);
    });

    testWidgets('falls back to the light theme without one', (tester) async {
      late ZenThemeData found;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            found = ZenTheme.of(context);
            return const SizedBox();
          },
        ),
      );
      expect(found, ZenThemeData.light);
    });
  });

  group('ZenTheme.materialTheme', () {
    final theme = ZenTheme.materialTheme();
    const colors = ZenColors.light;

    test('carries the Zen theme as an extension', () {
      expect(theme.extension<ZenThemeData>(), ZenThemeData.light);
    });

    test('puts screens on the canvas, in ink, in Nunito', () {
      expect(theme.scaffoldBackgroundColor, colors.canvas);
      expect(theme.canvasColor, colors.canvas);
      expect(theme.iconTheme.color, colors.ink);
      expect(theme.textTheme.bodyMedium!.color, colors.ink);
      expect(theme.textTheme.bodyMedium!.fontFamily, 'packages/zen_ui/Nunito');
    });

    test('keeps app bars flat on the canvas, with the title role', () {
      final appBar = theme.appBarTheme;
      expect(appBar.backgroundColor, colors.canvas);
      expect(appBar.elevation, 0);
      expect(appBar.scrolledUnderElevation, 0);
      expect(appBar.titleTextStyle!.fontSize, 24);
      expect(appBar.titleTextStyle!.fontWeight, FontWeight.bold);
      expect(appBar.titleTextStyle!.color, colors.ink);
    });

    test('styles snack bars, menus and the time picker', () {
      expect(theme.snackBarTheme.backgroundColor, colors.ink);
      expect(theme.popupMenuTheme.color, colors.menuSurface);
      expect(theme.timePickerTheme.dialHandColor, colors.ink);
      expect(theme.colorScheme.primary, colors.ink);
    });

    test('styles dialogs on the menu surface, flat, with a canvas border', () {
      final dialog = theme.dialogTheme;
      expect(dialog.backgroundColor, colors.menuSurface);
      expect(dialog.elevation, 0);
      final shape = dialog.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, ZenRadii.menu);
      expect(shape.side.color, colors.canvas);
      expect(dialog.titleTextStyle, ZenTypography.light.heading);
      expect(dialog.contentTextStyle, ZenTypography.light.body);
      expect(dialog.constraints?.maxWidth, ZenSizes.maxContentWidth);
    });
  });

  group('ZenThemeData', () {
    test('the light type roles are ink', () {
      for (final (_, style) in ZenTypography.light.roles) {
        expect(style.color, ZenColors.light.ink);
        expect(style.fontFamily, 'packages/zen_ui/Nunito');
      }
    });

    test('the type roles use only Regular and Bold', () {
      for (final (_, style) in ZenTypography.light.roles) {
        expect(style.fontWeight, anyOf(isNull, FontWeight.bold));
      }
    });

    test('lerp returns its ends at 0 and 1', () {
      final dark = ZenThemeData.light.copyWith(
        colors: ZenColors.light.copyWith(canvas: const Color(0xFF000000)),
      );
      expect(ZenThemeData.light.lerp(dark, 0), ZenThemeData.light);
      expect(ZenThemeData.light.lerp(dark, 1), dark);
      expect(ZenThemeData.light.lerp(null, 0.5), ZenThemeData.light);
    });
  });
}
