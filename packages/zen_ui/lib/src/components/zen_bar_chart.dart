import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../foundation/zen_motion.dart';
import '../foundation/zen_sizes.dart';
import '../foundation/zen_spacing.dart';
import '../theme/zen_theme.dart';
import 'zen_ringed_pill.dart';

/// A bar chart with a bar per value, such as the minutes meditated on each
/// day of a week.
///
/// Each bar is a [ZenRingedPill] with the compact ring, sunk a whole width
/// below the baseline and clipped there: its top is round and its bottom
/// stands square on the baseline. The bar at [highlightedIndex] is in the
/// selected look (ink). A bar with a value is at least [minBarHeightFactor]
/// times its width high, so a short one still shows the top of its dome; a
/// bar of 0 draws nothing.
///
/// The axis has whole, round steps (1, 2, 5, 10, 20, 50 …): the smallest
/// that reaches the highest value in at most [maxTicks] gridlines, drawn
/// [ZenSizes.border] wide in frame, without a label at 0. Every text is in
/// the caption role. When a label doesn't fit its slot, all [labels] shrink
/// to the size the widest one needs, so they keep one size; the
/// [valueLabels] do the same. A chart without values shows only the
/// baseline and the labels.
///
/// The bars rise from the baseline when they first appear and move to a new
/// height in [ZenMotion.valueChange] with [ZenMotion.rise]; with animations
/// turned off, they jump.
///
/// It fills the width it is given, and the height when that is bounded
/// ([defaultHeight] otherwise). Give it display-ready texts: it never
/// formats a value itself.
class ZenBarChart extends StatelessWidget {
  /// Creates a bar chart with a bar per entry of [values]. [labels], and
  /// [valueLabels] and [semanticLabels] when given, have an entry per bar.
  const ZenBarChart({
    required this.values,
    required this.labels,
    this.valueLabels,
    this.semanticLabels,
    this.highlightedIndex,
    this.axisLabel,
    super.key,
  });

  /// The widest a bar gets.
  static const double maxBarWidth = 40;

  /// The part of its slot a bar takes, up to [maxBarWidth].
  static const barWidthFactor = 0.6;

  /// The lowest a bar with a value gets, as a part of its width: half the
  /// radius of its round top.
  static const minBarHeightFactor = 0.25;

  /// The most gridlines above the baseline.
  static const maxTicks = 5;

  /// The height of the chart when its parent doesn't limit it.
  static const double defaultHeight = 240;

  /// The value of each bar, 0 or more, in the order they are drawn from left
  /// to right.
  final List<double> values;

  /// The text under each bar, such as the day: "Mon".
  final List<String> labels;

  /// The text above each bar, such as its value: "15". An empty string
  /// shows nothing. Without it, no texts are shown above the bars.
  final List<String>? valueLabels;

  /// What a screen reader reads for each bar instead of its texts, such as
  /// "Monday 30 November: 15 minutes".
  final List<String>? semanticLabels;

  /// The bar drawn in the selected look (ink), such as today. Null
  /// highlights none.
  final int? highlightedIndex;

  /// The text above the axis, such as the unit: "min". Left out while there
  /// is no value above 0.
  final String? axisLabel;

  /// The smallest whole, round step (1, 2, 5, 10, 20, 50 …) that reaches
  /// [maxValue] in at most [maxTicks] steps.
  static int _niceStep(double maxValue) {
    for (var magnitude = 1; ; magnitude *= 10) {
      for (final factor in const [1, 2, 5]) {
        final step = factor * magnitude;
        if ((maxValue / step).ceil() <= maxTicks) {
          return step;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    assert(values.isNotEmpty, 'A ZenBarChart needs at least one value.');
    assert(labels.length == values.length, 'Give a label per value.');
    assert(
      valueLabels == null || valueLabels!.length == values.length,
      'Give a value label per value.',
    );
    assert(
      semanticLabels == null || semanticLabels!.length == values.length,
      'Give a semantic label per value.',
    );

    final zen = ZenTheme.of(context);
    // The same style a Text gets: the role merged into the default style.
    final caption = DefaultTextStyle.of(context).style
        .merge(zen.typography.caption);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final animate = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    final maxValue = values.fold(0.0, math.max);
    final step = maxValue > 0 ? _niceStep(maxValue) : 0;
    final tickCount = step > 0 ? (maxValue / step).ceil() : 0;
    final ticks = [for (var i = 1; i <= tickCount; i++) i * step];
    final axisMax = (tickCount * step).toDouble();
    // An empty chart has no axis: only the baseline and the labels.
    final axisLabel = ticks.isEmpty ? null : this.axisLabel;

    Size measure(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: caption),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      final size = painter.size;
      painter.dispose();
      return size;
    }

    final lineHeight = measure('0').height;
    final axisWidth = ticks.isEmpty
        ? 0.0
        : ticks.map((t) => measure('$t').width).reduce(math.max) +
              ZenSpacing.s8;
    final labelWidths = [for (final label in labels) measure(label).width];
    final valueWidths = [
      for (final value in valueLabels ?? const <String>[])
        if (value.isNotEmpty) measure(value).width,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : defaultHeight;
        final slotWidth = (width - axisWidth) / values.length;
        final barWidth = math.min(slotWidth * barWidthFactor, maxBarWidth);

        // A group of labels shrinks together, as far as its widest label
        // needs to fit its slot, so all labels of a group keep one size.
        double groupScale(List<double> widths) => widths.fold(
          1.0,
          (scale, w) => w > 0 ? math.min(scale, slotWidth / w) : scale,
        );
        final labelScale = groupScale(labelWidths);
        final valueScale = groupScale(valueWidths);

        // A box `scale` lines high makes FittedBox scale the text by exactly
        // `scale`: the slot is wide enough for that, by groupScale.
        Widget groupLabel(String text, double scale) => SizedBox(
          width: slotWidth,
          height: lineHeight * scale,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text, style: caption, maxLines: 1, softWrap: false),
          ),
        );

        final axisBand = axisLabel == null ? 0.0 : lineHeight + ZenSpacing.s4;
        final valueBand = lineHeight * valueScale + ZenSpacing.s4;
        final labelBand = ZenSpacing.s8 + lineHeight * labelScale;
        final plotTop = axisBand + valueBand;
        final baseline = math.max(plotTop, height - labelBand);
        final plotHeight = baseline - plotTop;

        double yFor(double value) => baseline - plotHeight * value / axisMax;
        double barHeight(double value) => value <= 0
            ? 0
            : math.min(
                math.max(
                  plotHeight * value / axisMax,
                  barWidth * minBarHeightFactor,
                ),
                plotHeight,
              );

        return SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (axisLabel case final label?)
                Positioned(
                  left: 0,
                  top: 0,
                  child: ExcludeSemantics(
                    child: Text(label, style: caption, maxLines: 1),
                  ),
                ),
              for (final tick in ticks) ...[
                Positioned(
                  left: axisWidth,
                  right: 0,
                  top: yFor(tick.toDouble()),
                  height: ZenSizes.border,
                  child: ColoredBox(color: zen.colors.frame),
                ),
                Positioned(
                  left: 0,
                  width: axisWidth - ZenSpacing.s8,
                  top: yFor(tick.toDouble()) - lineHeight / 2,
                  child: ExcludeSemantics(
                    child: Text(
                      '$tick',
                      style: caption,
                      textAlign: TextAlign.right,
                      softWrap: false,
                    ),
                  ),
                ),
              ],
              // The baseline.
              Positioned(
                left: axisWidth,
                right: 0,
                top: baseline,
                height: ZenSizes.border,
                child: ColoredBox(color: zen.colors.frame),
              ),
              for (var i = 0; i < values.length; i++)
                Positioned(
                  left: axisWidth + i * slotWidth,
                  width: slotWidth,
                  top: axisBand,
                  bottom: 0,
                  child: Semantics(
                    container: true,
                    label: semanticLabels?[i],
                    excludeSemantics: semanticLabels != null,
                    child: Column(
                      children: [
                        Expanded(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: barHeight(values[i])),
                            duration: animate
                                ? ZenMotion.valueChange
                                : Duration.zero,
                            curve: ZenMotion.rise,
                            builder: (context, height, _) => Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (valueLabels?[i] case final value?
                                    when value.isNotEmpty) ...[
                                  groupLabel(value, valueScale),
                                  const SizedBox(height: ZenSpacing.s4),
                                ],
                                if (height > 0)
                                  _Bar(
                                    width: barWidth,
                                    height: height,
                                    selected: i == highlightedIndex,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: ZenSpacing.s8),
                        groupLabel(labels[i], labelScale),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// One bar: a compact [ZenRingedPill] sunk a whole [width] below the
/// baseline and clipped there, so its top is round and its bottom square.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.width,
    required this.height,
    required this.selected,
  });

  final double width;
  final double height;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          // At least as tall as wide, so the top stays a half circle.
          minHeight: height + width,
          maxHeight: height + width,
          child: ZenRingedPill(
            compact: true,
            selected: selected,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
