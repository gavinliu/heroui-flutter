// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'surface.dart';
import 'theme.dart';

enum HeroCardVariant { defaultSurface, secondary, transparent, tertiary }

class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    this.header,
    required this.child,
    this.footer,
    this.title,
    this.description,
    this.variant = HeroCardVariant.defaultSurface,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget? header, footer;
  final Widget child;
  final String? title, description;
  final HeroCardVariant variant;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    return HeroSurface(
      variant: switch (variant) {
        HeroCardVariant.defaultSurface => HeroSurfaceVariant.defaultSurface,
        HeroCardVariant.secondary => HeroSurfaceVariant.secondary,
        HeroCardVariant.tertiary => HeroSurfaceVariant.tertiary,
        HeroCardVariant.transparent => HeroSurfaceVariant.transparent,
      },
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (title != null || description != null || header != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                if (title != null)
                  Semantics(
                    header: true,
                    child: Text(
                      title!,
                      style: TextStyle(
                        color: t.foreground,
                        fontSize: 18,
                        height: 28 / 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                if (description != null)
                  Text(
                    description!,
                    style: TextStyle(color: t.muted, fontSize: 16, height: 1.5),
                  ),
                ?header,
              ],
            ),
          child,
          ?footer,
        ],
      ),
    );
  }
}
