// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'theme.dart';

enum HeroButtonVariant {
  primary,
  secondary,
  tertiary,
  outline,
  ghost,
  danger,
  dangerSoft,
}

enum HeroSize { small, medium, large }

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
  });

  final Widget child;
  final VoidCallback? onPressed;
  final HeroButtonVariant variant;
  final HeroSize size;
  final bool isLoading, fullWidth;
  final Widget? icon;
  final FocusNode? focusNode;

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
        t.accent.withValues(alpha: .13),
        t.accent,
        Colors.transparent,
      ),
      HeroButtonVariant.tertiary => (
        t.background,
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
        HeroTheme.brightnessOf(context) == Brightness.dark
            ? const Color(0xff211018)
            : Colors.white,
        Colors.transparent,
      ),
      HeroButtonVariant.dangerSoft => (
        t.danger.withValues(alpha: .13),
        t.danger,
        Colors.transparent,
      ),
    };
    final height = switch (size) {
      HeroSize.small => 36.0,
      HeroSize.medium => 44.0,
      HeroSize.large => 52.0,
    };
    return HeroControlScope(
      child: SizedBox(
        width: fullWidth ? double.infinity : null,
        child: TextButton(
          focusNode: focusNode,
          onPressed: isLoading ? null : onPressed,
          style: ButtonStyle(
            minimumSize: WidgetStatePropertyAll(Size(0, height)),
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: height / 2.5, vertical: 8),
            ),
            textStyle: const WidgetStatePropertyAll(
              TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(t.controlRadius),
              ),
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
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.pressed)
                  ? fg.withValues(alpha: .18)
                  : states.contains(WidgetState.hovered)
                  ? fg.withValues(alpha: .09)
                  : null,
            ),
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(color: t.foreground, width: 2)
                  : BorderSide(color: border),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading) ...[
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: fg,
                    semanticsLabel: 'Loading',
                  ),
                ),
                const SizedBox(width: 8),
              ] else if (icon != null) ...[
                icon!,
                const SizedBox(width: 8),
              ],
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
