import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/ui/core/theme/app_colors.dart';

/// A tappable pill that shows a time under a small [caption], in the style
/// of [CustomDropdownMenu] / [CustomTextField]: a light green outer pill
/// around a gradient pill with a thin border.
///
/// It only displays [value]: open a time picker from [onTap].
class TimeField extends StatelessWidget {
  final IconData leadingIcon;
  final String caption;
  final String value;
  final VoidCallback? onTap;

  const TimeField({
    required this.leadingIcon,
    required this.caption,
    required this.value,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$caption $value',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppColors.tertiary,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: AppColors.primary, width: 1),
              gradient: const LinearGradient(
                colors: [
                  AppColors.quaternary,
                  AppColors.quaternary,
                  AppColors.tertiary,
                  AppColors.tertiary,
                  AppColors.primary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Icon(leadingIcon, color: AppColors.onPrimary),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        caption,
                        style: const TextStyle(
                          color: AppColors.onPrimary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        value,
                        style: const TextStyle(
                          color: AppColors.onPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
