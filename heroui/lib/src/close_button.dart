import 'package:flutter/material.dart';

import 'button.dart';
import 'close_mark.dart';
import 'hit_slop.dart';
import 'press_gesture.dart' show heroPressRetentionOffset;
import 'pressable_feedback.dart';
import 'theme.dart';
import 'theme_background.dart';

class HeroCloseButton extends StatelessWidget {
  const HeroCloseButton({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.onPressIn,
    this.onPressOut,
    this.enabled,
    this.semanticLabel = 'Close',
    this.focusNode,
    this.icon,
    this.iconColor,
    this.iconSize = 18,
    this.ghost = false,
    this.variant,
    this.hitSlop = const EdgeInsets.all(12),
    this.pressRetentionOffset = heroPressRetentionOffset,
    this.feedback = HeroFeedback.highlight,
    this.animate = true,
    this.scaleAnimation,
    this.highlightAnimation = const HeroPressHighlightAnimation(),
    this.rippleAnimation = const HeroPressRippleAnimation(),
    this.background = defaultHeroThemeBackground,
  }) : assert(iconSize >= 0 && iconSize < double.infinity);

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final VoidCallback? onPressIn, onPressOut;

  /// Defaults to true when any press callback is set.
  /// Set this to true to show feedback without running an action.
  final bool? enabled;

  final String semanticLabel;
  final FocusNode? focusNode;

  final Widget? icon;
  final Color? iconColor;

  /// The size of the default close icon.
  final double iconSize;

  /// Uses a transparent resting background.
  final bool ghost;

  /// The visual variant. Defaults to tertiary, or ghost when [ghost] is set.
  final HeroButtonVariant? variant;

  /// Expands the touch target and contributes to the retained press area.
  final EdgeInsets hitSlop;

  /// Extends the retained press area beyond [hitSlop].
  final EdgeInsets pressRetentionOffset;

  final HeroFeedback feedback;
  final bool animate;
  final HeroPressScaleAnimation? scaleAnimation;
  final HeroPressHighlightAnimation highlightAnimation;
  final HeroPressRippleAnimation rippleAnimation;

  /// Replaces the theme background behind the icon. Null suppresses it.
  final Widget? background;

  static void _ignorePress() {}

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final hasPressCallback =
        onPressed != null ||
        onLongPress != null ||
        onPressIn != null ||
        onPressOut != null;
    final interactive = enabled ?? hasPressCallback;
    final action = hasPressCallback ? onPressed : _ignorePress;
    return HeroHitSlop(
      insets: interactive ? hitSlop : EdgeInsets.zero,
      child: Tooltip(
        message: semanticLabel,
        excludeFromSemantics: true,
        triggerMode: TooltipTriggerMode.manual,
        child: SizedBox.square(
          dimension: 32,
          child: HeroButton(
            onPressed: interactive ? action : null,
            onLongPress: interactive ? onLongPress : null,
            onPressIn: interactive ? onPressIn : null,
            onPressOut: interactive ? onPressOut : null,
            focusNode: focusNode,
            semanticLabel: semanticLabel.isEmpty ? 'Close' : semanticLabel,
            variant:
                variant ??
                (ghost ? HeroButtonVariant.ghost : HeroButtonVariant.tertiary),
            size: HeroSize.small,
            isIconOnly: true,
            pressRetentionOffset: hitSlop + pressRetentionOffset,
            feedback: feedback,
            animate: animate,
            scaleAnimation: scaleAnimation,
            highlightAnimation: highlightAnimation,
            rippleAnimation: rippleAnimation,
            background: background,
            child:
                icon ??
                CustomPaint(
                  size: Size.square(iconSize),
                  painter: CloseMarkPainter(iconColor ?? tokens.muted),
                ),
          ),
        ),
      ),
    );
  }
}
