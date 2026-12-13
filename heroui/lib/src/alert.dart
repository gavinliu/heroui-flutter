import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'android_text_scaler.dart';
import 'surface.dart';
import 'theme.dart';
import 'theme_background.dart';

/// The feedback treatments represented in the Alert gallery.
enum HeroAlertStatus { information, success, warning, error, neutral }

/// Persistent, inline status feedback shown until its parent removes it.
///
/// Supply localized [title] and optional [description] which describe the
/// status in words, not just through the color or icon.
class HeroAlert extends StatelessWidget {
  const HeroAlert({
    super.key,
    required this.title,
    this.description,
    this.indicator,
    this.indicatorTopPadding,
    this.titleStyle,
    this.descriptionStyle,
    this.textScaler,
    this.trailing,
    this.centered = false,
    this.status = HeroAlertStatus.information,
    this.background = defaultHeroThemeBackground,
  });

  final String title;
  final String? description;
  final HeroAlertStatus status;
  final Widget? background;

  /// Optional visual replacement for the status icon.
  final Widget? indicator;
  final double? indicatorTopPadding;
  final TextStyle? titleStyle;
  final TextStyle? descriptionStyle;

  /// Text scaling for the title and description, independent of [trailing].
  final TextScaler? textScaler;

  /// An independently accessible accessory, such as an action or close button.
  final Widget? trailing;

  /// Vertically center a single-line alert and its accessory.
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final color = switch (status) {
      HeroAlertStatus.neutral => t.foreground,
      HeroAlertStatus.information => t.accentSoftForeground,
      HeroAlertStatus.success => t.successSoftForeground,
      HeroAlertStatus.warning => t.warningSoftForeground,
      HeroAlertStatus.error => t.dangerSoftForeground,
    };
    final supporting = description;
    final crossAxisAlignment = centered
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    Widget message(Widget child) => Semantics(
      container: true,
      role: ui.SemanticsRole.alert,
      label: supporting == null ? title : '$title\n$supporting',
      excludeSemantics: true,
      child: child,
    );
    final text = Row(
      crossAxisAlignment: crossAxisAlignment,
      spacing: 12,
      children: [
        Padding(
          padding: EdgeInsets.only(
            top: indicatorTopPadding ?? (centered ? 0 : 3.5),
          ),
          child:
              indicator ??
              CustomPaint(
                size: const Size.square(18),
                painter: _AlertIndicator(status, color),
              ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _messageText(
                title,
                TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                  letterSpacing: 0,
                ).merge(titleStyle),
              ),
              if (supporting != null)
                _messageText(
                  supporting,
                  TextStyle(
                    color: t.muted,
                    fontSize: 14,
                    height: 20 / 14,
                    letterSpacing: 0,
                  ).merge(descriptionStyle),
                ),
            ],
          ),
        ),
      ],
    );
    if (trailing == null) {
      return message(
        HeroSurface(
          padding: const EdgeInsets.all(12),
          background: background,
          child: text,
        ),
      );
    }
    return HeroSurface(
      padding: const EdgeInsets.all(12),
      background: background,
      child: Row(
        crossAxisAlignment: crossAxisAlignment,
        spacing: 12,
        children: [
          Expanded(child: message(text)),
          trailing!,
        ],
      ),
    );
  }

  Text _messageText(String value, TextStyle style) {
    final scaler = textScaler;
    if (scaler is AndroidTextScaler) {
      return Text(
        value,
        style: scaler.roundStyle(style),
        textScaler: TextScaler.noScaling,
      );
    }
    return Text(value, style: style, textScaler: scaler);
  }
}

class _AlertIndicator extends CustomPainter {
  const _AlertIndicator(this.status, this.color);

  final HeroAlertStatus status;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 16, size.height / 16);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    if (status == HeroAlertStatus.warning) {
      final outline = Path()
        ..moveTo(6.485, 2.618)
        ..quadraticBezierTo(8, 0, 9.515, 2.618)
        ..lineTo(14.433, 11.125)
        ..quadraticBezierTo(15.95, 13.75, 12.917, 13.75)
        ..lineTo(3.083, 13.75)
        ..quadraticBezierTo(.05, 13.75, 1.567, 11.125)
        ..close();
      canvas.drawPath(outline, stroke);
      canvas.drawLine(const Offset(8, 5.75), const Offset(8, 7.75), stroke);
      canvas.drawCircle(const Offset(8, 10.75), 1, fill);
    } else {
      canvas.drawCircle(const Offset(8, 8), 6.25, stroke);
      if (status == HeroAlertStatus.success) {
        final check = Path()
          ..moveTo(5.5, 8)
          ..lineTo(7.5, 10)
          ..lineTo(10.5, 6);
        canvas.drawPath(check, stroke);
      } else {
        canvas.drawCircle(const Offset(8, 5.5), 1, fill);
        canvas.drawLine(const Offset(8, 8.5), const Offset(8, 11), stroke);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AlertIndicator oldDelegate) =>
      status != oldDelegate.status || color != oldDelegate.color;
}
