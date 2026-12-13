import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'spring_curve.dart';

/// Springs the visible height as the child expands, collapses, or changes size.
class SpringHeight extends SingleChildRenderObjectWidget {
  const SpringHeight({
    super.key,
    required this.vsync,
    required this.spring,
    required this.expanded,
    required this.animate,
    this.animateOnMount = false,
    required super.child,
  });

  final TickerProvider vsync;
  final SpringDescription spring;
  final bool expanded;
  final bool animate;
  final bool animateOnMount;

  @override
  RenderProxyBox createRenderObject(BuildContext context) =>
      _RenderSpringHeight(vsync, spring, expanded, animate, animateOnMount);

  @override
  void updateRenderObject(BuildContext context, RenderProxyBox renderObject) =>
      (renderObject as _RenderSpringHeight).update(spring, expanded, animate);
}

/// Lays out the content at its full size and springs the visible extent. New
/// layouts can change the target while the panel's current position is moving.
class _RenderSpringHeight extends RenderProxyBox {
  _RenderSpringHeight(
    TickerProvider vsync,
    this._spring,
    this._expanded,
    this._animate,
    this._animateOnMount,
  ) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  SpringDescription _spring;
  bool _expanded, _animate;
  final bool _animateOnMount;
  Simulation? _simulation;
  double? _target;
  double _extent = 0;
  double _velocity = 0;
  double _elapsed = 0;

  void update(SpringDescription spring, bool expanded, bool animate) {
    _spring = spring;
    if (_expanded == expanded && _animate == animate) return;
    _expanded = expanded;
    _animate = animate;
    markNeedsLayout();
  }

  void _tick(Duration elapsed) {
    _elapsed = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    if (_simulation!.isDone(_elapsed)) _ticker.stop();
    markNeedsLayout();
  }

  BoxConstraints _contentConstraints(BoxConstraints constraints) =>
      constraints.copyWith(minHeight: 0, maxHeight: double.infinity);

  Size _viewportSize(BoxConstraints constraints, Size content, double extent) =>
      constraints.constrain(Size(content.width, math.max(0, extent)));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final content = child!.getDryLayout(_contentConstraints(constraints));
    final target = _expanded ? content.height : 0.0;
    var extent = _extent;
    if (!_animate || (_target == null && !_animateOnMount)) {
      extent = target;
    } else if (target == _target) {
      extent = _simulation?.x(_elapsed) ?? _extent;
    }
    return _viewportSize(constraints, content, extent);
  }

  @override
  void performLayout() {
    child!.layout(_contentConstraints(constraints), parentUsesSize: true);
    final contentSize = child!.size;
    final target = _expanded ? contentSize.height : 0.0;
    if (!_animate || (_target == null && !_animateOnMount)) {
      _ticker.stop();
      _simulation = null;
      _extent = target;
      _velocity = 0;
    } else if (target != _target) {
      // A tick may precede a disclosure update in the same frame. Retarget
      // from the last layout so the outgoing spring cannot advance it again.
      final simulation = HeroNativeSpringSimulation(
        _spring,
        _extent,
        target,
        _velocity,
      ).withFrameStepLimit();
      _simulation = simulation;
      _velocity = simulation.dx(0);
      _elapsed = 0;
      _ticker.stop();
      _ticker.start();
    } else if (_simulation case final simulation?) {
      _extent = simulation.x(_elapsed);
      _velocity = simulation.dx(_elapsed);
      if (!_ticker.isActive) _simulation = null;
    }
    _target = target;
    size = _viewportSize(constraints, contentSize, _extent);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
