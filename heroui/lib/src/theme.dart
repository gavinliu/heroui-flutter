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
    this.dangerForeground = const Color(0xfffcfcfc),
    this.success = const Color(0xff17c964),
    this.successForeground = const Color(0xff18181b),
    this.warning = const Color(0xfff5a524),
    this.warningForeground = const Color(0xff18181b),
    Color? separator,
    Color? neutral,
    Color? field,
    Color? fieldBorder,
    Color? overlay,
    Color? surfaceSecondary,
    Color? surfaceTertiary,
    this.controlRadius = 14,
    this.surfaceRadius = 24,
  }) : _separator = separator,
       _neutral = neutral,
       _field = field,
       _fieldBorder = fieldBorder,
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
    warning: Color(0xfff7b750),
  );

  final Color background,
      surface,
      foreground,
      muted,
      border,
      accent,
      accentForeground,
      danger,
      dangerForeground,
      success,
      successForeground,
      warning,
      warningForeground;
  final double controlRadius, surfaceRadius;
  final Color? _neutral, _surfaceSecondary, _surfaceTertiary, _field, _overlay;

  final Color? _separator, _fieldBorder;

  /// Paint for visual dividers; custom palettes fall back to [border].
  Color get separator => _separator ?? border;

  Color get field => _field ?? surface;

  /// Resting field outline. Falls back to the general border when unspecified.
  Color get fieldBorder => _fieldBorder ?? border;

  /// The explicit field outline override, if the palette specifies one.
  Color? get configuredFieldBorder => _fieldBorder;
  Color get overlay => _overlay ?? surface;

  /// Fill for secondary surfaces.
  Color get surfaceSecondary => _surfaceSecondary ?? background;

  /// Fill for tertiary surfaces.
  Color get surfaceTertiary => _surfaceTertiary ?? neutral;

  /// Neutral fill shared by controls with a subdued visual emphasis.
  Color get neutral => _neutral ?? background;

  Color get accentSoft => _softFill(accent);
  Color get dangerSoft => _softFill(danger);
  Color get successSoft => _softFill(success);
  Color get warningSoft => _softFill(warning);

  // Uniwind's native runtime resolves variable color mixes in sRGB.
  Color get accentSoftForeground => Color.lerp(accent, foreground, .20)!;
  Color get dangerSoftForeground => Color.lerp(danger, foreground, .20)!;
  Color get successSoftForeground => Color.lerp(success, foreground, .30)!;
  Color get warningSoftForeground => Color.lerp(warning, foreground, .35)!;

  Color get neutralHover => Color.lerp(neutral, foreground, .04)!;

  static Color _softFill(Color color) =>
      color.withAlpha((color.a * .15 * 255).round());

  HeroTokens copyWith({
    Color? background,
    Color? surface,
    Color? foreground,
    Color? muted,
    Color? border,
    Color? accent,
    Color? accentForeground,
    Color? danger,
    Color? dangerForeground,
    Color? success,
    Color? successForeground,
    Color? warning,
    Color? warningForeground,
    Color? separator,
    Color? neutral,
    Color? field,
    Color? fieldBorder,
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
    dangerForeground: dangerForeground ?? this.dangerForeground,
    success: success ?? this.success,
    successForeground: successForeground ?? this.successForeground,
    warning: warning ?? this.warning,
    warningForeground: warningForeground ?? this.warningForeground,
    neutral: neutral ?? _neutral,
    field: field ?? _field,
    fieldBorder: fieldBorder ?? _fieldBorder,
    overlay: overlay ?? _overlay,
    surfaceSecondary: surfaceSecondary ?? _surfaceSecondary,
    surfaceTertiary: surfaceTertiary ?? _surfaceTertiary,
    controlRadius: controlRadius ?? this.controlRadius,
    surfaceRadius: surfaceRadius ?? this.surfaceRadius,
  );
}

/// Background appearance for the components in a [HeroTheme] subtree.
enum HeroThemeAppearance { standard, glass }

/// A subtree-scoped theme that works inside a Material or Cupertino app.
/// A nested theme inherits its parent's mode, tokens and appearance.
class HeroTheme extends StatelessWidget {
  const HeroTheme({
    super.key,
    this.mode,
    this.light,
    this.dark,
    this.appearance,
    required this.child,
  });

  final ThemeMode? mode;
  final HeroTokens? light, dark;
  final HeroThemeAppearance? appearance;
  final Widget child;

  static const _defaults = (
    ThemeMode.system,
    HeroTokens.light,
    HeroTokens.dark,
    HeroThemeAppearance.standard,
  );

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_HeroScope>();
    final parent = scope?.value ?? _defaults;
    return _HeroScope(
      modeSource: mode == null ? scope?.modeSource : context,
      value: (
        mode ?? parent.$1,
        light ?? parent.$2,
        dark ?? parent.$3,
        appearance ?? parent.$4,
      ),
      child: child,
    );
  }

  static (ThemeMode, HeroTokens, HeroTokens, HeroThemeAppearance) _resolve(
    BuildContext context,
  ) {
    return context.dependOnInheritedWidgetOfExactType<_HeroScope>()?.value ??
        _defaults;
  }

  static HeroThemeAppearance appearanceOf(BuildContext context) =>
      _resolve(context).$4;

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
    final (_, light, dark, _) = _resolve(context);
    return brightnessOf(context) == Brightness.dark ? dark : light;
  }
}

({
  ThemeMode mode,
  HeroTokens light,
  HeroTokens dark,
  HeroThemeAppearance appearance,
  Object? modeSource,
})
heroThemeSettingsOf(BuildContext context) {
  final scope = context.dependOnInheritedWidgetOfExactType<_HeroScope>();
  final (mode, light, dark, appearance) = scope?.value ?? HeroTheme._defaults;
  return (
    mode: mode,
    light: light,
    dark: dark,
    appearance: appearance,
    modeSource: scope?.modeSource,
  );
}

class _HeroScope extends InheritedTheme {
  const _HeroScope({
    required this.value,
    required this.modeSource,
    required super.child,
  });
  final (ThemeMode, HeroTokens, HeroTokens, HeroThemeAppearance) value;
  final Object? modeSource;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      _HeroScope(value: value, modeSource: modeSource, child: child);

  @override
  bool updateShouldNotify(_HeroScope oldWidget) =>
      value != oldWidget.value || modeSource != oldWidget.modeSource;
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
    final ambient = Theme.of(context);
    final inheritedText = DefaultTextStyle.of(context).style;
    final material = Material(type: MaterialType.transparency, child: child);
    final bridge = ThemeData(
      brightness: brightness,
      platform: ambient.platform,
      useMaterial3: true,
      fontFamily:
          inheritedText.fontFamily ?? ambient.textTheme.bodyMedium?.fontFamily,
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
    );
    return Theme(
      data: bridge.copyWith(
        textTheme: bridge.textTheme.copyWith(
          bodyMedium: bridge.textTheme.bodyMedium?.copyWith(
            letterSpacing: ambient.textTheme.bodyMedium?.letterSpacing,
          ),
        ),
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
