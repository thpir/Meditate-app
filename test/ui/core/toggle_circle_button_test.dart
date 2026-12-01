import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/ui/core/ui/toggle_circle_button.dart';

void main() {
  Widget host({required bool active, VoidCallback? onTap, double size = 200}) =>
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: ToggleCircleButton(
            size: size,
            active: active,
            icon: Icons.accessibility_new_rounded,
            label: active ? 'On' : 'Off',
            semanticLabel: 'Stand-up alert',
            onTap: onTap,
          ),
        ),
      );

  testWidgets('shows its label and calls onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(active: false, onTap: () => taps++));
    expect(find.text('Off'), findsOneWidget);

    await tester.tap(find.byType(ToggleCircleButton));
    expect(taps, 1);
  });

  testWidgets('announces its label and toggled state', (tester) async {
    final handle = tester.ensureSemantics();
    for (final active in [false, true]) {
      await tester.pumpWidget(host(active: active, onTap: () {}));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byType(ToggleCircleButton)),
        isSemantics(
          label: 'Stand-up alert',
          isButton: true,
          hasToggledState: true,
          isToggled: active,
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
