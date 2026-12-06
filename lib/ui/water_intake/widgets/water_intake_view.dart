import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/ui/water_intake/widgets/water_painter.dart';
import 'package:zen_ui/zen_ui.dart';

/// Shows today's water intake as animated water inside the signature circle
/// ([ZenRingedCircle]).
///
/// [progress] is the intake divided by the daily goal: 0.4 = 40%. Values above
/// 1 keep the circle full while the label shows the real percentage. The water
/// rises from empty when the widget first appears, and moves from the current
/// level to the new one whenever [progress] changes.
class WaterIntakeView extends StatefulWidget {
  final double size;
  final double progress;

  const WaterIntakeView({
    required this.size,
    required this.progress,
    super.key,
  });

  @override
  State<WaterIntakeView> createState() => _WaterIntakeViewState();
}

class _WaterIntakeViewState extends State<WaterIntakeView>
    with TickerProviderStateMixin {
  // The intro starts after ZenMotion.introDelay, as a fraction of the intro.
  static final double _introStart =
      ZenMotion.introDelay.inMicroseconds / ZenMotion.intro.inMicroseconds;

  final _time = ValueNotifier<double>(0);
  final _level = ValueNotifier<double>(0);
  late final Ticker _ticker;
  late final AnimationController _levelController;
  Curve _curve = Interval(_introStart, 1, curve: ZenMotion.rise);
  double _from = 0;
  double _to = 0;
  var _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _to = _target;
    _ticker = createTicker((elapsed) {
      _time.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    });
    _levelController = AnimationController(
      vsync: this,
      duration: ZenMotion.intro,
    )..addListener(_updateLevel);
  }

  double get _target => max(0, widget.progress);

  void _updateLevel() {
    _level.value =
        _from + (_to - _from) * _curve.transform(_levelController.value);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _ticker.stop();
      _levelController.stop();
      _level.value = _to;
    } else if (!_ticker.isActive) {
      _ticker.start();
      if (_level.value != _to) {
        _levelController.forward(from: 0);
      }
    }
  }

  @override
  void didUpdateWidget(WaterIntakeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_target == _to) {
      return;
    }
    _from = _level.value;
    _to = _target;
    if (_reduceMotion) {
      _level.value = _to;
      return;
    }
    _curve = ZenMotion.rise;
    _levelController
      ..duration = ZenMotion.valueChange
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _levelController.dispose();
    _time.dispose();
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    return Semantics(
      label:
          'Water intake ${WaterPainter.percentageFor(_target)}% of daily goal',
      image: true,
      child: ZenRingedCircle(
        size: widget.size,
        child: RepaintBoundary(
          child: SizedBox.expand(
            child: CustomPaint(
              painter: WaterPainter(
                time: _time,
                level: _level,
                pulse: _to == 0,
                inkColor: zen.colors.ink,
                crestColor: zen.colors.accent,
                labelStyle: zen.typography.display,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
