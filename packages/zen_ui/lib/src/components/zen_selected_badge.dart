import 'package:material_ui/material_ui.dart';

import '../foundation/zen_sizes.dart';
import '../theme/zen_theme.dart';

/// A round check mark that marks the selected item in a set of options:
/// a light green fill, a thin ink border and an ink check mark at two thirds
/// of its size.
///
/// Put it at the bottom right of the item, a quarter of the item's size.
/// [ZenAvatar] does this itself when it's `selected`.
class ZenSelectedBadge extends StatelessWidget {
  /// Creates a badge of diameter [size].
  const ZenSelectedBadge({required this.size, super.key});

  /// The diameter.
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = ZenTheme.of(context).colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border.all(color: colors.ink, width: ZenSizes.border),
        color: colors.frame,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(Icons.check, color: colors.ink, size: size * 2 / 3),
    );
  }
}
