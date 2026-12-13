import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'spring_curve.dart';

/// A horizontal wrap that springs surviving, keyed children into new bounds.
/// New and removed children appear and disappear immediately.
class HeroAnimatedWrap extends StatefulWidget {
  const HeroAnimatedWrap({
    super.key,
    required this.children,
    this.alignment = WrapAlignment.start,
    this.spacing = 8,
    this.runSpacing = 8,
    this.animate = true,
  });

  final List<Widget> children;
  final WrapAlignment alignment;
  final double spacing, runSpacing;
  final bool animate;

  @override
  State<HeroAnimatedWrap> createState() => _HeroAnimatedWrapState();
}

class _HeroAnimatedWrapState extends State<HeroAnimatedWrap>
    with TickerProviderStateMixin {
  @override
  Widget build(BuildContext context) => _SpringWrap(
    vsync: this,
    animate:
        widget.animate &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false),
    alignment: widget.alignment,
    spacing: widget.spacing,
    runSpacing: widget.runSpacing,
    children: widget.children,
  );
}

class _SpringWrap extends Wrap {
  const _SpringWrap({
    required this.vsync,
    required this.animate,
    required super.alignment,
    required super.spacing,
    required super.runSpacing,
    required super.children,
  });

  final TickerProvider vsync;
  final bool animate;

  @override
  RenderWrap createRenderObject(BuildContext context) => _RenderSpringWrap(
    vsync,
    animate: animate,
    alignment: alignment,
    spacing: spacing,
    runSpacing: runSpacing,
    textDirection: Directionality.maybeOf(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderWrap renderObject) {
    super.updateRenderObject(context, renderObject);
    (renderObject as _RenderSpringWrap).animate = animate;
  }
}

class _RenderSpringWrap extends RenderWrap {
  _RenderSpringWrap(
    this._vsync, {
    required bool animate,
    required super.alignment,
    required super.spacing,
    required super.runSpacing,
    required super.textDirection,
  }) : _animate = animate;

  final TickerProvider _vsync;
  Map<RenderBox, Rect> _targets = {};
  final _positionMotions = <RenderBox, _LayoutMotion>{};
  final _sizeMotions = <RenderBox, _LayoutMotion>{};
  final _pending = <RenderBox, ({Offset position, Offset velocity})>{};
  Offset? _lastLayoutOrigin;
  bool _targetsChangedSincePaint = false;
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;
  double _seconds = 0;
  bool _animate;

  bool get _hasMotions =>
      _positionMotions.isNotEmpty || _sizeMotions.isNotEmpty;

  set animate(bool value) {
    if (_animate == value) return;
    _animate = value;
    if (!value) {
      if (_sizeMotions.isNotEmpty) markNeedsLayout();
      _positionMotions.clear();
      _sizeMotions.clear();
      _pending.clear();
      _lastLayoutOrigin = null;
      _targetsChangedSincePaint = false;
      _stop();
      markNeedsPaint();
      markNeedsSemanticsUpdate();
    }
  }

  @override
  void performLayout() {
    super.performLayout();
    final targets = <RenderBox, Rect>{};
    for (var child = firstChild; child != null; child = childAfter(child)) {
      targets[child] =
          (child.parentData! as WrapParentData).offset & child.size;
    }
    final changed =
        targets.length != _targets.length ||
        targets.entries.any((entry) => _targets[entry.key] != entry.value);
    if (_animate && changed && !_targetsChangedSincePaint) {
      _capturePositions(targets.keys);
      _targetsChangedSincePaint = true;
    }
    if (_animate) _layoutAnimatedSizes(targets);
    _targets = targets;
    _positionMotions.removeWhere((child, _) => !targets.containsKey(child));
    _sizeMotions.removeWhere((child, _) => !targets.containsKey(child));
    _pending.removeWhere((child, _) => !targets.containsKey(child));
    if (!_hasMotions && _pending.isEmpty) _stop();
  }

  void _capturePositions(Iterable<RenderBox> children) {
    for (final child in children) {
      if (_targets[child] case final previous?) {
        final running = _positionMotions[child];
        _pending[child] = (
          position: running?.position(_seconds) ?? previous.topLeft,
          velocity: running?.velocity(_seconds) ?? Offset.zero,
        );
      }
    }
  }

  void _layoutAnimatedSizes(Map<RenderBox, Rect> targets) {
    for (final MapEntry(key: child, value: bounds) in targets.entries) {
      final previous = _targets[child]?.size;
      final target = bounds.size;
      var motion = _sizeMotions[child];
      if (previous != null && previous != target) {
        final end = Offset(target.width, target.height);
        final start =
            motion?.position(_seconds) ??
            Offset(previous.width, previous.height);
        motion = _sizeMotions[child] = _LayoutMotion(
          start,
          end,
          motion?.velocity(_seconds) ?? Offset.zero,
          _seconds,
        );
      }
      if (motion != null) {
        // Wrap decides line breaks from the destination sizes. Lay out the
        // surviving child's content in its animated bounds for this frame.
        final size = motion.position(_seconds);
        final animated = Size(math.max(0.0, size.dx), math.max(0.0, size.dy));
        if (animated != target) {
          child.layout(BoxConstraints.tight(animated), parentUsesSize: true);
        }
      }
    }
  }

  void _tick(Duration elapsed) {
    // Present the first step from the last painted position even if the first
    // Flutter frame arrived late. Native springs also cap later delayed steps.
    final limit = _lastTick == Duration.zero
        ? 16667
        : heroNativeSpringFrameLimitMicroseconds;
    _seconds +=
        (elapsed - _lastTick).inMicroseconds.clamp(0, limit) /
        Duration.microsecondsPerSecond;
    _lastTick = elapsed;
    if (_sizeMotions.isNotEmpty) {
      markNeedsLayout();
      _sizeMotions.removeWhere((_, motion) => motion.isDone(_seconds));
    }
    _positionMotions.removeWhere((_, motion) => motion.isDone(_seconds));
    if (!_hasMotions) _stop();
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  void _stop() {
    _ticker?.stop();
    _seconds = 0;
    _lastTick = Duration.zero;
  }

  Offset _paintOffset(RenderBox child) =>
      _positionMotions[child]?.position(_seconds) ??
      (child.parentData! as WrapParentData).offset;

  Offset _layoutOrigin() {
    RenderBox child = this;
    var parent = child.parent;
    var origin = Offset.zero;
    // Track layout placement inside the enclosing scroll or animated wrap.
    // Scrolling and paint transforms should carry the in-flight tags along.
    while (parent is RenderBox &&
        parent is! RenderAbstractViewport &&
        parent is! _RenderSpringWrap) {
      if (child.parentData case final BoxParentData data) origin += data.offset;
      child = parent;
      parent = child.parent;
    }
    return origin;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_animate) {
      final origin = _layoutOrigin();
      final correction = (_lastLayoutOrigin ?? origin) - origin;
      if (correction != Offset.zero && !_targetsChangedSincePaint) {
        // A parent can reposition the wrap without changing any child bounds.
        _capturePositions(_targets.keys);
      }
      if (_pending.isNotEmpty) {
        for (final MapEntry(:key, :value) in _pending.entries) {
          final start = value.position + correction;
          final target = _targets[key]!.topLeft;
          if (start == target) {
            _positionMotions.remove(key);
          } else if (correction != Offset.zero ||
              _positionMotions[key]?.target != target) {
            _positionMotions[key] = _LayoutMotion(
              start,
              target,
              value.velocity,
              _seconds,
            );
          }
        }
        _pending.clear();
        markNeedsSemanticsUpdate();
        if (_hasMotions) {
          final ticker = _ticker ??= _vsync.createTicker(_tick);
          if (!ticker.isActive) ticker.start();
        } else {
          _stop();
        }
      }
      _lastLayoutOrigin = origin;
      _targetsChangedSincePaint = false;
    }
    for (var child = firstChild; child != null; child = childAfter(child)) {
      context.paintChild(child, offset + _paintOffset(child));
    }
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (size.contains(position)) {
      return super.hitTest(result, position: position);
    }
    // A survivor can still be painted outside the wrap's final bounds.
    if (!_hasMotions || !hitTestChildren(result, position: position)) {
      return false;
    }
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (var child = lastChild; child != null; child = childBefore(child)) {
      final box = child;
      if (result.addWithPaintOffset(
        offset: _paintOffset(box),
        position: position,
        hitTest: (result, position) => box.hitTest(result, position: position),
      )) {
        return true;
      }
    }
    return false;
  }

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    final offset = _paintOffset(child as RenderBox);
    transform.multiply(Matrix4.translationValues(offset.dx, offset.dy, 0));
  }

  @override
  void detach() {
    if (_sizeMotions.isNotEmpty) markNeedsLayout();
    _ticker?.dispose();
    _ticker = null;
    _targets.clear();
    _positionMotions.clear();
    _sizeMotions.clear();
    _pending.clear();
    _lastLayoutOrigin = null;
    _targetsChangedSincePaint = false;
    _seconds = 0;
    _lastTick = Duration.zero;
    super.detach();
  }
}

class _LayoutMotion {
  _LayoutMotion(Offset from, this.target, Offset velocity, this.started)
    : _x = _spring(from.dx, target.dx, velocity.dx),
      _y = _spring(from.dy, target.dy, velocity.dy);

  static const _gentle = SpringDescription(
    mass: 4,
    stiffness: 900,
    damping: 120,
  );

  final HeroNativeSpringSimulation _x, _y;
  final Offset target;
  final double started;

  static HeroNativeSpringSimulation _spring(
    double from,
    double to,
    double speed,
  ) => HeroNativeSpringSimulation(
    _gentle,
    from,
    to,
    (to - from) * speed > 0 ? speed : 0,
  );

  Offset position(double time) =>
      Offset(_x.x(time - started), _y.x(time - started));

  Offset velocity(double time) =>
      Offset(_x.dx(time - started), _y.dx(time - started));

  bool isDone(double time) {
    final elapsed = time - started;
    return _x.isDone(elapsed) && _y.isDone(elapsed);
  }
}
