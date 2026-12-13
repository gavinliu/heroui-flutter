import 'dart:math' as math;
import 'dart:ui' show ColorSpace, ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'theme.dart';

bool get heroUsesBlurredGlass =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// Material tints available on [HeroGlassView].
enum HeroGlassTint {
  extraLight,
  light,
  dark,
  regular,
  prominent,
  systemUltraThinMaterial,
  systemThinMaterial,
  systemMaterial,
  systemThickMaterial,
  systemChromeMaterial,
  systemUltraThinMaterialLight,
  systemThinMaterialLight,
  systemMaterialLight,
  systemThickMaterialLight,
  systemChromeMaterialLight,
  systemUltraThinMaterialDark,
  systemThinMaterialDark,
  systemMaterialDark,
  systemThickMaterialDark,
  systemChromeMaterialDark,
}

/// A frosted layer that fills its bounds behind [child].
///
/// On iOS the glass uses a Flutter backdrop filter. Other platforms composite
/// [fallbackColor] over the theme background in linear-light sRGB.
class HeroGlassView extends StatelessWidget {
  const HeroGlassView({
    super.key,
    this.intensity = 25,
    this.tint,
    this.fallbackColor,
    this.forceFallbackColor = false,
    this.overlayColor,
    this.child,
  });

  /// Blur intensity on a scale of 0 to 100.
  final double intensity;

  /// The default follows the active Hero theme brightness.
  final HeroGlassTint? tint;

  /// The theme's overlay color is used when omitted.
  final Color? fallbackColor;

  /// Paint the opaque fallback on iOS as well.
  final bool forceFallbackColor;

  /// An optional color composited over the glass and behind [child].
  final Color? overlayColor;

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final Widget background;
    if (heroUsesBlurredGlass && !forceFallbackColor) {
      final brightness = HeroTheme.brightnessOf(context);
      background = HeroBlurView(
        intensity: intensity,
        tint:
            tint ??
            (brightness == Brightness.dark
                ? HeroGlassTint.dark
                : HeroGlassTint.light),
        foregroundColor: overlayColor,
      );
    } else {
      final theme = HeroTheme.of(context);
      final fill = flattenHeroGlassColor(
        fallbackColor ?? theme.overlay,
        theme.background,
      );
      final overlay = overlayColor;
      background = ColoredBox(
        color: overlay == null
            ? fill
            : Color.alphaBlend(
                overlay.withValues(colorSpace: ColorSpace.sRGB),
                fill,
              ),
      );
    }
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: IgnorePointer(child: background)),
        child ?? const SizedBox.expand(),
      ],
    );
  }
}

Color flattenHeroGlassColor(Color foreground, Color background) {
  final fg = foreground.withValues(colorSpace: ColorSpace.sRGB);
  final bg = background.withValues(colorSpace: ColorSpace.sRGB);
  double linear(double channel) => channel <= .04045
      ? channel / 12.92
      : math.pow((channel + .055) / 1.055, 2.4).toDouble();
  int blend(double front, double back) {
    final value = fg.a * linear(front) + (1 - fg.a) * linear(back);
    final encoded = value <= .0031308
        ? value * 12.92
        : 1.055 * math.pow(value, 1 / 2.4) - .055;
    return (encoded * 255).clamp(0, 255).round();
  }

  return Color.fromARGB(
    255,
    blend(fg.r, bg.r),
    blend(fg.g, bg.g),
    blend(fg.b, bg.b),
  );
}

class HeroBlurView extends StatelessWidget {
  const HeroBlurView({
    super.key,
    required this.intensity,
    required this.tint,
    this.sheetMaterial = false,
    this.foregroundColor,
  });

  final double intensity;
  final HeroGlassTint tint;
  final bool sheetMaterial;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final strength = intensity.clamp(0.0, 100.0) / 100;
    final dark = switch (tint) {
      HeroGlassTint.dark ||
      HeroGlassTint.systemUltraThinMaterialDark ||
      HeroGlassTint.systemThinMaterialDark ||
      HeroGlassTint.systemMaterialDark ||
      HeroGlassTint.systemThickMaterialDark ||
      HeroGlassTint.systemChromeMaterialDark => true,
      HeroGlassTint.extraLight ||
      HeroGlassTint.light ||
      HeroGlassTint.systemUltraThinMaterialLight ||
      HeroGlassTint.systemThinMaterialLight ||
      HeroGlassTint.systemMaterialLight ||
      HeroGlassTint.systemThickMaterialLight ||
      HeroGlassTint.systemChromeMaterialLight => false,
      _ => HeroTheme.brightnessOf(context) == Brightness.dark,
    };
    final opacity = switch (tint) {
      HeroGlassTint.systemUltraThinMaterial ||
      HeroGlassTint.systemUltraThinMaterialLight ||
      HeroGlassTint.systemUltraThinMaterialDark => .22,
      HeroGlassTint.systemThinMaterial ||
      HeroGlassTint.systemThinMaterialLight ||
      HeroGlassTint.systemThinMaterialDark => .30,
      HeroGlassTint.systemThickMaterial ||
      HeroGlassTint.systemThickMaterialLight ||
      HeroGlassTint.systemThickMaterialDark => .56,
      HeroGlassTint.prominent ||
      HeroGlassTint.systemChromeMaterial ||
      HeroGlassTint.systemChromeMaterialLight ||
      HeroGlassTint.systemChromeMaterialDark => .65,
      _ => .38,
    };
    final sigma = strength * (sheetMaterial ? 24 : 20);
    final tintColor = (dark ? const Color(0xff18181b) : const Color(0xfffafafa))
        .withValues(alpha: strength * (sheetMaterial ? .73 : opacity));
    return ClipRect(
      child: BackdropFilter(
        enabled: strength > 0,
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: ColoredBox(
          color: Color.alphaBlend(
            foregroundColor ?? const Color(0x00000000),
            tintColor,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
