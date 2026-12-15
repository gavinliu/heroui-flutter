// Glyph paths adapted from the HeroUI Native v1.1.1 example.
// Copyright 2025 NextUI Inc.
// SPDX-License-Identifier: Apache-2.0
// The full license is in ../../assets/native/LICENSE.

part of '../main.dart';

enum _PreviewOutlineGlyph {
  lock,
  eye,
  eyeSlash,
  person,
  creditCard,
  magnifier,
  globe,
  check,
  floppyDisc,
  trash,
  palette,
  bell,
  moon,
  shieldCheck,
  shieldExclamation,
}

class _PreviewOutlineIcon extends StatelessWidget {
  const _PreviewOutlineIcon(this.glyph, {this.color, this.size = 16});

  final _PreviewOutlineGlyph glyph;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _PreviewOutlinePainter(
      _previewOutlinePaths[glyph]!,
      color ?? HeroTheme.of(context).muted,
    ),
  );
}

class _PreviewOutlinePainter extends CustomPainter {
  const _PreviewOutlinePainter(this.path, this.color);

  final Path path;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 16, size.height / 16);
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PreviewOutlinePainter oldDelegate) =>
      path != oldDelegate.path || color != oldDelegate.color;
}

final _previewShieldOutline = Path()
  ..fillType = PathFillType.evenOdd
  ..moveTo(3.003, 4.702)
  ..lineTo(7.223, 2.677)
  ..arcToPoint(const Offset(8.777, 2.677), radius: const Radius.circular(1.8))
  ..lineTo(12.997, 4.702)
  ..arcToPoint(const Offset(13.5, 5.502), radius: const Radius.circular(.89))
  ..lineTo(13.5, 6)
  ..arcToPoint(const Offset(9.559, 13.201), radius: const Radius.circular(8.55))
  ..lineTo(8.573, 13.832)
  ..arcToPoint(const Offset(7.427, 13.832), radius: const Radius.circular(1.06))
  ..lineTo(6.441, 13.202)
  ..arcToPoint(const Offset(2.5, 6), radius: const Radius.circular(8.55))
  ..lineTo(2.5, 5.502)
  ..cubicTo(2.5, 5.161, 2.696, 4.85, 3.003, 4.702)
  ..close()
  ..moveTo(6.573, 1.325)
  ..lineTo(2.354, 3.35)
  ..arcToPoint(
    const Offset(1, 5.502),
    radius: const Radius.circular(2.39),
    clockwise: false,
  )
  ..lineTo(1, 6)
  ..arcToPoint(
    const Offset(5.632, 14.465),
    radius: const Radius.circular(10.05),
    clockwise: false,
  )
  ..lineTo(6.618, 15.095)
  ..arcToPoint(
    const Offset(9.382, 15.095),
    radius: const Radius.circular(2.56),
    clockwise: false,
  )
  ..lineTo(10.368, 14.465)
  ..arcToPoint(
    const Offset(15, 6),
    radius: const Radius.circular(10.05),
    clockwise: false,
  )
  ..lineTo(15, 5.502)
  ..cubicTo(15, 4.584, 14.474, 3.747, 13.646, 3.35)
  ..lineTo(9.426, 1.325)
  ..arcToPoint(
    const Offset(6.574, 1.325),
    radius: const Radius.circular(3.3),
    clockwise: false,
  )
  ..close();

final _previewOutlinePaths = <_PreviewOutlineGlyph, Path>{
  _PreviewOutlineGlyph.shieldCheck: Path.from(_previewShieldOutline)
    ..moveTo(11.1, 6.45)
    ..arcToPoint(
      const Offset(9.9, 5.55),
      radius: const Radius.circular(.75),
      largeArc: true,
      clockwise: false,
    )
    ..lineTo(7.419, 8.858)
    ..lineTo(6.03, 7.47)
    ..arcToPoint(
      const Offset(4.97, 8.53),
      radius: const Radius.circular(.75),
      clockwise: false,
    )
    ..lineTo(6.97, 10.53)
    ..arcToPoint(
      const Offset(8.1, 10.45),
      radius: const Radius.circular(.75),
      clockwise: false,
    )
    ..close(),
  _PreviewOutlineGlyph.shieldExclamation: Path.from(_previewShieldOutline)
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(7.25, 4.75, 8.75, 8.25),
        const Radius.circular(.75),
      ),
    )
    ..addOval(const Rect.fromLTRB(7, 9.5, 9, 11.5)),
  _PreviewOutlineGlyph.check:
      (Path()
            ..moveTo(20.732, 4.645)
            ..arcToPoint(Offset(20.895, 6.761), radius: Radius.circular(1.5))
            ..lineTo(11.895, 17.261)
            ..arcToPoint(Offset(9.695, 17.345), radius: Radius.circular(1.5))
            ..lineTo(4.445, 12.095)
            ..arcToPoint(Offset(6.566, 9.974), radius: Radius.circular(1.5))
            ..lineTo(10.458, 13.865)
            ..lineTo(18.418, 4.578)
            ..arcToPoint(Offset(20.532, 4.415), radius: Radius.circular(1.5))
            ..close())
          .transform(Matrix4.diagonal3Values(16 / 24, 16 / 24, 1).storage),
  _PreviewOutlineGlyph.lock: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(10.5, 6)
    ..lineTo(10.5, 5)
    ..arcToPoint(
      Offset(5.5, 5),
      radius: Radius.elliptical(2.5, 2.5),
      clockwise: false,
    )
    ..lineTo(5.5, 6)
    ..lineTo(10.5, 6)
    ..close()
    ..moveTo(4, 5)
    ..lineTo(4, 6)
    ..arcToPoint(
      Offset(1, 9),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(1, 12)
    ..arcToPoint(
      Offset(4, 15),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(12, 15)
    ..arcToPoint(
      Offset(15, 12),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(15, 9)
    ..arcToPoint(
      Offset(12, 6),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(12, 5)
    ..arcToPoint(
      Offset(4, 5),
      radius: Radius.elliptical(4, 4),
      clockwise: false,
    )
    ..moveTo(10.5, 7.5)
    ..lineTo(12, 7.5)
    ..arcToPoint(Offset(13.5, 9), radius: Radius.elliptical(1.5, 1.5))
    ..lineTo(13.5, 12)
    ..arcToPoint(Offset(12, 13.5), radius: Radius.elliptical(1.5, 1.5))
    ..lineTo(4, 13.5)
    ..arcToPoint(Offset(2.5, 12), radius: Radius.elliptical(1.5, 1.5))
    ..lineTo(2.5, 9)
    ..arcToPoint(Offset(4, 7.5), radius: Radius.elliptical(1.5, 1.5))
    ..lineTo(10.5, 7.5)
    ..close()
    ..moveTo(8.75, 9.5)
    ..arcToPoint(
      Offset(7.25, 9.5),
      radius: Radius.elliptical(0.75, 0.75),
      clockwise: false,
    )
    ..lineTo(7.25, 11.5)
    ..arcToPoint(
      Offset(8.75, 11.5),
      radius: Radius.elliptical(0.75, 0.75),
      clockwise: false,
    )
    ..lineTo(8.75, 9.5)
    ..close(),
  _PreviewOutlineGlyph.eye: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(1.87, 8.515)
    ..lineTo(1.641, 8)
    ..lineTo(1.87, 7.485)
    ..arcToPoint(Offset(14.13, 7.485), radius: Radius.elliptical(6.708, 6.708))
    ..lineTo(14.358, 8)
    ..lineTo(14.129, 8.515)
    ..arcToPoint(Offset(1.87, 8.515), radius: Radius.elliptical(6.708, 6.708))
    ..moveTo(0.5, 6.876)
    ..lineTo(0.24, 7.461)
    ..arcToPoint(
      Offset(0.24, 8.54),
      radius: Radius.elliptical(1.33, 1.33),
      clockwise: false,
    )
    ..lineTo(0.5, 9.124)
    ..arcToPoint(
      Offset(15.5, 9.124),
      radius: Radius.elliptical(8.208, 8.208),
      clockwise: false,
    )
    ..lineTo(15.76, 8.54)
    ..arcToPoint(
      Offset(15.76, 7.46),
      radius: Radius.elliptical(1.33, 1.33),
      clockwise: false,
    )
    ..lineTo(15.5, 6.876)
    ..arcToPoint(
      Offset(0.5, 6.876),
      radius: Radius.elliptical(8.208, 8.208),
      clockwise: false,
    )
    ..moveTo(9.5, 8)
    ..arcToPoint(
      Offset(6.5, 8),
      radius: Radius.elliptical(1.5, 1.5),
      largeArc: true,
    )
    ..arcToPoint(Offset(9.5, 8), radius: Radius.elliptical(1.5, 1.5))
    ..moveTo(11, 8)
    ..arcToPoint(Offset(5, 8), radius: Radius.elliptical(3, 3), largeArc: true)
    ..arcToPoint(Offset(11, 8), radius: Radius.elliptical(3, 3)),
  _PreviewOutlineGlyph.eyeSlash: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(3.03, 1.97)
    ..arcToPoint(
      Offset(1.97, 3.03),
      radius: Radius.elliptical(0.75, 0.75),
      clockwise: false,
    )
    ..lineTo(2.8, 3.86)
    ..arcToPoint(
      Offset(0.5, 6.876),
      radius: Radius.elliptical(8.2, 8.2),
      clockwise: false,
    )
    ..lineTo(0.24, 7.461)
    ..arcToPoint(
      Offset(0.24, 8.54),
      radius: Radius.elliptical(1.33, 1.33),
      clockwise: false,
    )
    ..lineTo(0.5, 9.125)
    ..arcToPoint(
      Offset(11.934, 12.995),
      radius: Radius.elliptical(8.21, 8.21),
      clockwise: false,
    )
    ..lineTo(12.97, 14.03)
    ..arcToPoint(
      Offset(14.03, 12.97),
      radius: Radius.elliptical(0.75, 0.75),
      largeArc: true,
      clockwise: false,
    )
    ..lineTo(3.03, 1.97)
    ..close()
    ..moveTo(10.818, 11.878)
    ..lineTo(9.524, 10.585)
    ..arcToPoint(Offset(5.415, 6.476), radius: Radius.elliptical(3, 3))
    ..lineTo(3.866, 4.927)
    ..arcToPoint(
      Offset(1.87, 7.486),
      radius: Radius.elliptical(6.7, 6.7),
      clockwise: false,
    )
    ..lineTo(1.641, 8)
    ..lineTo(1.871, 8.515)
    ..arcToPoint(
      Offset(10.818, 11.878),
      radius: Radius.elliptical(6.71, 6.71),
      clockwise: false,
    )
    ..moveTo(6.55, 7.611)
    ..arcToPoint(
      Offset(8.389, 9.45),
      radius: Radius.elliptical(1.502, 1.502),
      clockwise: false,
    )
    ..lineTo(6.55, 7.611)
    ..close()
    ..moveTo(8.208, 5.007)
    ..lineTo(10.992, 7.791)
    ..arcToPoint(
      Offset(8.208, 5.007),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..moveTo(14.128, 8.515)
    ..arcToPoint(Offset(13.213, 10.011), radius: Radius.elliptical(6.7, 6.7))
    ..lineTo(14.278, 11.077)
    ..arcToPoint(
      Offset(15.5, 9.125),
      radius: Radius.elliptical(8.2, 8.2),
      clockwise: false,
    )
    ..lineTo(15.76, 8.54)
    ..arcToPoint(
      Offset(15.76, 7.46),
      radius: Radius.elliptical(1.33, 1.33),
      clockwise: false,
    )
    ..lineTo(15.5, 6.876)
    ..arcToPoint(
      Offset(5.572, 2.37),
      radius: Radius.elliptical(8.21, 8.21),
      clockwise: false,
    )
    ..lineTo(6.81, 3.61)
    ..arcToPoint(Offset(14.13, 7.487), radius: Radius.elliptical(6.71, 6.71))
    ..lineTo(14.358, 8.001)
    ..lineTo(14.128, 8.515)
    ..close(),
  _PreviewOutlineGlyph.person: Path()
    ..moveTo(8, 8.5)
    ..cubicTo(11.85, 8.5, 15, 11, 15, 13)
    ..arcToPoint(Offset(13, 15), radius: Radius.elliptical(2, 2))
    ..lineTo(3, 15)
    ..arcToPoint(Offset(1, 13), radius: Radius.elliptical(2, 2))
    ..cubicTo(1, 11, 4.15, 8.5, 8, 8.5)
    ..moveTo(8, 10)
    ..cubicTo(6.39, 10, 4.936, 10.526, 3.908, 11.234)
    ..cubicTo(2.798, 12.001, 2.5, 12.733, 2.5, 13)
    ..arcToPoint(
      Offset(3, 13.5),
      radius: Radius.elliptical(0.5, 0.5),
      clockwise: false,
    )
    ..lineTo(13, 13.5)
    ..arcToPoint(
      Offset(13.5, 13),
      radius: Radius.elliptical(0.5, 0.5),
      clockwise: false,
    )
    ..cubicTo(13.5, 12.733, 13.203, 12, 12.092, 11.234)
    ..cubicTo(11.064, 10.526, 9.609, 10, 8, 10)
    ..moveTo(8, 1)
    ..arcToPoint(
      Offset(8, 8),
      radius: Radius.elliptical(3.5, 3.5),
      largeArc: true,
    )
    ..arcToPoint(Offset(8, 1), radius: Radius.elliptical(3.5, 3.5))
    ..moveTo(8, 2.5)
    ..arcToPoint(
      Offset(8, 6.5),
      radius: Radius.elliptical(2, 2),
      largeArc: true,
      clockwise: false,
    )
    ..arcToPoint(
      Offset(8, 2.5),
      radius: Radius.elliptical(2, 2),
      clockwise: false,
    ),
  _PreviewOutlineGlyph.creditCard: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(12.5, 4)
    ..lineTo(3.5, 4)
    ..arcToPoint(
      Offset(2, 5.5),
      radius: Radius.elliptical(1.5, 1.5),
      clockwise: false,
    )
    ..lineTo(14, 5.5)
    ..arcToPoint(
      Offset(12.5, 4),
      radius: Radius.elliptical(1.5, 1.5),
      clockwise: false,
    )
    ..moveTo(2, 10.5)
    ..lineTo(2, 7)
    ..lineTo(14, 7)
    ..lineTo(14, 10.5)
    ..arcToPoint(Offset(12.5, 12), radius: Radius.elliptical(1.5, 1.5))
    ..lineTo(3.5, 12)
    ..arcToPoint(Offset(2, 10.5), radius: Radius.elliptical(1.5, 1.5))
    ..moveTo(3.5, 2.5)
    ..arcToPoint(
      Offset(0.5, 5.5),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(0.5, 10.5)
    ..arcToPoint(
      Offset(3.5, 13.5),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(12.5, 13.5)
    ..arcToPoint(
      Offset(15.5, 10.5),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(15.5, 5.5)
    ..arcToPoint(
      Offset(12.5, 2.5),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(3.5, 2.5)
    ..close()
    ..moveTo(4.25, 9)
    ..arcToPoint(
      Offset(4.25, 10.5),
      radius: Radius.elliptical(0.75, 0.75),
      clockwise: false,
    )
    ..lineTo(6.75, 10.5)
    ..arcToPoint(
      Offset(6.75, 9),
      radius: Radius.elliptical(0.75, 0.75),
      clockwise: false,
    )
    ..lineTo(4.25, 9)
    ..close(),
  _PreviewOutlineGlyph.magnifier: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(11.5, 7)
    ..arcToPoint(
      Offset(2.5, 7),
      radius: Radius.elliptical(4.5, 4.5),
      largeArc: true,
    )
    ..arcToPoint(Offset(11.5, 7), radius: Radius.elliptical(4.5, 4.5))
    ..moveTo(10.68, 11.74)
    ..arcToPoint(
      Offset(11.74, 10.68),
      radius: Radius.elliptical(6, 6),
      largeArc: true,
    )
    ..lineTo(14.53, 13.47)
    ..arcToPoint(
      Offset(13.47, 14.53),
      radius: Radius.elliptical(0.75, 0.75),
      largeArc: true,
    )
    ..lineTo(10.68, 11.74)
    ..close(),
  _PreviewOutlineGlyph.globe: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(9.208, 12.346)
    ..cubicTo(8.723, 13.346, 8.255, 13.5, 8, 13.5)
    ..cubicTo(7.745, 13.5, 7.277, 13.346, 6.792, 12.346)
    ..cubicTo(6.42, 11.578, 6.145, 10.488, 6.043, 9.159)
    ..arcToPoint(
      Offset(9.957, 9.159),
      radius: Radius.elliptical(21, 21),
      clockwise: false,
    )
    ..cubicTo(9.855, 10.488, 9.58, 11.578, 9.207, 12.346)
    ..moveTo(9.995, 7.647)
    ..cubicTo(9.358, 7.714, 8.69, 7.75, 8, 7.75)
    ..cubicTo(7.31, 7.75, 6.642, 7.714, 6.004, 7.647)
    ..cubicTo(6.041, 5.951, 6.347, 4.572, 6.792, 3.654)
    ..cubicTo(7.277, 2.654, 7.745, 2.5, 8, 2.5)
    ..cubicTo(8.255, 2.5, 8.723, 2.654, 9.208, 3.654)
    ..cubicTo(9.653, 4.572, 9.958, 5.951, 9.996, 7.647)
    ..moveTo(11.474, 8.953)
    ..cubicTo(11.389, 10.469, 11.099, 11.801, 10.638, 12.827)
    ..arcToPoint(
      Offset(13.481, 8.463),
      radius: Radius.elliptical(5.5, 5.5),
      clockwise: false,
    )
    ..cubicTo(12.86, 8.662, 12.186, 8.827, 11.474, 8.953)
    ..moveTo(13.392, 6.91)
    ..cubicTo(12.82, 7.114, 12.182, 7.289, 11.491, 7.424)
    ..cubicTo(11.435, 5.753, 11.137, 4.284, 10.638, 3.173)
    ..arcToPoint(Offset(13.392, 6.91), radius: Radius.elliptical(5.5, 5.5))
    ..moveTo(4.509, 7.424)
    ..cubicTo(4.565, 5.753, 4.863, 4.284, 5.362, 3.173)
    ..arcToPoint(
      Offset(2.608, 6.91),
      radius: Radius.elliptical(5.5, 5.5),
      clockwise: false,
    )
    ..cubicTo(3.18, 7.114, 3.818, 7.289, 4.509, 7.424)
    ..moveTo(2.52, 8.463)
    ..arcToPoint(
      Offset(5.363, 12.827),
      radius: Radius.elliptical(5.5, 5.5),
      clockwise: false,
    )
    ..cubicTo(4.903, 11.801, 4.613, 10.469, 4.527, 8.953)
    ..arcToPoint(Offset(2.52, 8.463), radius: Radius.elliptical(15.5, 15.5))
    ..moveTo(15, 8)
    ..arcToPoint(
      Offset(1, 8),
      radius: Radius.elliptical(7, 7),
      largeArc: true,
      clockwise: false,
    )
    ..arcToPoint(
      Offset(15, 8),
      radius: Radius.elliptical(7, 7),
      clockwise: false,
    ),
  _PreviewOutlineGlyph.floppyDisc: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(3, 11.5)
    ..arcToPoint(
      Offset(4.5, 13),
      radius: Radius.elliptical(1.5, 1.5),
      clockwise: false,
    )
    ..lineTo(4.5, 10.5)
    ..arcToPoint(Offset(6.5, 8.5), radius: Radius.elliptical(2, 2))
    ..lineTo(9.5, 8.5)
    ..arcToPoint(Offset(11.5, 10.5), radius: Radius.elliptical(2, 2))
    ..lineTo(11.5, 13)
    ..arcToPoint(
      Offset(13, 11.5),
      radius: Radius.elliptical(1.5, 1.5),
      clockwise: false,
    )
    ..lineTo(13, 6.036)
    ..arcToPoint(
      Offset(12.707, 5.328),
      radius: Radius.elliptical(1, 1),
      clockwise: false,
    )
    ..lineTo(10.672, 3.293)
    ..arcToPoint(
      Offset(9.964, 3),
      radius: Radius.elliptical(1, 1),
      clockwise: false,
    )
    ..lineTo(6, 3)
    ..lineTo(6, 4)
    ..arcToPoint(
      Offset(6.5, 4.5),
      radius: Radius.elliptical(0.5, 0.5),
      clockwise: false,
    )
    ..lineTo(9.5, 4.5)
    ..arcToPoint(Offset(9.5, 6), radius: Radius.elliptical(0.75, 0.75))
    ..lineTo(6.5, 6)
    ..arcToPoint(Offset(4.5, 4), radius: Radius.elliptical(2, 2))
    ..lineTo(4.5, 3)
    ..arcToPoint(
      Offset(3, 4.5),
      radius: Radius.elliptical(1.5, 1.5),
      clockwise: false,
    )
    ..lineTo(3, 11.5)
    ..close()
    ..moveTo(1.5, 11.5)
    ..arcToPoint(
      Offset(4.5, 14.5),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(11.5, 14.5)
    ..arcToPoint(
      Offset(14.5, 11.5),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(14.5, 6.036)
    ..arcToPoint(
      Offset(13.768, 4.268),
      radius: Radius.elliptical(2.5, 2.5),
      clockwise: false,
    )
    ..lineTo(11.732, 2.232)
    ..arcToPoint(
      Offset(9.964, 1.5),
      radius: Radius.elliptical(2.5, 2.5),
      clockwise: false,
    )
    ..lineTo(4.5, 1.5)
    ..arcToPoint(
      Offset(1.5, 4.5),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(1.5, 11.5)
    ..close()
    ..moveTo(10, 10.5)
    ..lineTo(10, 13)
    ..lineTo(6, 13)
    ..lineTo(6, 10.5)
    ..arcToPoint(Offset(6.5, 10), radius: Radius.elliptical(0.5, 0.5))
    ..lineTo(9.5, 10)
    ..arcToPoint(Offset(10, 10.5), radius: Radius.elliptical(0.5, 0.5)),
  _PreviewOutlineGlyph.trash: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(9, 2)
    ..lineTo(7, 2)
    ..arcToPoint(
      Offset(6.5, 2.5),
      radius: Radius.elliptical(0.5, 0.5),
      clockwise: false,
    )
    ..lineTo(6.5, 3)
    ..lineTo(9.5, 3)
    ..lineTo(9.5, 2.5)
    ..arcToPoint(
      Offset(9, 2),
      radius: Radius.elliptical(0.5, 0.5),
      clockwise: false,
    )
    ..moveTo(11, 3)
    ..lineTo(11, 2.5)
    ..arcToPoint(
      Offset(9, 0.5),
      radius: Radius.elliptical(2, 2),
      clockwise: false,
    )
    ..lineTo(7, 0.5)
    ..arcToPoint(
      Offset(5, 2.5),
      radius: Radius.elliptical(2, 2),
      clockwise: false,
    )
    ..lineTo(5, 3)
    ..lineTo(2.251, 3)
    ..arcToPoint(
      Offset(2.251, 4.5),
      radius: Radius.elliptical(0.75, 0.75),
      clockwise: false,
    )
    ..lineTo(2.563, 4.5)
    ..lineTo(2.88, 12.125)
    ..arcToPoint(
      Offset(5.878, 15),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(10.123, 15)
    ..arcToPoint(
      Offset(13.12, 12.125),
      radius: Radius.elliptical(3, 3),
      clockwise: false,
    )
    ..lineTo(13.438, 4.5)
    ..lineTo(13.75, 4.5)
    ..arcToPoint(
      Offset(13.75, 3),
      radius: Radius.elliptical(0.75, 0.75),
      clockwise: false,
    )
    ..lineTo(11, 3)
    ..close()
    ..moveTo(11.936, 4.5)
    ..lineTo(4.064, 4.5)
    ..lineTo(4.379, 12.062)
    ..arcToPoint(
      Offset(5.878, 13.5),
      radius: Radius.elliptical(1.5, 1.5),
      clockwise: false,
    )
    ..lineTo(10.123, 13.5)
    ..arcToPoint(
      Offset(11.621, 12.062),
      radius: Radius.elliptical(1.5, 1.5),
      clockwise: false,
    )
    ..lineTo(11.936, 4.5)
    ..close()
    ..moveTo(5.75, 6.5)
    ..lineTo(5.75, 11.5)
    ..arcToPoint(
      Offset(7.25, 11.5),
      radius: Radius.elliptical(0.75, 0.75),
      clockwise: false,
    )
    ..lineTo(7.25, 6.5)
    ..arcToPoint(
      Offset(5.75, 6.5),
      radius: Radius.elliptical(0.75, 0.75),
      clockwise: false,
    )
    ..moveTo(9.5, 5.75)
    ..arcToPoint(Offset(10.25, 6.5), radius: Radius.elliptical(0.75, 0.75))
    ..lineTo(10.25, 11.5)
    ..arcToPoint(Offset(8.75, 11.5), radius: Radius.elliptical(0.75, 0.75))
    ..lineTo(8.75, 6.5)
    ..arcToPoint(Offset(9.5, 5.75), radius: Radius.elliptical(0.75, 0.75)),
  _PreviewOutlineGlyph.palette: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(12.012, 10)
    ..cubicTo(12.443, 10.004, 12.776, 9.85, 13.014, 9.589)
    ..cubicTo(13.258, 9.321, 13.5, 8.827, 13.5, 8)
    ..arcToPoint(
      Offset(8.33, 13.491),
      radius: Radius.elliptical(5.5, 5.5),
      largeArc: true,
      clockwise: false,
    )
    ..arcToPoint(Offset(8.224, 12.601), radius: Radius.elliptical(4.3, 4.3))
    ..arcToPoint(Offset(8.719, 11.121), radius: Radius.elliptical(2.37, 2.37))
    ..cubicTo(9.105, 10.628, 9.639, 10.358, 10.167, 10.207)
    ..cubicTo(10.69, 10.06, 11.303, 10, 12, 10)
    ..lineTo(12.012, 10)
    ..close()
    ..moveTo(8.43, 14.01)
    ..lineTo(8.43, 14.005)
    ..lineTo(8.43, 14.01)
    ..close()
    ..moveTo(12, 11.5)
    ..cubicTo(13.66, 11.513, 15, 10.25, 15, 8)
    ..arcToPoint(
      Offset(8, 15),
      radius: Radius.elliptical(7, 7),
      largeArc: true,
      clockwise: false,
    )
    ..cubicTo(10.19, 15, 10.011, 14.17, 9.827, 13.32)
    ..cubicTo(9.633, 12.422, 9.434, 11.5, 12, 11.5)
    ..moveTo(9, 5)
    ..arcToPoint(Offset(7, 5), radius: Radius.elliptical(1, 1), largeArc: true)
    ..arcToPoint(Offset(9, 5), radius: Radius.elliptical(1, 1))
    ..moveTo(11, 7.75)
    ..arcToPoint(
      Offset(11, 5.75),
      radius: Radius.elliptical(1, 1),
      largeArc: true,
      clockwise: false,
    )
    ..arcToPoint(
      Offset(11, 7.75),
      radius: Radius.elliptical(1, 1),
      clockwise: false,
    )
    ..moveTo(6.25, 6.75)
    ..arcToPoint(
      Offset(4.25, 6.75),
      radius: Radius.elliptical(1, 1),
      largeArc: true,
    )
    ..arcToPoint(Offset(6.25, 6.75), radius: Radius.elliptical(1, 1))
    ..moveTo(5.75, 11)
    ..arcToPoint(
      Offset(5.75, 9),
      radius: Radius.elliptical(1, 1),
      largeArc: true,
      clockwise: false,
    )
    ..arcToPoint(
      Offset(5.75, 11),
      radius: Radius.elliptical(1, 1),
      clockwise: false,
    ),
  _PreviewOutlineGlyph.bell: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(4.665, 7.822)
    ..lineTo(5.285, 4.726)
    ..arcToPoint(Offset(10.715, 4.726), radius: Radius.elliptical(2.77, 2.77))
    ..lineTo(11.335, 7.822)
    ..arcToPoint(
      Offset(12.64, 10.262),
      radius: Radius.elliptical(4.8, 4.8),
      clockwise: false,
    )
    ..lineTo(12.834, 10.455)
    ..arcToPoint(
      Offset(12.561, 11.408),
      radius: Radius.elliptical(0.567, 0.567),
    )
    ..lineTo(11.74, 11.598)
    ..arcToPoint(Offset(4.26, 11.598), radius: Radius.elliptical(16.6, 16.6))
    ..lineTo(3.44, 11.408)
    ..arcToPoint(Offset(3.166, 10.455), radius: Radius.elliptical(0.567, 0.567))
    ..lineTo(3.36, 10.262)
    ..arcToPoint(
      Offset(4.665, 7.822),
      radius: Radius.elliptical(4.77, 4.77),
      clockwise: false,
    )
    ..moveTo(3.195, 7.528)
    ..lineTo(3.814, 4.432)
    ..arcToPoint(Offset(12.186, 4.432), radius: Radius.elliptical(4.27, 4.27))
    ..lineTo(12.806, 7.528)
    ..cubicTo(12.932, 8.162, 13.244, 8.744, 13.701, 9.201)
    ..lineTo(13.895, 9.395)
    ..arcToPoint(Offset(12.898, 12.87), radius: Radius.elliptical(2.066, 2.066))
    ..lineTo(12.077, 13.06)
    ..quadraticBezierTo(11.024, 13.3, 9.957, 13.418)
    ..arcToPoint(Offset(6.044, 13.418), radius: Radius.elliptical(2, 2))
    ..arcToPoint(Offset(3.924, 13.059), radius: Radius.elliptical(18, 18))
    ..lineTo(3.102, 12.869)
    ..arcToPoint(Offset(2.105, 9.395), radius: Radius.elliptical(2.067, 2.067))
    ..lineTo(2.3, 9.2)
    ..cubicTo(2.757, 8.743, 3.069, 8.16, 3.195, 7.527),
  _PreviewOutlineGlyph.moon: Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(8, 13.5)
    ..arcToPoint(
      Offset(10.263, 2.986),
      radius: Radius.elliptical(5.5, 5.5),
      clockwise: false,
    )
    ..arcToPoint(Offset(2.985, 10.264), radius: Radius.elliptical(5.5, 5.5))
    ..arcToPoint(
      Offset(8, 13.5),
      radius: Radius.elliptical(5.5, 5.5),
      clockwise: false,
    )
    ..moveTo(1.045, 8.795)
    ..arcToPoint(
      Offset(8.795, 1.045),
      radius: Radius.elliptical(7.001, 7.001),
      largeArc: true,
      clockwise: false,
    )
    ..lineTo(8.767, 1.042)
    ..arcToPoint(
      Offset(8, 1),
      radius: Radius.elliptical(7, 7),
      clockwise: false,
    )
    ..cubicTo(7.473, 1, 7.41, 1.842, 7.815, 2.18)
    ..arcToPoint(Offset(8.157, 2.502), radius: Radius.elliptical(4, 4))
    ..arcToPoint(
      Offset(2.18, 7.814),
      radius: Radius.elliptical(4, 4),
      largeArc: true,
    )
    ..cubicTo(1.842, 7.41, 1, 7.474, 1, 8)
    ..arcToPoint(
      Offset(1.045, 8.794),
      radius: Radius.elliptical(7, 7),
      clockwise: false,
    ),
};
