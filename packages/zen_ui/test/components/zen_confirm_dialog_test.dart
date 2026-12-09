import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

import '../helpers.dart';

/// A button that opens the dialog and keeps its answer in [answers].
Widget _opener(List<bool> answers) => Builder(
  builder:
      (context) => TextButton(
        onPressed: () async {
          answers.add(
            await ZenConfirmDialog.show(
              context,
              title: 'Leave this session?',
              message: 'Your session stops.',
              confirmLabel: 'Leave',
              cancelLabel: 'Keep meditating',
            ),
          );
        },
        child: const Text('Open'),
      ),
);

Future<void> _open(WidgetTester tester, List<bool> answers) async {
  await tester.pumpWidget(zenHost(_opener(answers)));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the title, the message and both actions', (
    tester,
  ) async {
    await _open(tester, []);
    expect(find.text('Leave this session?'), findsOneWidget);
    expect(find.text('Your session stops.'), findsOneWidget);
    expect(find.text('Keep meditating'), findsOneWidget);
    expect(find.text('Leave'), findsOneWidget);
    // Cancel comes first.
    expect(
      tester.getTopLeft(find.text('Keep meditating')).dx,
      lessThan(tester.getTopLeft(find.text('Leave')).dx),
    );
  });

  testWidgets('confirming returns true and closes it', (tester) async {
    final answers = <bool>[];
    await _open(tester, answers);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(answers, [true]);
    expect(find.byType(ZenConfirmDialog), findsNothing);
  });

  testWidgets('cancelling returns false', (tester) async {
    final answers = <bool>[];
    await _open(tester, answers);
    await tester.tap(find.text('Keep meditating'));
    await tester.pumpAndSettle();
    expect(answers, [false]);
  });

  testWidgets('tapping beside it or going back returns false', (
    tester,
  ) async {
    final answers = <bool>[];
    await _open(tester, answers);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(answers, [false, false]);
    expect(find.byType(ZenConfirmDialog), findsNothing);
  });

  testWidgets('has the Zen look: menu surface, flat, ink type roles', (
    tester,
  ) async {
    await _open(tester, []);
    const zen = ZenThemeData.light;
    final surface =
        find
            .descendant(
              of: find.byType(ZenConfirmDialog),
              matching: find.byType(Material),
            )
            .first;
    final material = tester.widget<Material>(surface);
    expect(material.color, zen.colors.menuSurface);
    expect(material.elevation, 0);
    final shape = material.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, ZenRadii.menu);
    expect(shape.side.color, zen.colors.canvas);
    expect(shape.side.width, ZenSizes.border);
    final title = tester.widget<RichText>(
      find.descendant(
        of: find.text('Leave this session?'),
        matching: find.byType(RichText),
      ),
    );
    expect(title.text.style?.fontSize, zen.typography.heading.fontSize);
    expect(title.text.style?.fontWeight, zen.typography.heading.fontWeight);
    final button = tester.widget<RichText>(
      find.descendant(of: find.text('Leave'), matching: find.byType(RichText)),
    );
    expect(button.text.style?.color, zen.colors.ink);
    expect(button.text.style?.fontSize, zen.typography.control.fontSize);
    expect(
      tester.getSize(surface).width,
      lessThanOrEqualTo(ZenSizes.maxContentWidth),
    );
  });

  testWidgets('the title names the dialog for a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester, []);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Leave this session?').first),
      isSemantics(
        label: 'Leave this session?',
        namesRoute: true,
        scopesRoute: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('long labels stack with cancel on top', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      zenHost(
        const ZenConfirmDialog(
          title: 'Leave?',
          message: 'Message',
          confirmLabel: 'Leave the session for good',
          cancelLabel: 'Keep meditating a little longer',
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.text('Keep meditating a little longer')).dy,
      lessThan(tester.getTopLeft(find.text('Leave the session for good')).dy),
    );
  });
}
