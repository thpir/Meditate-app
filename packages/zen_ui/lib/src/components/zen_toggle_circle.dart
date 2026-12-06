import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../foundation/zen_motion.dart';
import '../theme/zen_theme.dart';
import 'zen_pressable.dart';
import 'zen_ringed_circle.dart';

/// A large round on/off switch: an [icon] above a [label] inside the
/// signature circle. Use it for the main on/off of a feature screen.
///
/// When off, the inner circle has the light gradient and ink content. When
/// [active], it turns ink with light content, in [ZenMotion.stateChange].
/// It's announced as a toggle button with [semanticLabel] and its state. The
/// content scales down to fit small sizes.
class ZenToggleCircle extends StatelessWidget {
  /// Creates a toggle of diameter [size].
  const ZenToggleCircle({
    required this.size,
    required this.active,
    required this.icon,
    required this.label,
    this.onTap,
    this.semanticLabel,
    this.enabled = true,
    super.key,
  });

  /// The diameter.
  final double size;

  /// Whether it's on.
  final bool active;

  /// The icon above the label.
  final IconData icon;

  /// The state, shown under the icon, such as "On".
  final String label;

  /// Called when the toggle is tapped.
  final VoidCallback? onTap;

  /// Read by screen readers instead of [label]: what the toggle turns on or
  /// off, such as the screen title.
  final String? semanticLabel;

  /// Whether it can be used. When false, it's drawn at 40% opacity and
  /// doesn't react.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    final content = active ? zen.colors.onInk : zen.colors.ink;
    return ZenPressable(
      onTap: onTap,
      enabled: enabled,
      toggled: active,
      semanticLabel: semanticLabel ?? label,
      excludeSemantics: true,
      builder: (context, states) => ZenRingedCircle(
        size: size,
        selected: active,
        pressed: states.pressed,
        focused: states.focused,
        innerPadding: EdgeInsets.all(size * 0.15),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: content, size: math.max(size * 0.25, 24)),
              SizedBox(height: size * 0.02),
              AnimatedDefaultTextStyle(
                duration: ZenMotion.stateChange,
                style: zen.typography.chip.copyWith(
                  color: content,
                  fontSize: math.max(size * 0.09, 14),
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
