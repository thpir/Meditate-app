import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/ui/core/theme/app_colors.dart';

/// Small red dot in the top-right corner of [child] (usually an icon),
/// marking something that keeps running in the background, such as an alert
/// that is on. Only shown while [visible].
///
/// The dot sits inside the child's bounds, in the corner that icons leave
/// empty, so it doesn't cover the icon. [size] is the dot's diameter; keep it
/// small for that reason.
class NotificationBadge extends StatelessWidget {
  final Widget child;
  final bool visible;
  final double size;

  const NotificationBadge({
    required this.child,
    required this.visible,
    this.size = 6,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: visible,
      backgroundColor: AppColors.onError,
      smallSize: size,
      child: child,
    );
  }
}
