import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

import '../helpers.dart';

void main() {
  group('ZenRoundButton', () {
    testWidgets('the whole circle is tappable, not only the icon', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        zenHost(
          ZenRoundButton(
            size: 80,
            icon: Icons.add_rounded,
            semanticLabel: 'Add 200 ml',
            onTap: () => taps++,
          ),
        ),
      );
      final rect = tester.getRect(find.byType(ZenRoundButton));
      // Inside the circle, well away from the 32 px icon in the middle.
      await tester.tapAt(rect.center + const Offset(0, 30));
      expect(taps, 1);
    });

    testWidgets('is announced as a button with its label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        zenHost(
          ZenRoundButton(
            size: 80,
            icon: Icons.add_rounded,
            semanticLabel: 'Add 200 ml',
            onTap: () {},
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(ZenRoundButton)),
        isSemantics(label: 'Add 200 ml', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('is at most 120 across, with an icon of at most 40', (
      tester,
    ) async {
      for (final (size, diameter, iconSize) in [
        (80.0, 80.0, 32.0),
        (200.0, 120.0, 40.0),
      ]) {
        await tester.pumpWidget(
          zenHost(
            ZenRoundButton(
              size: size,
              icon: Icons.play_arrow_rounded,
              semanticLabel: 'Start',
            ),
          ),
        );
        expect(
          tester.getSize(find.byType(ZenRingedCircle)),
          Size(diameter, diameter),
        );
        expect(tester.widget<Icon>(find.byType(Icon)).size, iconSize);
      }
    });
  });

  group('ZenChip', () {
    testWidgets('calls onTap and announces its selected state', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        zenHost(ZenChip(label: '200 ml', selected: true, onTap: () => taps++)),
      );
      await tester.tap(find.text('200 ml'));
      expect(taps, 1);
      expect(
        tester.getSemantics(find.byType(ZenChip)),
        isSemantics(
          label: '200 ml',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('ZenTimeField', () {
    testWidgets('is read as one button, caption then value', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        zenHost(
          SizedBox(
            width: 200,
            child: ZenTimeField(
              leadingIcon: Icons.wb_sunny_outlined,
              caption: 'From',
              value: '08:00',
              onTap: () => taps++,
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(ZenTimeField)),
        isSemantics(label: 'From 08:00', isButton: true, hasTapAction: true),
      );
      await tester.tap(find.byType(ZenTimeField));
      expect(taps, 1);
      handle.dispose();
    });
  });

  group('ZenDropdown', () {
    testWidgets('reports the chosen value with its type', (tester) async {
      int? chosen;
      await tester.pumpWidget(
        zenHost(
          ZenDropdown<int>(
            entries: const [
              DropdownMenuEntry(value: 5, label: '5 minutes'),
              DropdownMenuEntry(value: 10, label: '10 minutes'),
            ],
            initialSelection: 5,
            leadingIcon: Icons.timer_outlined,
            onSelected: (value) => chosen = value,
          ),
        ),
      );
      await tester.tap(find.byType(DropdownMenu<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10 minutes').last);
      await tester.pumpAndSettle();
      expect(chosen, 10);
    });
  });

  group('ZenAvatar', () {
    testWidgets('is a plain picture without onTap', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        zenHost(ZenAvatar(size: 160, image: transparentImage)),
      );
      expect(find.byType(ZenSelectedBadge), findsNothing);
      expect(find.byType(GestureDetector), findsNothing);
      handle.dispose();
    });

    testWidgets('in a picker, is a button with its name and selected state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        zenHost(
          ZenAvatar(
            size: 160,
            image: transparentImage,
            selected: true,
            semanticLabel: 'Luna',
            onTap: () => taps++,
          ),
        ),
      );
      expect(find.byType(ZenSelectedBadge), findsOneWidget);
      expect(tester.getSize(find.byType(ZenSelectedBadge)), const Size(40, 40));
      expect(
        tester.getSemantics(find.byType(ZenAvatar)),
        isSemantics(
          label: 'Luna',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      // A corner of the square, outside the circle, still counts.
      await tester.tapAt(
        tester.getRect(find.byType(ZenAvatar)).topLeft + const Offset(4, 4),
      );
      expect(taps, 1);
      handle.dispose();
    });
  });

  group('ZenProgressRing', () {
    testWidgets('is at most 300 across and shows the progress', (tester) async {
      await tester.pumpWidget(
        zenHost(
          const ZenProgressRing(
            size: 400,
            progress: 0.25,
            child: Text('00:12'),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(ZenProgressRing)),
        const Size(300, 300),
      );
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .value,
        0.25,
      );
      expect(find.text('00:12'), findsOneWidget);
    });
  });
}
