import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'android_text_scaler.dart';

/// Measures shrink-wrapped labels at whole physical pixels on Android.
class AndroidTextLayout extends StatelessWidget {
  const AndroidTextLayout(this.label, {super.key, required this.style});

  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || Theme.of(context).platform != TargetPlatform.android) {
      return Text(label, style: style);
    }
    final media = MediaQuery.maybeOf(context);
    if (media == null) return Text(label, style: style);
    final density = media.devicePixelRatio;
    final scaler = AndroidTextScaler(media.textScaler, density);
    return IntrinsicWidth(
      stepWidth: 1 / density,
      child: Text(
        label,
        style: scaler.roundStyle(style),
        textScaler: TextScaler.noScaling,
      ),
    );
  }
}

/// Lays out pixel-scaled text and reports its size in logical pixels.
class AndroidTextPixelLayout extends SingleChildRenderObjectWidget {
  const AndroidTextPixelLayout({
    super.key,
    required this.density,
    required super.child,
  }) : assert(density > 0 && density < double.infinity);

  final double density;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAndroidTextPixelLayout(density);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderAndroidTextPixelLayout).density = density;
  }
}

class _RenderAndroidTextPixelLayout extends RenderProxyBox {
  _RenderAndroidTextPixelLayout(this._density);

  double _density;

  set density(double value) {
    if (_density == value) return;
    _density = value;
    markNeedsLayout();
  }

  // Fabric measures Android line boxes after font sizes have been converted
  // to physical pixels. Keep that precision when a paragraph has many lines.
  @override
  void performLayout() {
    child!.layout(constraints * _density, parentUsesSize: true);
    size = constraints.constrain(child!.size / _density);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    child!.getDryLayout(constraints * _density) / _density,
  );

  @override
  double computeMinIntrinsicWidth(double height) =>
      super.computeMinIntrinsicWidth(height * _density) / _density;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      super.computeMaxIntrinsicWidth(height * _density) / _density;

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(width * _density) / _density;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(width * _density) / _density;

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final distance = super.computeDistanceToActualBaseline(baseline);
    return distance == null ? null : distance / _density;
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final distance = child!.getDryBaseline(constraints * _density, baseline);
    return distance == null ? null : distance / _density;
  }

  Matrix4 get _transform =>
      Matrix4.diagonal3Values(1 / _density, 1 / _density, 1);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transform);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      super.paint,
      oldLayer: layer as TransformLayer?,
    );
  }
}
