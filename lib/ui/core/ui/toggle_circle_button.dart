import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/ui/core/theme/app_colors.dart';

/// A large round on/off button in the app's signature look: a light green
/// outer ring (like [AvatarView]) around an inner circle with a thin border
/// and an [icon] above a [label].
///
/// When off, the inner circle has the light gradient and navy content. When
/// [active], it turns navy with light content, like a selected
/// [SelectableChip]. [size] is the button's diameter.
class ToggleCircleButton extends StatelessWidget {
  final double size;
  final bool active;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// Read by screen readers instead of [label], e.g. what the button turns
  /// on or off.
  final String? semanticLabel;

  const ToggleCircleButton({
    required this.size,
    required this.active,
    required this.icon,
    required this.label,
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  static const _animationDuration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final ringPadding = min(size * 0.04, 16.0);
    final contentColor = active ? AppColors.quaternary : AppColors.onPrimary;
    return Semantics(
      button: true,
      toggled: active,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(ringPadding),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.tertiary,
          ),
          child: AnimatedContainer(
            duration: _animationDuration,
            padding: EdgeInsets.all(size * 0.15),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? AppColors.onPrimary : AppColors.primary,
                width: 1,
              ),
              color: active ? AppColors.onPrimary : null,
              gradient:
                  active
                      ? null
                      : const LinearGradient(
                        colors: [
                          AppColors.quaternary,
                          AppColors.tertiary,
                          AppColors.primary,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
            ),
            // Scales the content down when the button is small.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: contentColor, size: max(size * 0.25, 24)),
                  SizedBox(height: size * 0.02),
                  AnimatedDefaultTextStyle(
                    duration: _animationDuration,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      color: contentColor,
                      fontSize: max(size * 0.09, 14),
                      fontWeight: FontWeight.bold,
                    ),
                    child: Text(label),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
