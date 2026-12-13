import 'package:flutter/material.dart';

class CloseMarkPainter extends CustomPainter {
  const CloseMarkPainter(this.color);

  final Color color;

  static const _corner = Radius.circular(.75);
  static final _mark = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(3.47, 3.47)
    ..arcToPoint(const Offset(4.53, 3.47), radius: _corner)
    ..lineTo(8, 6.94)
    ..lineTo(11.47, 3.47)
    ..arcToPoint(const Offset(12.53, 4.53), radius: _corner, largeArc: true)
    ..lineTo(9.06, 8)
    ..lineTo(12.53, 11.47)
    ..arcToPoint(const Offset(11.47, 12.53), radius: _corner, largeArc: true)
    ..lineTo(8, 9.06)
    ..lineTo(4.53, 12.53)
    ..arcToPoint(const Offset(3.47, 11.47), radius: _corner, largeArc: true)
    ..lineTo(6.94, 8)
    ..lineTo(3.47, 4.53)
    ..arcToPoint(const Offset(3.47, 3.47), radius: _corner)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 16, size.height / 16);
    canvas.drawPath(_mark, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CloseMarkPainter oldDelegate) =>
      color != oldDelegate.color;
}
