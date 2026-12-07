import 'package:confetti/confetti.dart'
    show BlastDirectionality, ConfettiController, ConfettiWidget;
import 'package:material_ui/material_ui.dart';

import '../foundation/zen_motion.dart';

/// A short burst of confetti that marks a completed goal, such as the end
/// of a meditation session.
///
/// Each time [active] turns true (and when it starts out true), one burst of
/// [ZenMotion.celebration] starts at [alignment]. It never loops. The
/// particles are soft ovals that spread out and drift down slowly over a
/// few seconds, in the colourful colours of the `confetti` package unless
/// [colors] is given.
///
/// It fills its parent: put it over the screen in a `Stack` with
/// `Positioned.fill`, under controls that must stay on top. Taps go through
/// it to the widgets below, screen readers skip it, and it draws nothing
/// while the system setting to remove animations is on: a burst asked for
/// then is skipped, not saved for later.
class ZenConfetti extends StatefulWidget {
  /// Creates confetti that bursts each time [active] turns true.
  const ZenConfetti({
    required this.active,
    this.alignment = Alignment.topCenter,
    this.colors,
    super.key,
  });

  /// Whether the goal is reached. Each change from false to true plays one
  /// burst; staying true plays nothing more.
  final bool active;

  /// Where the burst starts, within the area the confetti fills.
  final AlignmentGeometry alignment;

  /// The colours of the particles. Null (the default) uses the colourful
  /// colours of the `confetti` package. Only read when the confetti first
  /// appears.
  final List<Color>? colors;

  /// The smallest particle: a soft oval, in logical pixels.
  static const minimumParticleSize = Size(10, 7);

  /// The largest particle: a soft oval, in logical pixels.
  static const maximumParticleSize = Size(18, 12);

  /// A particle's shape: an oval of [size], drawn where the `confetti`
  /// package draws its own rectangles (to the left of the particle's
  /// position).
  static Path particlePath(Size size) =>
      Path()..addOval(Rect.fromLTWH(-size.width, 0, size.width, size.height));

  @override
  State<ZenConfetti> createState() => _ZenConfettiState();
}

class _ZenConfettiState extends State<ZenConfetti> {
  final _controller = ConfettiController(duration: ZenMotion.celebration);

  /// Whether a burst waits to be played at the next build.
  late var _burstRequested = widget.active;

  @override
  void didUpdateWidget(ZenConfetti oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _burstRequested = true;
    }
  }

  @override
  void dispose() {
    // The ConfettiWidget below is disposed first and stops listening.
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _burstRequested = false;
      return const SizedBox.expand();
    }
    if (_burstRequested) {
      _burstRequested = false;
      // After this frame, once the ConfettiWidget is laid out and knows
      // where to start the burst.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.play();
        }
      });
    }
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Align(
          alignment: widget.alignment,
          child: ConfettiWidget(
            confettiController: _controller,
            blastDirectionality: BlastDirectionality.explosive,
            emissionFrequency: 0.06,
            numberOfParticles: 8,
            minBlastForce: 3,
            maxBlastForce: 12,
            gravity: 0.06,
            particleDrag: 0.06,
            minimumSize: ZenConfetti.minimumParticleSize,
            maximumSize: ZenConfetti.maximumParticleSize,
            colors: widget.colors,
            createParticlePath: ZenConfetti.particlePath,
          ),
        ),
      ),
    );
  }
}
