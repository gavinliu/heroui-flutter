// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'theme.dart';

enum HeroCardVariant { defaultSurface, secondary, transparent }

class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    this.header,
    required this.child,
    this.footer,
    this.variant = HeroCardVariant.defaultSurface,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget? header, footer;
  final Widget child;
  final HeroCardVariant variant;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: switch (variant) {
          HeroCardVariant.defaultSurface => t.surface,
          HeroCardVariant.secondary => t.background,
          HeroCardVariant.transparent => Colors.transparent,
        },
        border: Border.all(color: t.border),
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
              if (footer != null) ...[const SizedBox(height: 16), footer!],
            ],
          ),
        ),
      ),
    );
  }
}
