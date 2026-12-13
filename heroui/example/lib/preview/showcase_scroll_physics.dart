part of '../main.dart';

class _PreviewDragStart {
  _PreviewDragStart({this.onlyAtPageBoundary = false});

  final bool onlyAtPageBoundary;
  double? _pendingTravel;

  bool get waitingForSlop => _pendingTravel != null;

  bool track(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification case ScrollStartNotification(
      :final dragDetails,
      :final metrics,
    )) {
      final page = metrics is PageMetrics ? metrics.page : null;
      final atPageBoundary =
          page != null && (page - page.round()).abs() < precisionErrorTolerance;
      final trackSlop =
          dragDetails?.kind == PointerDeviceKind.touch &&
          (!onlyAtPageBoundary || atPageBoundary);
      _pendingTravel = trackSlop ? 0 : null;
    } else if (notification is ScrollEndNotification) {
      _pendingTravel = null;
    }
    return false;
  }

  double apply(double offset, double slop, {required bool discardMove}) {
    final pending = _pendingTravel;
    if (pending == null) return offset;
    final travel = pending + offset;
    if (travel.abs() <= slop) {
      _pendingTravel = travel;
      return 0;
    }
    _pendingTravel = null;
    // Android consumes the MOVE that begins interception. UIKit uses the
    // surplus over its pan threshold for the first scroll update.
    return discardMove ? 0 : travel - travel.sign * slop;
  }
}

class _PreviewTouchSlopPhysics extends ScrollPhysics {
  const _PreviewTouchSlopPhysics({
    required this.dragStart,
    required this.touchSlop,
    required this.discardMove,
    super.parent,
  });

  final _PreviewDragStart dragStart;
  final double touchSlop;
  final bool discardMove;

  @override
  double? get dragStartDistanceMotionThreshold => null;

  @override
  _PreviewTouchSlopPhysics applyTo(ScrollPhysics? ancestor) =>
      _PreviewTouchSlopPhysics(
        dragStart: dragStart,
        touchSlop: touchSlop,
        discardMove: discardMove,
        parent: buildParent(ancestor),
      );

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final adjusted = dragStart.apply(
      offset,
      touchSlop,
      discardMove: discardMove,
    );
    return adjusted == 0
        ? 0
        : super.applyPhysicsToUserOffset(position, adjusted);
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) => super.createBallisticSimulation(
    position,
    dragStart.waitingForSlop ? 0 : velocity,
  );
}

const _iosFastDecelerationRate = .99;

class _ShowcaseIosScrollPhysics extends PageScrollPhysics {
  const _ShowcaseIosScrollPhysics({super.parent});

  @override
  _ShowcaseIosScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _ShowcaseIosScrollPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final viewport = position.viewportDimension;
    if (viewport <= 0 || position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }

    // UIKit applies its fast deceleration rate each millisecond. React Native
    // snaps that projected stop to an interval in the direction of release.
    final travel =
        velocity /
        1000 *
        _iosFastDecelerationRate /
        (1 - _iosFastDecelerationRate);
    final minimum = position.minScrollExtent;
    final page = (position.pixels + travel - minimum) / viewport;
    final index = velocity > 0
        ? page.ceil()
        : velocity < 0
        ? page.floor()
        : page.round();
    final target = (minimum + index * viewport).clamp(
      minimum,
      position.maxScrollExtent,
    );
    if (position.pixels == target) return null;
    return _IosIntervalSnapSimulation(
      position.pixels,
      target,
      tolerance: toleranceFor(position),
    );
  }
}

class _IosIntervalSnapSimulation extends FrictionSimulation {
  _IosIntervalSnapSimulation(
    double start,
    double target, {
    required super.tolerance,
  }) : _target = target,
       super(_dragPerSecond, start, (target - start) * _decayPerSecond);

  static final _dragPerSecond = math
      .pow(_iosFastDecelerationRate, 1000)
      .toDouble();
  static final _decayPerSecond = -math.log(_dragPerSecond);

  final double _target;

  @override
  double x(double time) {
    final offset = super.x(time);
    return (_target - offset).abs() <= tolerance.distance ? _target : offset;
  }

  @override
  bool isDone(double time) => x(time) == _target;
}

class _AndroidSnapScrollPhysics extends ClampingScrollPhysics {
  const _AndroidSnapScrollPhysics({
    this.minFlingDistance = 0,
    this.idleSnapDelay = Duration.zero,
    super.parent,
  });

  // React Native's fast deceleration sets Android's friction to 1 - .9.
  static const _friction = .1;

  @override
  final double minFlingDistance;

  final Duration idleSnapDelay;

  @override
  _AndroidSnapScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _AndroidSnapScrollPhysics(
        minFlingDistance: minFlingDistance,
        idleSnapDelay: idleSnapDelay,
        parent: buildParent(ancestor),
      );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final viewport = position.viewportDimension;
    if (viewport <= 0 || position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }

    final tolerance = toleranceFor(position);
    final from = position.pixels;
    final minimum = position.minScrollExtent;
    final maximum = position.maxScrollExtent;
    final pixelRatio = position.devicePixelRatio;
    final predicted = AndroidFlingSimulation(
      from,
      velocity,
      pixelRatio,
      scrollFriction: _friction,
      tolerance: tolerance,
    ).endPosition.clamp(minimum, maximum);
    final page = (predicted - minimum) / viewport;
    final index = velocity > 0
        ? page.ceil()
        : velocity < 0
        ? page.floor()
        : page.round();
    final target = (minimum + index * viewport).clamp(minimum, maximum);
    final distance = target - from;
    if (distance.abs() <= tolerance.distance) return null;

    // React Native adds speed according to how far the predicted stop falls
    // short of the selected interval, then bounds OverScroller at that page.
    final adjustedVelocity = velocity == 0
        ? distance
        : velocity + (target - predicted) * 10;
    final fling = AndroidFlingSimulation(
      from,
      adjustedVelocity,
      pixelRatio,
      scrollFriction: _friction,
      tolerance: tolerance,
    );
    final snap = (fling.endPosition - target) * distance.sign >= 0
        ? _AndroidBoundedFling(fling, target, distance.sign)
        : _AndroidSnapBack(from, target, pixelRatio, tolerance: tolerance);
    // With paging enabled, React Native waits for a quiet frame before
    // snapping a release that did not start a fling.
    return velocity == 0 && idleSnapDelay > Duration.zero
        ? _DelayedScrollSnap(snap, idleSnapDelay)
        : snap;
  }
}

class _AndroidBoundedFling extends Simulation {
  _AndroidBoundedFling(this._fling, this._target, this._direction)
    : super(tolerance: _fling.tolerance);

  final AndroidFlingSimulation _fling;
  final double _target;
  final double _direction;

  @override
  double x(double time) {
    final position = _fling.x(time);
    return _direction > 0
        ? math.min(position, _target)
        : math.max(position, _target);
  }

  @override
  double dx(double time) => isDone(time) ? 0 : _fling.dx(time);

  @override
  bool isDone(double time) => x(time) == _target || _fling.isDone(time);
}

class _AndroidSnapBack extends Simulation {
  _AndroidSnapBack(
    this._start,
    this._target,
    this._pixelRatio, {
    required super.tolerance,
  }) : _duration = math.sqrt((_target - _start).abs() * _pixelRatio / 1000);

  final double _start;
  final double _target;
  final double _pixelRatio;
  final double _duration;

  double _elapsed(double time) => (time / _duration).clamp(0.0, 1.0);

  @override
  double x(double time) {
    if (isDone(time)) return _target;
    final t = _elapsed(time);
    final distance = (_target - _start) * t * t * (3 - 2 * t);
    return _start + (distance * _pixelRatio + .5).floor() / _pixelRatio;
  }

  @override
  double dx(double time) {
    final t = _elapsed(time);
    return (_target - _start) * 6 * t * (1 - t) / _duration;
  }

  @override
  bool isDone(double time) => time >= _duration;
}

class _DelayedScrollSnap extends Simulation {
  _DelayedScrollSnap(this._snap, Duration delay)
    : _delay = delay.inMicroseconds / Duration.microsecondsPerSecond,
      super(tolerance: _snap.tolerance);

  final Simulation _snap;
  final double _delay;

  @override
  double x(double time) => _snap.x(math.max(0, time - _delay));

  @override
  double dx(double time) => time < _delay ? 0 : _snap.dx(time - _delay);

  @override
  bool isDone(double time) => time >= _delay && _snap.isDone(time - _delay);
}
