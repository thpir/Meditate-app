import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../foundation/zen_opacity.dart';
import '../foundation/zen_radii.dart';
import '../foundation/zen_sizes.dart';
import '../theme/zen_theme.dart';
import 'zen_ringed_pill.dart';

/// A dropdown in the signature pill, with a leading icon, for one choice
/// out of a longer list. The list opens on white, with a thin lavender
/// border and rounded corners.
///
/// By default it's 80% of the screen width, between [minWidth] and
/// [maxWidth]. With [expand] it fills its parent instead: put it in a
/// `ConstrainedBox` of at most [ZenSizes.maxContentWidth] to line up with a
/// [ZenTextField].
///
/// While it has keyboard focus, its inner border is [ZenSizes.focusBorder]
/// wide. When not [enabled], it's drawn at [ZenOpacity.disabled] and doesn't
/// open.
class ZenDropdown<T> extends StatelessWidget {
  /// Creates a dropdown with [entries].
  const ZenDropdown({
    required this.entries,
    required this.leadingIcon,
    this.initialSelection,
    this.onSelected,
    this.expand = false,
    this.enabled = true,
    super.key,
  });

  /// The narrowest default width.
  static const double minWidth = 100;

  /// The widest default width.
  static const double maxWidth = 300;

  /// The height of the open list.
  static const double menuHeight = 200;

  /// The options.
  final List<DropdownMenuEntry<T>> entries;

  /// The icon at the start, saying what is chosen.
  final IconData leadingIcon;

  /// The value selected when the dropdown is first shown.
  final T? initialSelection;

  /// Called with the chosen value.
  final ValueChanged<T?>? onSelected;

  /// Whether to fill the parent's width.
  final bool expand;

  /// Whether it can be used. When false, it's drawn at 40% opacity and
  /// doesn't open.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    final border = BorderSide(color: zen.colors.canvas, width: ZenSizes.border);
    final inputBorder = OutlineInputBorder(
      borderRadius: ZenRadii.pillInner,
      borderSide: border,
    );
    final dropdown = ZenRingedPill(
      bordered: false,
      child: DropdownMenu<T>(
        enabled: enabled,
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(zen.colors.menuSurface),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(side: border, borderRadius: ZenRadii.menu),
          ),
        ),
        menuHeight: menuHeight,
        width: expand
            ? null
            : math.max(
                minWidth,
                math.min(maxWidth, MediaQuery.sizeOf(context).width * 0.8),
              ),
        expandedInsets: expand ? EdgeInsets.zero : null,
        inputDecorationTheme: InputDecorationTheme(
          enabledBorder: inputBorder,
          disabledBorder: inputBorder,
          focusedBorder: inputBorder.copyWith(
            borderSide: border.copyWith(width: ZenSizes.focusBorder),
          ),
        ),
        leadingIcon: Icon(leadingIcon, color: zen.colors.ink),
        trailingIcon: Icon(
          Icons.keyboard_arrow_down_rounded,
          color: zen.colors.ink,
        ),
        initialSelection: initialSelection,
        textStyle: zen.typography.control,
        onSelected: onSelected,
        dropdownMenuEntries: entries,
      ),
    );
    return enabled
        ? dropdown
        : Opacity(opacity: ZenOpacity.disabled, child: dropdown);
  }
}
