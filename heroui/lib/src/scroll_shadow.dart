// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'theme.dart';

/// Restricts the physical edges where [HeroScrollShadow] may paint.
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
  }) : assert(size >= 0 && size < double.infinity);

  final Widget child;

  /// Gradient thickness in logical pixels. Zero disables the effect.
  final double size;

  /// The color at the viewport edge; defaults to [HeroTokens.background].
  final Color? color;

  /// A filter on eligible edges, not an override for the available extent.
  final HeroScrollShadowVisibility visibility;

  final bool enabled;

  @override
  State<HeroScrollShadow> createState() => _HeroScrollShadowState();
}

typedef _ScrollEdges = ({AxisDirection direction, double before, double after});

class _HeroScrollShadowState extends State<HeroScrollShadow> {
  _ScrollEdges? _edges;
  _ScrollEdges? _pendingEdges;

  void _update(ScrollMetrics metrics) {
    final offset = metrics.pixels.clamp(
      metrics.minScrollExtent,
      metrics.maxScrollExtent,
    );
    _pendingEdges = (
      direction: metrics.axisDirection,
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

  void _flush() {
    if (!mounted || _pendingEdges == _edges) return;
    setState(() => _edges = _pendingEdges);
  }

  bool _allows(HeroScrollShadowVisibility edge) =>
      widget.visibility == HeroScrollShadowVisibility.auto ||
      widget.visibility == HeroScrollShadowVisibility.both ||
      widget.visibility == edge;

  @override
  Widget build(BuildContext context) {
    final edges = _edges;
    final shadows = <Widget>[];
    if (edges != null && widget.enabled && widget.size > 0) {
      final color = widget.color ?? HeroTheme.of(context).background;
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
        if (extent <= 0) continue;
        final visibility = switch (edge) {
          Alignment.topCenter => HeroScrollShadowVisibility.top,
          Alignment.bottomCenter => HeroScrollShadowVisibility.bottom,
          Alignment.centerLeft => HeroScrollShadowVisibility.left,
          _ => HeroScrollShadowVisibility.right,
        };
        if (!_allows(visibility)) continue;
        final opacity = (extent / (widget.size / 4)).clamp(0.0, 1.0);
        shadows.add(
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Align(
                  alignment: edge,
                  child: SizedBox(
                    width: edge.x == 0 ? double.infinity : widget.size,
                    height: edge.y == 0 ? double.infinity : widget.size,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: edge,
                          end: Alignment(-edge.x, -edge.y),
                          colors: [
                            color.withValues(alpha: color.a * opacity),
                            color.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }
    return Stack(
      fit: StackFit.passthrough,
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) {
            if (notification.depth == 0) _update(notification.metrics);
            return false;
          },
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.depth == 0) _update(notification.metrics);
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
