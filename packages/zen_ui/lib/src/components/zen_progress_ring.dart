import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../foundation/zen_spacing.dart';
import '../theme/zen_theme.dart';
import 'zen_ringed_circle.dart';

/// Progress around the inside of the signature circle, with [child] in the
/// middle, such as the controls and timer of a meditation session.
///
/// It's at most [maxSize] across: give it the space you have as [size].
class ZenProgressRing extends StatelessWidget {
  /// Creates a progress ring.
  const ZenProgressRing({
    required this.size,
    required this.progress,
    this.child,
    super.key,
  });

  /// The largest diameter.
  static const double maxSize = 300;

  /// The space for the ring. The ring is `min(size, maxSize)` across.
  final double size;

  /// How far along, from 0 to 1.
  final double progress;

  /// The content in the middle, kept [ZenSpacing.s32] inside the ring.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final diameter = math.min(size, maxSize);
    final ring = ZenRingedCircle.ringWidth(diameter);
    return SizedBox.square(
      dimension: diameter,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ZenRingedCircle(
            size: diameter,
            innerPadding: EdgeInsets.all(ring),
            child: CircularProgressIndicator(
              value: progress,
              color: ZenTheme.of(context).colors.ink,
              strokeCap: StrokeCap.round,
              strokeWidth: math.min(diameter * 0.035, 16),
            ),
          ),
          if (child != null)
            Padding(
              padding: EdgeInsets.all(ring + ZenSpacing.s32),
              child: child,
            ),
        ],
      ),
    );
  }
}
