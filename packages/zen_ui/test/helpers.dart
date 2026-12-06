import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

/// Shows [child] centred on the canvas, inside a MaterialApp with the Zen
/// theme, as in the app.
Widget zenHost(Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: ZenTheme.materialTheme(),
  home: Scaffold(body: Center(child: child)),
);

/// Loads Nunito under the family name the components ask for, and the
/// Material icons, so goldens show real text and icons instead of boxes.
Future<void> loadZenFonts() async {
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
  final nunito = FontLoader(
    'packages/${ZenTypography.fontPackage}/${ZenTypography.fontFamily}',
  );
  for (final file in ['nunito_regular', 'nunito_bold', 'nunito_italic']) {
    nunito.addFont(rootBundle.load('assets/fonts/$file.ttf'));
  }
  await nunito.load();
}

/// A 1×1 transparent PNG, for components that need an image in tests.
final transparentImage = MemoryImage(
  Uint8List.fromList(const [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x48,
    0x44,
    0x52,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x01,
    0x08,
    0x06,
    0x00,
    0x00,
    0x00,
    0x1F,
    0x15,
    0xC4,
    0x89,
    0x00,
    0x00,
    0x00,
    0x0B,
    0x49,
    0x44,
    0x41,
    0x54,
    0x78,
    0x9C,
    0x63,
    0x60,
    0x00,
    0x02,
    0x00,
    0x00,
    0x05,
    0x00,
    0x01,
    0x7A,
    0x5E,
    0xAB,
    0x3F,
    0x00,
    0x00,
    0x00,
    0x00,
    0x49,
    0x45,
    0x4E,
    0x44,
    0xAE,
    0x42,
    0x60,
    0x82,
  ]),
);
