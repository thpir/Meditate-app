import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

import '../helpers.dart';

void main() {
  Widget host({required bool active, VoidCallback? onTap, double size = 200}) =>
      zenHost(
        ZenToggleCircle(
          size: size,
          active: active,
          icon: Icons.accessibility_new_rounded,
          label: active ? 'On' : 'Off',
          semanticLabel: 'Stand-up alert',
          onTap: onTap,
        ),
      );

  testWidgets('shows its label and calls onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(active: false, onTap: () => taps++));
    expect(find.text('Off'), findsOneWidget);

    await tester.tap(find.byType(ZenToggleCircle));
    expect(taps, 1);
  });

  testWidgets('announces its label and toggled state', (tester) async {
    final handle = tester.ensureSemantics();
    for (final active in [false, true]) {
      await tester.pumpWidget(host(active: active, onTap: () {}));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byType(ZenToggleCircle)),
        isSemantics(
          label: 'Stand-up alert',
          isButton: true,
          hasToggledState: true,
          isToggled: active,
          hasTapAction: true,
        ),
      );
    }
    handle.dispose();
  });

  testWidgets('fits its content when small', (tester) async {
    await tester.pumpWidget(host(active: true, size: 60));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
