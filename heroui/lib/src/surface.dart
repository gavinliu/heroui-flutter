import 'package:flutter/material.dart';

import 'theme.dart';

enum HeroSurfaceVariant { defaultSurface, secondary, tertiary, transparent }

/// A themed layer that leaves its content layout to the caller.
class HeroSurface extends StatelessWidget {
  const HeroSurface({
    super.key,
    required this.child,
    this.variant = HeroSurfaceVariant.defaultSurface,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final HeroSurfaceVariant variant;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final raised =
        variant != HeroSurfaceVariant.transparent &&
        HeroTheme.brightnessOf(context) == Brightness.light;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: switch (variant) {
          HeroSurfaceVariant.defaultSurface => t.surface,
          HeroSurfaceVariant.secondary => t.surfaceSecondary,
          HeroSurfaceVariant.tertiary => t.surfaceTertiary,
          HeroSurfaceVariant.transparent => null,
        },
        boxShadow: raised
            ? const [
                BoxShadow(
                  color: Color(0x0a000000),
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
                BoxShadow(
                  color: Color(0x0f000000),
                  offset: Offset(0, 1),
                  blurRadius: 2,
                ),
                BoxShadow(color: Color(0x0f000000), blurRadius: 1),
              ]
            : null,
        borderRadius: BorderRadius.circular(t.surfaceRadius),
      ),
      // Don't clip keyboard focus indicators drawn by composed controls.
      child: Padding(
        padding: padding,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: t.foreground),
          child: child,
        ),
      ),
    );
  }
}
