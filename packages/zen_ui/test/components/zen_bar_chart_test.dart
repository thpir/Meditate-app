import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

import '../helpers.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// A chart of [values], one per day, in a box of [width] × 240.
Widget _chart(
  List<double> values, {
  double width = 350,
  List<String>? valueLabels,
  List<String>? semanticLabels,
  int? highlightedIndex,
  bool disableAnimations = true,
}) => zenHost(
  Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(disableAnimations: disableAnimations),
      child: SizedBox(
        width: width,
        height: 240,
        child: ZenBarChart(
          values: values,
          labels: _days.sublist(0, values.length),
          valueLabels: valueLabels,
          semanticLabels: semanticLabels,
          highlightedIndex: highlightedIndex,
          axisLabel: 'min',
        ),
      ),
    ),
  ),
);

/// The visible part of every bar, from left to right.
List<Rect> _bars(WidgetTester tester) =>
    tester
        .elementList(
          find.descendant(
            of: find.byType(ZenBarChart),
            matching: find.byType(ClipRect),
          ),
        )
        .map(
          (element) =>
              tester.getRect(find.byElementPredicate((e) => e == element)),
        )
        .toList()
      ..sort((a, b) => a.left.compareTo(b.left));

void main() {
  group('ZenBarChart', () {
    testWidgets('bars are as high as their value on the axis', (tester) async {
      await tester.pumpWidget(_chart([10, 20, 5]));

      final bars = _bars(tester);
      expect(bars, hasLength(3));
      // The axis runs to 20 in steps of 5.
      expect(bars[0].height, moreOrLessEquals(bars[1].height / 2));
      expect(bars[2].height, moreOrLessEquals(bars[1].height / 4));
    });

    testWidgets('the axis has round steps, at most 5, without 0', (
      tester,
    ) async {
      await tester.pumpWidget(_chart([12, 3]));
      for (final tick in ['5', '10', '15']) {
        expect(find.text(tick), findsOneWidget);
      }
      expect(find.text('0'), findsNothing);
      expect(find.text('20'), findsNothing);

      await tester.pumpWidget(_chart([90, 3]));
      for (final tick in ['20', '40', '60', '80', '100']) {
        expect(find.text(tick), findsOneWidget);
      }
      expect(find.text('min'), findsOneWidget);
    });

    testWidgets('bars stand square on one baseline', (tester) async {
      await tester.pumpWidget(_chart([10, 20, 5]));

      final bars = _bars(tester);
      expect(bars.map((bar) => bar.bottom).toSet(), hasLength(1));
      // The pill reaches a whole bar width below the baseline, where it is
      // clipped, so its round bottom is never seen.
      final pill = tester.getRect(find.byType(ZenRingedPill).first);
      expect(pill.top, bars[0].top);
      expect(pill.height, moreOrLessEquals(bars[0].height + bars[0].width));
    });

    testWidgets('a short bar is at least a quarter of its width high', (
      tester,
    ) async {
      await tester.pumpWidget(_chart([1, 90]));

      final bars = _bars(tester);
      expect(
        bars[0].height,
        moreOrLessEquals(bars[0].width * ZenBarChart.minBarHeightFactor),
      );
    });

    testWidgets('bars are 60% of their slot, at most 40 wide', (tester) async {
      await tester.pumpWidget(_chart([5, 5, 5, 5, 5, 5, 5], width: 1000));
      expect(_bars(tester).first.width, ZenBarChart.maxBarWidth);

      await tester.pumpWidget(_chart([5, 5, 5, 5, 5, 5, 5], width: 200));
      final bars = _bars(tester);
      final slot = bars[1].left - bars[0].left;
      expect(bars[0].width, moreOrLessEquals(slot * 0.6));
    });

    testWidgets('a bar of 0 draws nothing, and an empty chart no axis', (
      tester,
    ) async {
      await tester.pumpWidget(_chart([0, 5, 0]));
      expect(find.byType(ZenRingedPill), findsOneWidget);

      await tester.pumpWidget(_chart([0, 0, 0]));
      expect(find.byType(ZenRingedPill), findsNothing);
      expect(find.text('min'), findsNothing);
      for (final day in _days.take(3)) {
        expect(find.text(day), findsOneWidget);
      }
    });

    testWidgets('the highlighted bar is selected (ink)', (tester) async {
      await tester.pumpWidget(_chart([10, 20, 5], highlightedIndex: 1));

      final pills = tester
          .widgetList<ZenRingedPill>(find.byType(ZenRingedPill))
          .toList();
      expect([for (final pill in pills) pill.selected], [false, true, false]);
      expect(pills.every((pill) => pill.compact), isTrue);
    });

    testWidgets('labels that don\'t fit all shrink to one size', (
      tester,
    ) async {
      final values = <double>[5, 1, 0, 120, 45, 0, 10];
      final valueLabels = ['5', '1', '', '120', '45', '', '10'];
      await tester.pumpWidget(
        _chart(values, width: 1000, valueLabels: valueLabels),
      );
      final fullHeight = tester.getRect(find.text('Mon')).height;

      await tester.pumpWidget(
        _chart(values, width: 160, valueLabels: valueLabels),
      );
      final slot = _bars(tester)[1].left - _bars(tester)[0].left;
      final days = [for (final day in _days) tester.getRect(find.text(day))];
      expect(days.first.height, lessThan(fullHeight));
      for (final day in days) {
        expect(day.height, moreOrLessEquals(days.first.height));
        expect(day.width, lessThanOrEqualTo(slot + 0.01));
      }
      final shown = [
        for (final value in valueLabels)
          if (value.isNotEmpty) tester.getRect(find.text(value)),
      ];
      for (final value in shown) {
        expect(value.height, moreOrLessEquals(shown.first.height));
      }
      expect(tester.getRect(find.text('120')).width, lessThanOrEqualTo(slot));
    });

    testWidgets('each bar is one screen-reader item with its label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _chart(
          [15, 0],
          valueLabels: ['15', ''],
          semanticLabels: ['Monday: 15 minutes', 'Tuesday: 0 minutes'],
        ),
      );

      expect(find.bySemanticsLabel('Monday: 15 minutes'), findsOneWidget);
      expect(find.bySemanticsLabel('Tuesday: 0 minutes'), findsOneWidget);
      // The texts of a bar and the axis aren't read on their own.
      expect(find.bySemanticsLabel('15'), findsNothing);
      expect(find.bySemanticsLabel('Mon'), findsNothing);
      expect(find.bySemanticsLabel('min'), findsNothing);
      handle.dispose();
    });

    testWidgets('bars rise from the baseline, or jump without animations', (
      tester,
    ) async {
      await tester.pumpWidget(_chart([10, 20], disableAnimations: false));
      expect(find.byType(ZenRingedPill), findsNothing);
      await tester.pump(ZenMotion.valueChange ~/ 2);
      final halfway = _bars(tester)[1].height;
      await tester.pumpAndSettle();
      expect(_bars(tester)[1].height, greaterThan(halfway));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_chart([10, 20]));
      expect(
        _bars(tester)[1].height,
        moreOrLessEquals(2 * _bars(tester)[0].height),
      );
    });
  });
}
