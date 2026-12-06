import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/zen_theme.dart';
import 'zen_pressable.dart';
import 'zen_ringed_circle.dart';

/// A round action button: an ink icon inside the signature circle, such as
/// start, add or remove.
///
/// The whole circle is tappable, and it's announced as a button with
/// [semanticLabel]. It's at most [maxSize] across: give it the space you
/// have as [size]. Its ring grows with [size] up to [maxRingWidth], and the
/// icon is 40% of [size], at most [maxIconSize].
class ZenRoundButton extends StatelessWidget {
  /// Creates a round button with [icon].
  const ZenRoundButton({
    required this.size,
    required this.icon,
    required this.semanticLabel,
    this.onTap,
    this.enabled = true,
    super.key,
  });

  /// The largest diameter.
  static const double maxSize = 120;

  /// The widest the ring gets.
  static const double maxRingWidth = 8;

  /// The largest icon.
  static const double maxIconSize = 40;

  /// The space for the button. The button is `min(size, maxSize)` across.
  final double size;

  /// The icon in the middle.
  final IconData icon;

  /// What a screen reader announces, such as "Add 200 ml".
  final String semanticLabel;

  /// Called when the button is tapped.
  final VoidCallback? onTap;

  /// Whether it can be used. When false, it's drawn at 40% opacity and
  /// doesn't react.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = ZenTheme.of(context).colors;
    return ZenPressable(
      onTap: onTap,
      enabled: enabled,
      semanticLabel: semanticLabel,
      excludeSemantics: true,
      builder: (context, states) => ZenRingedCircle(
        size: math.min(size, maxSize),
        ringBasis: size,
        maxRingWidth: maxRingWidth,
        pressed: states.pressed,
        focused: states.focused,
        child: Center(
          child: Icon(
            icon,
            color: colors.ink,
            size: math.min(size * 0.4, maxIconSize),
          ),
        ),
      ),
    );
  }
}
