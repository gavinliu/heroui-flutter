import 'package:flutter/animation.dart';

const Curve heroNativeEaseInOutQuad = _NativeEaseInOutQuad();

/// Holds the initial value until [delay] has elapsed within [total].
Curve heroDelayedCurve(Curve curve, Duration delay, Duration total) =>
    delay <= Duration.zero || total <= Duration.zero
    ? curve
    : Interval(delay.inMicroseconds / total.inMicroseconds, 1, curve: curve);

/// Continues an in-flight entrance during an exit delay, then animates from the
/// value reached at the end of the delay. The exit playhead runs from 1 to 0.
class HeroInterruptedExit extends Animatable<double> {
  HeroInterruptedExit({
    required this.entrance,
    required this.entranceProgress,
    required this.entranceDuration,
    required this.delay,
    required this.duration,
    required this.curve,
  });

  final Animatable<double> entrance;
  final double entranceProgress;
  final Duration entranceDuration, delay, duration;
  final Curve curve;

  double _entranceValue(double elapsed) => entrance.transform(
    (entranceProgress + elapsed / entranceDuration.inMicroseconds).clamp(0, 1),
  );

  @override
  double transform(double remaining) {
    if (remaining == 0) return 0;
    final wait = delay.inMicroseconds;
    final fade = duration.inMicroseconds;
    final total = wait + fade;
    final elapsed = (1 - remaining) * total;
    if (elapsed < wait || fade == 0) return _entranceValue(elapsed);
    final progress = (remaining * total / fade).clamp(0.0, 1.0);
    return _entranceValue(wait.toDouble()) * curve.transform(progress);
  }
}

/// Repeats a timed leg, starting the next leg on the frame that ends this one.
class HeroNativeRepeatSimulation extends Simulation {
  HeroNativeRepeatSimulation({
    required Duration duration,
    this.begin = 0,
    this.end = 1,
    this.curve = Curves.linear,
    this.reverse = false,
  }) : assert(duration > Duration.zero),
       _durationMicros = duration.inMicroseconds;

  final double begin, end;
  final Curve curve;
  final bool reverse;
  final int _durationMicros;
  int _lastFrame = 0;
  int _legStart = 0;
  bool _backward = false;
  late ({double from, double to, double fraction}) _lastSample = (
    from: begin,
    to: end,
    fraction: 0,
  );

  ({double from, double to, double fraction}) _sample(double time) {
    // AnimationController supplies frame times as seconds converted from whole
    // microseconds. Recover that precision before testing a repeat boundary.
    final frame = (time * Duration.microsecondsPerSecond).round();
    if (frame <= _lastFrame) return _lastSample;
    _lastFrame = frame;
    final fraction = ((frame - _legStart) / _durationMicros).clamp(0.0, 1.0);
    _lastSample = (
      from: _backward ? end : begin,
      to: _backward ? begin : end,
      fraction: fraction,
    );
    if (fraction == 1) {
      _legStart = frame;
      if (reverse) _backward = !_backward;
    }
    return _lastSample;
  }

  @override
  double x(double time) {
    final (:from, :to, :fraction) = _sample(time);
    return from + (to - from) * curve.transform(fraction);
  }

  @override
  double dx(double time) {
    final (:from, :to, :fraction) = _sample(time);
    if (fraction == 1) return 0;
    const step = .0001;
    final before = (fraction - step).clamp(0.0, 1.0);
    final after = (fraction + step).clamp(0.0, 1.0);
    final durationSeconds = _durationMicros / Duration.microsecondsPerSecond;
    return (to - from) *
        (curve.transform(after) - curve.transform(before)) /
        ((after - before) * durationSeconds);
  }

  @override
  bool isDone(double time) => false;
}

class _NativeEaseInOutQuad extends Curve {
  const _NativeEaseInOutQuad();

  @override
  double transformInternal(double t) {
    final remaining = 1 - t;
    return t < .5 ? 2 * t * t : 1 - 2 * remaining * remaining;
  }
}
