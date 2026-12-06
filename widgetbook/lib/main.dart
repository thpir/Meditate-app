// Widgetbook catalogue of the Meditate design system, the zen_ui package.
//
// Run it in Chrome from this folder with:
//   flutter run -d chrome
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:zen_ui/zen_ui.dart';

import 'components.dart';
import 'feature_widgets.dart';
import 'foundations.dart';
import 'proposed.dart';

void main() {
  runApp(const MeditateWidgetbook());
}

// Widgetbook's `Widgetbook.material`, `materialAppBuilder` and
// `MaterialThemeAddon` are built on the framework's
// `package:flutter/material.dart`. The components come from `material_ui`,
// which has its own `ThemeData`, `Theme` and `MaterialApp` classes, so the
// use cases are wrapped in the `material_ui` versions below instead.

/// Wraps every use case in `material_ui`'s [MaterialApp], so the components
/// find the theme and localizations they look up.
Widget _materialUiAppBuilder(BuildContext context, Widget child) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Material(child: child),
  );
}

/// Applies the selected theme in the same way as Widgetbook's
/// `MaterialThemeAddon`, but with `material_ui`'s [Theme].
Widget _materialUiThemeBuilder(
  BuildContext context,
  ThemeData theme,
  Widget child,
) {
  return Theme(
    data: theme,
    child: ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: DefaultTextStyle(
        style: theme.textTheme.bodyMedium ?? const TextStyle(),
        child: child,
      ),
    ),
  );
}

class MeditateWidgetbook extends StatelessWidget {
  const MeditateWidgetbook({super.key});

  @override
  Widget build(BuildContext context) {
    return Widgetbook(
      appBuilder: _materialUiAppBuilder,
      addons: [
        ThemeAddon<ThemeData>(
          themeBuilder: _materialUiThemeBuilder,
          themes: [
            // The same theme as the app, so components are shown on the
            // canvas, in Nunito, exactly as on the screens.
            WidgetbookTheme(name: 'Zen', data: ZenTheme.materialTheme()),
          ],
        ),
        ViewportAddon([
          Viewports.none,
          IosViewports.iPhone13,
          AndroidViewports.samsungGalaxyS20,
          IosViewports.iPad,
        ]),
        AlignmentAddon(),
        TextScaleAddon(),
      ],
      directories: [
        WidgetbookCategory(name: 'Foundations', children: foundations),
        WidgetbookCategory(name: 'Components', children: components),
        WidgetbookCategory(name: 'Feature widgets', children: featureWidgets),
        if (proposed.isNotEmpty)
          WidgetbookCategory(name: 'Proposed', children: proposed),
      ],
    );
  }
}
