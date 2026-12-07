import 'package:confetti/confetti.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zen_ui/zen_ui.dart';

import '../helpers.dart';

// The confetti package moves its particles by the wall clock, so these tests
// check what ZenConfetti asks of it (when to play, with which look) instead
// of where the particles are. For the same reason there is no golden.
void main() {
  Widget host({
    required bool active,
    List<Color>? colors,
    bool animationsOff = false,
    VoidCallback? onButtonTap,
  }) => zenHost(
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: animationsOff),
        child: SizedBox(
          width: 300,
          height: 500,
          child: Stack(
            children: [
              Center(
                child: TextButton(
                  onPressed: onButtonTap,
                  child: const Text('Below'),
                ),
              ),
              Positioned.fill(
                child: ZenConfetti(active: active, colors: colors),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  ConfettiWidget confetti(WidgetTester tester) =>
      tester.widget<ConfettiWidget>(find.byType(ConfettiWidget));

  ConfettiControllerState state(WidgetTester tester) =>
      confetti(tester).confettiController.state;

  testWidgets('does not play while inactive', (tester) async {
    await tester.pumpWidget(host(active: false));
    await tester.pump();

    expect(state(tester), ConfettiControllerState.stopped);
  });

  testWidgets('plays one burst when it starts out active', (tester) async {
    await tester.pumpWidget(host(active: true));
    await tester.pump();

    expect(state(tester), ConfettiControllerState.playing);
    expect(confetti(tester).confettiController.duration, ZenMotion.celebration);
  });

  testWidgets('plays when active turns true, once while it stays true', (
    tester,
  ) async {
    await tester.pumpWidget(host(active: false));
    final controller = confetti(tester).confettiController;
    var bursts = 0;
    controller.addListener(() {
      if (controller.state == ConfettiControllerState.playing) {
        bursts++;
      }
    });

    await tester.pumpWidget(host(active: true));
    await tester.pump();
    expect(bursts, 1);

    await tester.pumpWidget(host(active: true));
    await tester.pump();
    expect(bursts, 1);

    await tester.pumpWidget(host(active: false));
    await tester.pumpWidget(host(active: true));
    await tester.pump();
    expect(bursts, 2);
  });

  testWidgets('draws nothing and skips the burst with animations off', (
    tester,
  ) async {
    await tester.pumpWidget(host(active: true, animationsOff: true));
    await tester.pump();
    expect(find.byType(ConfettiWidget), findsNothing);

    // A burst asked for while animations were off isn't saved for later.
    await tester.pumpWidget(host(active: true));
    await tester.pump();
    expect(state(tester), ConfettiControllerState.stopped);
  });

  testWidgets('is a calm burst of soft ovals from the top centre', (
    tester,
  ) async {
    await tester.pumpWidget(host(active: false));
    final widget = confetti(tester);

    expect(widget.blastDirectionality, BlastDirectionality.explosive);
    expect(widget.shouldLoop, isFalse);
    expect(widget.minimumSize, ZenConfetti.minimumParticleSize);
    expect(widget.maximumSize, ZenConfetti.maximumParticleSize);
    expect(widget.createParticlePath, ZenConfetti.particlePath);
    expect(
      ZenConfetti.particlePath(const Size(18, 12)).getBounds(),
      const Rect.fromLTWH(-18, 0, 18, 12),
    );
    final align = tester.widget<Align>(
      find
          .ancestor(
            of: find.byType(ConfettiWidget),
            matching: find.byType(Align),
          )
          .first,
    );
    expect(align.alignment, Alignment.topCenter);
  });

  testWidgets('is colourful by default and takes other colours', (
    tester,
  ) async {
    await tester.pumpWidget(host(active: false));
    expect(confetti(tester).colors, isNull);

    final palette = [ZenColors.light.frame, ZenColors.light.ink];
    await tester.pumpWidget(host(active: false, colors: palette));
    expect(confetti(tester).colors, palette);
  });

  testWidgets('lets taps through and is skipped by screen readers', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(host(active: true, onButtonTap: () => taps++));
    await tester.pump();

    await tester.tap(find.text('Below'));
    expect(taps, 1);
    final excludeSemantics = tester.widget<ExcludeSemantics>(
      find
          .ancestor(
            of: find.byType(ConfettiWidget),
            matching: find.byType(ExcludeSemantics),
          )
          .first,
    );
    expect(excludeSemantics.excluding, isTrue);
  });
}
