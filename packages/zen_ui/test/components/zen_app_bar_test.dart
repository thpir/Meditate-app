import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

import '../helpers.dart';

void main() {
  group('ZenAppBar', () {
    Widget app(ZenAppBar appBar) => MaterialApp(
      theme: ZenTheme.materialTheme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(appBar: appBar),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    testWidgets('shows the title and a back button that returns', (
      tester,
    ) async {
      await tester.pumpWidget(app(const ZenAppBar(title: 'Water intake')));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final title = tester.widget<Text>(find.text('Water intake'));
      expect(title.style, ZenTypography.light.title);
      expect(find.byTooltip('Back'), findsOneWidget);

      await tester.tap(find.byType(ZenBackButton));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('has no back button with showBack false', (tester) async {
      await tester.pumpWidget(zenHost(const ZenAppBar(showBack: false)));
      expect(find.byType(ZenBackButton), findsNothing);
    });

    testWidgets('is flat on the canvas', (tester) async {
      await tester.pumpWidget(zenHost(const ZenAppBar(title: 'a')));
      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, ZenColors.light.canvas);
      expect(appBar.elevation, 0);
      expect(appBar.scrolledUnderElevation, 0);
    });
  });

  group('ZenIconButton', () {
    testWidgets('has its tooltip and shows the badge on request', (
      tester,
    ) async {
      await tester.pumpWidget(
        zenHost(
          ZenIconButton(
            icon: Icons.water_drop_outlined,
            tooltip: 'Water intake (water alert on)',
            badgeVisible: true,
            onPressed: () {},
          ),
        ),
      );
      expect(find.byTooltip('Water intake (water alert on)'), findsOneWidget);
      expect(tester.widget<ZenBadge>(find.byType(ZenBadge)).visible, isTrue);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.water_drop_outlined)).color,
        ZenColors.light.ink,
      );
    });

    testWidgets('without onPressed is drawn at 40% and announced disabled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        zenHost(
          const ZenIconButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Next week',
          ),
        ),
      );
      expect(
        tester.widget<Opacity>(find.byType(Opacity)).opacity,
        ZenOpacity.disabled,
      );
      expect(
        tester.getSemantics(find.byType(IconButton)),
        isSemantics(
          tooltip: 'Next week',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      handle.dispose();

      await tester.pumpWidget(
        zenHost(
          ZenIconButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Next week',
            onPressed: () {},
          ),
        ),
      );
      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
    });
  });
}
