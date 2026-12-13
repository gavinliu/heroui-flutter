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

  double apply(double offset, double slop) {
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
    return travel - travel.sign * slop;
  }
}

class _PreviewTouchSlopPhysics extends ScrollPhysics {
  const _PreviewTouchSlopPhysics({
    required this.dragStart,
    required this.touchSlop,
    super.parent,
  });

  final _PreviewDragStart dragStart;
  final double touchSlop;

  @override
  double? get dragStartDistanceMotionThreshold => null;

  @override
  _PreviewTouchSlopPhysics applyTo(ScrollPhysics? ancestor) =>
      _PreviewTouchSlopPhysics(
        dragStart: dragStart,
        touchSlop: touchSlop,
        parent: buildParent(ancestor),
      );

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final adjusted = dragStart.apply(offset, touchSlop);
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
