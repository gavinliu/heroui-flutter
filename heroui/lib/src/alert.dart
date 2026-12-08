import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'surface.dart';
import 'theme.dart';

/// The four feedback treatments represented in the Alert gallery.
enum HeroAlertStatus { information, success, warning, error }

/// Persistent, inline status feedback shown until its parent removes it.
///
/// Supply localized [title] and optional [description] which describe the
/// status in words, not just through the color or icon.
class HeroAlert extends StatelessWidget {
  const HeroAlert({
    super.key,
    required this.title,
    this.description,
    this.status = HeroAlertStatus.information,
  });

  final String title;
  final String? description;
  final HeroAlertStatus status;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final (color, icon) = switch (status) {
      HeroAlertStatus.information => (
        Color.lerp(t.accent, t.foreground, dark ? .20 : .35)!,
        Icons.info_outline,
      ),
      HeroAlertStatus.success => (
        dark ? const Color(0xff63dd8d) : const Color(0xff16753d),
        Icons.check_circle_outline,
      ),
      HeroAlertStatus.warning => (
        dark ? const Color(0xffffcc65) : const Color(0xff866012),
        Icons.warning_amber_rounded,
      ),
      HeroAlertStatus.error => (
        Color.lerp(t.danger, t.foreground, .30)!,
        Icons.error_outline,
      ),
    };
    final supporting = description;
    return Semantics(
      container: true,
      role: ui.SemanticsRole.alert,
      label: supporting == null ? title : '$title\n$supporting',
      excludeSemantics: true,
      child: HeroSurface(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                    ),
                  ),
                  if (supporting != null)
                    Text(
                      supporting,
                      style: TextStyle(
                        color: t.muted,
                        fontSize: 14,
                        height: 1.43,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
