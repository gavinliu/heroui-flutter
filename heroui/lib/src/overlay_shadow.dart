import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

const heroOverlayShadows = [
  BoxShadow(color: Color(0x05000000), offset: Offset(0, 2), blurRadius: 8),
  BoxShadow(color: Color(0x03000000), offset: Offset(0, -6), blurRadius: 12),
  BoxShadow(color: Color(0x08000000), offset: Offset(0, 14), blurRadius: 28),
];

/// Paints the dark theme's inset highlight along the existing overlay shape.
class HeroOverlayInsetShadowPainter extends CustomPainter {
  const HeroOverlayInsetShadowPainter(this.shape);

  final ShapeBorder shape;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final surface = shape.getOuterPath(bounds);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds.inflate(2))
      ..addPath(surface, Offset.zero);
    canvas
      ..save()
      ..clipPath(shape.getInnerPath(bounds))
      ..drawPath(
        outside,
        Paint()
          ..color = const Color(0x33ffffff)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .5),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(HeroOverlayInsetShadowPainter oldDelegate) =>
      oldDelegate.shape != shape;
}
