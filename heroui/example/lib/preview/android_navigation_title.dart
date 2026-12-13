part of '../main.dart';

const _androidNavigationTitleChannel = OptionalMethodChannel(
  'dev.heroui.example/paragraph_layout',
);

typedef _AndroidTitleRequest = ({
  String text,
  int width,
  int fontSize,
  String language,
  bool rtl,
});

typedef _AndroidTitleLayout = ({
  String text,
  int width,
  int height,
  int baseline,
  bool rtl,
});

class _PreviewAndroidNavigationTitle extends StatefulWidget {
  const _PreviewAndroidNavigationTitle(this.text, {required this.scaler});

  final String text;
  final AndroidTextScaler scaler;

  @override
  State<_PreviewAndroidNavigationTitle> createState() =>
      _PreviewAndroidNavigationTitleState();
}

class _PreviewAndroidNavigationTitleState
    extends State<_PreviewAndroidNavigationTitle> {
  static const _style = TextStyle(
    // The bundled face is semibold. Request regular weight for system fallback.
    fontFamily: 'InterSemiBold',
    fontSize: 20,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  _AndroidTitleRequest? _pending;
  Future<_AndroidTitleLayout?>? _layout;

  Future<_AndroidTitleLayout?> _measure(_AndroidTitleRequest request) async {
    try {
      final result = await _androidNavigationTitleChannel
          .invokeMapMethod<String, Object>('layoutTitle', {
            'text': request.text,
            'width': request.width,
            'fontSize': request.fontSize,
            'language': request.language,
            'rtl': request.rtl,
          });
      if (result == null) return null;
      return (
        text: result['text']! as String,
        width: result['width']! as int,
        height: result['height']! as int,
        baseline: result['baseline']! as int,
        rtl: result['rtl']! as bool,
      );
    } on PlatformException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    final language = _PreviewLanguage.of(context);
    final scaler = widget.scaler;
    final density = scaler.devicePixelRatio;
    final fallback = Text(
      widget.text,
      maxLines: 1,
      textScaler: scaler,
      style: _style,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth ||
            constraints.maxWidth * density < 1) {
          return fallback;
        }
        final request = (
          text: widget.text,
          width: (constraints.maxWidth * density).floor(),
          fontSize: (scaler.scale(_style.fontSize!) * density).round(),
          language: language,
          rtl: direction == TextDirection.rtl,
        );
        if (_pending != request) {
          _pending = request;
          _layout = _measure(request);
        }
        return FutureBuilder<_AndroidTitleLayout?>(
          future: _layout,
          builder: (context, snapshot) {
            final layout = snapshot.data;
            if (snapshot.connectionState != ConnectionState.done ||
                layout == null) {
              return fallback;
            }
            return SizedBox(
              width: layout.width / density,
              height: layout.height / density,
              child: ClipRect(
                // Android may paint part of the final ellipsis past its line
                // box. Clip at the native width after drawing the full run.
                child: OverflowBox(
                  alignment: layout.rtl
                      ? Alignment.topRight
                      : Alignment.topLeft,
                  minWidth: 0,
                  maxWidth: double.infinity,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: Baseline(
                    baseline: layout.baseline / density,
                    baselineType: TextBaseline.alphabetic,
                    child: Text(
                      layout.text,
                      semanticsLabel: widget.text,
                      textDirection: layout.rtl
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      textScaler: scaler,
                      style: _style,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
