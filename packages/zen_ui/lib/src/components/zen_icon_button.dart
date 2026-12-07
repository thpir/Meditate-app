import 'package:material_ui/material_ui.dart';

import '../foundation/zen_opacity.dart';
import '../theme/zen_theme.dart';
import 'zen_badge.dart';

/// An ink icon button with a required [tooltip], for app bar navigation
/// and shortcuts. With [badgeVisible], a [ZenBadge] marks that the feature
/// behind it keeps running in the background: say so in the [tooltip] too.
///
/// Without [onPressed] it is disabled: drawn at [ZenOpacity.disabled], not
/// tappable, and announced as disabled.
class ZenIconButton extends StatelessWidget {
  /// Creates an icon button.
  const ZenIconButton({
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.badgeVisible = false,
    super.key,
  });

  /// The icon.
  final IconData icon;

  /// Shown on long press and read by screen readers, such as
  /// "Water intake (water alert on)".
  final String tooltip;

  /// Called when the button is pressed. Null disables the button.
  final VoidCallback? onPressed;

  /// Whether the badge dot is shown.
  final bool badgeVisible;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? ZenOpacity.disabled : 1,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: ZenBadge(
          visible: badgeVisible,
          child: Icon(icon, color: ZenTheme.of(context).colors.ink),
        ),
      ),
    );
  }
}

/// The back arrow at the start of an app bar. Returns to the previous
/// screen, unless [onPressed] is given. Its tooltip is the platform's "Back".
class ZenBackButton extends StatelessWidget {
  /// Creates a back button.
  const ZenBackButton({this.onPressed, super.key});

  /// Called instead of returning to the previous screen.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded),
      color: ZenTheme.of(context).colors.ink,
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}
