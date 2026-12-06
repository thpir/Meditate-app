import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

import '../helpers.dart';

/// The inner shape's own decoration: border, fill and gradient.
BoxDecoration _inner(WidgetTester tester, Finder of) =>
    tester
            .widget<AnimatedContainer>(
              find
                  .descendant(of: of, matching: find.byType(AnimatedContainer))
                  .first,
            )
            .decoration!
        as BoxDecoration;

/// The focus border, drawn over the inner shape.
Border _focusBorder(WidgetTester tester, Finder of) =>
    (tester
                    .widget<AnimatedContainer>(
                      find
                          .descendant(
                            of: of,
                            matching: find.byType(AnimatedContainer),
                          )
                          .first,
                    )
                    .foregroundDecoration!
                as BoxDecoration)
            .border!
        as Border;

/// The pressed overlay inside the inner shape.
Color _overlay(WidgetTester tester, Finder of) =>
    (tester
                .widget<AnimatedContainer>(
                  find
                      .descendant(
                        of: of,
                        matching: find.byType(AnimatedContainer),
                      )
                      .at(1),
                )
                .decoration!
            as BoxDecoration)
        .color!;

void main() {
  const colors = ZenColors.light;

  group('disabled', () {
    testWidgets('is drawn at 40%, ignores taps and is announced', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        zenHost(ZenChip(label: '200 ml', enabled: false, onTap: () => taps++)),
      );
      await tester.tap(find.byType(ZenChip), warnIfMissed: false);
      expect(taps, 0);
      expect(
        tester
            .widget<Opacity>(
              find.descendant(
                of: find.byType(ZenChip),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        ZenOpacity.disabled,
      );
      expect(
        tester.getSemantics(find.byType(ZenChip)),
        isSemantics(
          label: '200 ml',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasSelectedState: true,
          isFocusable: false,
        ),
      );
      handle.dispose();
    });

    testWidgets('a text field and a dropdown can be disabled too', (
      tester,
    ) async {
      await tester.pumpWidget(
        zenHost(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ZenTextField(leadingIcon: Icons.person, enabled: false),
              ZenDropdown<int>(
                leadingIcon: Icons.timer_outlined,
                enabled: false,
                entries: [DropdownMenuEntry(value: 5, label: '5 minutes')],
              ),
            ],
          ),
        ),
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).first).enabled,
        isFalse,
      );
      expect(
        tester
            .widget<DropdownMenu<int>>(find.byType(DropdownMenu<int>))
            .enabled,
        isFalse,
      );
      expect(find.byType(Opacity), findsNWidgets(2));
    });
  });

  group('pressed', () {
    testWidgets('darkens the inner shape while a finger is down', (
      tester,
    ) async {
      await tester.pumpWidget(
        zenHost(
          ZenRoundButton(
            size: 80,
            icon: Icons.add_rounded,
            semanticLabel: 'Add',
            onTap: () {},
          ),
        ),
      );
      final button = find.byType(ZenRoundButton);
      expect(_overlay(tester, button).a, 0);

      final gesture = await tester.startGesture(tester.getCenter(button));
      await tester.pump(kPressTimeout);
      await tester.pump(ZenMotion.press);
      expect(_overlay(tester, button), colors.ink.withValues(alpha: 0.1));

      await gesture.up();
      await tester.pump(ZenMotion.press);
      expect(_overlay(tester, button).a, 0);
    });
  });

  group('focus', () {
    testWidgets('doubles the inner border and activates with Enter', (
      tester,
    ) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      var taps = 0;
      await tester.pumpWidget(
        zenHost(ZenChip(label: '200 ml', onTap: () => taps++)),
      );
      final chip = find.byType(ZenChip);
      expect(_focusBorder(tester, chip).top.color.a, 0);
      final sizeBefore = tester.getSize(chip);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final border = _focusBorder(tester, chip).top;
      expect(border.width, ZenSizes.focusBorder);
      expect(border.color, colors.canvas);
      expect(tester.getSize(chip), sizeBefore);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(taps, 1);
    });

    testWidgets('is canvas on a selected control, and red in error', (
      tester,
    ) async {
      await tester.pumpWidget(
        zenHost(
          const Column(
            children: [
              ZenRingedPill(selected: true, focused: true, child: Text('A')),
              ZenRingedPill(error: true, focused: true, child: Text('B')),
              ZenRingedCircle(size: 64, selected: true, focused: true),
            ],
          ),
        ),
      );
      final pills = find.byType(ZenRingedPill);
      expect(_focusBorder(tester, pills.first).top.color, colors.canvas);
      expect(_focusBorder(tester, pills.last).top.color, colors.attention);
      expect(
        _focusBorder(tester, find.byType(ZenRingedCircle)).top.color,
        colors.canvas,
      );
    });

    testWidgets('is never shown after a touch', (tester) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTouch;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      await tester.pumpWidget(zenHost(ZenChip(label: '200 ml', onTap: () {})));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(_focusBorder(tester, find.byType(ZenChip)).top.color.a, 0);
    });

    testWidgets('a text field doubles its border while focused', (
      tester,
    ) async {
      await tester.pumpWidget(
        zenHost(const ZenTextField(leadingIcon: Icons.person)),
      );
      final decoration = tester
          .widget<TextField>(find.byType(TextField))
          .decoration!;
      expect(decoration.enabledBorder!.borderSide.width, ZenSizes.border);
      expect(decoration.focusedBorder!.borderSide.width, ZenSizes.focusBorder);
    });
  });

  group('error', () {
    testWidgets('a pill gets a red inner border and keeps its green ring', (
      tester,
    ) async {
      await tester.pumpWidget(
        zenHost(const ZenRingedPill(error: true, child: Text('a'))),
      );
      final pill = find.byType(ZenRingedPill);
      final inner = _inner(tester, pill);
      expect((inner.border! as Border).top.color, colors.attention);
      final ring =
          tester
                  .widget<Container>(
                    find
                        .descendant(of: pill, matching: find.byType(Container))
                        .first,
                  )
                  .decoration!
              as BoxDecoration;
      expect(ring.color, colors.frame);
    });

    testWidgets('a text field shows what to fix under a red border', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        zenHost(
          const ZenTextField(
            leadingIcon: Icons.person,
            errorText: 'Use at most 20 characters.',
          ),
        ),
      );
      expect(find.text('Use at most 20 characters.'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      final decoration = tester
          .widget<TextField>(find.byType(TextField))
          .decoration!;
      expect(decoration.enabledBorder!.borderSide.color, colors.attention);
      expect(
        tester.getSemantics(find.text('Use at most 20 characters.')),
        isSemantics(label: 'Use at most 20 characters.', isLiveRegion: true),
      );
      handle.dispose();
    });
  });

  group('chip tap area', () {
    testWidgets('is 48 tall around the 45-tall pill, and all of it reacts', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        zenHost(ZenChip(label: '200 ml', onTap: () => taps++)),
      );
      final chip = tester.getRect(find.byType(ZenChip));
      expect(chip.height, ZenSizes.minTapTarget);
      expect(tester.getSize(find.byType(ZenRingedPill)).height, lessThan(48));

      await tester.tapAt(chip.topCenter + const Offset(0, 0.5));
      expect(taps, 1);
    });
  });

  testWidgets('the hint is ink at 70%', (tester) async {
    await tester.pumpWidget(
      zenHost(const ZenTextField(leadingIcon: Icons.person, hintText: 'Name')),
    );
    final decoration = tester
        .widget<TextField>(find.byType(TextField))
        .decoration!;
    expect(
      decoration.hintStyle!.color,
      colors.ink.withValues(alpha: ZenOpacity.hint),
    );
  });
}
