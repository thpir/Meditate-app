import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

import '../helpers.dart';

BoxDecoration _innerDecoration(WidgetTester tester) =>
    tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer).first)
            .decoration!
        as BoxDecoration;

void main() {
  const colors = ZenColors.light;

  group('ZenRingedCircle', () {
    test('the ring is 4% of the diameter, at most 16', () {
      expect(ZenRingedCircle.ringWidth(100), 4);
      expect(ZenRingedCircle.ringWidth(400), 16);
      expect(ZenRingedCircle.ringWidth(1000), 16);
      expect(ZenRingedCircle.ringWidth(150, maxRingWidth: 5), 5);
    });

    testWidgets('has the gradient and a canvas border by default', (
      tester,
    ) async {
      await tester.pumpWidget(zenHost(const ZenRingedCircle(size: 200)));
      final inner = _innerDecoration(tester);
      expect(inner.gradient, colors.circleGradient);
      expect((inner.border! as Border).top.color, colors.canvas);
      expect(
        tester.getSize(find.byType(ZenRingedCircle)),
        const Size(200, 200),
      );
    });

    testWidgets('turns ink when selected', (tester) async {
      await tester.pumpWidget(
        zenHost(const ZenRingedCircle(size: 200, selected: true)),
      );
      final inner = _innerDecoration(tester);
      expect(inner.color, colors.ink);
      expect(inner.gradient, isNull);
    });
  });

  group('ZenRingedPill', () {
    EdgeInsets ring(WidgetTester tester) =>
        tester
                .widget<Container>(
                  find
                      .descendant(
                        of: find.byType(ZenRingedPill),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .padding!
            as EdgeInsets;

    testWidgets('has a 5 px ring, or 4 px when compact', (tester) async {
      await tester.pumpWidget(zenHost(const ZenRingedPill(child: Text('a'))));
      expect(ring(tester), const EdgeInsets.all(5));
      await tester.pumpWidget(
        zenHost(const ZenRingedPill(compact: true, child: Text('a'))),
      );
      expect(ring(tester), const EdgeInsets.all(4));
    });

    testWidgets('leaves the border to an outlined input when not bordered', (
      tester,
    ) async {
      await tester.pumpWidget(
        zenHost(const ZenRingedPill(bordered: false, child: Text('a'))),
      );
      final inner = _innerDecoration(tester);
      expect(inner.border, isNull);
      expect(inner.gradient, colors.pillGradient);
    });
  });
}
