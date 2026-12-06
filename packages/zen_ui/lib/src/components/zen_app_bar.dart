import 'package:material_ui/material_ui.dart';

import '../theme/zen_theme.dart';
import 'zen_icon_button.dart';

/// The app bar of every screen: flat on the canvas, with the [title] in the
/// title role and a [ZenBackButton] at the start.
///
/// Put shortcuts in [actions], as [ZenIconButton]s. A screen without a way
/// back (the first screen) sets [showBack] to false, or gives its own
/// [leading] widget, such as a menu.
class ZenAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates an app bar.
  const ZenAppBar({
    this.title,
    this.leading,
    this.actions,
    this.showBack = true,
    super.key,
  });

  /// The screen title, in sentence case.
  final String? title;

  /// Replaces the back button, such as a menu button.
  final Widget? leading;

  /// The widgets at the end, usually [ZenIconButton]s.
  final List<Widget>? actions;

  /// Whether to show a [ZenBackButton] when there's no [leading].
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    return AppBar(
      backgroundColor: zen.colors.canvas,
      foregroundColor: zen.colors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      leading: leading ?? (showBack ? const ZenBackButton() : null),
      title: title == null ? null : Text(title!, style: zen.typography.title),
      actions: actions,
    );
  }
}
