import 'package:flutter/widgets.dart';

/// The default HeroUI selection indicator.
class HeroCheckMark extends StatelessWidget {
  const HeroCheckMark({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CheckMarkPainter(color),
    size: const Size.square(16),
  );
}

class _CheckMarkPainter extends CustomPainter {
  const _CheckMarkPainter(this.color);

  final Color color;

  // Centerline of the default HeroUI Native check icon in its 24px viewBox.
  static final Path _check = Path()
    ..moveTo(5.506, 11.034)
    ..lineTo(10.756, 16.284)
    ..lineTo(19.756, 5.784);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      _check,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CheckMarkPainter oldDelegate) =>
      color != oldDelegate.color;
}
