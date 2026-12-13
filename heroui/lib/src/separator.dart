import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Thickness presets for [HeroSeparator]: one device pixel or six logical pixels.
enum HeroSeparatorVariant { thin, thick }

/// A decorative line that separates adjacent sections.
///
/// The line fills the available width when horizontal and the available
/// height when vertical. Give it a bounded length with the parent layout,
/// for example a [SizedBox] with a height around a vertical separator in a row.
/// When the length is unbounded, the line does not paint.
class HeroSeparator extends StatelessWidget {
  const HeroSeparator({
    super.key,
    this.orientation = Axis.horizontal,
    this.variant = HeroSeparatorVariant.thin,
    this.thickness,
    this.color,
  }) : assert(
         thickness == null || (thickness >= 0 && thickness < double.infinity),
       );

  final Axis orientation;
  final HeroSeparatorVariant variant;

  /// Overrides the variant's thickness, in logical pixels.
  final double? thickness;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final hairline = thickness == null && variant == HeroSeparatorVariant.thin;
    final density =
        MediaQuery.maybeDevicePixelRatioOf(context) ??
        View.of(context).devicePixelRatio;
    final size = thickness ?? (hairline ? 1 / density : 6.0);
    final horizontal = orientation == Axis.horizontal;
    final fill = color ?? HeroTheme.of(context).separator;
    return Align(
      widthFactor: 1,
      heightFactor: 1,
      child: LimitedBox(
        maxWidth: horizontal ? 0 : double.infinity,
        maxHeight: horizontal ? double.infinity : 0,
        child: SizedBox(
          width: horizontal ? double.infinity : size,
          height: horizontal ? size : double.infinity,
          child: IgnorePointer(
            child: _SeparatorPaint(
              color: fill,
              hairlineAxis: hairline ? orientation : null,
              density: density,
            ),
          ),
        ),
      ),
    );
  }
}

class _SeparatorPaint extends LeafRenderObjectWidget {
  const _SeparatorPaint({
    required this.color,
    required this.hairlineAxis,
    required this.density,
  });

  final Color color;
  final Axis? hairlineAxis;
  final double density;

  @override
  _RenderSeparator createRenderObject(BuildContext context) => _RenderSeparator(
    color: color,
    hairlineAxis: hairlineAxis,
    density: density,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderSeparator renderObject) {
    renderObject.update(
      color: color,
      hairlineAxis: hairlineAxis,
      density: density,
    );
  }
}

class _RenderSeparator extends RenderBox {
  _RenderSeparator({
    required Color color,
    required Axis? hairlineAxis,
    required double density,
  }) : _fill = (Paint()..color = color),
       _hairlineAxis = hairlineAxis,
       _density = density;

  final Paint _fill;
  final Paint _coverageFill = Paint()..isAntiAlias = false;
  Axis? _hairlineAxis;
  double _density;

  void update({
    required Color color,
    required Axis? hairlineAxis,
    required double density,
  }) {
    if (_fill.color == color &&
        _hairlineAxis == hairlineAxis &&
        _density == density) {
      return;
    }
    _fill.color = color;
    _hairlineAxis = hairlineAxis;
    _density = density;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.smallest;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) return;
    final transform = getTransformTo(null);
    final origin = MatrixUtils.getAsTranslation(transform);
    final canvas = context.canvas;
    if (origin != null) {
      canvas.drawRect(_snapToPixels(origin).shift(offset), _fill);
      return;
    }
    if (_hairlineAxis != null &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      final scaleX = transform.entry(0, 0);
      final scaleY = transform.entry(1, 1);
      final translation = MatrixUtils.getAsTranslation(
        transform
          ..setEntry(0, 0, 1)
          ..setEntry(1, 1, 1),
      );
      if (translation != null &&
          translation.isFinite &&
          scaleX.isFinite &&
          scaleY.isFinite &&
          scaleX > 0 &&
          scaleY > 0) {
        _paintPixelCoverage(canvas, offset, translation, scaleX, scaleY);
        return;
      }
    }
    canvas.drawRect((Offset.zero & size).shift(offset), _fill);
  }

  void _paintPixelCoverage(
    Canvas canvas,
    Offset offset,
    Offset origin,
    double scaleX,
    double scaleY,
  ) {
    final left = origin.dx * _density;
    final top = origin.dy * _density;
    final right = left + size.width * scaleX * _density;
    final bottom = top + size.height * scaleY * _density;
    final columns = _pixelSpans(left, right).toList(growable: false);

    // The Android background drawable shades each fraction of a pixel. Draw
    // those fractions with aligned edges so a subpixel line survives Impeller.
    for (final row in _pixelSpans(top, bottom)) {
      for (final column in columns) {
        _coverageFill.color = _fill.color.withValues(
          alpha: _fill.color.a * row.coverage * column.coverage,
        );
        canvas.drawRect(
          Rect.fromLTRB(
            offset.dx + (column.start - left) / (_density * scaleX),
            offset.dy + (row.start - top) / (_density * scaleY),
            offset.dx + (column.end - left) / (_density * scaleX),
            offset.dy + (row.end - top) / (_density * scaleY),
          ),
          _coverageFill,
        );
      }
    }
  }

  Iterable<({double start, double end, double coverage})> _pixelSpans(
    double start,
    double end,
  ) sync* {
    final firstFull = start.ceilToDouble();
    final lastFull = end.floorToDouble();
    if (start < firstFull) {
      yield (
        start: firstFull - 1,
        end: firstFull,
        coverage: math.min(end, firstFull) - start,
      );
    }
    if (firstFull < lastFull) {
      yield (start: firstFull, end: lastFull, coverage: 1);
    }
    if (lastFull >= firstFull && lastFull < end) {
      yield (start: lastFull, end: lastFull + 1, coverage: end - lastFull);
    }
  }

  Rect _snapToPixels(Offset origin) {
    // React Native aligns view edges to the screen's pixel grid. Use the
    // screen position so the line stays solid under a fractional parent offset.
    double snap(double value) =>
        (value * _density + .500001).floor() / _density;
    final left = snap(origin.dx) - origin.dx;
    final top = snap(origin.dy) - origin.dy;
    final right = _hairlineAxis == Axis.vertical
        ? left + 1 / _density
        : snap(origin.dx + size.width) - origin.dx;
    final bottom = _hairlineAxis == Axis.horizontal
        ? top + 1 / _density
        : snap(origin.dy + size.height) - origin.dy;
    return Rect.fromLTRB(left, top, right, bottom);
  }
}
