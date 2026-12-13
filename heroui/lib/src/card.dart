import 'package:flutter/foundation.dart' show kIsWeb;
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'android_text_scaler.dart';
import 'surface.dart';
import 'theme.dart';
import 'theme_background.dart';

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
    this.spacing = 12,
    this.background = defaultHeroThemeBackground,
    this.clipBehavior = Clip.antiAlias,
  });

  /// Content aligned with the leading edge in the card's text direction.
  final Widget? header;

  final Widget? footer;
  final Widget child;
  final String? title, description;
  final HeroCardVariant variant;
  final EdgeInsetsGeometry padding;

  /// The vertical gap between the header, body, and footer.
  final double spacing;

  /// Decoration that covers the card behind the header, body, and footer.
  final Widget? background;

  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    return HeroSurface(
      variant: switch (variant) {
        HeroCardVariant.defaultSurface => HeroSurfaceVariant.defaultSurface,
        HeroCardVariant.secondary => HeroSurfaceVariant.secondary,
        HeroCardVariant.tertiary => HeroSurfaceVariant.tertiary,
        HeroCardVariant.transparent => HeroSurfaceVariant.transparent,
      },
      padding: padding,
      background: background,
      clipBehavior: clipBehavior,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: spacing,
        children: [
          if (title != null || description != null || header != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                if (title != null)
                  Semantics(header: true, child: HeroCardTitle(title!)),
                if (description != null) HeroCardDescription(description!),
                if (header case final content?)
                  Align(
                    alignment: AlignmentDirectional.topStart,
                    heightFactor: 1,
                    child: content,
                  ),
              ],
            ),
          Flexible(child: child),
          ?footer,
        ],
      ),
    );
  }
}

/// Foreground card text with the Native 18/28 medium title style.
class HeroCardTitle extends StatelessWidget {
  const HeroCardTitle(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => _cardText(
    context,
    text,
    TextStyle(
      color: HeroTheme.of(context).foreground,
      fontSize: 18,
      height: 28 / 18,
      fontWeight: FontWeight.w500,
    ).merge(style),
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  );
}

/// Muted card text with the Native 16/24 description style.
class HeroCardDescription extends StatelessWidget {
  const HeroCardDescription(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => _cardText(
    context,
    text,
    TextStyle(
      color: HeroTheme.of(context).muted,
      fontSize: 16,
      height: 1.5,
    ).merge(style),
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  );
}

Widget _cardText(
  BuildContext context,
  String text,
  TextStyle style, {
  required TextAlign textAlign,
  required int? maxLines,
  required TextOverflow? overflow,
}) {
  final media = MediaQuery.maybeOf(context);
  final android =
      !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
  final scaler = android && media != null
      ? AndroidTextScaler(media.textScaler, media.devicePixelRatio)
      : null;
  return Text(
    text,
    style: scaler?.roundStyle(style) ?? style,
    textAlign: textAlign,
    textScaler: scaler == null ? null : TextScaler.noScaling,
    maxLines: maxLines,
    overflow: overflow ?? (maxLines == null ? null : TextOverflow.ellipsis),
  );
}
