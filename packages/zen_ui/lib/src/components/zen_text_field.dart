import 'package:material_ui/material_ui.dart';

import '../foundation/zen_opacity.dart';
import '../foundation/zen_radii.dart';
import '../foundation/zen_sizes.dart';
import '../foundation/zen_spacing.dart';
import '../theme/zen_theme.dart';
import 'zen_ringed_pill.dart';

/// A text field in the signature pill, with a leading icon. At most
/// [ZenSizes.maxContentWidth] wide.
///
/// - **Hint:** ink at [ZenOpacity.hint], so it reads as a hint but still has
///   enough contrast.
/// - **Focus:** while the field is focused, its inner border is
///   [ZenSizes.focusBorder] wide.
/// - **Error:** with an [errorText], the inner border turns attention (red)
///   and the text appears under the field, after a small red icon.
/// - **Disabled:** when not [enabled], it's drawn at [ZenOpacity.disabled]
///   and can't be edited.
class ZenTextField extends StatelessWidget {
  /// Creates a text field.
  const ZenTextField({
    required this.leadingIcon,
    this.hintText,
    this.controller,
    this.onChanged,
    this.errorText,
    this.enabled = true,
    super.key,
  });

  /// The icon at the start, saying what the field is for.
  final IconData leadingIcon;

  /// Shown while the field is empty, such as "Enter your name".
  final String? hintText;

  /// Controls the text. Owned and disposed by the view model.
  final TextEditingController? controller;

  /// Called with the new text on every change.
  final ValueChanged<String>? onChanged;

  /// What is wrong with the text and how to fix it, such as "Use at most 20
  /// characters.". Null while the text is fine.
  final String? errorText;

  /// Whether the field can be edited. When false, it's drawn at 40% opacity.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    final error = errorText != null;
    OutlineInputBorder border(double width) => OutlineInputBorder(
      borderRadius: ZenRadii.pillInner,
      borderSide: BorderSide(
        color: error ? zen.colors.attention : zen.colors.canvas,
        width: width,
      ),
    );
    Widget field = ZenRingedPill(
      bordered: false,
      error: error,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        enabled: enabled,
        style: zen.typography.control,
        cursorColor: zen.colors.frame,
        decoration: InputDecoration(
          prefixIcon: Icon(leadingIcon, color: zen.colors.ink),
          hintText: hintText,
          hintStyle: TextStyle(
            color: zen.colors.ink.withValues(alpha: ZenOpacity.hint),
          ),
          enabledBorder: border(ZenSizes.border),
          disabledBorder: border(ZenSizes.border),
          focusedBorder: border(ZenSizes.focusBorder),
        ),
      ),
    );
    if (!enabled) {
      field = Opacity(opacity: ZenOpacity.disabled, child: field);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: ZenSizes.maxContentWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          field,
          if (error) ...[
            const SizedBox(height: ZenSpacing.s8),
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: ZenSpacing.s16),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: zen.colors.attention,
                      size: ZenSpacing.s16,
                    ),
                    const SizedBox(width: ZenSpacing.s8),
                    Flexible(
                      child: Text(errorText!, style: zen.typography.note),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
