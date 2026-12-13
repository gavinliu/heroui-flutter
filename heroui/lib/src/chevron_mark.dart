import 'package:flutter/material.dart';

const heroChevronSpring = SpringDescription(
  mass: 4,
  stiffness: 1000,
  damping: 140,
);

class HeroChevronPainter extends CustomPainter {
  const HeroChevronPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      Path()
        ..moveTo(5.25, 9)
        ..lineTo(12, 15.75)
        ..lineTo(18.75, 9),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.25
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(HeroChevronPainter oldDelegate) =>
      oldDelegate.color != color;
}
