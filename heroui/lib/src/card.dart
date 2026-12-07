// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'theme.dart';

enum HeroCardVariant { defaultSurface, secondary, transparent, tertiary }

class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    this.header,
    required this.child,
    this.footer,
    this.variant = HeroCardVariant.defaultSurface,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget? header, footer;
  final Widget child;
  final HeroCardVariant variant;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final raised =
        variant != HeroCardVariant.transparent &&
        HeroTheme.brightnessOf(context) == Brightness.light;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: switch (variant) {
          HeroCardVariant.defaultSurface => t.surface,
          HeroCardVariant.secondary => t.surfaceSecondary,
          HeroCardVariant.tertiary => t.surfaceTertiary,
          HeroCardVariant.transparent => null,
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
              ]
            : null,
        borderRadius: BorderRadius.circular(t.surfaceRadius),
      ),
      child: Padding(
        padding: padding,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: t.foreground),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null) ...[header!, const SizedBox(height: 12)],
              child,
              if (footer != null) ...[const SizedBox(height: 12), footer!],
            ],
          ),
        ),
      ),
    );
  }
}
