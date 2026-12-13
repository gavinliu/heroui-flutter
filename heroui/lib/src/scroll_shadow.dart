// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'animation_curve.dart';
import 'indicator_transition.dart';
import 'theme.dart';

/// Builds the decorative fill for one edge using its full-opacity gradient.
typedef HeroScrollShadowGradientBuilder =
    Widget Function(BuildContext context, LinearGradient gradient);

/// Restricts the edges where [HeroScrollShadow] may paint.
///
/// `top` and `left` both select the top edge of a vertical scrollable or
/// the left edge of a horizontal scrollable. `bottom` and `right` both
/// select the opposite edge. A reversed scrollable swaps those edges.
enum HeroScrollShadowVisibility { auto, top, bottom, left, right, both, none }

/// Adds a decorative gradient wherever the child has more to scroll.
///
/// Wrap one scrollable, such as a [ListView] or [SingleChildScrollView], in a
/// suitably bounded viewport. Axis and direction are read from its scroll
/// metrics, so reversed lists and right-to-left layouts need no special
/// configuration. Nested scrollables do not control the outer shadow.
class HeroScrollShadow extends StatefulWidget {
  const HeroScrollShadow({
    super.key,
    required this.child,
    this.size = 50,
    this.color,
    this.visibility = HeroScrollShadowVisibility.auto,
    this.enabled = true,
    this.inactiveOpacity = 0,
    this.activeOpacity = 1,
    this.animate = true,
    this.gradientBuilder,
  }) : assert(size >= 0 && size < double.infinity),
       assert(inactiveOpacity >= 0 && inactiveOpacity <= 1),
       assert(activeOpacity >= 0 && activeOpacity <= 1);

  final Widget child;

  /// Gradient thickness in logical pixels. Zero disables the effect.
  /// An oversized gradient extends past the opposite edge of the viewport.
  final double size;

  /// The RGB color of the shadow, defaulting to [HeroTokens.background].
  /// The edge opacity comes from [inactiveOpacity] and [activeOpacity].
  final Color? color;

  /// A filter on eligible edges, not an override for the available extent.
  final HeroScrollShadowVisibility visibility;

  final bool enabled;

  /// Opacity at an edge with no hidden content.
  final double inactiveOpacity;

  /// Opacity once at least one quarter of [size] is hidden at an edge.
  final double activeOpacity;

  /// Animates exit when the shadow is disabled or its edge is filtered out.
  final bool animate;

  /// Replaces the gradient paint while retaining scroll-driven opacity.
  final HeroScrollShadowGradientBuilder? gradientBuilder;

  @override
  State<HeroScrollShadow> createState() => _HeroScrollShadowState();
}

typedef _ScrollEdges = ({
  AxisDirection direction,
  TextDirection? scopedDirection,
  double before,
  double after,
});

class _HeroScrollShadowState extends State<HeroScrollShadow> {
  // Native processes the CSS ease-in-out colors as 8-bit RGBA stops.
  static const _gradientAlphas = [
    255,
    252,
    243,
    227,
    205,
    176,
    144,
    111,
    79,
    50,
    28,
    12,
    3,
    0,
  ];
  static final _gradientStops = List<double>.unmodifiable(
    Iterable<double>.generate(
      _gradientAlphas.length,
      (i) => i / (_gradientAlphas.length - 1),
    ),
  );

  _ScrollEdges? _edges;
  _ScrollEdges? _pendingEdges;

  void _update(ScrollMetrics metrics, BuildContext? origin) {
    // A bounce can hide more of the content at the opposite edge. A fitted
    // viewport has no measurable overflow.
    final offset = metrics.maxScrollExtent > metrics.minScrollExtent
        ? metrics.pixels
        : metrics.minScrollExtent;
    _pendingEdges = (
      direction: metrics.axisDirection,
      scopedDirection: metrics.axis == Axis.horizontal
          ? _scopedDirection(origin)
          : null,
      before: offset - metrics.minScrollExtent,
      after: metrics.maxScrollExtent - offset,
    );

    // A viewport may correct its position during layout. Do not mark the
    // overlay dirty while an ancestor is already laying out its child.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _flush());
    } else {
      _flush();
    }
  }

  TextDirection? _scopedDirection(BuildContext? origin) {
    final direction = origin?.getInheritedWidgetOfExactType<Directionality>();
    // Resolve the ambient direction during build even if an RTL and reverse
    // change leave the physical axis and scroll metrics untouched.
    if (identical(
      direction,
      context.getInheritedWidgetOfExactType<Directionality>(),
    )) {
      return null;
    }
    return direction?.textDirection;
  }

  void _flush() {
    final next = _pendingEdges;
    if (!mounted || next == null || next == _edges) return;
    final previous = _edges;
    _edges = next;
    if (previous == null ||
        next.direction != previous.direction ||
        next.scopedDirection != previous.scopedDirection ||
        _progress(next.before) != _progress(previous.before) ||
        _progress(next.after) != _progress(previous.after)) {
      setState(() {});
    }
  }

  double _progress(double extent) =>
      widget.size == 0 ? 0 : (extent / (widget.size / 4)).clamp(0.0, 1.0);

  bool _allows(Alignment edge, bool reversed) {
    final firstEdge = (edge.x < 0 || edge.y < 0) != reversed;
    return switch (widget.visibility) {
      HeroScrollShadowVisibility.auto ||
      HeroScrollShadowVisibility.both => true,
      HeroScrollShadowVisibility.top ||
      HeroScrollShadowVisibility.left => firstEdge,
      HeroScrollShadowVisibility.bottom ||
      HeroScrollShadowVisibility.right => !firstEdge,
      HeroScrollShadowVisibility.none => false,
    };
  }

  LinearGradient _gradient(Alignment edge, Color color, double opacity) =>
      LinearGradient(
        begin: edge,
        end: Alignment(-edge.x, -edge.y),
        stops: _gradientStops,
        colors: [
          for (final alpha in _gradientAlphas)
            color.withValues(alpha: opacity * alpha / 255),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final edges = _edges;
    final shadows = <Widget>[];
    final gradientBuilder = widget.gradientBuilder;
    if (edges != null && widget.size > 0) {
      final color = widget.color ?? HeroTheme.of(context).background;
      final horizontalRtl =
          axisDirectionToAxis(edges.direction) == Axis.horizontal &&
          (edges.scopedDirection ?? Directionality.maybeOf(context)) ==
              TextDirection.rtl;
      final reversed = switch (widget.child) {
        ScrollView(:final reverse) ||
        SingleChildScrollView(:final reverse) => reverse,
        _ => axisDirectionIsReversed(edges.direction) != horizontalRtl,
      };
      final animate =
          widget.animate &&
          !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
      final (before, after) = switch (edges.direction) {
        AxisDirection.down => (Alignment.topCenter, Alignment.bottomCenter),
        AxisDirection.up => (Alignment.bottomCenter, Alignment.topCenter),
        AxisDirection.right => (Alignment.centerLeft, Alignment.centerRight),
        AxisDirection.left => (Alignment.centerRight, Alignment.centerLeft),
      };
      for (final (edge, extent) in [
        (before, edges.before),
        (after, edges.after),
      ]) {
        final visible = widget.enabled && _allows(edge, reversed);
        final opacity = visible
            ? widget.inactiveOpacity +
                  (widget.activeOpacity - widget.inactiveOpacity) *
                      _progress(extent)
            : 0.0;
        final vertical = edge.x == 0;
        shadows.add(
          Positioned(
            key: ValueKey(edge),
            top: !vertical || edge.y < 0 ? 0 : null,
            bottom: !vertical || edge.y > 0 ? 0 : null,
            left: vertical || edge.x < 0 ? 0 : null,
            right: vertical || edge.x > 0 ? 0 : null,
            width: vertical ? null : widget.size,
            height: vertical ? widget.size : null,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: HeroIndicatorTransition<double>(
                  target: opacity,
                  createTween: (value) => Tween(begin: value),
                  duration: visible || !animate
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: heroNativeEaseInOutQuad,
                  builder: (opacity, child) {
                    if (gradientBuilder != null) {
                      return Opacity(opacity: opacity, child: child);
                    }
                    if (opacity == 0) return const SizedBox.shrink();
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: _gradient(edge, color, opacity),
                      ),
                    );
                  },
                  child:
                      gradientBuilder?.call(
                        context,
                        _gradient(edge, color, 1),
                      ) ??
                      const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        );
      }
    }
    return Stack(
      fit: StackFit.passthrough,
      // Native lets a gradient larger than the viewport extend past it.
      clipBehavior: Clip.none,
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) {
            if (notification.depth == 0) {
              _update(notification.metrics, notification.context);
            }
            return false;
          },
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.depth == 0) {
                _update(notification.metrics, notification.context);
              }
              return false;
            },
            child: widget.child,
          ),
        ),
        ...shadows,
      ],
    );
  }
}
