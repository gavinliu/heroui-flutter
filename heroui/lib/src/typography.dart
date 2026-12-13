import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'android_text_layout.dart';
import 'android_text_scaler.dart';
import 'ios_text_layout.dart';
import 'theme.dart';

/// The HeroUI Native typography presets, from page titles to code snippets.
enum HeroTypographyType {
  h1(36, 40, 1),
  h2(30, 36, 2),
  h3(24, 32, 3),
  h4(20, 28, 4),
  h5(18, 28, 5),
  h6(16, 24, 6),
  body(16, 28),
  bodySm(14, 24),
  bodyXs(12, 20),
  code(14, 20);

  const HeroTypographyType(this._fontSize, this._lineHeight, [this._level]);

  final double _fontSize;
  final double _lineHeight;
  final int? _level;
}

/// Foreground treatments sourced from the active [HeroTheme].
enum HeroTypographyColor { foreground, muted }

/// Readable, scalable text using the HeroUI Native typography hierarchy.
class HeroTypography extends StatelessWidget {
  const HeroTypography(
    this.data, {
    super.key,
    this.type = HeroTypographyType.body,
    this.color = HeroTypographyColor.foreground,
    this.weight,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.truncate = false,
    this.semanticsLabel,
  }) : _usesDynamicTypeRamp = false,
       assert(maxLines == null || maxLines > 0);

  /// A heading, announced at the level associated with [type].
  const HeroTypography.heading(
    this.data, {
    super.key,
    this.type = HeroTypographyType.h1,
    this.color = HeroTypographyColor.foreground,
    this.weight,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.truncate = false,
    this.semanticsLabel,
  }) : _usesDynamicTypeRamp = true,
       assert(
         type == HeroTypographyType.h1 ||
             type == HeroTypographyType.h2 ||
             type == HeroTypographyType.h3 ||
             type == HeroTypographyType.h4 ||
             type == HeroTypographyType.h5 ||
             type == HeroTypographyType.h6,
         'A heading needs an h1 through h6 preset.',
       ),
       assert(maxLines == null || maxLines > 0);

  /// Running text in one of the three body sizes.
  const HeroTypography.paragraph(
    this.data, {
    super.key,
    this.type = HeroTypographyType.body,
    this.color = HeroTypographyColor.foreground,
    this.weight,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.truncate = false,
    this.semanticsLabel,
  }) : _usesDynamicTypeRamp = true,
       assert(
         type == HeroTypographyType.body ||
             type == HeroTypographyType.bodySm ||
             type == HeroTypographyType.bodyXs,
         'A paragraph needs a body preset.',
       ),
       assert(maxLines == null || maxLines > 0);

  /// A code snippet.
  const HeroTypography.code(
    this.data, {
    super.key,
    this.color = HeroTypographyColor.foreground,
    this.weight,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.truncate = false,
    this.semanticsLabel,
  }) : type = HeroTypographyType.code,
       _usesDynamicTypeRamp = false,
       assert(maxLines == null || maxLines > 0);

  final String data;
  final HeroTypographyType type;
  final HeroTypographyColor color;
  final bool _usesDynamicTypeRamp;

  /// Overrides the preset weight unless [style] supplies a weight.
  final FontWeight? weight;

  /// Optional overrides applied after the preset and theme colors.
  final TextStyle? style;

  final TextAlign textAlign;

  /// An optional line limit. The default is to wrap without truncating.
  final int? maxLines;

  /// Use a one-line ellipsis unless [maxLines] provides a different limit.
  final bool truncate;

  /// An optional spoken alternative to [data], for example for code.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final size = type._fontSize;
    final level = type._level;
    final heading = level != null;
    final code = type == HeroTypographyType.code;
    final tokens = HeroTheme.of(context);
    final lineLimit = maxLines ?? (truncate ? 1 : null);
    var textStyle = TextStyle(
      color: color == HeroTypographyColor.muted
          ? tokens.muted
          : tokens.foreground,
      fontFamily: code ? _codeFontFamily : null,
      fontSize: size,
      height: type._lineHeight / size,
      fontWeight: weight ?? (heading ? FontWeight.w600 : FontWeight.w400),
      letterSpacing: heading ? size * -.025 : 0,
    ).merge(style);
    TextScaler? textScaler;
    var pixelDensity = 1.0;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      textScaler = _iosTypographyScaler(
        context,
        textStyle.fontSize,
        _usesDynamicTypeRamp ? _IosTypographyRamp.forType(type) : null,
      );
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final density =
          MediaQuery.maybeDevicePixelRatioOf(context) ??
          View.maybeOf(context)?.devicePixelRatio;
      final fontSize = textStyle.fontSize;
      if (density != null && fontSize != null && fontSize > 0) {
        final scaler = AndroidTextScaler(
          MediaQuery.textScalerOf(context),
          density,
        );
        textStyle = scaler.roundStyle(textStyle);
        textScaler = TextScaler.noScaling;
        // Measure preset line boxes in the same units as Android. Custom
        // styles keep their logical units for paint and spacing overrides.
        if (style == null) {
          pixelDensity = density;
          textStyle = textStyle.copyWith(
            letterSpacing: textStyle.letterSpacing! * density,
          );
          textScaler = TextScaler.linear(density);
        }
      }
    }
    final label = Text(
      data,
      textAlign: textAlign,
      softWrap: true,
      maxLines: lineLimit,
      overflow: lineLimit == null ? null : TextOverflow.ellipsis,
      semanticsLabel: semanticsLabel,
      style: textStyle,
      textScaler: textScaler,
    );
    final text = pixelDensity == 1
        ? label
        : AndroidTextPixelLayout(density: pixelDensity, child: label);

    if (heading) {
      return Semantics(
        container: true,
        header: true,
        headingLevel: level,
        child: text,
      );
    }
    if (!code) return text;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.neutral,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: text,
        ),
      ),
    );
  }
}

enum _IosTypographyRamp {
  // Each row gives the UIFontMetrics ratio for the 12 Dynamic Type categories.
  largeTitle(41, [38, 39, 40, 41, 43, 46, 48, 52, 57, 61, 66, 70]),
  title1(34, [31, 32, 33, 34, 36, 38, 41, 46, 51, 57, 61, 68]),
  title2(28, [24, 25, 26, 28, 30, 32, 34, 41, 47, 52, 59, 66]),
  title3(25, [22, 23, 24, 25, 28, 30, 32, 38, 44, 51, 58, 65]),
  headline(22, [19, 20, 21, 22, 24, 26, 29, 34, 40, 48, 51, 62]),
  subheadline(20, [16, 18, 19, 20, 22, 24, 26, 31, 36, 43, 50, 58]),
  body(22, [19, 20, 21, 22, 24, 26, 29, 34, 40, 48, 56, 62]),
  footnote(18, [16, 16, 16, 18, 20, 22, 24, 29, 33, 40, 46, 52]);

  const _IosTypographyRamp(this._base, this._sizes);

  final int _base;
  final List<int> _sizes;

  double scaleFor(int category) => _sizes[category] / _base;

  static _IosTypographyRamp forType(HeroTypographyType type) => switch (type) {
    HeroTypographyType.h1 => largeTitle,
    HeroTypographyType.h2 => title1,
    HeroTypographyType.h3 => title2,
    HeroTypographyType.h4 => title3,
    HeroTypographyType.h5 => headline,
    HeroTypographyType.h6 => subheadline,
    HeroTypographyType.body || HeroTypographyType.bodySm => body,
    HeroTypographyType.bodyXs => footnote,
    HeroTypographyType.code => body,
  };
}

TextScaler? _iosTypographyScaler(
  BuildContext context,
  double? fontSize,
  _IosTypographyRamp? ramp,
) {
  if (fontSize == null || !fontSize.isFinite || fontSize <= 0) {
    return null;
  }
  final dynamicType = heroIosDynamicType(context);
  if (dynamicType == null) return null;
  if (ramp == null) return TextScaler.linear(dynamicType.multiplier);

  // UIFontMetrics rounds the scaled font size to the nearest screen pixel.
  // React Native applies that same multiplier to the line height.
  final density = dynamicType.density;
  final scaledSize =
      (fontSize * ramp.scaleFor(dynamicType.category) * density).round() /
      density;
  return TextScaler.linear(scaledSize / fontSize);
}

String get _codeFontFamily => kIsWeb
    ? 'monospace'
    : switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.macOS => 'Menlo',
        TargetPlatform.windows => 'Consolas',
        TargetPlatform.linux => 'DejaVu Sans Mono',
        _ => 'monospace',
      };
