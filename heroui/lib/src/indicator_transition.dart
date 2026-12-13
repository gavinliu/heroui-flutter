import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Tweens one indicator property and preserves its child when motion is disabled.
class HeroIndicatorTransition<T extends Object>
    extends ImplicitlyAnimatedWidget {
  const HeroIndicatorTransition({
    super.key,
    required this.target,
    required this.createTween,
    required this.builder,
    required this.child,
    required super.duration,
    required super.curve,
    this.layoutChangeTime,
  });

  final T target;
  final Tween<T> Function(T) createTween;
  final Widget Function(T, Widget) builder;
  final Widget child;

  /// Frame timestamp of a layout change that produced the new [target].
  /// Use when the new measurement arrives after the widget phase of that frame.
  final Duration? layoutChangeTime;

  @override
  AnimatedWidgetBaseState<HeroIndicatorTransition<T>> createState() =>
      _HeroIndicatorTransitionState<T>();
}

class _HeroIndicatorTransitionState<T extends Object>
    extends AnimatedWidgetBaseState<HeroIndicatorTransition<T>> {
  Tween<T>? _tween;
  T? _lastBuiltValue;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _tween =
        visitor(
              _tween,
              widget.target,
              (value) => widget.createTween(value as T),
            )
            as Tween<T>;
  }

  @override
  void didUpdateWidget(HeroIndicatorTransition<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration == Duration.zero) {
      if (controller.isAnimating) controller.value = 1;
      return;
    }
    final measuredAt = widget.layoutChangeTime;
    if (measuredAt == null ||
        measuredAt == oldWidget.layoutChangeTime ||
        widget.target == oldWidget.target) {
      return;
    }
    final elapsed =
        SchedulerBinding.instance.currentFrameTimeStamp - measuredAt;
    final previousValue = _lastBuiltValue;
    if (elapsed > Duration.zero && previousValue != null) {
      // The previous frame still painted the old tween. Continue from its
      // painted value if that tween ticked again before this rebuild.
      _tween!.begin = previousValue;
      final progress = elapsed.inMicroseconds / widget.duration.inMicroseconds;
      controller.forward(from: progress.clamp(0.0, 1.0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _tween!.evaluate(animation);
    _lastBuiltValue = value;
    return widget.builder(value, widget.child);
  }
}
