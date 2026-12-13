import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;

/// React Native's default iOS text scale and Dynamic Type category.
///
/// An explicitly scoped Flutter text scaler takes precedence over the system
/// scale, so there is no native category to resolve for that subtree.
({int category, double multiplier, double density})? heroIosDynamicType(
  BuildContext context,
) {
  final view = View.maybeOf(context);
  if (view == null) return null;
  // Flutter reports the scale of the 17-point UIKit body text style.
  final bodySize = view.platformDispatcher.textScaleFactor * 17;
  final category = _iosSystemBodySizes.indexWhere(
    (size) => (bodySize - size).abs() < .001,
  );
  if (category < 0 ||
      MediaQuery.textScalerOf(context) !=
          MediaQueryData.fromView(view).textScaler) {
    return null;
  }
  return (
    category: category,
    multiplier: _iosDefaultScales[category],
    density: view.devicePixelRatio,
  );
}

const _iosSystemBodySizes = [14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53];

// RCTAccessibilityManager multipliers from Extra Small through AX 5.
const _iosDefaultScales = [
  .823,
  .882,
  .941,
  1.0,
  1.118,
  1.235,
  1.353,
  1.786,
  2.143,
  2.643,
  3.143,
  3.571,
];

/// Reserves the pixel slack that React Native adds to iOS text measurements.
class IosTextLayout extends StatelessWidget {
  const IosTextLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || Theme.of(context).platform != TargetPlatform.iOS) {
      return child;
    }
    return _PixelRoundedText(
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      child: child,
    );
  }
}

class _PixelRoundedText extends SingleChildRenderObjectWidget {
  const _PixelRoundedText({
    required this.devicePixelRatio,
    required super.child,
  });

  final double devicePixelRatio;

  @override
  _RenderPixelRoundedText createRenderObject(BuildContext context) =>
      _RenderPixelRoundedText(devicePixelRatio);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPixelRoundedText renderObject,
  ) => renderObject.devicePixelRatio = devicePixelRatio;
}

class _RenderPixelRoundedText extends RenderProxyBox {
  _RenderPixelRoundedText(this._devicePixelRatio);

  double _devicePixelRatio;

  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    markNeedsLayout();
  }

  // The iOS text layout manager keeps one pixel of slack when the measured
  // extent lands on the grid, so later Yoga rounding cannot clip the text.
  double _round(double extent) =>
      ((extent + .001) * _devicePixelRatio).ceilToDouble() / _devicePixelRatio;

  Size _roundSize(Size measured, BoxConstraints constraints) => constraints
      .constrain(Size(_round(measured.width), _round(measured.height)));

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _roundSize(super.computeDryLayout(constraints), constraints);

  @override
  void performLayout() {
    super.performLayout();
    size = _roundSize(size, constraints);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _round(super.computeMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _round(super.computeMaxIntrinsicWidth(height));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _round(super.computeMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _round(super.computeMaxIntrinsicHeight(width));
}
