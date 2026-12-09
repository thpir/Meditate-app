/// Zen, the design system of the Meditate app: design tokens, the theme and
/// the reusable components.
///
/// Import it next to `package:material_ui/material_ui.dart`, and give the
/// app its theme:
///
/// ```dart
/// MaterialApp(theme: ZenTheme.materialTheme(), ...);
/// ```
///
/// Then read colors and type roles with `ZenTheme.of(context)`, use
/// `ZenSpacing`, `ZenRadii`, `ZenMotion`, `ZenSizes` and `ZenOpacity` for
/// every other value, and build screens from the `Zen*` components. The rules for using
/// them are in DESIGN.md at the root of the app's repository.
library;

export 'src/components/zen_app_bar.dart';
export 'src/components/zen_avatar.dart';
export 'src/components/zen_badge.dart';
export 'src/components/zen_bar_chart.dart';
export 'src/components/zen_chip.dart';
export 'src/components/zen_confetti.dart';
export 'src/components/zen_confirm_dialog.dart';
export 'src/components/zen_dropdown.dart';
export 'src/components/zen_icon_button.dart';
export 'src/components/zen_pressable.dart';
export 'src/components/zen_progress_ring.dart';
export 'src/components/zen_ringed_circle.dart';
export 'src/components/zen_ringed_pill.dart';
export 'src/components/zen_round_button.dart';
export 'src/components/zen_selected_badge.dart';
export 'src/components/zen_spinner.dart';
export 'src/components/zen_text_field.dart';
export 'src/components/zen_time_field.dart';
export 'src/components/zen_toggle_circle.dart';
export 'src/foundation/zen_motion.dart';
export 'src/foundation/zen_opacity.dart';
export 'src/foundation/zen_radii.dart';
export 'src/foundation/zen_sizes.dart';
export 'src/foundation/zen_spacing.dart';
export 'src/theme/zen_colors.dart';
export 'src/theme/zen_theme.dart';
export 'src/theme/zen_theme_data.dart';
export 'src/theme/zen_typography.dart';
