import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

/// Samples a spring over the interval of an implicit Flutter animation.
class HeroSpringCurve extends Curve {
  HeroSpringCurve(SpringDescription spring, Duration duration)
    : _spring = SpringSimulation(spring, 0, 1, 0),
      _seconds = duration.inMicroseconds / Duration.microsecondsPerSecond;

  final SpringSimulation _spring;
  final double _seconds;

  @override
  double transformInternal(double t) =>
      _spring.x(t * _seconds) / _spring.x(_seconds);
}

/// A physical spring with Reanimated's damping, retargeting and energy cutoff.
class HeroNativeSpringSimulation extends Simulation {
  /// Carries forward velocity only when it points toward the new target.
  HeroNativeSpringSimulation(
    this._spring,
    double start,
    this._end,
    double inheritedVelocity,
  ) : _initialDisplacement = start - _end,
      _initialVelocity = (start - _end) * inheritedVelocity > 0
          ? 0
          : inheritedVelocity;

  final SpringDescription _spring;
  final double _end, _initialDisplacement, _initialVelocity;

  // The spring is configured with zero initial velocity. Inherited velocity
  // affects the trajectory after retargeting but leaves this baseline intact.
  late final double _initialEnergy = _energy(_initialDisplacement, 0);
  late final bool _skipAnimation =
      _initialEnergy == 0 ||
      _spring.mass <= 0 ||
      _spring.stiffness <= 0 ||
      _spring.damping <= 0;
  late final double _frequency = math.sqrt(_spring.stiffness / _spring.mass);
  late final SpringSimulation? _oscillation =
      _spring.damping < 2 * math.sqrt(_spring.stiffness * _spring.mass)
      ? SpringSimulation(_spring, _initialDisplacement, 0, _initialVelocity)
      : null;

  /// Samples a spring on one animation clock using Reanimated's frame limit.
  Simulation withFrameStepLimit() => _FrameLimitedSpring(this);

  double _energy(double displacement, double velocity) =>
      _spring.stiffness * displacement * displacement +
      _spring.mass * velocity * velocity;

  ({double displacement, double velocity}) _sample(double time) {
    if (_skipAnimation) return (displacement: 0, velocity: 0);

    final double displacement, velocity;
    if (_oscillation case final spring?) {
      displacement = spring.x(time);
      velocity = spring.dx(time);
    } else {
      // Reanimated takes the critical branch for damping ratios of one or
      // above. Solve it directly so rounding cannot select a different branch.
      final envelope = math.exp(-_frequency * time);
      final slope = _initialVelocity + _frequency * _initialDisplacement;
      displacement = envelope * (_initialDisplacement + slope * time);
      velocity = envelope * slope - _frequency * displacement;
    }
    if (_energy(displacement, velocity) / _initialEnergy <= 6e-9) {
      return (displacement: 0, velocity: 0);
    }
    return (displacement: displacement, velocity: velocity);
  }

  @override
  double x(double time) => _end + _sample(time).displacement;

  @override
  double dx(double time) => _sample(time).velocity;

  @override
  bool isDone(double time) {
    final sample = _sample(time);
    return sample.displacement == 0 && sample.velocity == 0;
  }
}

const heroNativeSpringFrameLimitMicroseconds = 64000;

class _FrameLimitedSpring extends Simulation {
  _FrameLimitedSpring(this._spring);

  final HeroNativeSpringSimulation _spring;
  static const _maximumStep =
      heroNativeSpringFrameLimitMicroseconds / Duration.microsecondsPerSecond;
  double _lastFrame = 0;
  double _elapsed = 0;

  double _sample(double time) {
    if (time > _lastFrame) {
      _elapsed += math.min(time - _lastFrame, _maximumStep);
      _lastFrame = time;
    }
    return _elapsed;
  }

  @override
  double x(double time) => _spring.x(_sample(time));

  @override
  double dx(double time) => _spring.dx(_sample(time));

  @override
  bool isDone(double time) => _spring.isDone(_sample(time));
}
