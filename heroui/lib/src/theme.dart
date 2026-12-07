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
    Color? neutral,
    Color? surfaceSecondary,
    Color? surfaceTertiary,
    this.controlRadius = 12,
    this.surfaceRadius = 20,
  }) : _neutral = neutral,
       _surfaceSecondary = surfaceSecondary,
       _surfaceTertiary = surfaceTertiary;

  static const light = HeroTokens(
    background: Color(0xfff7f7f8),
    surface: Colors.white,
    surfaceSecondary: Color(0xffefeff0),
    surfaceTertiary: Color(0xffeaeaeb),
    neutral: Color(0xffebebec),
    foreground: Color(0xff18181b),
    muted: Color(0xff62626b),
    border: Color(0xffdedee3),
    accent: Color(0xff006fee),
    accentForeground: Colors.white,
    danger: Color(0xffc81048),
  );
  static const dark = HeroTokens(
    background: Color(0xff111113),
    surface: Color(0xff202023),
    surfaceSecondary: Color(0xff232325),
    surfaceTertiary: Color(0xff262728),
    neutral: Color(0xff27272a),
    foreground: Color(0xfffafafa),
    muted: Color(0xffa5a5ae),
    border: Color(0xff3a3a41),
    accent: Color(0xff006fee),
    accentForeground: Colors.white,
    danger: Color(0xffff789f),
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
  final Color? _neutral, _surfaceSecondary, _surfaceTertiary;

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
    Color? neutral,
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
    accent: accent ?? this.accent,
    accentForeground: accentForeground ?? this.accentForeground,
    danger: danger ?? this.danger,
    neutral: neutral ?? _neutral,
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
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}
