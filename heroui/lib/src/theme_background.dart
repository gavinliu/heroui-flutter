import 'dart:ui' as ui show Brightness;

import 'package:flutter/widgets.dart';

import 'glass_view.dart';
import 'theme.dart';

/// Replaces a component's background or resolves it from the current theme.
class HeroThemeBackground extends StatelessWidget {
  const HeroThemeBackground({
    super.key,
    this.child,
    this.fallbackColor,
    this.forceFallbackColor = false,
  });

  final Widget? child;
  final Color? fallbackColor;
  final bool forceFallbackColor;

  /// Whether the current theme supplies an automatic background layer.
  static bool hasDefault(BuildContext context) =>
      HeroTheme.appearanceOf(context) == HeroThemeAppearance.glass;

  @override
  Widget build(BuildContext context) =>
      child ??
      (hasDefault(context)
          ? HeroGlassView(
              fallbackColor: fallbackColor,
              forceFallbackColor: forceFallbackColor,
            )
          : const SizedBox.shrink());
}

// Distinguishes an omitted background from an explicitly disabled layer.
const defaultHeroThemeBackground = SizedBox.shrink(
  key: ValueKey(#defaultHeroThemeBackground),
);

Widget? resolveHeroThemeBackground(
  BuildContext context,
  Widget? background, {
  required Color? fallbackColor,
}) {
  if (!identical(background, defaultHeroThemeBackground)) return background;
  if (fallbackColor == null || !HeroThemeBackground.hasDefault(context)) {
    return null;
  }
  return HeroThemeBackground(fallbackColor: fallbackColor);
}

/// Resolves the fill and the automatic glass layer as a pair.
(Color, Widget?) resolveHeroGlassSurface(
  BuildContext context,
  Widget? background, {
  required Color fill,
  required Color? fallbackColor,
}) {
  final layer = resolveHeroThemeBackground(
    context,
    background,
    fallbackColor: fallbackColor,
  );
  if (layer != null &&
      identical(background, defaultHeroThemeBackground) &&
      heroNativeGlassAvailable) {
    // Compositing the fill in UIKit keeps the blur from sampling the edge of
    // a separately painted Flutter shape.
    final dark = HeroTheme.brightnessOf(context) == ui.Brightness.dark;
    return (
      const Color(0x00000000),
      HeroIosBlurView(
        intensity: 25,
        tint: dark ? HeroGlassTint.dark : HeroGlassTint.light,
        foregroundColor: fill,
      ),
    );
  }
  return (fill, layer);
}

Widget heroBackgroundBehind(Widget? background, Widget child) =>
    background == null
    ? child
    : Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(child: IgnorePointer(child: background)),
          child,
        ],
      );
