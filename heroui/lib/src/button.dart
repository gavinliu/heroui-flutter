// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'theme.dart';
import 'pressable_feedback.dart';
import 'size.dart';
import 'spinner.dart';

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
  }) : _isLink = false,
       assert(!isIconOnly || (semanticLabel != null && semanticLabel != ''));

  const HeroButton._link({
    required this.child,
    this.onPressed,
    this.size = HeroSize.medium,
    this.focusNode,
    this.semanticLabel,
    this.animate = true,
  }) : _isLink = true,
       variant = HeroButtonVariant.ghost,
       feedback = HeroFeedback.scale,
       isLoading = false,
       fullWidth = false,
       icon = null,
       isIconOnly = false;

  final Widget child;
  final VoidCallback? onPressed;
  final HeroButtonVariant variant;
  final HeroSize size;
  final bool isLoading, fullWidth;
  final Widget? icon;
  final FocusNode? focusNode;
  final bool isIconOnly, animate;
  final String? semanticLabel;
  final HeroFeedback feedback;
  final bool _isLink;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final (bg, fg, border) = switch (variant) {
      HeroButtonVariant.primary => (
        t.accent,
        t.accentForeground,
        Colors.transparent,
      ),
      HeroButtonVariant.secondary => (
        t.neutral,
        Color.lerp(t.accent, t.foreground, .2)!,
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
        const Color(0xfffcfcfc),
        Colors.transparent,
      ),
      HeroButtonVariant.dangerSoft => (
        t.danger.withValues(alpha: .15),
        Color.lerp(t.danger, t.foreground, .2)!,
        Colors.transparent,
      ),
    };
    final (height, padding, gap, fontSize) = switch (size) {
      HeroSize.small => (40.0, 14.0, 6.0, 14.0),
      HeroSize.medium => (48.0, 16.0, 8.0, 16.0),
      HeroSize.large => (56.0, 20.0, 10.0, 18.0),
    };
    final radius = t.surfaceRadius * (size == HeroSize.large ? 4 / 3 : 1);
    return SizedBox(
      width: isIconOnly
          ? height
          : fullWidth
          ? double.infinity
          : null,
      child: HeroPressableFeedback(
        animate: animate,
        feedback: feedback,
        semanticLabel: isLoading && semanticLabel != null
            ? '$semanticLabel, Loading'
            : semanticLabel,
        focusNode: focusNode,
        onPressed: isLoading ? null : onPressed,
        style: ButtonStyle(
          visualDensity: VisualDensity.standard,
          minimumSize: WidgetStatePropertyAll(
            _isLink ? Size.zero : Size(isIconOnly ? height : 0, height),
          ),
          tapTargetSize: _isLink ? MaterialTapTargetSize.shrinkWrap : null,
          padding: WidgetStatePropertyAll(
            isIconOnly || _isLink
                ? EdgeInsets.zero
                : EdgeInsets.symmetric(horizontal: padding, vertical: 8),
          ),
          textStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: fontSize, fontWeight: FontWeight.w500),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) && !isLoading
                ? bg.withValues(alpha: bg.a * .45)
                : bg,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) && !isLoading
                ? fg.withValues(alpha: .48)
                : fg,
          ),
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? BorderSide(color: t.foreground, width: 2)
                : BorderSide(color: border),
          ),
        ),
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
                  Flexible(child: child),
                ],
              ),
      ),
    );
  }
}
