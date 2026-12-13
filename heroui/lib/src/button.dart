import 'package:flutter/foundation.dart' show kIsWeb;
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'android_text_scaler.dart';
import 'press_gesture.dart' show heroPressRetentionOffset;
import 'theme.dart';
import 'pressable_feedback.dart';
import 'size.dart';
import 'spinner.dart';
import 'theme_background.dart';

export 'size.dart';

part 'link_button.dart';

enum HeroButtonVariant {
  primary,
  secondary,
  tertiary,
  outline,
  ghost,
  danger,
  dangerSoft,
}

class HeroButton extends StatelessWidget {
  const HeroButton({
    super.key,
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.onPressIn,
    this.onPressOut,
    this.variant = HeroButtonVariant.primary,
    this.size = HeroSize.medium,
    this.isLoading = false,
    this.fullWidth = false,
    this.icon,
    this.focusNode,
    this.isIconOnly = false,
    this.semanticLabel,
    this.feedback = HeroFeedback.highlight,
    this.animate = true,
    this.scaleAnimation,
    this.highlightAnimation = const HeroPressHighlightAnimation(),
    this.rippleAnimation = const HeroPressRippleAnimation(),
    this.backgroundDecoration,
    this.background = defaultHeroThemeBackground,
    this.pressColor,
    this.feedbackLayoutSize,
    this.pressRetentionOffset = heroPressRetentionOffset,
  }) : _isLink = false,
       assert(!isIconOnly || (semanticLabel != null && semanticLabel != ''));

  const HeroButton._link({
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.onPressIn,
    this.onPressOut,
    this.size = HeroSize.medium,
    this.icon,
    this.focusNode,
    this.semanticLabel,
    this.animate = true,
    this.scaleAnimation,
    this.background = defaultHeroThemeBackground,
  }) : _isLink = true,
       variant = HeroButtonVariant.ghost,
       feedback = HeroFeedback.scale,
       isLoading = false,
       fullWidth = false,
       backgroundDecoration = null,
       pressColor = null,
       feedbackLayoutSize = null,
       pressRetentionOffset = heroPressRetentionOffset,
       highlightAnimation = const HeroPressHighlightAnimation(),
       rippleAnimation = const HeroPressRippleAnimation(),
       isIconOnly = false;

  final Widget child;
  final VoidCallback? onPressed;

  /// Runs once when a press is held. Releasing that press skips [onPressed].
  final VoidCallback? onLongPress;

  /// Runs when a pointer begins a press or re-enters its retention area.
  final VoidCallback? onPressIn;

  /// Runs when a pointer leaves or ends a press, after the minimum hold.
  final VoidCallback? onPressOut;

  final HeroButtonVariant variant;
  final HeroSize size;
  final bool isLoading, fullWidth;
  final Widget? icon;
  final FocusNode? focusNode;
  final bool isIconOnly, animate;
  final String? semanticLabel;
  final HeroFeedback feedback;

  /// Configures the scale independently of the selected [feedback].
  final HeroPressScaleAnimation? scaleAnimation;

  /// Configures the tint when [feedback] selects [HeroFeedback.highlight].
  final HeroPressHighlightAnimation highlightAnimation;

  /// Configures the ink when [feedback] selects [HeroFeedback.ripple].
  final HeroPressRippleAnimation rippleAnimation;
  final bool _isLink;

  /// Decoration painted inside the button shape, below press feedback and text.
  final Decoration? backgroundDecoration;

  /// Overrides the theme layer below press feedback. Null suppresses it.
  final Widget? background;

  /// Overrides the variant's highlight or ripple tint.
  final Color? pressColor;

  /// Target layout size used for press scale and highlight during a transition.
  final Size? feedbackLayoutSize;

  /// The distance a touch can move beyond each edge after a press begins.
  final EdgeInsets pressRetentionOffset;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final platform = Theme.of(context).platform;
    final android = !kIsWeb && platform == TargetPlatform.android;
    final disabled =
        onPressed == null &&
        onLongPress == null &&
        onPressIn == null &&
        onPressOut == null &&
        !isLoading;
    final opacity = disabled ? .5 : 1.0;
    final fadeLayers = android && opacity < 1;
    final (bg, fg, border) = switch (variant) {
      HeroButtonVariant.primary => (
        t.accent,
        t.accentForeground,
        Colors.transparent,
      ),
      HeroButtonVariant.secondary => (
        t.neutral,
        t.accentSoftForeground,
        Colors.transparent,
      ),
      HeroButtonVariant.tertiary => (
        t.neutral,
        t.foreground,
        Colors.transparent,
      ),
      HeroButtonVariant.outline => (Colors.transparent, t.foreground, t.border),
      HeroButtonVariant.ghost => (
        Colors.transparent,
        t.foreground,
        Colors.transparent,
      ),
      HeroButtonVariant.danger => (
        t.danger,
        t.dangerForeground,
        Colors.transparent,
      ),
      HeroButtonVariant.dangerSoft => (
        t.dangerSoft,
        t.dangerSoftForeground,
        Colors.transparent,
      ),
    };
    final neutralHover = t.neutralHover;
    final glassTheme = HeroThemeBackground.hasDefault(context);
    final neutralFill =
        variant == HeroButtonVariant.secondary ||
        variant == HeroButtonVariant.tertiary;
    final (fill, layer) = resolveHeroGlassSurface(
      context,
      background,
      fill: bg,
      fallbackColor: neutralFill && backgroundDecoration == null
          ? t.neutral
          : null,
    );
    Color fade(Color color) => color.withValues(alpha: color.a * opacity);
    var buttonFill = fadeLayers ? fade(fill) : fill;
    var buttonBackground = layer;
    if (fadeLayers && (layer != null || backgroundDecoration != null)) {
      Widget surface = layer ?? const SizedBox.expand();
      if (backgroundDecoration case final decoration?) {
        surface = DecoratedBox(decoration: decoration, child: surface);
      }
      buttonFill = Colors.transparent;
      buttonBackground = Opacity(
        opacity: opacity,
        child: ColoredBox(color: fill, child: surface),
      );
    }
    final tint =
        pressColor ??
        switch (variant) {
          HeroButtonVariant.primary => Color.lerp(
            t.accent,
            t.accentForeground,
            .1,
          ),
          HeroButtonVariant.secondary || HeroButtonVariant.tertiary =>
            glassTheme ? neutralHover.withValues(alpha: .2) : neutralHover,
          HeroButtonVariant.outline || HeroButtonVariant.ghost =>
            neutralHover.withValues(alpha: glassTheme ? .05 : .3),
          HeroButtonVariant.danger => Color.lerp(
            t.danger,
            t.dangerForeground,
            .1,
          ),
          HeroButtonVariant.dangerSoft => t.danger.withValues(alpha: .2),
        };
    final (height, padding, gap, fontSize, lineHeight) = switch (size) {
      HeroSize.small => (40.0, 14.0, 6.0, 14.0, 20.0),
      HeroSize.medium => (48.0, 16.0, 8.0, 16.0, 24.0),
      HeroSize.large => (56.0, 20.0, 10.0, 18.0, 28.0),
    };
    final radius = _isLink
        ? BorderRadius.zero
        : BorderRadius.circular(
            t.surfaceRadius * (size == HeroSize.large ? 4 / 3 : 1),
          );
    final shape = platform == TargetPlatform.iOS
        ? RoundedSuperellipseBorder(borderRadius: radius)
        : RoundedRectangleBorder(borderRadius: radius);
    final nativeSizing =
        !_isLink && (android || !kIsWeb && platform == TargetPlatform.iOS);
    final media = android && !isIconOnly ? MediaQuery.maybeOf(context) : null;
    final textScaler = media == null
        ? null
        : AndroidTextScaler(media.textScaler, media.devicePixelRatio);
    final label = media == null
        ? child
        : MediaQuery(
            data: media.copyWith(textScaler: textScaler),
            child: child,
          );
    // Android composites the faded label over the already-faded surface.
    return Opacity(
      opacity: fadeLayers ? 1 : opacity,
      child: SizedBox(
        width: isIconOnly
            ? height
            : fullWidth
            ? double.infinity
            : null,
        child: HeroPressableFeedback(
          animate: animate,
          feedback: feedback,
          scaleAnimation: scaleAnimation,
          highlightAnimation: highlightAnimation,
          rippleAnimation: rippleAnimation,
          feedbackLayoutSize: feedbackLayoutSize,
          pressRetentionOffset: pressRetentionOffset,
          background: buttonBackground,
          pressColor: tint,
          semanticLabel: isLoading && semanticLabel != null
              ? '$semanticLabel, Loading'
              : semanticLabel,
          focusNode: focusNode,
          onPressed: isLoading ? null : onPressed,
          onLongPress: isLoading ? null : onLongPress,
          onPressIn: isLoading ? null : onPressIn,
          onPressOut: isLoading ? null : onPressOut,
          style: ButtonStyle(
            visualDensity: VisualDensity.standard,
            minimumSize: WidgetStatePropertyAll(
              _isLink ? Size.zero : Size(isIconOnly ? height : 0, height),
            ),
            fixedSize: nativeSizing
                ? WidgetStatePropertyAll(Size.fromHeight(height))
                : null,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: WidgetStatePropertyAll(
              isIconOnly || _isLink
                  ? EdgeInsets.zero
                  : EdgeInsets.symmetric(
                      horizontal: padding,
                      vertical: nativeSizing ? 0 : 8,
                    ),
            ),
            textStyle: WidgetStatePropertyAll(
              TextStyle(
                fontSize: fontSize,
                height:
                    textScaler?.lineHeightFactor(fontSize, lineHeight) ??
                    lineHeight / fontSize,
                fontWeight: android ? FontWeight.w400 : FontWeight.w500,
                letterSpacing: 0,
                leadingDistribution: android || platform == TargetPlatform.iOS
                    ? TextLeadingDistribution.even
                    : null,
              ),
            ),
            shape: WidgetStatePropertyAll(shape),
            backgroundBuilder: backgroundDecoration == null || fadeLayers
                ? null
                : (_, _, child) =>
                      Ink(decoration: backgroundDecoration, child: child),
            backgroundColor: WidgetStatePropertyAll(buttonFill),
            foregroundColor: WidgetStatePropertyAll(fg),
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(
                      color: fadeLayers ? fade(t.foreground) : t.foreground,
                      width: 2,
                    )
                  : BorderSide(color: fadeLayers ? fade(border) : border),
            ),
          ),
          child: Opacity(
            opacity: fadeLayers ? opacity : 1,
            child: isIconOnly
                ? (isLoading
                      ? HeroSpinner(size: HeroSize.small, color: fg)
                      : icon ?? child)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLoading) ...[
                        HeroSpinner(size: HeroSize.small, color: fg),
                        SizedBox(width: gap),
                      ] else if (icon != null) ...[
                        icon!,
                        SizedBox(width: gap),
                      ],
                      Flexible(child: label),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
