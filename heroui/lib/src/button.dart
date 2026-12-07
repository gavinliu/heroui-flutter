import 'package:flutter/foundation.dart';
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
        t.neutral,
        Color.lerp(t.accent, t.foreground, .3)!,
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
    final mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final narrowWeb =
        kIsWeb && (MediaQuery.maybeSizeOf(context)?.width ?? 768) < 768;
    final (height, padding, gap) = mobile
        ? switch (size) {
            HeroSize.small => (40.0, 14.0, 6.0),
            HeroSize.medium => (48.0, 16.0, 8.0),
            HeroSize.large => (56.0, 20.0, 10.0),
          }
        : switch (size) {
            HeroSize.small => (narrowWeb ? 36.0 : 32.0, 12.0, 6.0),
            HeroSize.medium => (narrowWeb ? 40.0 : 36.0, 16.0, 8.0),
            HeroSize.large => (narrowWeb ? 44.0 : 40.0, 16.0, 8.0),
          };
    final radius =
        t.controlRadius * (mobile && size == HeroSize.large ? 8 / 3 : 2);
    return HeroControlScope(
      child: SizedBox(
        width: fullWidth ? double.infinity : null,
        child: TextButton(
          focusNode: focusNode,
          onPressed: isLoading ? null : onPressed,
          style: ButtonStyle(
            visualDensity: VisualDensity.standard,
            minimumSize: WidgetStatePropertyAll(Size(0, height)),
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: padding, vertical: 8),
            ),
            textStyle: const WidgetStatePropertyAll(
              TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radius),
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
                SizedBox(width: gap),
              ] else if (icon != null) ...[
                icon!,
                SizedBox(width: gap),
              ],
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
