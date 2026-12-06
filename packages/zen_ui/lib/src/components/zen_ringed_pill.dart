import 'package:material_ui/material_ui.dart';

import '../foundation/zen_motion.dart';
import '../foundation/zen_opacity.dart';
import '../foundation/zen_radii.dart';
import '../foundation/zen_sizes.dart';
import '../foundation/zen_spacing.dart';
import '../theme/zen_theme.dart';

/// The signature pill: a light green outer pill around an inner pill with a
/// thin lavender border and the light gradient. See DESIGN.md › The
/// signature look.
///
/// The building block of every pill-shaped component. When [selected], the
/// inner pill turns ink (navy), in [ZenMotion.stateChange]. It also draws the
/// [pressed], [focused] and [error] states; [ZenPressable] tells when the
/// first two apply. None of them changes the pill's size.
class ZenRingedPill extends StatelessWidget {
  /// Creates a ringed pill around [child].
  const ZenRingedPill({
    required this.child,
    this.compact = false,
    this.selected = false,
    this.bordered = true,
    this.pressed = false,
    this.focused = false,
    this.error = false,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// The width of the outer ring of a pill.
  static const double ringWidth = 5;

  /// The content of the inner pill.
  final Widget child;

  /// A thinner ring ([ZenSpacing.s4] instead of [ringWidth]), for small
  /// pills such as chips.
  final bool compact;

  /// Whether the inner pill is filled with ink, as a selected control.
  final bool selected;

  /// Whether the inner pill draws its border. Turn it off for a Material
  /// input that draws the same border itself (an outlined text field).
  final bool bordered;

  /// Whether a finger is down on it: the inner pill darkens with ink at
  /// [ZenOpacity.pressedOverlay], fading in [ZenMotion.press].
  final bool pressed;

  /// Whether it has keyboard focus: the inner border is
  /// [ZenSizes.focusBorder] wide instead of [ZenSizes.border], and canvas
  /// (lavender), so it also shows on a [selected] pill's ink fill. In
  /// [error] it stays attention (red).
  final bool focused;

  /// Whether its value has a problem: the inner border turns attention
  /// (red). The outer ring stays light green.
  final bool error;

  /// Padding between the inner pill's border and [child].
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = ZenTheme.of(context).colors;
    final borderColor = error
        ? colors.attention
        : selected
        ? colors.ink
        : colors.canvas;
    final focusColor = error ? colors.attention : colors.canvas;
    return Container(
      padding: EdgeInsets.all(compact ? ZenSpacing.s4 : ringWidth),
      decoration: BoxDecoration(
        color: colors.frame,
        borderRadius: ZenRadii.pillOuter,
      ),
      child: AnimatedContainer(
        duration: ZenMotion.stateChange,
        // Drawn over the edge, so the focus border doesn't move the content.
        foregroundDecoration: bordered
            ? BoxDecoration(
                borderRadius: ZenRadii.pillInner,
                border: Border.all(
                  color: focused ? focusColor : focusColor.withValues(alpha: 0),
                  width: ZenSizes.focusBorder,
                ),
              )
            : null,
        decoration: BoxDecoration(
          borderRadius: ZenRadii.pillInner,
          border: bordered
              ? Border.all(color: borderColor, width: ZenSizes.border)
              : null,
          color: selected ? colors.ink : null,
          gradient: selected ? null : colors.pillGradient,
        ),
        child: AnimatedContainer(
          duration: ZenMotion.press,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: ZenRadii.pillInner,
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
