import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animation_curve.dart';
import 'overlay_shadow.dart';
import 'theme.dart';
import 'theme_background.dart';

const heroPopoverEnterDuration = Duration(milliseconds: 200);
const heroPopoverExitDuration = Duration(milliseconds: 150);

/// Edge of the trigger used to position a popover.
enum HeroPopoverPlacement { bottom, top, left, right }

/// Alignment along the edge. Horizontal start and end honor text direction.
enum HeroPopoverAlignment { start, center, end }

/// Width of the anchored panel before applying its explicit constraints.
enum HeroPopoverWidth {
  /// Fit the width requested by the content.
  contentFit,

  /// Use the current width of the trigger.
  trigger,

  /// Fill the available width within the screen insets.
  full,
}

/// Wraps a popover layer with a transition driven from zero to one.
typedef HeroPopoverTransitionBuilder =
    Widget Function(BuildContext context, double progress, Widget child);

Widget buildHeroPopoverOverlayFrame(
  BuildContext context,
  Widget child, {
  required double entrance,
  required double exit,
  HeroPopoverTransitionBuilder? enterBuilder,
  HeroPopoverTransitionBuilder? exitBuilder,
}) {
  final entered =
      enterBuilder?.call(context, entrance, child) ??
      Opacity(
        opacity: heroNativeEaseInOutQuad.transform(entrance),
        child: child,
      );
  return exitBuilder?.call(context, exit, entered) ??
      Opacity(
        opacity: 1 - heroNativeEaseInOutQuad.transform(exit),
        child: entered,
      );
}

/// Positions a popover inside an existing overlay or full-size stack.
///
/// [anchor] is measured in the same coordinate space as the panel. Callers
/// manage the panel's visibility and any surrounding scrim or dismissal.
class HeroPopoverPanel extends StatelessWidget {
  const HeroPopoverPanel({
    super.key,
    required this.anchor,
    required this.constraints,
    required this.semanticLabel,
    required this.child,
    this.placement = HeroPopoverPlacement.bottom,
    this.alignment = HeroPopoverAlignment.start,
    this.width = HeroPopoverWidth.contentFit,
    this.modal = false,
    this.animation,
    this.exitAnimation,
    this.enterTransition,
    this.exitTransition,
    this.fadeOnlyOnExit = false,
    this.showArrow = false,
    this.offset = 9,
    this.alignOffset = 0,
    this.outlineColor,
    this.shadowColor,
    this.background = defaultHeroThemeBackground,
    this.decorateSurface = true,
    this.flipOnCollision = true,
  }) : assert(offset >= 0 && offset < double.infinity),
       assert(
         alignOffset > double.negativeInfinity && alignOffset < double.infinity,
       );

  final Rect? anchor;
  final BoxConstraints constraints;
  final String semanticLabel;
  final Widget child;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;
  final HeroPopoverWidth width;
  final bool modal;
  final Animation<double>? animation;

  /// Independently applies exit motion as the value moves from one to zero.
  /// Moving it back toward one undoes the exit from its current frame.
  final Animation<double>? exitAnimation;

  /// Replaces the stock appearance during the entrance or exit.
  ///
  /// Entrance progress runs from hidden to shown. Exit progress runs from
  /// shown to hidden, and stays at zero until the panel begins to close.
  final HeroPopoverTransitionBuilder? enterTransition, exitTransition;

  /// Fades the panel in place during its independent exit animation.
  final bool fadeOnlyOnExit;
  final bool showArrow;

  /// Space in logical pixels between the trigger and the panel surface.
  final double offset;
  final double alignOffset;
  final Color? outlineColor;
  final Color? shadowColor;
  final Widget? background;

  /// Whether to paint the standard popover surface around [child].
  final bool decorateSurface;

  /// Whether to try the opposite edge before shifting inside the viewport.
  final bool flipOnCollision;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final content = DefaultTextStyle.merge(
      style: TextStyle(color: tokens.foreground),
      child: child,
    );
    final panel = Semantics(
      container: !modal,
      scopesRoute: modal,
      namesRoute: modal,
      label: semanticLabel,
      explicitChildNodes: true,
      child: decorateSurface
          ? HeroPopoverSurface(
              outlineColor: outlineColor,
              shadowColor: shadowColor,
              background: background,
              child: content,
            )
          : content,
    );
    final motion = animation;
    final departure = exitAnimation;
    final distance = math.min(offset, 12.0);
    final entryOffset = switch (placement) {
      HeroPopoverPlacement.top => Offset(0, distance),
      HeroPopoverPlacement.bottom => Offset(0, -distance),
      HeroPopoverPlacement.left => Offset(distance, 0),
      HeroPopoverPlacement.right => Offset(-distance, 0),
    };
    final layout = _PopoverLayout(
      anchor: anchor,
      padding: MediaQuery.viewPaddingOf(context),
      insets: MediaQuery.viewInsetsOf(context),
      placement: placement,
      alignment: alignment,
      width: width,
      direction: Directionality.of(context),
      constraints: constraints,
      gap: offset,
      alignOffset: alignOffset,
      flipOnCollision: flipOnCollision,
    );
    Widget transition(Widget child) => motion == null && departure == null
        ? child
        : AnimatedBuilder(
            animation: Listenable.merge([motion, departure]),
            child: child,
            builder: (context, child) {
              final value = motion?.value ?? 1.0;
              final reversing =
                  departure == null &&
                  motion?.status == AnimationStatus.reverse;
              final progress = reversing
                  ? 1 - Curves.easeOut.transform(1 - value)
                  : Curves.easeOut.transform(value);
              final exiting =
                  departure != null &&
                  (departure.status == AnimationStatus.reverse ||
                      departure.status == AnimationStatus.dismissed);
              final exitCurve = fadeOnlyOnExit
                  ? heroNativeEaseInOutQuad
                  : Curves.easeOut;
              final exit = departure != null
                  ? exitCurve.transform(1 - departure.value)
                  : 0.0;
              final stockEntry = enterTransition == null ? progress : 1.0;
              final stockExit = exitTransition == null ? exit : 0.0;
              final exitDisplacement = fadeOnlyOnExit ? 0.0 : stockExit;
              final opacity = stockEntry * (1 - stockExit);
              final content =
                  enterTransition?.call(context, value, child!) ?? child!;
              final transitioned =
                  exitTransition?.call(
                    context,
                    1 - (departure?.value ?? 1),
                    content,
                  ) ??
                  content;
              return IgnorePointer(
                ignoring: progress == 0 || exiting,
                child: Opacity(
                  opacity: opacity,
                  alwaysIncludeSemantics: true,
                  child: HeroPopoverOpacity(
                    opacity: opacity,
                    child: Transform.translate(
                      offset: entryOffset * (1 - stockEntry + exitDisplacement),
                      child: Transform.scale(
                        scale: reversing ? 1 : .97 + .03 * stockEntry,
                        child: transitioned,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
    if (!showArrow || anchor == null) {
      return CustomSingleChildLayout(
        delegate: layout,
        child: transition(panel),
      );
    }
    const extent = _PopoverArrowPainter.outset;
    return LayoutBuilder(
      builder: (_, viewport) => CustomSingleChildLayout(
        delegate: layout,
        child: transition(
          Stack(
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: [
              panel,
              Positioned(
                left: -extent,
                top: -extent,
                right: -extent,
                bottom: -extent,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _PopoverArrowPainter(
                      layout: layout,
                      viewport: viewport.biggest,
                      fill: tokens.overlay,
                      stroke: outlineColor ?? tokens.border,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shares popover opacity with descendants painted in separate overlay layers.
class HeroPopoverOpacity extends InheritedWidget {
  const HeroPopoverOpacity({
    super.key,
    required this.opacity,
    required super.child,
  });

  final double opacity;

  static double of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<HeroPopoverOpacity>()
          ?.opacity ??
      1;

  @override
  bool updateShouldNotify(HeroPopoverOpacity oldWidget) =>
      opacity != oldWidget.opacity;
}

/// Paints popup contents independently of their layout and transition.
class HeroPopoverSurface extends StatelessWidget {
  const HeroPopoverSurface({
    super.key,
    required this.child,
    this.outlineColor,
    this.shadowColor,
    this.showShadow = true,
    this.background = defaultHeroThemeBackground,
  });

  final Widget child;
  final Color? outlineColor;
  final Color? shadowColor;
  final bool showShadow;
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final radius = BorderRadius.circular(tokens.surfaceRadius);
    final side = outlineColor == null
        ? BorderSide.none
        : BorderSide(color: outlineColor!);
    final shape = Theme.of(context).platform == TargetPlatform.iOS
        ? RoundedSuperellipseBorder(borderRadius: radius, side: side)
        : RoundedRectangleBorder(borderRadius: radius, side: side);
    final useOverlayShadow = showShadow && shadowColor == null;
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: useOverlayShadow && !dark ? heroOverlayShadows : null,
      ),
      child: Material(
        color: tokens.overlay,
        elevation: showShadow && shadowColor != null ? 8 : 0,
        shadowColor: shadowColor,
        surfaceTintColor: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(
          foregroundPainter: useOverlayShadow && dark
              ? HeroOverlayInsetShadowPainter(shape)
              : null,
          child: heroBackgroundBehind(
            // Keep the menu contents mounted when a submenu takes over the
            // surrounding surface's background.
            resolveHeroThemeBackground(
                  context,
                  background,
                  fallbackColor: tokens.overlay,
                ) ??
                const SizedBox.shrink(),
            child,
          ),
        ),
      ),
    );
  }
}

class _PopoverArrowPainter extends CustomPainter {
  _PopoverArrowPainter({
    required this.layout,
    required this.viewport,
    required this.fill,
    required this.stroke,
  });

  static const outset = 11.0;

  final _PopoverLayout layout;
  final Size viewport;
  final Color fill, stroke;

  double _crossAxis(double center, double extent) {
    final inset = math.min(22.0, extent / 2);
    return center.clamp(inset, extent - inset);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final panel = Size(size.width - 2 * outset, size.height - 2 * outset);
    if (panel.isEmpty) return;
    final anchor = layout.anchor!;
    final origin = layout.getPositionForChild(viewport, panel);
    final target = anchor.center - origin;
    final edge = layout._visibleEdge(layout._bounds(viewport), anchor, panel);
    final (point, rotation) = switch (edge) {
      HeroPopoverPlacement.top => (
        Offset(_crossAxis(target.dx, panel.width), panel.height),
        math.pi,
      ),
      HeroPopoverPlacement.bottom => (
        Offset(_crossAxis(target.dx, panel.width), 0),
        0.0,
      ),
      HeroPopoverPlacement.left => (
        Offset(panel.width, _crossAxis(target.dy, panel.height)),
        math.pi / 2,
      ),
      HeroPopoverPlacement.right => (
        Offset(0, _crossAxis(target.dy, panel.height)),
        -math.pi / 2,
      ),
    };
    canvas.save();
    canvas.translate(point.dx + outset, point.dy + outset);
    canvas.rotate(rotation);
    canvas.translate(-10, -11);
    canvas.drawPath(
      Path()
        ..moveTo(.5, 11.5)
        ..lineTo(10, .5)
        ..lineTo(19.5, 11.5)
        ..close(),
      Paint()..color = fill,
    );
    canvas.drawPath(
      Path()
        ..moveTo(.5, 10.5)
        ..lineTo(8, 2.1)
        ..quadraticBezierTo(10, .5, 12, 2.1)
        ..lineTo(19.5, 10.5),
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PopoverArrowPainter oldDelegate) =>
      viewport != oldDelegate.viewport ||
      fill != oldDelegate.fill ||
      stroke != oldDelegate.stroke ||
      layout.shouldRelayout(oldDelegate.layout);
}

class _PopoverLayout extends SingleChildLayoutDelegate {
  const _PopoverLayout({
    required this.anchor,
    required this.padding,
    required this.insets,
    required this.placement,
    required this.alignment,
    required this.width,
    required this.direction,
    required this.constraints,
    required this.gap,
    required this.alignOffset,
    required this.flipOnCollision,
  });

  static const _screenMargin = 12.0;
  final double gap, alignOffset;
  final Rect? anchor;
  final EdgeInsets padding, insets;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;
  final HeroPopoverWidth width;
  final TextDirection direction;
  final BoxConstraints constraints;
  final bool flipOnCollision;

  Rect _bounds(Size size) {
    final left =
        (padding.left > insets.left ? padding.left : insets.left) +
        _screenMargin;
    final right =
        (padding.right > insets.right ? padding.right : insets.right) +
        _screenMargin;
    final top =
        (padding.top > insets.top ? padding.top : insets.top) + _screenMargin;
    final bottom =
        (padding.bottom > insets.bottom ? padding.bottom : insets.bottom) +
        _screenMargin;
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
      bounds.bottom - target.bottom - gap,
      target.top - bounds.top - gap,
    ),
    HeroPopoverPlacement.top => (
      target.top - bounds.top - gap,
      bounds.bottom - target.bottom - gap,
    ),
    HeroPopoverPlacement.left => (
      target.left - bounds.left - gap,
      bounds.right - target.right - gap,
    ),
    HeroPopoverPlacement.right => (
      bounds.right - target.right - gap,
      target.left - bounds.left - gap,
    ),
  };

  bool get _vertical =>
      placement == HeroPopoverPlacement.top ||
      placement == HeroPopoverPlacement.bottom;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints viewport) {
    final bounds = _bounds(viewport.biggest);
    final target = anchor;
    var availableWidth = bounds.width;
    var height = bounds.height;
    if (flipOnCollision && target != null && bounds.overlaps(target)) {
      final (preferred, opposite) = _spaces(bounds, target);
      final largest = preferred > opposite ? preferred : opposite;
      if (largest > 0) {
        if (_vertical) {
          height = largest;
        } else {
          availableWidth = largest;
        }
      }
    }
    final constrained = constraints.enforce(
      BoxConstraints(maxWidth: availableWidth, maxHeight: height),
    );
    return constrained.tighten(
      width: switch (width) {
        HeroPopoverWidth.contentFit => null,
        HeroPopoverWidth.trigger => target?.width,
        HeroPopoverWidth.full => availableWidth,
      },
    );
  }

  double _align(double start, double end, double child, {bool rtl = false}) {
    return switch (alignment) {
      HeroPopoverAlignment.center => (start + end - child) / 2,
      HeroPopoverAlignment.start => rtl ? end - child : start,
      HeroPopoverAlignment.end => rtl ? start : end - child,
    };
  }

  HeroPopoverPlacement _visibleEdge(Rect bounds, Rect target, Size childSize) {
    if (!flipOnCollision) return placement;
    final (preferred, opposite) = _spaces(bounds, target);
    final mainSize = _vertical ? childSize.height : childSize.width;
    final flip = preferred < mainSize && opposite > preferred;
    return !flip
        ? placement
        : switch (placement) {
            HeroPopoverPlacement.bottom => HeroPopoverPlacement.top,
            HeroPopoverPlacement.top => HeroPopoverPlacement.bottom,
            HeroPopoverPlacement.left => HeroPopoverPlacement.right,
            HeroPopoverPlacement.right => HeroPopoverPlacement.left,
          };
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final bounds = _bounds(size);
    final target = anchor;
    if (target == null) return bounds.center - childSize.center(Offset.zero);
    final edge = _visibleEdge(bounds, target, childSize);
    final double dx;
    final double dy;
    if (_vertical) {
      dx =
          _align(
            target.left,
            target.right,
            childSize.width,
            rtl: direction == TextDirection.rtl,
          ) +
          alignOffset;
      dy = edge == HeroPopoverPlacement.bottom
          ? target.bottom + gap
          : target.top - gap - childSize.height;
    } else {
      dx = edge == HeroPopoverPlacement.right
          ? target.right + gap
          : target.left - gap - childSize.width;
      dy = _align(target.top, target.bottom, childSize.height) + alignOffset;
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
      width != oldDelegate.width ||
      direction != oldDelegate.direction ||
      constraints != oldDelegate.constraints ||
      gap != oldDelegate.gap ||
      alignOffset != oldDelegate.alignOffset ||
      flipOnCollision != oldDelegate.flipOnCollision;
}
