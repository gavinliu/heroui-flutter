import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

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
  }) : assert(maxLines == null || maxLines > 0);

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
  }) : assert(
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
  }) : assert(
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
       assert(maxLines == null || maxLines > 0);

  final String data;
  final HeroTypographyType type;
  final HeroTypographyColor color;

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
    final text = Text(
      data,
      textAlign: textAlign,
      softWrap: true,
      maxLines: lineLimit,
      overflow: lineLimit == null ? null : TextOverflow.ellipsis,
      semanticsLabel: semanticsLabel,
      style: TextStyle(
        color: color == HeroTypographyColor.muted
            ? tokens.muted
            : tokens.foreground,
        fontFamily: code ? _codeFontFamily : null,
        fontSize: size,
        height: type._lineHeight / size,
        fontWeight: weight ?? (heading ? FontWeight.w600 : FontWeight.w400),
        letterSpacing: heading ? size * -.025 : 0,
      ).merge(style),
    );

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

String get _codeFontFamily => kIsWeb
    ? 'monospace'
    : switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.macOS => 'Menlo',
        TargetPlatform.windows => 'Consolas',
        TargetPlatform.linux => 'DejaVu Sans Mono',
        _ => 'monospace',
      };
