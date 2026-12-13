import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'android_text_scaler.dart';
import 'size.dart';
import 'theme.dart';
import 'theme_background.dart';

enum HeroAvatarVariant { neutral, soft }

enum HeroAvatarColor { neutral, accent, success, warning, danger }

/// The result of loading a portrait image.
enum HeroAvatarImageStatus { loaded, error }

/// Opacity values and timing for a portrait as it finishes loading.
@immutable
class HeroAvatarImageMotion {
  const HeroAvatarImageMotion({
    this.initialOpacity = 0,
    this.loadedOpacity = 1,
    this.duration = const Duration(milliseconds: 200),
    this.curve = Curves.easeIn,
  }) : assert(initialOpacity >= 0 && initialOpacity <= 1),
       assert(loadedOpacity >= 0 && loadedOpacity <= 1);

  final double initialOpacity, loadedOpacity;
  final Duration duration;
  final Curve curve;
}

/// Builds a fallback entrance. Progress moves from zero to one.
typedef HeroAvatarFallbackTransition =
    Widget Function(
      BuildContext context,
      Animation<double> progress,
      Widget fallback,
    );

/// Timing and an optional replacement for the fallback's entrance fade.
@immutable
class HeroAvatarFallbackMotion {
  const HeroAvatarFallbackMotion({
    this.duration = const Duration(milliseconds: 200),
    this.curve = Curves.easeIn,
    this.transition,
  });

  final Duration duration;
  final Curve curve;
  final HeroAvatarFallbackTransition? transition;
}

/// A portrait with a stable accessible name while loading or after a failure.
class HeroAvatar extends StatelessWidget {
  const HeroAvatar({
    super.key,
    required this.semanticLabel,
    this.image,
    this.onLoadingStatusChange,
    this.initials,
    this.fallback,
    this.fallbackStyle,
    this.fallbackDecoration,
    this.fallbackDelay = Duration.zero,
    this.animate = true,
    this.animateImage = true,
    this.animateFallback = true,
    this.applyImageOpacity = true,
    this.imageMotion = const HeroAvatarImageMotion(),
    this.fallbackMotion = const HeroAvatarFallbackMotion(),
    this.size = HeroSize.medium,
    this.variant = HeroAvatarVariant.neutral,
    this.color = HeroAvatarColor.accent,
    this.dimension,
    this.borderRadius,
    this.imagePadding = EdgeInsets.zero,
    this.imageShape,
    this.fallbackPadding = const EdgeInsets.all(4),
    this.background = defaultHeroThemeBackground,
  });

  /// The identity announced in both image and fallback states.
  final String semanticLabel;
  final ImageProvider? image;

  /// Reports when an image loads or fails. A missing source emits no event.
  final ValueChanged<HeroAvatarImageStatus>? onLoadingStatusChange;

  /// Short visible identity used when [image] is missing or broken.
  /// If omitted, the first and last words of [semanticLabel] supply initials.
  /// Pass an empty string to use the generic person icon instead.
  final String? initials;

  /// Optional non-interactive content replacing the initials or person icon.
  final Widget? fallback;
  final TextStyle? fallbackStyle;

  /// Decoration across the fallback's full area, behind its content.
  final Decoration? fallbackDecoration;

  /// Time before the fallback starts its entrance.
  final Duration fallbackDelay;

  /// Whether to run animations in this avatar and its content.
  final bool animate;

  /// Whether the portrait animates to its loaded opacity.
  final bool animateImage;

  /// Whether to run the fallback's entrance independently of the portrait.
  final bool animateFallback;

  /// Applies the portrait opacity. Disable this to render the image directly.
  final bool applyImageOpacity;
  final HeroAvatarImageMotion imageMotion;
  final HeroAvatarFallbackMotion fallbackMotion;
  final HeroSize size;
  final HeroAvatarVariant variant;
  final HeroAvatarColor color;
  final double? dimension;
  final BorderRadiusGeometry? borderRadius;

  /// Space between the avatar edge and the portrait.
  final EdgeInsetsGeometry imagePadding;

  /// Optional portrait clip and outline within the avatar.
  final ShapeBorder? imageShape;
  final EdgeInsetsGeometry fallbackPadding;

  /// Overrides the theme layer behind the image and its fallback.
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final (diameter, fontSize, lineHeight, iconSize) = switch (size) {
      HeroSize.small => (40.0, 12.0, 16.0, 14.0),
      HeroSize.medium => (48.0, 14.0, 20.0, 16.0),
      HeroSize.large => (64.0, 16.0, 24.0, 20.0),
    };
    final (softFill, foreground) = switch (color) {
      HeroAvatarColor.neutral => (t.neutral, t.foreground),
      HeroAvatarColor.accent => (t.accentSoft, t.accentSoftForeground),
      HeroAvatarColor.success => (t.successSoft, t.successSoftForeground),
      HeroAvatarColor.warning => (t.warningSoft, t.warningSoftForeground),
      HeroAvatarColor.danger => (t.dangerSoft, t.dangerSoftForeground),
    };
    final (fill, layer) = resolveHeroGlassSurface(
      context,
      background,
      fill: variant == HeroAvatarVariant.neutral ? t.neutral : softFill,
      fallbackColor:
          variant == HeroAvatarVariant.neutral ||
              color == HeroAvatarColor.neutral
          ? t.neutral
          : null,
    );
    final words = semanticLabel.trim().split(RegExp(r'\s+'));
    final text =
        initials?.trim() ??
        (words.first.isEmpty
            ? ''
            : (words.first.characters.first +
                      (words.length > 1 ? words.last.characters.first : ''))
                  .toUpperCase());
    final media = MediaQuery.maybeOf(context);
    final animated = animate && !(media?.disableAnimations ?? false);
    final platform = Theme.of(context).platform;
    Widget placeholder = Padding(
      padding: fallbackPadding,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child:
            fallback ??
            (text.isEmpty
                ? CustomPaint(
                    size: Size.square(iconSize),
                    painter: _AvatarPerson(
                      foreground,
                      useMask: !kIsWeb && platform == TargetPlatform.android,
                    ),
                  )
                : _fallbackText(
                    context,
                    text,
                    style: TextStyle(
                      color: foreground,
                      fontSize: fontSize,
                      height: lineHeight / fontSize,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w500,
                    ).merge(fallbackStyle),
                  )),
      ),
    );
    if (fallbackDecoration case final decoration?) {
      placeholder = DecoratedBox(decoration: decoration, child: placeholder);
    }
    final errorFallback = _AvatarEntrance(
      key: const ValueKey('fallback'),
      animate: animated && animateFallback,
      delay: fallbackDelay,
      duration: fallbackMotion.duration,
      curve: fallbackMotion.curve,
      transition: fallbackMotion.transition,
      child: placeholder,
    );
    final provider = image;
    final portrait = provider == null
        ? errorFallback
        : _AvatarImage(
            key: ValueKey(provider),
            image: provider,
            animate: animated && animateImage,
            applyOpacity: applyImageOpacity,
            motion: imageMotion,
            padding: imagePadding,
            shape: imageShape,
            fallback: errorFallback,
            onLoadingStatusChange: onLoadingStatusChange,
          );
    Widget content = ColoredBox(
      color: fill,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (layer != null)
            Positioned.fill(child: IgnorePointer(child: layer)),
          portrait,
        ],
      ),
    );
    if (media != null) {
      content = MediaQuery(
        data: animate ? media : media.copyWith(disableAnimations: true),
        child: content,
      );
    }
    final radius =
        borderRadius ?? BorderRadius.circular(t.surfaceRadius * 4 / 3);
    final ios = platform == TargetPlatform.iOS;
    return Semantics(
      container: true,
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: dimension ?? diameter,
        child: ios
            ? ClipPath(
                clipper: ShapeBorderClipper(
                  shape: RoundedSuperellipseBorder(borderRadius: radius),
                  textDirection: Directionality.maybeOf(context),
                ),
                child: content,
              )
            : ClipRRect(borderRadius: radius, child: content),
      ),
    );
  }

  Widget _fallbackText(
    BuildContext context,
    String text, {
    required TextStyle style,
  }) {
    const maxScale = 1.4;
    final scaler = MediaQuery.textScalerOf(context);
    final density = MediaQuery.maybeDevicePixelRatioOf(context);
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    final androidScaler = android && density != null
        ? AndroidTextScaler(scaler, density, maxFontSizeMultiplier: maxScale)
        : null;
    return Text(
      text,
      maxLines: 1,
      softWrap: false,
      style: androidScaler?.roundStyle(style) ?? style,
      textScaler: androidScaler == null
          ? scaler.clamp(maxScaleFactor: maxScale)
          : TextScaler.noScaling,
    );
  }
}

class _AvatarImage extends StatefulWidget {
  const _AvatarImage({
    super.key,
    required this.image,
    required this.animate,
    required this.applyOpacity,
    required this.motion,
    required this.padding,
    required this.shape,
    required this.fallback,
    required this.onLoadingStatusChange,
  });

  final ImageProvider image;
  final bool animate;
  final bool applyOpacity;
  final HeroAvatarImageMotion motion;
  final EdgeInsetsGeometry padding;
  final ShapeBorder? shape;
  final Widget fallback;
  final ValueChanged<HeroAvatarImageStatus>? onLoadingStatusChange;

  @override
  State<_AvatarImage> createState() => _AvatarImageState();
}

class _AvatarImageState extends State<_AvatarImage> {
  HeroAvatarImageStatus? _status;

  void _report(HeroAvatarImageStatus? status) {
    if (_status == status) return;
    _status = status;
    if (status == null || widget.onLoadingStatusChange == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _status == status) {
        widget.onLoadingStatusChange?.call(status);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Image(
    image: widget.image,
    fit: BoxFit.cover,
    excludeFromSemantics: true,
    frameBuilder: (context, child, frame, _) {
      if (frame == null) {
        _report(null);
        return const SizedBox.expand();
      }
      _report(HeroAvatarImageStatus.loaded);
      final shape = widget.shape;
      final clipped = shape == null
          ? child
          : DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: ShapeDecoration(shape: shape),
              child: ClipPath(
                clipper: ShapeBorderClipper(
                  shape: shape,
                  textDirection: Directionality.maybeOf(context),
                ),
                child: child,
              ),
            );
      return Padding(
        padding: widget.padding,
        child: _AvatarEntrance(
          animate: widget.animate && widget.applyOpacity,
          duration: widget.motion.duration,
          curve: widget.motion.curve,
          initialValue: widget.motion.initialOpacity,
          targetValue: widget.motion.loadedOpacity,
          applyOpacity: widget.applyOpacity,
          child: clipped,
        ),
      );
    },
    errorBuilder: (_, _, _) {
      _report(HeroAvatarImageStatus.error);
      return widget.fallback;
    },
  );
}

class _AvatarEntrance extends StatefulWidget {
  const _AvatarEntrance({
    super.key,
    required this.animate,
    required this.duration,
    required this.curve,
    this.transition,
    this.delay = Duration.zero,
    this.initialValue = 0,
    this.targetValue = 1,
    this.applyOpacity = true,
    required this.child,
  });

  final bool animate;
  final Duration duration, delay;
  final Curve curve;
  final double initialValue, targetValue;
  final bool applyOpacity;
  final HeroAvatarFallbackTransition? transition;
  final Widget child;

  @override
  State<_AvatarEntrance> createState() => _AvatarEntranceState();
}

class _AvatarEntranceState extends State<_AvatarEntrance>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _start(widget.initialValue, widget.delay);
  }

  void _start(double begin, Duration delay) {
    final wait = delay.isNegative ? Duration.zero : delay;
    final length = widget.duration.isNegative ? Duration.zero : widget.duration;
    final duration = wait + length;
    final delayFraction = duration > Duration.zero
        ? wait.inMicroseconds / duration.inMicroseconds
        : 0.0;
    _progress = _entrance.drive(
      Tween<double>(begin: begin, end: widget.targetValue).chain(
        CurveTween(curve: Interval(delayFraction, 1, curve: widget.curve)),
      ),
    );
    if (widget.animate &&
        duration > Duration.zero &&
        begin != widget.targetValue) {
      _entrance
        ..duration = duration
        ..forward(from: 0);
    } else {
      _entrance.value = 1;
    }
  }

  @override
  void didUpdateWidget(_AvatarEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.targetValue != oldWidget.targetValue) {
      _start(_progress.value.clamp(0, 1).toDouble(), Duration.zero);
    } else if (oldWidget.animate && !widget.animate) {
      _entrance.value = 1;
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transition = widget.transition;
    if (transition != null) return transition(context, _progress, widget.child);
    if (!widget.applyOpacity) return widget.child;
    return FadeTransition(
      opacity: _progress.drive(_AvatarOpacityTween()),
      child: widget.child,
    );
  }
}

class _AvatarOpacityTween extends Tween<double> {
  _AvatarOpacityTween() : super(begin: 0, end: 1);

  @override
  double lerp(double t) => super.lerp(t).clamp(0, 1).toDouble();
}

class _AvatarPerson extends CustomPainter {
  const _AvatarPerson(this.color, {required this.useMask});

  static final _outline = Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: const Offset(8, 4.5), radius: 3.5))
    ..addOval(Rect.fromCircle(center: const Offset(8, 4.5), radius: 2))
    ..moveTo(8, 8.5)
    ..cubicTo(4.15, 8.5, 1, 10.5, 1, 12.5)
    ..cubicTo(1, 13.8807, 2.11929, 15, 3.5, 15)
    ..lineTo(12.5, 15)
    ..cubicTo(13.8807, 15, 15, 13.8807, 15, 12.5)
    ..cubicTo(15, 10.5, 11.85, 8.5, 8, 8.5)
    ..close()
    ..moveTo(2.5, 12.5)
    ..cubicTo(2.5, 12.2955, 2.72027, 11.6911, 3.81956, 11.0413)
    ..cubicTo(4.83752, 10.4395, 6.31979, 10, 8, 10)
    ..cubicTo(9.68021, 10, 11.1625, 10.4395, 12.1804, 11.0413)
    ..cubicTo(13.2797, 11.6911, 13.5, 12.2955, 13.5, 12.5)
    ..cubicTo(13.5, 13.0523, 13.0523, 13.5, 12.5, 13.5)
    ..lineTo(3.5, 13.5)
    ..cubicTo(2.94772, 13.5, 2.5, 13.0523, 2.5, 12.5)
    ..close();

  // Android can render concave paths without edge antialiasing. Sampling a
  // larger mask keeps the avatar outline smooth on those devices.
  static const _maskBounds = Rect.fromLTWH(0, 0, 96, 96);
  static final _mask = _createMask();

  static ui.Image _createMask() {
    final recorder = ui.PictureRecorder();
    Canvas(recorder, _maskBounds)
      ..scale(_maskBounds.width / 16)
      ..drawPath(_outline, Paint()..color = Colors.white);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      _maskBounds.width.toInt(),
      _maskBounds.height.toInt(),
    );
    picture.dispose();
    return image;
  }

  final Color color;
  final bool useMask;

  @override
  void paint(Canvas canvas, Size size) {
    if (useMask) {
      canvas.drawImageRect(
        _mask,
        _maskBounds,
        Offset.zero & size,
        Paint()
          ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn)
          ..filterQuality = FilterQuality.medium,
      );
      return;
    }
    canvas.save();
    canvas.scale(size.width / 16, size.height / 16);
    canvas.drawPath(_outline, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AvatarPerson oldDelegate) =>
      color != oldDelegate.color || useMask != oldDelegate.useMask;
}
