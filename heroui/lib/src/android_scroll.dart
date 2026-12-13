import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flutter/gestures.dart' show VelocityEstimate, VelocityTracker;
import 'package:flutter/physics.dart' show Simulation;
import 'package:flutter/widgets.dart'
    show ClampingScrollPhysics, ScrollMetrics, ScrollPhysics;

/// Uses the movement history for Android touch releases, including after a hold.
class AndroidScrollVelocityTracker extends VelocityTracker {
  AndroidScrollVelocityTracker(super.kind) : super.withKind();

  static const _historySize = 20;
  static const _maxSampleAge = Duration(milliseconds: 100);
  static const _stopTime = Duration(milliseconds: 40);
  final _samples = ListQueue<(Duration, Offset)>(_historySize);

  @override
  void addPosition(Duration time, Offset position) {
    if (_samples.isNotEmpty) {
      final gap = time - _samples.last.$1;
      // Android keeps the latest position when motion events share a timestamp.
      if (gap == Duration.zero) _samples.removeLast();
      if (gap > _stopTime) _samples.clear();
    }
    while (_samples.isNotEmpty && time - _samples.first.$1 > _maxSampleAge) {
      _samples.removeFirst();
    }
    if (_samples.length == _historySize) _samples.removeFirst();
    _samples.addLast((time, position));
  }

  /// Applies the parent view's movement for the most recent nested scroll.
  void offsetLatestSample(Duration? timeStamp, Offset offset) {
    if (_samples.isEmpty || _samples.last.$1 != timeStamp) return;
    final (time, position) = _samples.removeLast();
    _samples.addLast((time, position + offset));
  }

  /// Accounts for an Android view that feeds the up event to its tracker
  /// before calculating fling velocity, such as `HorizontalScrollView`.
  void addRelease(Duration time) {
    if (_samples.isNotEmpty && time - _samples.last.$1 > _stopTime) {
      _samples.clear();
    }
  }

  @override
  VelocityEstimate? getVelocityEstimate() {
    // Android fits a line when a short drag has only two distinct samples.
    if (_samples.length == 2) {
      final (start, first) = _samples.first;
      final (end, last) = _samples.last;
      final duration = end - start;
      final travel = last - first;
      return VelocityEstimate(
        pixelsPerSecond:
            travel * (Duration.microsecondsPerSecond / duration.inMicroseconds),
        confidence: 1,
        duration: duration,
        offset: travel,
      );
    }
    // ScrollView computes the initial fling velocity from the movement history
    // before handing ACTION_UP to its tracker, even after a stationary hold.
    final tracker = VelocityTracker.withKind(kind);
    for (final (time, position) in _samples) {
      tracker.addPosition(time, position);
    }
    return tracker.getVelocityEstimate();
  }
}

/// Uses the Android OverScroller trajectory for an in-range fling.
class AndroidScrollPhysics extends ClampingScrollPhysics {
  const AndroidScrollPhysics({super.parent});

  // ScrollView checks release speed after the drag has passed touch slop.
  @override
  double get minFlingDistance => 0;

  @override
  AndroidScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      AndroidScrollPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    if (velocity.abs() < tolerance.velocity ||
        (velocity > 0 && position.pixels >= position.maxScrollExtent) ||
        (velocity < 0 && position.pixels <= position.minScrollExtent)) {
      return null;
    }
    return AndroidFlingSimulation(
      position.pixels,
      velocity,
      position.devicePixelRatio,
      tolerance: tolerance,
    );
  }
}

/// The pixel-quantized fling trajectory used by Android's OverScroller.
class AndroidFlingSimulation extends Simulation {
  AndroidFlingSimulation(
    this._start,
    double velocity,
    this._devicePixelRatio, {
    double scrollFriction = .015,
    required super.tolerance,
  }) {
    final speed = (velocity * _devicePixelRatio).truncate();
    final friction = scrollFriction * _physicalCoeff * _devicePixelRatio;
    final deceleration = math.log(_inflexion * speed.abs() / friction);
    _durationMillis = (1000 * math.exp(deceleration / (_decelerationRate - 1)))
        .truncate();
    _distancePixels =
        (speed.sign *
                friction *
                math.exp(
                  deceleration * _decelerationRate / (_decelerationRate - 1),
                ))
            .truncate();
  }

  static const _inflexion = .35;
  static const _physicalCoeff = 9.80665 * 39.37 * 160 * .84;
  static final _decelerationRate = math.log(.78) / math.log(.9);
  static const _sampleCount = 100;

  // Android's OverScroller interpolates the position and velocity between
  // samples of the same cubic spline throughout the fling.
  static final _positions = List<double>.generate(_sampleCount + 1, (index) {
    if (index == 0 || index == _sampleCount) return index / _sampleCount;
    final time = index / _sampleCount;
    var lower = 0.0;
    var upper = 1.0;
    for (var step = 0; step < 18; step++) {
      final u = (lower + upper) / 2;
      if (_spline(u, _inflexion * .5, _inflexion) < time) {
        lower = u;
      } else {
        upper = u;
      }
    }
    return _spline((lower + upper) / 2, .5, 1);
  }, growable: false);

  static double _spline(double t, double first, double second) {
    final inverse = 1 - t;
    return 3 * t * inverse * (inverse * first + t * second) + t * t * t;
  }

  final double _start;
  final double _devicePixelRatio;
  late final int _durationMillis;
  late final int _distancePixels;

  double get endPosition => _start + _distancePixels / _devicePixelRatio;

  double _sample(double time) =>
      (time * 1000).truncate() * _sampleCount / _durationMillis;

  @override
  double x(double time) {
    if (isDone(time)) return endPosition;
    final sample = _sample(time);
    final index = sample.floor();
    final lower = _positions[index];
    final progress = lower + (sample - index) * (_positions[index + 1] - lower);
    return _start +
        (_distancePixels * progress + .5).floor() / _devicePixelRatio;
  }

  @override
  double dx(double time) {
    if (isDone(time)) return 0;
    final index = _sample(time).floor();
    final slope = (_positions[index + 1] - _positions[index]) * _sampleCount;
    return slope *
        _distancePixels *
        1000 /
        (_durationMillis * _devicePixelRatio);
  }

  @override
  bool isDone(double time) => time * 1000 >= _durationMillis;
}
