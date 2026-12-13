import 'dart:math' as math;
import 'dart:ui' show ColorSpace;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'theme.dart';

bool get heroNativeGlassAvailable =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// UIKit blur styles available on [HeroGlassView].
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
/// iOS uses a native blur. Other platforms composite [fallbackColor] over the
/// theme background in linear-light sRGB and paint the resulting opaque color.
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
    if (heroNativeGlassAvailable && !forceFallbackColor) {
      final brightness = HeroTheme.brightnessOf(context);
      background = HeroIosBlurView(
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

class HeroIosBlurView extends StatefulWidget {
  const HeroIosBlurView({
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
  State<HeroIosBlurView> createState() => _IosGlassViewState();
}

class _IosGlassViewState extends State<HeroIosBlurView> {
  static const _viewType = 'dev.heroui/glass_view';
  MethodChannel? _channel;

  Map<String, Object> get _configuration => {
    'intensity': widget.intensity.clamp(1.0, 100.0),
    'tint': widget.tint.name,
    'sheetMaterial': widget.sheetMaterial,
    if (widget.foregroundColor case final color?)
      'foregroundColor': color
          .withValues(colorSpace: ColorSpace.sRGB)
          .toARGB32(),
  };

  @override
  void didUpdateWidget(HeroIosBlurView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.intensity != widget.intensity ||
        oldWidget.tint != widget.tint ||
        oldWidget.sheetMaterial != widget.sheetMaterial ||
        oldWidget.foregroundColor != widget.foregroundColor) {
      _channel?.invokeMethod<void>('configure', _configuration);
    }
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: _viewType,
    creationParams: _configuration,
    creationParamsCodec: const StandardMessageCodec(),
    hitTestBehavior: PlatformViewHitTestBehavior.transparent,
    onPlatformViewCreated: (id) {
      if (!mounted) return;
      _channel = MethodChannel('$_viewType/$id');
      _channel!.invokeMethod<void>('configure', _configuration);
    },
  );
}
