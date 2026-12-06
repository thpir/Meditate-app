import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../foundation/zen_motion.dart';
import '../foundation/zen_opacity.dart';
import '../foundation/zen_sizes.dart';
import '../theme/zen_theme.dart';

/// The signature circle: a light green ring around an inner circle with a
/// thin lavender border and the light gradient. See DESIGN.md › The
/// signature look.
///
/// The building block of every round component. When [selected], the inner
/// circle turns ink (navy), in [ZenMotion.stateChange]. With an [image], the
/// inner circle shows the image instead of the gradient. It also draws the
/// [pressed] and [focused] states; [ZenPressable] tells when they apply.
/// Neither changes the circle's size.
class ZenRingedCircle extends StatelessWidget {
  /// Creates a ringed circle of diameter [size].
  const ZenRingedCircle({
    required this.size,
    this.selected = false,
    this.image,
    this.innerPadding = EdgeInsets.zero,
    this.maxRingWidth = defaultMaxRingWidth,
    this.ringBasis,
    this.pressed = false,
    this.focused = false,
    this.child,
    super.key,
  });

  /// The ring is 4% of the diameter, but never wider than this.
  static const double defaultMaxRingWidth = 16;

  /// The diameter.
  final double size;

  /// Whether the inner circle is filled with ink, as a selected or active
  /// control.
  final bool selected;

  /// Shown inside the inner circle instead of the gradient (`BoxFit.contain`).
  final ImageProvider? image;

  /// Padding between the inner circle's border and [child].
  final EdgeInsetsGeometry innerPadding;

  /// The widest the ring may get.
  final double maxRingWidth;

  /// The size the ring width is computed from, when it differs from [size]
  /// (a component that is smaller than the space it was given). Defaults to
  /// [size].
  final double? ringBasis;

  /// Whether a finger is down on it: the inner circle darkens with ink at
  /// [ZenOpacity.pressedOverlay], fading in [ZenMotion.press].
  final bool pressed;

  /// Whether it has keyboard focus: the inner border is
  /// [ZenSizes.focusBorder] wide instead of [ZenSizes.border], and always
  /// canvas (lavender), so it also shows on a [selected] circle's ink fill.
  final bool focused;

  /// The content of the inner circle.
  final Widget? child;

  /// The ring width for a circle of diameter [size].
  static double ringWidth(
    double size, {
    double maxRingWidth = defaultMaxRingWidth,
  }) => math.min(size * 0.04, maxRingWidth);

  @override
  Widget build(BuildContext context) {
    final colors = ZenTheme.of(context).colors;
    final ring = ringWidth(ringBasis ?? size, maxRingWidth: maxRingWidth);
    final borderColor = selected ? colors.ink : colors.canvas;
    final focusColor = colors.canvas;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring),
      decoration: BoxDecoration(shape: BoxShape.circle, color: colors.frame),
      child: AnimatedContainer(
        duration: ZenMotion.stateChange,
        // Drawn over the edge, so the focus border doesn't move the content.
        foregroundDecoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: focused ? focusColor : focusColor.withValues(alpha: 0),
            width: ZenSizes.focusBorder,
          ),
        ),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: ZenSizes.border),
          color: selected ? colors.ink : null,
          gradient: selected || image != null ? null : colors.circleGradient,
          image: image == null
              ? null
              : DecorationImage(image: image!, fit: BoxFit.contain),
        ),
        child: AnimatedContainer(
          duration: ZenMotion.press,
          padding: innerPadding,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.ink.withValues(
              alpha: pressed ? ZenOpacity.pressedOverlay : 0,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
