import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

const heroFieldShadows = [
  BoxShadow(color: Color(0x0a000000), offset: Offset(0, 2), blurRadius: 4),
  BoxShadow(color: Color(0x0f000000), offset: Offset(0, 1), blurRadius: 2),
  BoxShadow(color: Color(0x0f000000), blurRadius: 1),
];

/// Paints shadow layers outside the original outline of a surface or field.
class HeroExteriorShadow extends CustomPainter {
  const HeroExteriorShadow(
    this.shape, {
    this.shadows = heroFieldShadows,
    this.cssBlur = false,
    this.opacity = 1,
    this.textDirection,
  });

  final ShapeBorder shape;
  final List<BoxShadow> shadows;
  final bool cssBlur;
  final double opacity;
  final TextDirection? textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final path = shape.getOuterPath(bounds, textDirection: textDirection);
    final exterior = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds.inflate(16))
      ..addPath(path, Offset.zero);
    canvas.save();
    canvas.clipPath(exterior);
    for (final shadow in shadows) {
      final paint = shadow.toPaint()
        ..color = shadow.color.withValues(alpha: shadow.color.a * opacity);
      if (cssBlur && paint.maskFilter != null) {
        // CSS defines the shadow's standard deviation as half its blur radius.
        paint.maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          shadow.blurRadius / 2,
        );
      }
      canvas.drawPath(path.shift(shadow.offset), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(HeroExteriorShadow oldDelegate) =>
      shape != oldDelegate.shape ||
      shadows != oldDelegate.shadows ||
      cssBlur != oldDelegate.cssBlur ||
      opacity != oldDelegate.opacity ||
      textDirection != oldDelegate.textDirection;
}
