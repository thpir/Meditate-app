import 'package:material_ui/material_ui.dart';

import '../foundation/zen_spacing.dart';
import '../theme/zen_theme.dart';
import 'zen_pressable.dart';
import 'zen_ringed_pill.dart';

/// A tappable pill that shows a time under a small caption, with a leading
/// icon.
///
/// It only displays [value]: the screen opens a time picker from [onTap]
/// and passes the result to its view model. It's read as one button,
/// "[caption] [value]", such as "From 08:00".
class ZenTimeField extends StatelessWidget {
  /// Creates a time field.
  const ZenTimeField({
    required this.leadingIcon,
    required this.caption,
    required this.value,
    this.onTap,
    this.enabled = true,
    super.key,
  });

  /// The icon at the start.
  final IconData leadingIcon;

  /// The small label above the time, such as "From".
  final String caption;

  /// The time, display-ready (`HH:mm`).
  final String value;

  /// Called when the field is tapped: open the time picker here.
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
      semanticLabel: '$caption $value',
      excludeSemantics: true,
      builder: (context, states) => ZenRingedPill(
        pressed: states.pressed,
        focused: states.focused,
        padding: const EdgeInsets.symmetric(
          horizontal: ZenSpacing.s16,
          vertical: ZenSpacing.s8,
        ),
        child: Row(
          children: [
            Icon(leadingIcon, color: zen.colors.ink),
            const SizedBox(width: ZenSpacing.s12),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(caption, style: zen.typography.caption),
                  Text(value, style: zen.typography.value),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
