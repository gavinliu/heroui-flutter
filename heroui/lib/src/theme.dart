// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Semantic colors and corner radii shared by all HeroUI controls.
@immutable
class HeroTokens {
  const HeroTokens({
    required this.background,
    required this.surface,
    required this.foreground,
    required this.muted,
    required this.border,
    required this.accent,
    required this.accentForeground,
    required this.danger,
    Color? separator,
    Color? neutral,
    Color? field,
    Color? overlay,
    Color? surfaceSecondary,
    Color? surfaceTertiary,
    this.controlRadius = 14,
    this.surfaceRadius = 24,
  }) : _separator = separator,
       _neutral = neutral,
       _field = field,
       _overlay = overlay,
       _surfaceSecondary = surfaceSecondary,
       _surfaceTertiary = surfaceTertiary;

  static const light = HeroTokens(
    background: Color(0xfff5f5f5),
    surface: Colors.white,
    surfaceSecondary: Color(0xffefeff0),
    surfaceTertiary: Color(0xffeaeaeb),
    neutral: Color(0xffebebec),
    foreground: Color(0xff18181b),
    muted: Color(0xff71717a),
    border: Color(0xffdedee0),
    separator: Color(0xffaaaaad),
    accent: Color(0xff0485f7),
    accentForeground: Color(0xfffcfcfc),
    danger: Color(0xffff383c),
  );
  static const dark = HeroTokens(
    background: Color(0xff060607),
    surface: Color(0xff18181b),
    surfaceSecondary: Color(0xff232325),
    surfaceTertiary: Color(0xff262728),
    neutral: Color(0xff27272a),
    foreground: Color(0xfffcfcfc),
    muted: Color(0xff9f9fa9),
    border: Color(0xff28282c),
    separator: Color(0xff47474b),
    accent: Color(0xff0485f7),
    accentForeground: Color(0xfffcfcfc),
    danger: Color(0xffdb3b3e),
  );

  final Color background,
      surface,
      foreground,
      muted,
      border,
      accent,
      accentForeground,
      danger;
  final double controlRadius, surfaceRadius;
  final Color? _neutral, _surfaceSecondary, _surfaceTertiary, _field, _overlay;

  final Color? _separator;

  /// Paint for visual dividers; custom palettes fall back to [border].
  Color get separator => _separator ?? border;

  Color get field => _field ?? surface;
  Color get overlay => _overlay ?? surface;

  /// Fill for secondary surfaces.
  Color get surfaceSecondary => _surfaceSecondary ?? background;

  /// Fill for tertiary surfaces.
  Color get surfaceTertiary => _surfaceTertiary ?? neutral;

  /// Neutral fill shared by controls with a subdued visual emphasis.
  Color get neutral => _neutral ?? background;

  HeroTokens copyWith({
    Color? background,
    Color? surface,
    Color? foreground,
    Color? muted,
    Color? border,
    Color? accent,
    Color? accentForeground,
    Color? danger,
    Color? separator,
    Color? neutral,
    Color? field,
    Color? overlay,
    Color? surfaceSecondary,
    Color? surfaceTertiary,
    double? controlRadius,
    double? surfaceRadius,
  }) => HeroTokens(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    foreground: foreground ?? this.foreground,
    muted: muted ?? this.muted,
    border: border ?? this.border,
    separator: separator ?? _separator,
    accent: accent ?? this.accent,
    accentForeground: accentForeground ?? this.accentForeground,
    danger: danger ?? this.danger,
    neutral: neutral ?? _neutral,
    field: field ?? _field,
    overlay: overlay ?? _overlay,
    surfaceSecondary: surfaceSecondary ?? _surfaceSecondary,
    surfaceTertiary: surfaceTertiary ?? _surfaceTertiary,
    controlRadius: controlRadius ?? this.controlRadius,
    surfaceRadius: surfaceRadius ?? this.surfaceRadius,
  );
}

/// A subtree-scoped theme that works inside a Material or Cupertino app.
/// A nested theme inherits its parent's mode and tokens unless overridden.
class HeroTheme extends StatelessWidget {
  const HeroTheme({
    super.key,
    this.mode,
    this.light,
    this.dark,
    required this.child,
  });

  final ThemeMode? mode;
  final HeroTokens? light, dark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final parent = _resolve(context);
    return _HeroScope(
      value: (mode ?? parent.$1, light ?? parent.$2, dark ?? parent.$3),
      child: child,
    );
  }

  static (ThemeMode, HeroTokens, HeroTokens) _resolve(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_HeroScope>()?.value ??
        (ThemeMode.system, HeroTokens.light, HeroTokens.dark);
  }

  static Brightness brightnessOf(BuildContext context) {
    return switch (_resolve(context).$1) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system =>
        MediaQuery.maybePlatformBrightnessOf(context) ??
            View.of(context).platformDispatcher.platformBrightness,
    };
  }

  static HeroTokens of(BuildContext context) {
    final (_, light, dark) = _resolve(context);
    return brightnessOf(context) == Brightness.dark ? dark : light;
  }
}

class _HeroScope extends InheritedWidget {
  const _HeroScope({required this.value, required super.child});
  final (ThemeMode, HeroTokens, HeroTokens) value;
  @override
  bool updateShouldNotify(_HeroScope oldWidget) => value != oldWidget.value;
}

/// Provides a local Material bridge for text input, menus and ink effects
/// without requiring the surrounding application to use MaterialApp.
class HeroControlScope extends StatelessWidget {
  const HeroControlScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final brightness = HeroTheme.brightnessOf(context);
    final direction = Directionality.maybeOf(context);
    final material = Material(type: MaterialType.transparency, child: child);
    return Theme(
      data: ThemeData(
        brightness: brightness,
        useMaterial3: true,
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: t.accent,
              brightness: brightness,
            ).copyWith(
              primary: t.accent,
              onPrimary: t.accentForeground,
              surface: t.surface,
              onSurface: t.foreground,
              error: t.danger,
              onSurfaceVariant: t.muted,
              outline: t.border,
            ),
        splashFactory: InkRipple.splashFactory,
      ),
      child: Localizations.override(
        context: context,
        delegates: const [DefaultMaterialLocalizations.delegate],
        // The fallback Material localizations must not reset a scoped RTL
        // subtree to the ambient locale's default text direction.
        child: direction == null
            ? material
            : Directionality(textDirection: direction, child: material),
      ),
    );
  }
}
