import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show TargetPlatform, precisionErrorTolerance;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'android_scroll.dart';

/// Lets a sheet body move the sheet itself when a pan reaches its lowest stop.
class SheetBodyPullScope extends InheritedWidget {
  const SheetBodyPullScope({
    super.key,
    required this.canPull,
    required this.update,
    required this.release,
    required super.child,
  });

  final bool Function() canPull;
  final ValueChanged<double> update;

  /// Receives null when the pan is cancelled.
  final ValueChanged<double?> release;

  static SheetBodyPullScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SheetBodyPullScope>();

  @override
  bool updateShouldNotify(SheetBodyPullScope oldWidget) => false;
}

abstract class _SheetListDrag implements ScrollActivityDelegate {
  _SheetListDrag(this.position);

  final ScrollPositionWithSingleContext position;

  @override
  AxisDirection get axisDirection => position.axisDirection;

  @override
  double setPixels(double pixels) => position.setPixels(pixels);

  Simulation? _simulation(double velocity) =>
      position.physics.createBallisticSimulation(position, velocity);

  @override
  void goBallistic(double velocity) {
    final simulation = _simulation(velocity);
    if (simulation == null) {
      goIdle();
    } else {
      position.beginActivity(
        BallisticScrollActivity(
          position,
          simulation,
          position.context.vsync,
          true,
        ),
      );
    }
  }

  @override
  void goIdle() => position.goIdle();
}

class _IndependentSheetListDrag extends _SheetListDrag {
  _IndependentSheetListDrag(super.position, this.sheetIsDragging);

  final bool Function()? sheetIsDragging;

  @override
  void applyUserOffset(double delta) {
    final isDragging = sheetIsDragging;
    if (isDragging != null &&
        (delta >= 0 || position.pixels > 0 || isDragging())) {
      position.applyUserOffset(delta);
    } else {
      // Bypass the position's handoff to the sheet and move only the list.
      final offset = position.physics.applyPhysicsToUserOffset(position, delta);
      setPixels(position.pixels - offset);
    }
  }
}

class _IosSheetListDrag extends _SheetListDrag {
  _IosSheetListDrag(super.position);

  double _pull = 0;

  @override
  void applyUserOffset(double delta) {
    final available = position.pixels - position.minScrollExtent;
    if (available > 0 && delta <= available) {
      position.applyUserOffset(delta);
      return;
    }
    if (available > 0) {
      position.applyUserOffset(available);
      delta -= available;
    }
    final pull = _pull + delta;
    _pull = pull.clamp(0.0, double.infinity);
    final viewport = position.viewportDimension;
    // UIKit resists further movement as the list is pulled beyond its top.
    final stretch = _pull == 0
        ? 0.0
        : viewport * .55 * _pull / (viewport + .55 * _pull);
    setPixels(position.minScrollExtent + (pull < 0 ? -pull : -stretch));
  }

  @override
  Simulation? _simulation(double velocity) {
    final edge = position.minScrollExtent;
    final heldPastEdge = velocity == 0 && position.pixels < edge;
    return heldPastEdge
        ? _IosListRebound(
            position.pixels,
            edge,
            tolerance: position.physics.toleranceFor(position),
          )
        : super._simulation(velocity);
  }
}

class _IosListRebound extends Simulation {
  _IosListRebound(this._start, this._edge, {required super.tolerance});

  final double _start;
  final double _edge;

  // A held UIScrollView pull decays exponentially on release.
  static const _decay = 9.0;

  double _displacement(double time) =>
      (_start - _edge) * math.exp(-_decay * time);

  @override
  double x(double time) => isDone(time) ? _edge : _edge + _displacement(time);

  @override
  double dx(double time) => isDone(time) ? 0 : -_decay * _displacement(time);

  @override
  bool isDone(double time) => _displacement(time).abs() <= tolerance.distance;
}

/// Material can report the upper detent as half-expanded even when the
/// half-expanded and expanded offsets coincide.
class AndroidSheetFlingState {
  bool topDetentIsHalfExpanded = false;
  bool _expandedByScroll = false;
  double? _upwardDragOffset;

  void selectDetent() {
    _expandedByScroll = false;
    _upwardDragOffset = null;
  }

  void expandFromScroll() {
    _expandedByScroll = true;
    _upwardDragOffset = null;
  }

  void updateDrag({required bool expanding, double? scrollOffset}) {
    if (expanding) _expandedByScroll = true;
    _upwardDragOffset = expanding ? scrollOffset : null;
  }

  void updateContentExtent(double scrollOffset) {
    // A row laid out by the current upward move belongs to that same nested
    // scroll. A size change after the touch ends reselects the detent.
    if (scrollOffset != _upwardDragOffset) selectDetent();
  }

  bool consumesFling({required bool atExpandedOffset}) =>
      !atExpandedOffset || (topDetentIsHalfExpanded && !_expandedByScroll);
}

/// Resumes the running OverScroller spline when lazy rows change the range.
class AndroidSheetListPhysics extends AndroidScrollPhysics {
  AndroidSheetListPhysics({super.parent});

  final _motion = _SheetListMotion();

  @override
  AndroidSheetListPhysics applyTo(ScrollPhysics? ancestor) =>
      AndroidSheetListPhysics(parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final adjusted = super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
    _motion.rangeChanged =
        isScrolling &&
        velocity != 0 &&
        !newPosition.outOfRange &&
        adjusted == newPosition.pixels &&
        oldPosition.viewportDimension == newPosition.viewportDimension &&
        oldPosition.devicePixelRatio == newPosition.devicePixelRatio &&
        (oldPosition.minScrollExtent != newPosition.minScrollExtent ||
            oldPosition.maxScrollExtent != newPosition.maxScrollExtent);
    return adjusted;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final wasResized = _motion.rangeChanged;
    _motion.rangeChanged = false;
    final fling = _motion.fling;
    if (wasResized && fling != null && fling.isAt(position.pixels, velocity)) {
      return _motion.fling = fling.resume();
    }
    final simulation = super.createBallisticSimulation(position, velocity);
    if (simulation is AndroidFlingSimulation) {
      return _motion.fling = _SheetListFling(simulation);
    }
    _motion.fling = null;
    return simulation;
  }
}

class _SheetListMotion {
  _SheetListFling? fling;
  bool rangeChanged = false;
}

class _SheetListFling extends Simulation {
  _SheetListFling(this._spline, [this._startTime = 0])
    : super(tolerance: _spline.tolerance);

  final AndroidFlingSimulation _spline;
  final double _startTime;
  double _elapsed = 0;

  bool isAt(double position, double velocity) =>
      velocity != 0 &&
      position == _spline.x(_startTime + _elapsed) &&
      velocity == dx(_elapsed);

  _SheetListFling resume() => _SheetListFling(_spline, _startTime + _elapsed);

  @override
  double x(double time) {
    _elapsed = time;
    return _spline.x(_startTime + time);
  }

  @override
  double dx(double time) => _spline.dx(_startTime + time);

  @override
  bool isDone(double time) => _spline.isDone(_startTime + time);
}

/// Delivers a list pan to its sheet or to its own scroll position.
class SheetBodyPan extends StatefulWidget {
  const SheetBodyPan({
    super.key,
    required this.controller,
    required this.extentController,
    required this.child,
    this.replacesScrollableDrag = false,
    this.platform = TargetPlatform.iOS,
    this.canDragSheet = true,
    this.scrollingExpandsSheet = true,
    this.iosWindowCoordinates = false,
    this.androidHighestDetent,
    this.androidFlingState,
    this.androidScrollConsumesFling,
    this.androidDirectDrag,
    this.onAndroidRelease,
  });

  final ScrollController controller;
  final DraggableScrollableController? extentController;
  final Widget child;
  final bool replacesScrollableDrag;
  final TargetPlatform platform;
  final bool canDragSheet;
  final bool scrollingExpandsSheet;
  final bool iosWindowCoordinates;
  final double? androidHighestDetent;
  final AndroidSheetFlingState? androidFlingState;
  final bool? androidScrollConsumesFling;
  final AndroidSheetDirectDrag? androidDirectDrag;
  final void Function(bool movingUp, double? velocity)? onAndroidRelease;

  @override
  State<SheetBodyPan> createState() => _SheetBodyPanState();
}

typedef AndroidSheetDirectDrag = ({
  bool Function() catchSettle,
  ValueChanged<double> update,
  ValueChanged<double?> release,
});

class _SheetVerticalDragRecognizer extends VerticalDragGestureRecognizer {
  _SheetVerticalDragRecognizer({super.supportedDevices});

  bool iosWindowCoordinates = false;
  ValueChanged<PointerUpEvent>? onTouchRelease;
  bool Function(PointerEvent)? acceptsPointer;

  void acceptOnDown() {
    onlyAcceptDragOnThreshold = false;
    resolve(GestureDisposition.accepted);
  }

  void rejectOnDown() => resolve(GestureDisposition.rejected);

  @override
  bool isPointerAllowed(PointerEvent event) =>
      super.isPointerAllowed(event) && (acceptsPointer?.call(event) ?? true);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    // The hit-test transform retains the inset scale at touch-down. A sheet
    // that expands to fill the window continues tracking in window points.
    super.addAllowedPointer(
      iosWindowCoordinates && event.kind == PointerDeviceKind.touch
          ? event.transformed(null)
          : event,
    );
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent && event.kind == PointerDeviceKind.touch) {
      onTouchRelease?.call(event);
    }
    super.handleEvent(event);
  }
}

/// Lets Android drag the surface from a region that does not scroll.
class AndroidSheetDragRegion extends StatefulWidget {
  const AndroidSheetDragRegion({
    super.key,
    required this.drag,
    required this.child,
    this.waitForChildGesture = false,
    this.onlyCatchSettling = false,
  });

  final AndroidSheetDirectDrag drag;
  final Widget child;
  final bool waitForChildGesture;
  final bool onlyCatchSettling;

  @override
  State<AndroidSheetDragRegion> createState() => _AndroidSheetDragRegionState();
}

class _AndroidSheetDragRegionState extends State<AndroidSheetDragRegion> {
  final _trackers = <int, AndroidScrollVelocityTracker>{};
  _AndroidDirectPan? _pan;

  void _finish(double? velocity) {
    final moved = _pan == _AndroidDirectPan.dragging;
    _pan = null;
    _trackers.clear();
    if (moved) widget.drag.release(velocity);
  }

  @override
  Widget build(BuildContext context) {
    if (!ScrollConfiguration.of(
      context,
    ).dragDevices.contains(PointerDeviceKind.touch)) {
      return widget.child;
    }
    final touchSlop = MediaQuery.gestureSettingsOf(context).touchSlop ?? 8;
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: {
        _SheetVerticalDragRecognizer:
            GestureRecognizerFactoryWithHandlers<_SheetVerticalDragRecognizer>(
              () => _SheetVerticalDragRecognizer(
                supportedDevices: const {PointerDeviceKind.touch},
              ),
              (gesture) => gesture
                ..onlyAcceptDragOnThreshold = true
                ..dragStartBehavior = DragStartBehavior.start
                ..gestureSettings = DeviceGestureSettings(
                  // True Sheet waits through three times the touch slop
                  // before taking over from a gesture handler in its body.
                  touchSlop: widget.waitForChildGesture
                      ? touchSlop * 3 - precisionErrorTolerance
                      : touchSlop,
                )
                ..minFlingDistance = 0
                ..velocityTrackerBuilder = (event) {
                  return _trackers[event.pointer] =
                      AndroidScrollVelocityTracker(event.kind);
                }
                ..onTouchRelease = (event) {
                  _trackers[event.pointer]?.addRelease(event.timeStamp);
                }
                ..onDown = (_) {
                  gesture.onlyAcceptDragOnThreshold = true;
                  if (widget.drag.catchSettle()) {
                    _pan = _AndroidDirectPan.dragging;
                    gesture.acceptOnDown();
                  } else if (widget.onlyCatchSettling) {
                    gesture.rejectOnDown();
                  }
                }
                ..onStart = (_) {
                  _pan ??= _AndroidDirectPan.awaitingCapture;
                }
                ..onUpdate = (details) {
                  if (_pan == _AndroidDirectPan.awaitingCapture) {
                    _pan = _AndroidDirectPan.captured;
                  } else if (details.delta.dy != 0) {
                    _pan = _AndroidDirectPan.dragging;
                    widget.drag.update(details.delta.dy);
                  }
                }
                ..onEnd = (details) {
                  _finish(details.primaryVelocity);
                }
                ..onCancel = () => _finish(null),
            ),
      },
      child: widget.child,
    );
  }
}

class _IosSheetVelocityTracker extends VelocityTracker {
  _IosSheetVelocityTracker(this._scroll, this._pullingSheet)
    : super.withKind(_scroll.kind);

  final VelocityTracker _scroll;
  final bool Function() _pullingSheet;
  ({Duration time, Offset position})? _firstSample;
  ({Duration time, Offset position})? _lastSample;
  double _lastSpeed = 0;
  double _previousSpeed = 0;

  @override
  void addPosition(Duration time, Offset position) {
    _scroll.addPosition(time, position);
    final last = _lastSample;
    if (last != null && time > last.time) {
      final interval = time - last.time;
      final speed =
          (position.dy - last.position.dy) *
          Duration.microsecondsPerSecond /
          interval.inMicroseconds;
      // Delivery can merge adjacent moves. Use their mean for both intervals
      // when the latest sample spans two frames after movement has started.
      _previousSpeed =
          last != _firstSample && interval >= const Duration(milliseconds: 25)
          ? speed
          : _lastSpeed;
      _lastSpeed = speed;
    }
    final sample = (time: time, position: position);
    _firstSample ??= sample;
    _lastSample = sample;
  }

  @override
  VelocityEstimate? getVelocityEstimate() {
    final first = _firstSample;
    final last = _lastSample;
    if (first == null || last == null || !_pullingSheet()) {
      return _scroll.getVelocityEstimate();
    }
    // UIKit's pan retains the two latest movement intervals through a hold.
    return VelocityEstimate(
      pixelsPerSecond: Offset(0, _previousSpeed * .8 + _lastSpeed * .2),
      confidence: 1,
      duration: last.time - first.time,
      offset: last.position - first.position,
    );
  }
}

enum _AndroidDirectPan { awaitingCapture, captured, dragging }

// UIKit begins a sheet pan after ten points of finger travel.
const iosSheetTouchSlop = 10.0;

class _SheetBodyPanState extends State<SheetBodyPan> {
  ScrollHoldController? _hold;
  Drag? _drag;
  DragStartDetails? _initialContact;
  bool _listOwnsDrag = false;
  bool _nativeTouch = false;
  bool _sheetResizedDuringDrag = false;
  bool? _androidMovingUp;
  _AndroidDirectPan? _androidDirectPan;
  bool _androidNeedsScrollDrag = false;
  final _androidVelocityTrackers = <int, AndroidScrollVelocityTracker>{};
  double? _androidListDensity;
  double _touchSlop = iosSheetTouchSlop;
  SheetBodyPullScope? _sheetPull;
  double _bodyPull = 0;

  ScrollPosition? get _draggablePosition {
    final position = widget.controller.positions.singleOrNull;
    if (position == null ||
        !position.physics.shouldAcceptUserOffset(position)) {
      return null;
    }
    return position;
  }

  bool get _androidAtExpandedOffset {
    final extent = widget.extentController;
    final highest = widget.androidHighestDetent;
    return highest != null &&
        extent != null &&
        extent.isAttached &&
        extent.size >= highest - precisionErrorTolerance;
  }

  void _update(DragUpdateDetails details) {
    if (_androidDirectPan case final directPan?) {
      if (directPan == _AndroidDirectPan.awaitingCapture) {
        _androidDirectPan = _AndroidDirectPan.captured;
      } else if (details.delta.dy != 0) {
        _androidDirectPan = _AndroidDirectPan.dragging;
        widget.androidDirectDrag?.update(details.delta.dy);
      }
      return;
    }
    if (_drag == null && !_androidNeedsScrollDrag) return;
    final androidListDensity = _androidListDensity;
    final contact = _initialContact;
    if (contact != null) {
      if (!_nativeTouch && contact.kind != PointerDeviceKind.touch) {
        _initialContact = null;
        return;
      }
      final moved = (details.globalPosition.dy - contact.globalPosition.dy)
          .abs();
      if (moved <= _touchSlop) return;

      final viewport = widget.androidDirectDrag == null
          ? null
          : widget.scrollingExpandsSheet
          ? context.findRenderObject()
          : _draggablePosition?.context.storageContext.findRenderObject();
      if (viewport case final RenderBox viewport
          when !(Offset.zero & viewport.size).contains(
            viewport.globalToLocal(details.globalPosition),
          )) {
        // Material intercepts a move outside the scrolling child, then
        // ViewDragHelper captures on the next move delivered to the sheet.
        _initialContact = null;
        _androidDirectPan = _AndroidDirectPan.awaitingCapture;
        _androidNeedsScrollDrag = false;
        _hold?.cancel();
        return;
      }
      if (widget.onAndroidRelease != null || androidListDensity != null) {
        // ScrollView truncates each Y coordinate to an integer physical pixel
        // before comparing it with ViewConfiguration's touch slop.
        final density =
            androidListDensity ?? MediaQuery.devicePixelRatioOf(context);

        final pixels =
            (_physicalY(details.globalPosition.dy, density) -
                    _physicalY(contact.globalPosition.dy, density))
                .abs();
        if (pixels <= (_touchSlop * density).round()) return;
      }
      _initialContact = null;

      // A locked Android sheet lets the list consume the intercepting MOVE
      // in either direction, just as ScrollView does.
      if (androidListDensity != null) return;

      // Android's nested upward intercept starts at the new finger position.
      // A downward pull keeps the part of the update beyond touch slop.
      if (!_nativeTouch && details.delta.dy < 0) return;
      final delta =
          (details.localPosition.dy - contact.localPosition.dy) *
          (1 - _touchSlop / moved);
      details = _withDelta(details, delta);
    }

    if (androidListDensity != null) {
      final y = details.globalPosition.dy;
      final pixels =
          _physicalY(y, androidListDensity) -
          _physicalY(y - details.delta.dy, androidListDensity);
      if (pixels != 0) {
        _drag?.update(_withDelta(details, pixels / androidListDensity));
      }
      return;
    }

    final tracksAndroidRelease = widget.onAndroidRelease != null;
    if ((!_nativeTouch && !tracksAndroidRelease) || _listOwnsDrag) {
      _drag?.update(details);
      return;
    }
    final sheetPull = _nativeTouch ? _sheetPull : null;
    if (sheetPull != null &&
        (_bodyPull > 0 || (details.delta.dy > 0 && sheetPull.canPull()))) {
      final position = _draggablePosition;
      if (_bodyPull > 0 ||
          (position != null && position.pixels == position.minScrollExtent)) {
        final remaining = _bodyPull + details.delta.dy;
        _bodyPull = remaining.clamp(0.0, double.infinity);
        sheetPull.update(_bodyPull);
        if (remaining >= 0) return;
        details = _withDelta(details, remaining);
      }
    }

    if (_nativeTouch &&
        !widget.scrollingExpandsSheet &&
        !_sheetResizedDuringDrag &&
        details.delta.dy < 0) {
      if (_draggablePosition case final position?) _startIosListDrag(position);
    }
    if (_listOwnsDrag) {
      _drag?.update(details);
      return;
    }

    final extent = widget.extentController;
    if (extent == null || !extent.isAttached) {
      _updateScrollDrag(details);
      return;
    }
    final oldHeight = extent.pixels;
    final androidFling = widget.androidFlingState;
    final listPosition = androidFling == null
        ? null
        : widget.controller.positions.singleOrNull;
    final previousOffset = listPosition?.pixels;
    if (!_expandAndroidBeforeScrolling(extent, details.delta.dy)) {
      _updateScrollDrag(details);
    }
    if (!extent.isAttached) return;

    final expandedBy = extent.pixels - oldHeight;
    if (expandedBy != 0) _sheetResizedDuringDrag = true;
    if (tracksAndroidRelease && expandedBy != 0) {
      // ScrollView adds the parent movement during this MOVE to the touch
      // sample it feeds to VelocityTracker, including the move at the detent.
      final density = MediaQuery.devicePixelRatioOf(context);
      final translation =
          ((oldHeight * density).round() - (extent.pixels * density).round()) /
          density;
      for (final tracker in _androidVelocityTrackers.values) {
        tracker.offsetLatestSample(
          details.sourceTimeStamp,
          Offset(0, translation),
        );
      }
    }
    if (tracksAndroidRelease &&
        (expandedBy != 0 || _androidMovingUp != null) &&
        details.delta.dy != 0) {
      _androidMovingUp = details.delta.dy < 0;
    }

    // The platform sheet consumes only the distance to the upper detent.
    // Give the list the rest of this update without waiting for another move.
    final remaining = details.delta.dy + expandedBy;
    if (expandedBy > 0 && remaining < -precisionErrorTolerance) {
      _updateScrollDrag(_withDelta(details, remaining));
    } else if (expandedBy < 0 &&
        remaining > precisionErrorTolerance &&
        sheetPull?.canPull() == true) {
      _bodyPull = remaining;
      sheetPull!.update(remaining);
    }
    final scrollOffset = listPosition?.pixels;
    androidFling?.updateDrag(
      expanding: details.delta.dy < 0 && _androidAtExpandedOffset,
      scrollOffset: scrollOffset != previousOffset ? scrollOffset : null,
    );
  }

  bool _expandAndroidBeforeScrolling(
    DraggableScrollableController extent,
    double delta,
  ) {
    final highest = widget.androidHighestDetent;
    if (highest == null || delta >= 0 || extent.size >= highest) return false;
    if (!widget.scrollingExpandsSheet && _androidMovingUp == null) return false;
    final position = _draggablePosition;
    if (position == null || position.pixels <= position.minScrollExtent) {
      return false;
    }

    // Material offers an upward move to the sheet before the scrolled list.
    // Resize the sheet without changing the list's offset. The outer pan
    // continues while jumpTo ends the scroll position's current activity.
    extent.jumpTo(
      math.min(extent.pixelsToSize(extent.pixels - delta), highest),
    );
    _androidNeedsScrollDrag = true;
    return true;
  }

  void _updateScrollDrag(DragUpdateDetails details) {
    if (_androidNeedsScrollDrag) {
      _androidNeedsScrollDrag = false;
      if (_draggablePosition case final position?) {
        _startScrollDrag(
          position,
          DragStartDetails(
            sourceTimeStamp: details.sourceTimeStamp,
            globalPosition: details.globalPosition,
            localPosition: details.localPosition,
          ),
        );
      }
    }
    _drag?.update(details);
  }

  void _startScrollDrag(ScrollPosition position, DragStartDetails details) {
    final drag = _drag = position.drag(details, () {
      _drag = null;
      _listOwnsDrag = false;
    });
    if (!widget.canDragSheet && _nativeTouch) {
      if (position is ScrollPositionWithSingleContext) {
        _startIosListDrag(position);
      }
      return;
    }
    if ((!widget.canDragSheet ||
            (!widget.scrollingExpandsSheet &&
                (widget.onAndroidRelease != null || !_nativeTouch))) &&
        drag is ScrollDragController &&
        position is ScrollPositionWithSingleContext) {
      drag.updateDelegate(
        _IndependentSheetListDrag(
          position,
          widget.canDragSheet ? () => _androidMovingUp != null : null,
        ),
      );
      _listOwnsDrag = !widget.canDragSheet;
    }
  }

  void _startIosListDrag(ScrollPosition position) {
    final drag = _drag;
    if (drag is ScrollDragController &&
        position is ScrollPositionWithSingleContext) {
      _listOwnsDrag = true;
      drag.updateDelegate(_IosSheetListDrag(position));
    }
  }

  bool _acceptsListPointer(PointerEvent event) {
    final position = _draggablePosition;
    if (position == null || position.axisDirection != AxisDirection.down) {
      return false;
    }
    final storage = position.context.storageContext;
    if (storage.widget case final Scrollable scrollable) {
      final behavior =
          scrollable.scrollBehavior ?? ScrollConfiguration.of(storage);
      if (!behavior.dragDevices.contains(event.kind)) return false;
    }
    final viewport = storage.findRenderObject();
    return viewport is RenderBox &&
        (Offset.zero & viewport.size).contains(
          viewport.globalToLocal(event.position),
        );
  }

  DragUpdateDetails _withDelta(DragUpdateDetails details, double dy) =>
      DragUpdateDetails(
        sourceTimeStamp: details.sourceTimeStamp,
        globalPosition: details.globalPosition,
        localPosition: details.localPosition,
        delta: Offset(0, dy),
        primaryDelta: dy,
      );

  int _physicalY(double dy, double density) {
    final y = dy * density;
    return (y + precisionErrorTolerance * y.sign).truncate();
  }

  void _cancel() {
    _hold?.cancel();
    _drag?.cancel();
    _finishAndroidDrag(null);
    if (_bodyPull > 0) {
      _bodyPull = 0;
      _sheetPull?.release(null);
    }
  }

  void _finishAndroidDrag(double? velocity) {
    _androidVelocityTrackers.clear();
    final directPan = _androidDirectPan;
    _androidDirectPan = null;
    final movingUp = _androidMovingUp;
    _androidMovingUp = null;
    _androidNeedsScrollDrag = false;
    if (directPan != null) {
      if (directPan == _AndroidDirectPan.dragging) {
        widget.androidDirectDrag?.release(velocity);
      }
      return;
    }
    if (widget.canDragSheet && _androidAtExpandedOffset) {
      widget.androidFlingState?.expandFromScroll();
    }
    if (movingUp != null) widget.onAndroidRelease?.call(movingUp, velocity);
  }

  @override
  void dispose() {
    _hold?.cancel();
    _drag?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    if (widget.scrollingExpandsSheet &&
        !behavior.dragDevices.contains(PointerDeviceKind.touch)) {
      return widget.child;
    }
    final ios = widget.platform == TargetPlatform.iOS;
    final gestureSettings = ios
        ? const DeviceGestureSettings(touchSlop: iosSheetTouchSlop)
        : DeviceGestureSettings(
            touchSlop: MediaQuery.gestureSettingsOf(context).touchSlop ?? 8,
          );
    final scrollVelocityTracker = behavior.velocityTrackerBuilder(context);
    VelocityTracker trackVelocity(PointerEvent event) {
      if (ios) {
        return _IosSheetVelocityTracker(
          scrollVelocityTracker(event),
          () => _bodyPull > 0,
        );
      }
      if (event.kind != PointerDeviceKind.touch) {
        return scrollVelocityTracker(event);
      }
      final tracker = AndroidScrollVelocityTracker(event.kind);
      if (widget.onAndroidRelease != null) {
        _androidVelocityTrackers[event.pointer] = tracker;
      }
      return tracker;
    }

    return RawGestureDetector(
      excludeFromSemantics: !widget.replacesScrollableDrag,
      gestures: {
        _SheetVerticalDragRecognizer:
            GestureRecognizerFactoryWithHandlers<_SheetVerticalDragRecognizer>(
              () => _SheetVerticalDragRecognizer(
                supportedDevices: !widget.scrollingExpandsSheet
                    ? null
                    : widget.replacesScrollableDrag
                    ? behavior.dragDevices
                    : const {PointerDeviceKind.touch},
              ),
              (gesture) {
                gesture
                  ..acceptsPointer = widget.scrollingExpandsSheet
                      ? null
                      : _acceptsListPointer
                  ..iosWindowCoordinates = widget.iosWindowCoordinates
                  ..onTouchRelease = (event) {
                    if (_androidDirectPan != null) {
                      _androidVelocityTrackers[event.pointer]?.addRelease(
                        event.timeStamp,
                      );
                    }
                  }
                  ..dragStartBehavior = DragStartBehavior.down
                  ..onlyAcceptDragOnThreshold = true
                  ..gestureSettings = gestureSettings
                  ..velocityTrackerBuilder = trackVelocity
                  ..multitouchDragStrategy = behavior.getMultitouchDragStrategy(
                    context,
                  )
                  ..onDown = (_) {
                    final position = _draggablePosition;
                    if (position == null) return;
                    gesture
                      ..minFlingDistance = position.physics.minFlingDistance
                      ..minFlingVelocity = position.physics.minFlingVelocity
                      ..maxFlingVelocity = position.physics.maxFlingVelocity;
                    _hold = position.hold(() => _hold = null);
                  }
                  ..onStart = (details) {
                    final position = _draggablePosition;
                    if (position == null) return;
                    if (!ios && details.kind == PointerDeviceKind.touch) {
                      // ScrollView tests the release speed once the drag has
                      // already crossed touch slop.
                      gesture.minFlingDistance = 0;
                    }
                    _androidMovingUp = null;
                    _sheetResizedDuringDrag = false;
                    _androidListDensity =
                        widget.platform == TargetPlatform.android &&
                            !widget.canDragSheet &&
                            details.kind == PointerDeviceKind.touch
                        ? MediaQuery.devicePixelRatioOf(context)
                        : null;
                    _nativeTouch =
                        ios &&
                        (!widget.replacesScrollableDrag ||
                            details.kind == PointerDeviceKind.touch);
                    _touchSlop = gestureSettings.touchSlop!;
                    _initialContact = _nativeTouch || !ios ? details : null;
                    if (widget.onAndroidRelease != null) {
                      _androidNeedsScrollDrag = true;
                      return;
                    }
                    _sheetPull = SheetBodyPullScope.maybeOf(context);
                    _startScrollDrag(position, details);
                    if (_nativeTouch &&
                        !_listOwnsDrag &&
                        position.pixels > position.minScrollExtent) {
                      _startIosListDrag(position);
                    }
                  }
                  ..onUpdate = _update
                  ..onEnd = (details) {
                    if (_bodyPull > 0) {
                      _drag?.cancel();
                      _bodyPull = 0;
                      _sheetPull?.release(details.primaryVelocity);
                    } else {
                      _hold?.cancel();
                      final consumed =
                          (widget.androidScrollConsumesFling ??
                              widget.scrollingExpandsSheet) &&
                          widget.androidFlingState?.consumesFling(
                                atExpandedOffset: _androidAtExpandedOffset,
                              ) ==
                              true;
                      _drag?.end(
                        consumed
                            ? DragEndDetails(
                                primaryVelocity: 0,
                                globalPosition: details.globalPosition,
                                localPosition: details.localPosition,
                              )
                            : details,
                      );
                      _finishAndroidDrag(details.primaryVelocity);
                    }
                  }
                  ..onCancel = _cancel;
              },
            ),
      },
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) =>
            _listOwnsDrag &&
            notification.metrics.pixels < notification.metrics.minScrollExtent,
        child: widget.replacesScrollableDrag
            ? widget.child
            : ScrollConfiguration(
                behavior: behavior.copyWith(
                  dragDevices: {...behavior.dragDevices}
                    ..remove(PointerDeviceKind.touch),
                ),
                child: widget.child,
              ),
      ),
    );
  }
}
