part of 'input.dart';

class _HeroInputOutline extends InputBorder {
  const _HeroInputOutline({
    required this.borderRadius,
    required this.continuous,
    required super.borderSide,
  });

  final BorderRadius borderRadius;
  final bool continuous;

  OutlinedBorder _shape([BorderSide side = BorderSide.none]) => continuous
      ? RoundedSuperellipseBorder(borderRadius: borderRadius, side: side)
      : RoundedRectangleBorder(borderRadius: borderRadius, side: side);

  @override
  bool get isOutline => true;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.strokeInset);

  @override
  _HeroInputOutline copyWith({BorderSide? borderSide}) => _HeroInputOutline(
    borderRadius: borderRadius,
    continuous: continuous,
    borderSide: borderSide ?? this.borderSide,
  );

  @override
  _HeroInputOutline scale(double t) => _HeroInputOutline(
    borderRadius: borderRadius * t,
    continuous: continuous,
    borderSide: borderSide.scale(t),
  );

  // The native input changes its accent or danger outline with the field state.
  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is _HeroInputOutline ? (t == 0 ? a : this) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is _HeroInputOutline ? (t == 0 ? this : b) : super.lerpTo(b, t);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _shape().getOuterPath(rect, textDirection: textDirection);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _shape(borderSide).getInnerPath(rect, textDirection: textDirection);

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    _shape(borderSide).paint(canvas, rect, textDirection: textDirection);
  }

  @override
  bool operator ==(Object other) =>
      other is _HeroInputOutline &&
      other.borderSide == borderSide &&
      other.borderRadius == borderRadius &&
      other.continuous == continuous;

  @override
  int get hashCode => Object.hash(borderSide, borderRadius, continuous);
}

class _EditorOutlineClipper extends CustomClipper<Rect> {
  const _EditorOutlineClipper();

  // The iOS focus stroke is drawn one logical pixel outside the editor.
  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(1);

  @override
  bool shouldReclip(_EditorOutlineClipper oldClipper) => false;
}

class _EditorShadow extends CustomPainter {
  const _EditorShadow(
    this.radius, {
    required this.continuous,
    required this.opacity,
  });

  final BorderRadius radius;
  final bool continuous;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (continuous) {
      HeroExteriorShadow(
        RoundedSuperellipseBorder(borderRadius: radius),
        opacity: opacity,
      ).paint(canvas, size);
      return;
    }
    final shape = RoundedRectangleBorder(borderRadius: radius);
    canvas.drawShadow(
      shape.getOuterPath(Offset.zero & size),
      Colors.black.withValues(alpha: opacity),
      1,
      false,
    );
  }

  @override
  bool shouldRepaint(_EditorShadow oldDelegate) =>
      radius != oldDelegate.radius ||
      continuous != oldDelegate.continuous ||
      opacity != oldDelegate.opacity;
}
