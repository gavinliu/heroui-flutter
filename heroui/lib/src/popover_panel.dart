import 'package:flutter/material.dart';

import 'theme.dart';

/// Preferred edge of the trigger, with fallback to the opposite edge.
enum HeroPopoverPlacement { bottom, top, left, right }

/// Alignment along the edge. Horizontal start and end honor text direction.
enum HeroPopoverAlignment { start, center, end }

/// The panel surface and positioning shared by modal and nonmodal popovers.
class PopoverPanel extends StatelessWidget {
  const PopoverPanel({
    super.key,
    required this.anchor,
    required this.constraints,
    required this.semanticLabel,
    required this.child,
    this.placement = HeroPopoverPlacement.bottom,
    this.alignment = HeroPopoverAlignment.start,
    this.modal = false,
  });

  final Rect? anchor;
  final BoxConstraints constraints;
  final String semanticLabel;
  final Widget child;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;
  final bool modal;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return CustomSingleChildLayout(
      delegate: _PopoverLayout(
        anchor: anchor,
        padding: MediaQuery.viewPaddingOf(context),
        insets: MediaQuery.viewInsetsOf(context),
        placement: placement,
        alignment: alignment,
        direction: Directionality.of(context),
        constraints: constraints,
      ),
      child: Semantics(
        container: !modal,
        scopesRoute: modal,
        namesRoute: modal,
        label: semanticLabel,
        explicitChildNodes: true,
        child: Material(
          color: tokens.overlay,
          elevation: 8,
          shadowColor: Colors.black38,
          borderRadius: BorderRadius.circular(tokens.surfaceRadius),
          clipBehavior: Clip.antiAlias,
          child: DefaultTextStyle.merge(
            style: TextStyle(color: tokens.foreground),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _PopoverLayout extends SingleChildLayoutDelegate {
  const _PopoverLayout({
    required this.anchor,
    required this.padding,
    required this.insets,
    required this.placement,
    required this.alignment,
    required this.direction,
    required this.constraints,
  });

  static const _gap = 8.0;
  final Rect? anchor;
  final EdgeInsets padding, insets;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;
  final TextDirection direction;
  final BoxConstraints constraints;

  Rect _bounds(Size size) {
    final left =
        (padding.left > insets.left ? padding.left : insets.left) + _gap;
    final right =
        (padding.right > insets.right ? padding.right : insets.right) + _gap;
    final top = (padding.top > insets.top ? padding.top : insets.top) + _gap;
    final bottom =
        (padding.bottom > insets.bottom ? padding.bottom : insets.bottom) +
        _gap;
    final x = left.clamp(0.0, size.width);
    final y = top.clamp(0.0, size.height);
    return Rect.fromLTRB(
      x,
      y,
      (size.width - right).clamp(x, size.width),
      (size.height - bottom).clamp(y, size.height),
    );
  }

  (double, double) _spaces(Rect bounds, Rect target) => switch (placement) {
    HeroPopoverPlacement.bottom => (
      bounds.bottom - target.bottom - _gap,
      target.top - bounds.top - _gap,
    ),
    HeroPopoverPlacement.top => (
      target.top - bounds.top - _gap,
      bounds.bottom - target.bottom - _gap,
    ),
    HeroPopoverPlacement.left => (
      target.left - bounds.left - _gap,
      bounds.right - target.right - _gap,
    ),
    HeroPopoverPlacement.right => (
      bounds.right - target.right - _gap,
      target.left - bounds.left - _gap,
    ),
  };

  bool get _vertical =>
      placement == HeroPopoverPlacement.top ||
      placement == HeroPopoverPlacement.bottom;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints viewport) {
    final bounds = _bounds(viewport.biggest);
    final target = anchor;
    var width = bounds.width;
    var height = bounds.height;
    if (target != null && bounds.overlaps(target)) {
      final (preferred, opposite) = _spaces(bounds, target);
      final largest = preferred > opposite ? preferred : opposite;
      if (largest > 0) {
        if (_vertical) {
          height = largest;
        } else {
          width = largest;
        }
      }
    }
    return constraints.enforce(
      BoxConstraints(maxWidth: width, maxHeight: height),
    );
  }

  double _align(double start, double end, double child, {bool rtl = false}) {
    return switch (alignment) {
      HeroPopoverAlignment.center => (start + end - child) / 2,
      HeroPopoverAlignment.start => rtl ? end - child : start,
      HeroPopoverAlignment.end => rtl ? start : end - child,
    };
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final bounds = _bounds(size);
    final target = anchor;
    if (target == null) return bounds.center - childSize.center(Offset.zero);
    final (preferred, opposite) = _spaces(bounds, target);
    final mainSize = _vertical ? childSize.height : childSize.width;
    final flip = preferred < mainSize && opposite > preferred;
    final edge = !flip
        ? placement
        : switch (placement) {
            HeroPopoverPlacement.bottom => HeroPopoverPlacement.top,
            HeroPopoverPlacement.top => HeroPopoverPlacement.bottom,
            HeroPopoverPlacement.left => HeroPopoverPlacement.right,
            HeroPopoverPlacement.right => HeroPopoverPlacement.left,
          };
    final double dx;
    final double dy;
    if (_vertical) {
      dx = _align(
        target.left,
        target.right,
        childSize.width,
        rtl: direction == TextDirection.rtl,
      );
      dy = edge == HeroPopoverPlacement.bottom
          ? target.bottom + _gap
          : target.top - _gap - childSize.height;
    } else {
      dx = edge == HeroPopoverPlacement.right
          ? target.right + _gap
          : target.left - _gap - childSize.width;
      dy = _align(target.top, target.bottom, childSize.height);
    }
    return Offset(
      dx.clamp(bounds.left, bounds.right - childSize.width),
      dy.clamp(bounds.top, bounds.bottom - childSize.height),
    );
  }

  @override
  bool shouldRelayout(covariant _PopoverLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      padding != oldDelegate.padding ||
      insets != oldDelegate.insets ||
      placement != oldDelegate.placement ||
      alignment != oldDelegate.alignment ||
      direction != oldDelegate.direction ||
      constraints != oldDelegate.constraints;
}
