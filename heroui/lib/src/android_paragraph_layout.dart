import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'android_text_layout.dart';
import 'android_text_scaler.dart';

const _paragraphChannel = OptionalMethodChannel('dev.heroui/paragraph_layout');

/// Measures the padded line of an Android editor in physical pixels.
Future<int?> measureAndroidInputLine(String text, int fontSize) async {
  try {
    return await _paragraphChannel.invokeMethod<int>('measureInputLine', {
      'text': text,
      'fontSize': fontSize,
    });
  } on PlatformException {
    return null;
  }
}

/// Resolves Android line breaks with physical-pixel font and width values.
Future<List<String>?> wrapAndroidParagraphs({
  required int width,
  required int fontSize,
  required String language,
  required TextDirection direction,
  required List<String> paragraphs,
}) async {
  try {
    final wrapped = await _paragraphChannel.invokeListMethod<String>('wrap', {
      'width': width,
      'fontSize': fontSize,
      'language': language,
      'rtl': direction == TextDirection.rtl,
      'paragraphs': paragraphs,
    });
    return wrapped?.length == paragraphs.length ? wrapped : null;
  } on PlatformException {
    return null;
  }
}

/// Draws regular Android body text at the platform's paragraph breaks.
class AndroidParagraphText extends StatefulWidget {
  const AndroidParagraphText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
    this.layoutInDevicePixels = false,
    this.forceStrutHeight = false,
    this.includeFontPadding = false,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;
  final bool layoutInDevicePixels;

  /// Holds the scaled line height when fallback fonts have taller metrics.
  final bool forceStrutHeight;

  /// Uses Android's default line spacing and font padding for each paragraph.
  final bool includeFontPadding;

  @override
  State<AndroidParagraphText> createState() => _AndroidParagraphTextState();
}

typedef _ParagraphRequest = ({
  int width,
  int fontSize,
  String language,
  TextDirection direction,
  String text,
  bool includeFontPadding,
});

typedef _ParagraphLayout = ({
  String text,
  ({int height, List<int> baselines})? metrics,
});

class _AndroidParagraphTextState extends State<AndroidParagraphText> {
  _ParagraphRequest? _layout;
  Future<_ParagraphLayout?>? _wrapped;

  Future<_ParagraphLayout?> _resolve(_ParagraphRequest request) async {
    if (!request.includeFontPadding) {
      final lines = await wrapAndroidParagraphs(
        width: request.width,
        fontSize: request.fontSize,
        language: request.language,
        direction: request.direction,
        paragraphs: [request.text],
      );
      return lines == null ? null : (text: lines.single, metrics: null);
    }
    try {
      final layouts = await _paragraphChannel
          .invokeListMethod<Map<Object?, Object?>>('layoutParagraphs', {
            'width': request.width,
            'fontSize': request.fontSize,
            'language': request.language,
            'rtl': request.direction == TextDirection.rtl,
            'paragraphs': [request.text],
          });
      final layout = layouts?.singleOrNull;
      if (layout == null) return null;
      return (
        text: layout['text'] as String,
        metrics: (
          height: layout['height'] as int,
          baselines: (layout['baselines'] as List).cast<int>(),
        ),
      );
    } on PlatformException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    final style = widget.style;
    final family =
        style.fontFamily ?? DefaultTextStyle.of(context).style.fontFamily;
    final size = style.fontSize;
    if (kIsWeb ||
        Theme.of(context).platform != TargetPlatform.android ||
        media == null ||
        size == null ||
        size <= 0 ||
        (family != null && family != 'Roboto' && family != 'sans-serif')) {
      return Text(widget.text, style: style, textAlign: widget.textAlign);
    }
    final density = media.devicePixelRatio;
    final scaledStyle = AndroidTextScaler(
      media.textScaler,
      density,
    ).roundStyle(style);
    final fontSize = (scaledStyle.fontSize! * density).round();
    final language =
        Localizations.maybeLocaleOf(context)?.toLanguageTag() ?? 'und';
    final direction = Directionality.of(context);
    final paintDensity =
        widget.layoutInDevicePixels || widget.includeFontPadding
        ? density
        : 1.0;
    final tracking = scaledStyle.letterSpacing;
    final paintStyle = paintDensity == 1 || tracking == null
        ? scaledStyle
        : scaledStyle.copyWith(letterSpacing: tracking * paintDensity);
    Widget draw(_ParagraphLayout? layout) {
      final wrapped = layout?.text;
      if (layout?.metrics case final metrics?) {
        final lines = wrapped!.split('\n');
        return AndroidTextPixelLayout(
          density: density,
          child: Semantics(
            label: widget.text,
            excludeSemantics: true,
            child: SizedBox(
              height: metrics.height.toDouble(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (final (index, line) in lines.indexed)
                    Baseline(
                      baseline: metrics.baselines[index].toDouble(),
                      baselineType: TextBaseline.alphabetic,
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          line,
                          style: paintStyle.copyWith(height: kTextHeightNone),
                          textAlign: widget.textAlign,
                          textScaler: TextScaler.linear(density),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      }
      final text = Text(
        wrapped ?? widget.text,
        style: paintStyle,
        textAlign: widget.textAlign,
        textScaler: TextScaler.linear(paintDensity),
        strutStyle: widget.forceStrutHeight
            ? StrutStyle.fromTextStyle(scaledStyle, forceStrutHeight: true)
            : null,
        softWrap: wrapped == null ? null : false,
        semanticsLabel: wrapped == null ? null : widget.text,
      );
      return paintDensity == 1
          ? text
          : AndroidTextPixelLayout(density: paintDensity, child: text);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth ||
            constraints.maxWidth <= 0 ||
            fontSize <= 0) {
          return draw(null);
        }
        final layout = (
          width: (constraints.maxWidth * density).ceil(),
          fontSize: fontSize,
          language: language,
          direction: direction,
          text: widget.text,
          includeFontPadding: widget.includeFontPadding,
        );
        if (_layout != layout) {
          _layout = layout;
          _wrapped = _resolve(layout);
        }
        return FutureBuilder<_ParagraphLayout?>(
          future: _wrapped,
          builder: (context, snapshot) => draw(
            snapshot.connectionState == ConnectionState.done
                ? snapshot.data
                : null,
          ),
        );
      },
    );
  }
}
