import 'package:flutter/material.dart';

import 'field_shadow.dart';
import 'theme.dart';
import 'theme_background.dart';

enum HeroSurfaceVariant { defaultSurface, secondary, tertiary, transparent }

/// A themed layer that leaves its content layout to the caller.
class HeroSurface extends StatelessWidget {
  const HeroSurface({
    super.key,
    required this.child,
    this.variant = HeroSurfaceVariant.defaultSurface,
    this.padding = const EdgeInsets.all(16),
    this.background = defaultHeroThemeBackground,
    this.clipBehavior = Clip.antiAlias,
    this.shape,
  });

  final Widget child;
  final HeroSurfaceVariant variant;
  final EdgeInsetsGeometry padding;

  /// Decoration that fills the surface behind the padded content.
  /// Omit it for the theme default or set it to null to suppress the layer.
  final Widget? background;

  /// Clips content to the surface shape. Set to [Clip.none] to allow overflow.
  final Clip clipBehavior;

  /// Overrides the themed outline used for the fill, shadow, and clipping.
  final ShapeBorder? shape;

  /// Whether the nearest surface has a non-transparent variant.
  static bool isOnSurface(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_HeroSurfaceScope>();
    return scope != null && scope.variant != HeroSurfaceVariant.transparent;
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final radius = BorderRadius.circular(t.surfaceRadius);
    final roundedRectangle = RoundedRectangleBorder(borderRadius: radius);
    final continuous = Theme.of(context).platform == TargetPlatform.iOS;
    final shape =
        this.shape ??
        (continuous
            ? RoundedSuperellipseBorder(borderRadius: radius)
            : roundedRectangle);
    final color = switch (variant) {
      HeroSurfaceVariant.defaultSurface => t.surface,
      HeroSurfaceVariant.secondary => t.surfaceSecondary,
      HeroSurfaceVariant.tertiary => t.surfaceTertiary,
      HeroSurfaceVariant.transparent => null,
    };
    final raised =
        variant != HeroSurfaceVariant.transparent &&
        HeroTheme.brightnessOf(context) == Brightness.light;
    final shadows = raised
        ? const [
            _SurfaceShadow(
              color: Color(0x0a000000),
              offset: Offset(0, 2),
              blurRadius: 4,
            ),
            _SurfaceShadow(
              color: Color(0x0f000000),
              offset: Offset(0, 1),
              blurRadius: 2,
            ),
            _SurfaceShadow(color: Color(0x0f000000), blurRadius: 1),
          ]
        : null;
    final content = Padding(
      padding: padding,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: t.foreground),
        child: child,
      ),
    );
    final resolvedBackground = resolveHeroThemeBackground(
      context,
      background,
      fallbackColor: color,
    );
    // Keep the content mounted when the theme changes its background or shadow.
    final layers = Stack(
      fit: StackFit.passthrough,
      clipBehavior: resolvedBackground == null ? Clip.none : Clip.hardEdge,
      children: [
        if (resolvedBackground != null)
          Positioned.fill(
            child: IgnorePointer(
              child:
                  identical(background, defaultHeroThemeBackground) &&
                      clipBehavior == Clip.none
                  ? ClipPath(
                      clipper: ShapeBorderClipper(shape: shape),
                      child: resolvedBackground,
                    )
                  : resolvedBackground,
            ),
          ),
        content,
      ],
    );
    final fill = DecoratedBox(
      decoration: continuous || this.shape != null
          ? ShapeDecoration(color: color, shape: shape)
          : BoxDecoration(color: color, borderRadius: radius),
      child: clipBehavior == Clip.none
          ? layers
          : ClipPath(
              clipper: ShapeBorderClipper(shape: shape),
              clipBehavior: clipBehavior,
              child: layers,
            ),
    );
    return _HeroSurfaceScope(
      variant: variant,
      child: CustomPaint(
        painter: shadows == null
            ? null
            : HeroExteriorShadow(
                this.shape ?? roundedRectangle,
                shadows: shadows,
                textDirection: this.shape == null
                    ? null
                    : Directionality.maybeOf(context),
              ),
        child: fill,
      ),
    );
  }
}

class _SurfaceShadow extends BoxShadow {
  const _SurfaceShadow({
    required super.color,
    required super.blurRadius,
    super.offset,
  });

  // Native's CSS box-shadow uses half the blur radius as the Gaussian sigma.
  @override
  double get blurSigma => blurRadius / 2;
}

class _HeroSurfaceScope extends InheritedWidget {
  const _HeroSurfaceScope({required this.variant, required super.child});

  final HeroSurfaceVariant variant;

  @override
  bool updateShouldNotify(_HeroSurfaceScope oldWidget) =>
      variant != oldWidget.variant;
}
