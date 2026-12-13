import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Expands a child's pointer target without changing its layout.
class HeroHitSlop extends SingleChildRenderObjectWidget {
  const HeroHitSlop({
    super.key,
    required this.insets,
    this.padding = EdgeInsets.zero,
    required super.child,
  });

  final EdgeInsets insets;
  final EdgeInsetsGeometry padding;

  @override
  RenderPadding createRenderObject(BuildContext context) => _RenderHitSlop(
    insets,
    padding: padding,
    textDirection: Directionality.maybeOf(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderPadding renderObject) {
    (renderObject as _RenderHitSlop)
      ..insets = insets
      ..padding = padding
      ..textDirection = Directionality.maybeOf(context);
  }
}

class _RenderHitSlop extends RenderPadding {
  _RenderHitSlop(this.insets, {required super.padding, super.textDirection});

  EdgeInsets insets;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final target = child;
    if (target == null || target.size.isEmpty) return false;
    final origin = (target.parentData! as BoxParentData).offset;
    final bounds = origin & target.size;
    if (bounds.contains(position)) {
      return super.hitTest(result, position: position);
    }
    if (!insets.inflateRect(bounds).contains(position)) return false;

    final local = position - origin;
    final clamped = Offset(
      local.dx.clamp(0.0, target.size.width * .9999),
      local.dy.clamp(0.0, target.size.height * .9999),
    );
    return result.addWithPaintOffset(
      offset: position - clamped,
      position: position,
      hitTest: (result, position) => target.hitTest(result, position: position),
    );
  }
}
