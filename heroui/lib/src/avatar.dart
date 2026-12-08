import 'package:flutter/material.dart';

import 'size.dart';
import 'theme.dart';

enum HeroAvatarVariant { neutral, soft }

enum HeroAvatarColor { neutral, accent, success, warning, danger }

/// A portrait with a stable accessible name while loading or after a failure.
class HeroAvatar extends StatelessWidget {
  const HeroAvatar({
    super.key,
    required this.semanticLabel,
    this.image,
    this.initials,
    this.fallback,
    this.size = HeroSize.medium,
    this.variant = HeroAvatarVariant.neutral,
    this.color = HeroAvatarColor.accent,
  });

  /// The identity announced in both image and fallback states.
  final String semanticLabel;
  final ImageProvider? image;

  /// Short visible identity used when [image] is missing, loading, or broken.
  /// If omitted, the first and last words of [semanticLabel] supply initials.
  /// Pass an empty string to use the generic person icon instead.
  final String? initials;

  /// Optional non-interactive content replacing the initials or person icon.
  final Widget? fallback;
  final HeroSize size;
  final HeroAvatarVariant variant;
  final HeroAvatarColor color;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final (diameter, fontSize, iconSize) = switch (size) {
      HeroSize.small => (40.0, 12.0, 16.0),
      HeroSize.medium => (48.0, 14.0, 20.0),
      HeroSize.large => (64.0, 16.0, 24.0),
    };
    final (hue, foreground) = switch (color) {
      HeroAvatarColor.neutral => (t.neutral, t.foreground),
      HeroAvatarColor.accent => (
        t.accent,
        Color.lerp(t.accent, t.foreground, .30)!,
      ),
      HeroAvatarColor.success => (
        const Color(0xff22c55e),
        dark ? const Color(0xff63dd8d) : const Color(0xff16753d),
      ),
      HeroAvatarColor.warning => (
        const Color(0xfff59e0b),
        dark ? const Color(0xffffcc65) : const Color(0xff866012),
      ),
      HeroAvatarColor.danger => (
        t.danger,
        Color.lerp(t.danger, t.foreground, .30)!,
      ),
    };
    final fill =
        variant == HeroAvatarVariant.neutral || color == HeroAvatarColor.neutral
        ? t.neutral
        : hue.withValues(alpha: hue.a * .15);
    final words = semanticLabel.trim().split(RegExp(r'\s+'));
    final text =
        initials?.trim() ??
        (words.first.isEmpty
            ? ''
            : (words.first.characters.first +
                      (words.length > 1 ? words.last.characters.first : ''))
                  .toUpperCase());
    final placeholder = Padding(
      padding: const EdgeInsets.all(4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child:
            fallback ??
            (text.isEmpty
                ? Icon(Icons.person_outline, size: iconSize, color: foreground)
                : Text(
                    text,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: foreground,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                  )),
      ),
    );
    final provider = image;
    return Semantics(
      container: true,
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: diameter,
        child: ClipOval(
          child: ColoredBox(
            color: fill,
            child: provider == null
                ? placeholder
                : Image(
                    image: provider,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    frameBuilder: (_, child, frame, synchronous) =>
                        synchronous || frame != null ? child : placeholder,
                    errorBuilder: (_, _, _) => placeholder,
                  ),
          ),
        ),
      ),
    );
  }
}
