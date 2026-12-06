import 'package:material_ui/material_ui.dart';

import '../foundation/zen_motion.dart';
import '../foundation/zen_sizes.dart';
import '../foundation/zen_spacing.dart';
import '../theme/zen_theme.dart';
import 'zen_pressable.dart';
import 'zen_ringed_pill.dart';

/// A compact pill that can be selected, for one choice out of a few short
/// options that all fit on screen.
///
/// Put the chips in a centred `Wrap` with [ZenSpacing.chipGap] as `spacing`
/// and [ZenSpacing.chipRunSpacing] as `runSpacing`. When [selected], the
/// inner pill turns ink with light text, in [ZenMotion.stateChange]. The pill
/// is 45 tall, centred in a tap area of [ZenSizes.minTapTarget]. It's
/// announced as a button with its selected state.
class ZenChip extends StatelessWidget {
  /// Creates a chip showing [label].
  const ZenChip({
    required this.label,
    this.selected = false,
    this.onTap,
    this.enabled = true,
    super.key,
  });

  /// The option, such as "200 ml".
  final String label;

  /// Whether this option is the chosen one.
  final bool selected;

  /// Called when the chip is tapped.
  final VoidCallback? onTap;

  /// Whether it can be used. When false, it's drawn at 40% opacity and
  /// doesn't react.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    return ZenPressable(
      onTap: onTap,
      enabled: enabled,
      selected: selected,
      builder: (context, states) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: ZenSizes.minTapTarget),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: ZenRingedPill(
            compact: true,
            selected: selected,
            pressed: states.pressed,
            focused: states.focused,
            padding: const EdgeInsets.symmetric(
              horizontal: ZenSpacing.s16,
              vertical: ZenSpacing.s8,
            ),
            child: AnimatedDefaultTextStyle(
              duration: ZenMotion.stateChange,
              style: zen.typography.chip.copyWith(
                color: selected ? zen.colors.onInk : zen.colors.ink,
              ),
              child: Text(label),
            ),
          ),
        ),
      ),
    );
  }
}
