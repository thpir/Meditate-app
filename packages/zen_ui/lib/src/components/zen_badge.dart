import 'package:material_ui/material_ui.dart';

import '../foundation/zen_sizes.dart';
import '../theme/zen_theme.dart';

/// A small red dot inside the top-right corner of [child] (usually an
/// icon), where icons leave space, so it doesn't cover the icon. It marks
/// something that keeps running in the background, such as an alert that is
/// on. Only shown while [visible].
///
/// The dot isn't announced: the button around it must say the same in its
/// tooltip, such as "Stand-up alert (on)". [ZenIconButton] wraps this.
class ZenBadge extends StatelessWidget {
  /// Creates a badge on [child].
  const ZenBadge({
    required this.child,
    required this.visible,
    this.size = ZenSizes.badgeDot,
    super.key,
  });

  /// What the dot sits on.
  final Widget child;

  /// Whether the dot is shown.
  final bool visible;

  /// The dot's diameter. Keep it small, so it doesn't cover the icon.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: visible,
      backgroundColor: ZenTheme.of(context).colors.attention,
      smallSize: size,
      child: child,
    );
  }
}
