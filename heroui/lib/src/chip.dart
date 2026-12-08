import 'package:flutter/material.dart';

import 'size.dart';
import 'theme.dart';

enum HeroChipVariant { primary, secondary, tertiary, soft }

enum HeroChipColor { accent, neutral, success, warning, danger }

/// A compact, display-only label. For selection or removal, use HeroTagGroup.
class HeroChip extends StatelessWidget {
  const HeroChip({
    super.key,
    required this.label,
    this.leading,
    this.trailing,
    this.size = HeroSize.medium,
    this.variant = HeroChipVariant.primary,
    this.color = HeroChipColor.accent,
  });

  /// Visible label and accessible name; it should describe status in words.
  final String label;

  /// Decorative content, excluded from accessibility.
  final Widget? leading, trailing;
  final HeroSize size;
  final HeroChipVariant variant;
  final HeroChipColor color;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final (hue, solidText, softText) = switch (color) {
      HeroChipColor.accent => (
        t.accent,
        t.accentForeground,
        Color.lerp(t.accent, t.foreground, .30)!,
      ),
      HeroChipColor.neutral => (t.neutral, t.foreground, t.foreground),
      HeroChipColor.success => (
        const Color(0xff22c55e),
        HeroTokens.light.foreground,
        dark ? const Color(0xff63dd8d) : const Color(0xff16753d),
      ),
      HeroChipColor.warning => (
        dark ? const Color(0xfffbbf50) : const Color(0xfff59e0b),
        HeroTokens.light.foreground,
        dark ? const Color(0xffffcc65) : const Color(0xff866012),
      ),
      HeroChipColor.danger => (
        t.danger,
        HeroTokens.dark.foreground,
        Color.lerp(t.danger, t.foreground, .30)!,
      ),
    };
    final (fill, textColor) = switch (variant) {
      HeroChipVariant.primary => (hue, solidText),
      HeroChipVariant.secondary => (t.neutral, softText),
      HeroChipVariant.tertiary => (Colors.transparent, softText),
      HeroChipVariant.soft => (
        color == HeroChipColor.neutral
            ? t.neutral
            : hue.withValues(alpha: hue.a * .15),
        softText,
      ),
    };
    final (horizontal, vertical, fontSize, lineHeight) = switch (size) {
      HeroSize.small => (8.0, 2.0, 12.0, 16.0),
      HeroSize.medium => (12.0, 4.0, 14.0, 20.0),
      HeroSize.large => (16.0, 6.0, 16.0, 24.0),
    };
    final before = leading;
    final after = trailing;
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontal,
            vertical: vertical,
          ),
          child: IconTheme.merge(
            data: IconThemeData(color: textColor, size: fontSize),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                if (before != null) Flexible(child: before),
                Flexible(
                  flex: 4,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: textColor,
                      fontSize: fontSize,
                      height: lineHeight / fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (after != null) Flexible(child: after),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
