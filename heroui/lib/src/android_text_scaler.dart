import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Android rounds scaled font sizes and line heights up to physical pixels.
final class AndroidTextScaler extends TextScaler {
  factory AndroidTextScaler(
    TextScaler scaler,
    double devicePixelRatio, {
    double? maxFontSizeMultiplier,
  }) {
    final existing = scaler is AndroidTextScaler ? scaler : null;
    return AndroidTextScaler._(
      existing?.unrounded ?? scaler,
      devicePixelRatio,
      maxFontSizeMultiplier ?? existing?._maxFontSizeMultiplier,
    );
  }

  const AndroidTextScaler._(
    this.unrounded,
    this.devicePixelRatio,
    this._maxFontSizeMultiplier,
  );

  final TextScaler unrounded;
  final double devicePixelRatio;
  final double? _maxFontSizeMultiplier;

  @override
  double scale(double fontSize) => _roundToPixel(_scaleFontSize(fontSize));

  double _scaleFontSize(double fontSize) {
    final scaledSize = unrounded.scale(fontSize);
    final maximum = _maxFontSizeMultiplier;
    return maximum == null
        ? scaledSize
        : math.min(scaledSize, fontSize * maximum);
  }

  double _roundToPixel(double size) =>
      (size * devicePixelRatio).ceil() / devicePixelRatio;

  /// Default Android editor insets after rounding to physical pixels.
  EdgeInsets get defaultEditTextPadding {
    double roundInset(double inset) =>
        (inset * devicePixelRatio).round() / devicePixelRatio;
    final horizontal = roundInset(4);
    // The AppCompat drawable adds padding below the text.
    final bottom = roundInset(7) + horizontal;
    return EdgeInsets.fromLTRB(horizontal, roundInset(10), horizontal, bottom);
  }

  /// Full Roboto font bounds used by Android's EditText.
  double lineHeightWithFontPadding(double fontSize) {
    final padding = fontPaddingInPixels(fontSize);
    return (padding.ascent + padding.descent) / devicePixelRatio;
  }

  /// Distances from the baseline to the padded bounds of a Roboto line.
  ({int ascent, int descent}) fontPaddingInPixels(double fontSize) {
    final fontPixels = (scale(fontSize) * devicePixelRatio).round();
    const unitsPerEm = 2048;
    return (
      ascent: (fontPixels * 2163 / unitsPerEm).ceil(),
      descent: (fontPixels * 555 / unitsPerEm).ceil(),
    );
  }

  double lineHeightFactor(double fontSize, double lineHeight) {
    final scaledSize = scale(fontSize);
    // Android Fabric applies the maximum only to glyph size. Explicit line
    // height and tracking still use the system scale.
    return scaledSize == 0
        ? lineHeight / fontSize
        : _roundToPixel(unrounded.scale(lineHeight)) / scaledSize;
  }

  /// Scales the style's font size and line height to whole physical pixels.
  TextStyle roundStyle(TextStyle style) {
    final fontSize = style.fontSize;
    if (fontSize == null || fontSize <= 0) return style;
    final height = style.height;
    final tracking = style.letterSpacing;
    return style.copyWith(
      fontSize: scale(fontSize),
      height: height == null
          ? null
          : lineHeightFactor(fontSize, fontSize * height),
      letterSpacing: tracking == null
          ? null
          : tracking.sign * unrounded.scale(tracking.abs()),
      leadingDistribution:
          style.leadingDistribution ??
          (height != null && height > 0 ? TextLeadingDistribution.even : null),
    );
  }

  @override
  double get textScaleFactor => _scaleFontSize(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is AndroidTextScaler &&
      unrounded == other.unrounded &&
      devicePixelRatio == other.devicePixelRatio &&
      _maxFontSizeMultiplier == other._maxFontSizeMultiplier;

  @override
  int get hashCode =>
      Object.hash(unrounded, devicePixelRatio, _maxFontSizeMultiplier);
}
