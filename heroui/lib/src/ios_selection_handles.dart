import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

/// Selection handles for the current UIKit text selection appearance.
class HeroIosSelectionHandles extends CupertinoTextSelectionControls
    with TextSelectionHandleControls {
  HeroIosSelectionHandles({required this.fontSize});

  final double fontSize;

  static const _radius = 8.0;
  static const _topInset = 15.0;
  static const _bottomInset = 14.0;

  double get _nativeLineHeight => fontSize * 4 / 3;

  @override
  Size getHandleSize(double textLineHeight) => Size(
    _radius * 2,
    math.max(textLineHeight, _nativeLineHeight) + _topInset + _bottomInset,
  );

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) =>
      Offset(_radius, textLineHeight + _topInset);

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textLineHeight, [
    VoidCallback? onTap,
  ]) {
    final size = getHandleSize(textLineHeight);
    if (type == TextSelectionHandleType.collapsed) {
      return SizedBox.fromSize(size: size);
    }
    return CustomPaint(
      size: size,
      painter: _SelectionHandlePainter(
        color: CupertinoTheme.of(context).primaryColor,
        fromTop: type == TextSelectionHandleType.left,
        textTop: _topInset - 1,
        textHeight: _nativeLineHeight,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HeroIosSelectionHandles && fontSize == other.fontSize;

  @override
  int get hashCode => fontSize.hashCode;
}

class _SelectionHandlePainter extends CustomPainter {
  const _SelectionHandlePainter({
    required this.color,
    required this.fromTop,
    required this.textTop,
    required this.textHeight,
  });

  final Color color;
  final bool fromTop;
  final double textTop, textHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final x = size.width / 2;
    final textBottom = textTop + textHeight;
    final center = Offset(x, fromTop ? textTop - 5.5 : textBottom + 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          x - 1,
          fromTop ? center.dy : textTop,
          x + 1,
          fromTop ? textBottom : center.dy,
        ),
        const Radius.circular(0.6),
      ),
      paint,
    );
    canvas.drawCircle(
      center.translate(0, 8),
      HeroIosSelectionHandles._radius,
      Paint()
        ..color = const Color(0x42000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawCircle(center, HeroIosSelectionHandles._radius, paint);
  }

  @override
  bool shouldRepaint(_SelectionHandlePainter oldDelegate) =>
      color != oldDelegate.color ||
      fromTop != oldDelegate.fromTop ||
      textTop != oldDelegate.textTop ||
      textHeight != oldDelegate.textHeight;
}
