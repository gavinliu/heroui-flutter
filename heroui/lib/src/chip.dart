// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'android_text_layout.dart';
import 'pressable_feedback.dart';
import 'size.dart';
import 'theme.dart';
import 'theme_background.dart';

enum HeroChipVariant { primary, secondary, tertiary, soft }

enum HeroChipColor { accent, neutral, success, warning, danger }

/// A compact label that can optionally perform an action.
class HeroChip extends StatelessWidget {
  const HeroChip({
    super.key,
    required this.label,
    this.onPressed,
    this.focusNode,
    this.leading,
    this.trailing,
    this.size = HeroSize.medium,
    this.variant = HeroChipVariant.primary,
    this.color = HeroChipColor.accent,
    this.padding,
    this.spacing = 4,
    this.decoration,
    this.background = defaultHeroThemeBackground,
    this.labelStyle,
  });

  /// Visible label and accessible name; it should describe status in words.
  final String label;

  /// Invoked by a tap, keyboard activation, or the accessible action.
  final VoidCallback? onPressed;
  final FocusNode? focusNode;

  /// Decorative content, excluded from accessibility.
  final Widget? leading, trailing;
  final HeroSize size;
  final HeroChipVariant variant;
  final HeroChipColor color;

  /// Optional overrides for the chip box and type.
  final EdgeInsetsGeometry? padding;

  /// Space between the label and the leading or trailing content.
  final double spacing;

  final Decoration? decoration;

  /// Overrides the theme layer behind the content. Null suppresses it.
  final Widget? background;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final (hue, solidText, softFill, softText) = switch (color) {
      HeroChipColor.accent => (
        t.accent,
        t.accentForeground,
        t.accentSoft,
        t.accentSoftForeground,
      ),
      HeroChipColor.neutral => (
        t.neutral,
        t.foreground,
        t.neutral,
        t.foreground,
      ),
      HeroChipColor.success => (
        t.success,
        t.successForeground,
        t.successSoft,
        t.successSoftForeground,
      ),
      HeroChipColor.warning => (
        t.warning,
        t.warningForeground,
        t.warningSoft,
        t.warningSoftForeground,
      ),
      HeroChipColor.danger => (
        t.danger,
        t.dangerForeground,
        t.dangerSoft,
        t.dangerSoftForeground,
      ),
    };
    final textColor = variant == HeroChipVariant.primary ? solidText : softText;
    final fill = switch (variant) {
      HeroChipVariant.primary => hue,
      HeroChipVariant.secondary => t.neutral,
      HeroChipVariant.soft => softFill,
      HeroChipVariant.tertiary => Colors.transparent,
    };
    final (horizontal, vertical, fontSize, lineHeight) = switch (size) {
      HeroSize.small => (8.0, 2.0, 12.0, 16.0),
      HeroSize.medium => (12.0, 4.0, 14.0, 20.0),
      HeroSize.large => (16.0, 6.0, 16.0, 24.0),
    };
    final radius = BorderRadius.circular(
      t.surfaceRadius *
          switch (size) {
            HeroSize.small => .5,
            HeroSize.medium => 2 / 3,
            HeroSize.large => 1,
          },
    );
    final before = leading;
    final after = trailing;
    final content = Padding(
      padding:
          padding ??
          EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical),
      child: IconTheme.merge(
        data: IconThemeData(color: textColor, size: fontSize),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: spacing,
          children: [
            if (before != null) Flexible(child: before),
            Flexible(
              flex: 4,
              child: AndroidTextLayout(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: fontSize,
                  height: lineHeight / fontSize,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ).merge(labelStyle),
              ),
            ),
            if (after != null) Flexible(child: after),
          ],
        ),
      ),
    );
    final hasNeutralFill =
        variant == HeroChipVariant.secondary ||
        ((variant == HeroChipVariant.primary ||
                variant == HeroChipVariant.soft) &&
            color == HeroChipColor.neutral);
    final fallback = hasNeutralFill ? t.neutral : null;
    final customDecoration = decoration;
    final (surfaceColor, layer) = customDecoration == null
        ? resolveHeroGlassSurface(
            context,
            background,
            fill: fill,
            fallbackColor: fallback,
          )
        : (
            fill,
            resolveHeroThemeBackground(
              context,
              background,
              fallbackColor: fallback,
            ),
          );
    final boxDecoration =
        customDecoration ??
        (Theme.of(context).platform == TargetPlatform.iOS
            ? ShapeDecoration(
                color: surfaceColor,
                shape: RoundedSuperellipseBorder(borderRadius: radius),
              )
            : BoxDecoration(color: surfaceColor, borderRadius: radius));
    final chip = layer == null
        ? DecoratedBox(decoration: boxDecoration, child: content)
        : Container(
            clipBehavior: Clip.antiAlias,
            decoration: boxDecoration,
            child: heroBackgroundBehind(layer, content),
          );
    final action = onPressed;
    if (action != null) {
      return HeroPressableFeedback(
        onPressed: action,
        focusNode: focusNode,
        semanticLabel: label,
        feedback: HeroFeedback.none,
        animate: false,
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.zero),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          shape: WidgetStatePropertyAll(switch (boxDecoration) {
            ShapeDecoration(shape: final OutlinedBorder shape) => shape,
            _ => RoundedRectangleBorder(borderRadius: radius),
          }),
        ),
        child: chip,
      );
    }
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: chip,
    );
  }
}
