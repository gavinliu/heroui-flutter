import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'animation_curve.dart';
import 'indicator_transition.dart';
import 'press_gesture.dart';
import 'theme.dart';

/// Native-inspired visual feedback for a press.
enum HeroFeedback {
  /// A slight scale and an even tint across the control.
  highlight,

  /// A slight scale and a ripple originating at the press.
  ripple,

  /// A slight scale, without ink.
  scale,

  /// No press effect.
  none,
}

/// Controls the scale transition independently of press highlight and ripple.
@immutable
class HeroPressScaleAnimation {
  const HeroPressScaleAnimation({
    this.enabled = true,
    this.value = .985,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeOut,
    this.adjustToWidth = true,
  }) : assert(value >= 0 && value < double.infinity);

  final bool enabled;

  /// Pressed scale at 300 logical pixels, or at any width when
  /// [adjustToWidth] is false.
  final double value;
  final Duration duration;
  final Curve curve;

  /// Keeps the change in width consistent across control sizes.
  final bool adjustToWidth;
}

/// Controls the highlight independently of the control's press scale.
@immutable
class HeroPressHighlightAnimation {
  const HeroPressHighlightAnimation({
    this.enabled = true,
    this.color,
    this.restingOpacity = 0,
    this.opacity = 1,
    this.duration = const Duration(milliseconds: 200),
    this.curve = heroNativeEaseInOutQuad,
  }) : assert(restingOpacity >= 0 && restingOpacity <= 1),
       assert(opacity >= 0 && opacity <= 1);

  final bool enabled;

  /// Overrides the highlight tint for this effect.
  final Color? color;

  /// Multiplies the tint's alpha before a press and after release completes.
  final double restingOpacity;

  /// Multiplies the tint's alpha when fully pressed.
  final double opacity;
  final Duration duration;
  final Curve curve;
}

/// Values as a ripple starts, reaches its pressed state, and finishes release.
typedef HeroRippleStops = ({double start, double peak, double end});

/// Controls the radial ripple independently of the control's press scale.
@immutable
class HeroPressRippleAnimation {
  const HeroPressRippleAnimation({
    this.baseDuration = const Duration(seconds: 1),
    this.minimumDuration = const Duration(milliseconds: 750),
    this.adjustDurationToSize = true,
    this.opacity = (start: 0, peak: 1, end: 0),
    this.scale = (start: 0, peak: 1, end: 1),
  });

  /// Duration for each phase at a diagonal of 450 logical pixels.
  final Duration baseDuration;
  final Duration minimumDuration;

  /// Scales [baseDuration] with the control's diagonal, up to twice the base.
  final bool adjustDurationToSize;

  /// Opacity multipliers applied to the alpha of the ripple color.
  final HeroRippleStops opacity;

  /// Scale multipliers applied to the ripple's radius.
  final HeroRippleStops scale;

  Duration _durationFor(double diagonal) {
    final base = baseDuration.inMicroseconds;
    final coefficient = adjustDurationToSize && diagonal > 0
        ? diagonal / 450
        : 1.0;
    return Duration(
      microseconds: math
          .min(
            math.max(base * coefficient, minimumDuration.inMicroseconds),
            base * 2,
          )
          .round(),
    );
  }
}

/// A control with pointer feedback and optional keyboard activation.
class HeroPressableFeedback extends StatelessWidget {
  const HeroPressableFeedback({
    super.key,
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.onPressIn,
    this.onPressOut,
    this.focusNode,
    this.onFocusChange,
    this.semanticLabel,
    this.feedback = HeroFeedback.highlight,
    this.animate = true,
    this.style,
    this.pressColor,
    this.background,
    this.foregroundFeedback = false,
    this.scaleContentOnly = false,
    this.scaleAutomatically = true,
    this.pressedScale = .985,
    this.scaleAnimation,
    this.highlightAnimation = const HeroPressHighlightAnimation(),
    this.rippleAnimation = const HeroPressRippleAnimation(),
    this.pressRetentionOffset = heroPressRetentionOffset,
    this.feedbackLayoutSize,
  }) : assert(pressedScale >= 0 && pressedScale <= 1);

  final Widget child;
  final VoidCallback? onPressed;

  /// Runs once when a press is held. Releasing that press skips [onPressed].
  final VoidCallback? onLongPress;

  /// Runs when a pointer starts a press or returns to its retention area.
  /// This can be used independently of [onPressed] and [onLongPress].
  final VoidCallback? onPressIn;

  /// Runs when the pointer leaves or ends the press, after the minimum hold.
  final VoidCallback? onPressOut;

  final FocusNode? focusNode;
  final ValueChanged<bool>? onFocusChange;
  final String? semanticLabel;
  final HeroFeedback feedback;

  /// Enables press effects when system animations are on. Hover and keyboard
  /// focus cues are independent of press effects.
  final bool animate;
  final ButtonStyle? style;

  /// Tint painted by the press highlight or ripple.
  final Color? pressColor;

  /// A clipped layer below press feedback and the child.
  final Widget? background;

  /// Paints feedback above the child when the child is an opaque card or image.
  final bool foregroundFeedback;

  /// Scales the child while keeping the feedback at the size of the control.
  final bool scaleContentOnly;

  /// Applies scale to the control or its whole content. Disable this to place
  /// the scale on selected descendants using [HeroPressableScale].
  final bool scaleAutomatically;

  /// Scale at a width of 300 logical pixels. The control adjusts the scale for
  /// its measured width to keep the change in width consistent.
  final double pressedScale;

  /// Overrides [pressedScale] and configures the press and release transition.
  final HeroPressScaleAnimation? scaleAnimation;

  /// Configures the tint when [feedback] selects [HeroFeedback.highlight].
  final HeroPressHighlightAnimation highlightAnimation;

  /// Configures the ink when [feedback] selects [HeroFeedback.ripple].
  final HeroPressRippleAnimation rippleAnimation;

  /// The distance a touch can leave each edge after starting on the control.
  final EdgeInsets pressRetentionOffset;

  /// Target layout size used for press scale and highlight during a transition.
  /// The highlight starts at the control's physical top-left corner.
  final Size? feedbackLayoutSize;

  @override
  Widget build(BuildContext context) {
    final layoutSize = feedbackLayoutSize;
    assert(
      layoutSize == null ||
          (layoutSize.isFinite &&
              layoutSize.width >= 0 &&
              layoutSize.height >= 0),
    );
    final tokens = HeroTheme.of(context);
    final animations =
        animate && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final ripple = animations && feedback == HeroFeedback.ripple;
    final highlight =
        animations &&
        feedback == HeroFeedback.highlight &&
        highlightAnimation.enabled;
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final tint =
        (highlight ? highlightAnimation.color : null) ??
        pressColor ??
        (dark ? const Color(0xffd4d4d8) : const Color(0xff3f3f46)).withValues(
          alpha: .1,
        );
    final effect = style?.splashFactory != null
        ? null
        : ripple
        ? _PressInkEffect.ripple
        : highlight && style?.overlayColor == null
        ? _PressInkEffect.highlight
        : null;
    final defaults = ButtonStyle(
      foregroundColor: WidgetStatePropertyAll(tokens.foreground),
      minimumSize: const WidgetStatePropertyAll(Size(40, 40)),
      splashFactory: NoSplash.splashFactory,
      animationDuration: animations
          ? const Duration(milliseconds: 200)
          : Duration.zero,
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return highlight && effect == null
              ? tint.withValues(alpha: tint.a * highlightAnimation.opacity)
              : Colors.transparent;
        }
        return states.contains(WidgetState.hovered)
            ? tokens.foreground.withValues(alpha: .08)
            : Colors.transparent;
      }),
      side: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? BorderSide(color: tokens.foreground, width: 2)
            : BorderSide.none,
      ),
    );
    final resolvedStyle = style?.merge(defaults) ?? defaults;
    return HeroControlScope(
      child: _Pressable(
        onPressed: onPressed,
        onLongPress: onLongPress,
        onPressIn: onPressIn,
        onPressOut: onPressOut,
        focusNode: focusNode,
        onFocusChange: onFocusChange,
        semanticLabel: semanticLabel,
        effect: effect,
        tint: tint,
        background: background,
        foregroundFeedback: foregroundFeedback,
        scaleContentOnly: scaleContentOnly,
        scaleAutomatically: scaleAutomatically,
        scale: animations && feedback != HeroFeedback.none,
        pressedScale: pressedScale,
        scaleAnimation: scaleAnimation,
        highlightAnimation: highlightAnimation,
        rippleAnimation: rippleAnimation,
        pressRetentionOffset: pressRetentionOffset,
        feedbackLayoutSize: layoutSize,
        style: animations
            ? resolvedStyle
            : resolvedStyle.copyWith(
                splashFactory: NoSplash.splashFactory,
                animationDuration: Duration.zero,
                overlayColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.pressed)) {
                    return Colors.transparent;
                  }
                  return resolvedStyle.overlayColor?.resolve(states);
                }),
              ),
        child: child,
      ),
    );
  }
}

/// Scales [child] using its enclosing [HeroPressableFeedback]'s press state
/// and control width.
class HeroPressableScale extends StatelessWidget {
  const HeroPressableScale({super.key, required this.child, this.animation});

  final Widget child;

  /// Overrides the enclosing pressable's scale settings for this child.
  final HeroPressScaleAnimation? animation;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_PressableScope>(
      aspect: _PressableAspect.scale,
    );
    return scope == null
        ? child
        : scope.owner._scaled(child, animation: animation);
  }
}

/// Omits the surrounding pressable's ripple for pointer presses on [child].
/// The surrounding pressable still handles activation and press scale.
class HeroIgnoreRipple extends StatelessWidget {
  const HeroIgnoreRipple({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_PressableScope>(
      aspect: _PressableAspect.pointer,
    );
    if (scope == null) return child;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) =>
          scope.owner._ignoredRipplePointer = event.pointer,
      child: child,
    );
  }
}

enum _PressInkEffect { highlight, ripple }

enum _ReleaseTap { allow, defer, suppress }

const _longPressMovementTolerance = 10.0;

typedef _PressTouch = ({PointerDownEvent? down, Offset position, bool ripple});

class _PressInkFactory extends InteractiveInkFeatureFactory {
  const _PressInkFactory({
    required this.layers,
    required this.effect,
    required this.tint,
    required this.foreground,
    required this.hasPointerFeedback,
    required this.feedbackLayoutSize,
    required this.highlightAnimation,
    required this.rippleAnimation,
  });

  final _PressInkLayers layers;
  final _PressInkEffect effect;
  final Color tint;
  final bool foreground;
  final bool Function() hasPointerFeedback;
  final Size? Function() feedbackLayoutSize;
  final ValueGetter<HeroPressHighlightAnimation> highlightAnimation;
  final ValueGetter<HeroPressRippleAnimation> rippleAnimation;

  @override
  InteractiveInkFeature create({
    required MaterialInkController controller,
    required RenderBox referenceBox,
    required Offset position,
    required Color color,
    required TextDirection textDirection,
    bool containedInkWell = false,
    RectCallback? rectCallback,
    BorderRadius? borderRadius,
    ShapeBorder? customBorder,
    double? radius,
    VoidCallback? onRemoved,
  }) {
    if (hasPointerFeedback()) {
      return NoSplash(
        controller: controller,
        referenceBox: referenceBox,
        color: color,
        onRemoved: onRemoved,
      );
    }
    return start(
      controller: controller,
      referenceBox: referenceBox,
      position: position,
      textDirection: textDirection,
      rectCallback: rectCallback,
      borderRadius: borderRadius,
      customBorder: customBorder,
      onRemoved: onRemoved,
    );
  }

  _PressInk start({
    required MaterialInkController controller,
    required RenderBox referenceBox,
    required Offset position,
    required TextDirection textDirection,
    RectCallback? rectCallback,
    BorderRadius? borderRadius,
    ShapeBorder? customBorder,
    VoidCallback? onRemoved,
    bool reentering = false,
  }) => layers.start(
    effect: effect,
    referenceBox: referenceBox,
    reentering: reentering,
    create: (remove) => _PressInk(
      controller: controller,
      referenceBox: referenceBox,
      effect: effect,
      tint: tint,
      foreground: foreground,
      center: position,
      textDirection: textDirection,
      clipCallback: rectCallback ?? (() => Offset.zero & referenceBox.size),
      feedbackLayoutSize: feedbackLayoutSize,
      highlightAnimation: highlightAnimation,
      rippleAnimation: rippleAnimation,
      borderRadius: borderRadius ?? BorderRadius.zero,
      clipShape: customBorder,
      onChanged: layers.repaint,
      onRemoved: () {
        remove();
        onRemoved?.call();
      },
    ),
  );
}

// Keep one highlight and alternate the two ripple slots. A third tap reuses
// the oldest layer, while the most recent ripple keeps its animation.
class _PressInkLayers extends ChangeNotifier {
  final _ripple = List<_PressInk?>.filled(2, null);
  _PressInk? _highlight;
  int _activeRipple = 0;

  bool get hasHighlight => _highlight != null;

  Iterable<_PressInk> get features =>
      [_highlight, ..._ripple].whereType<_PressInk>();

  void repaint() => notifyListeners();

  _PressInk start({
    required _PressInkEffect effect,
    required RenderBox referenceBox,
    required bool reentering,
    required _PressInk Function(VoidCallback) create,
  }) {
    if (effect == _PressInkEffect.highlight) {
      final current = _highlight;
      if (current != null && identical(current.referenceBox, referenceBox)) {
        current.press(reentering: reentering);
        return current;
      }
      current?.dispose();
      final highlight = create(() {
        _highlight = null;
        repaint();
      });
      _highlight = highlight;
      repaint();
      return highlight;
    }

    final previous = _ripple[_activeRipple];
    // A second touch in the same frame only fades the older slot if its
    // entrance has already advanced.
    if (previous != null && previous._progress.value > 0) previous.confirm();
    final next = 1 - _activeRipple;
    _ripple[next]?.dispose();
    _activeRipple = next;
    return _ripple[next] = create(() => _ripple[next] = null);
  }

  void clear() {
    for (final feature in features.toList()) {
      feature.dispose();
    }
  }

  @override
  void dispose() {
    clear();
    super.dispose();
  }
}

class _PressInk extends InteractiveInkFeature {
  _PressInk({
    required super.controller,
    required super.referenceBox,
    required this.effect,
    required Color tint,
    required this.foreground,
    required this.center,
    required this.textDirection,
    required this.clipCallback,
    required this.feedbackLayoutSize,
    required this.highlightAnimation,
    required this.rippleAnimation,
    required this.borderRadius,
    required this.clipShape,
    required this.onChanged,
    super.onRemoved,
  }) : super(color: tint) {
    _progress = AnimationController(vsync: controller.vsync, upperBound: 2)
      ..addListener(_repaint)
      ..addStatusListener((status) {
        if (_released && !_progress.isAnimating) _finishRelease();
      });
    controller.addInkFeature(this);
    press();
  }

  final _PressInkEffect effect;
  final bool foreground;
  final Offset center;
  final TextDirection textDirection;
  final RectCallback clipCallback;
  final Size? Function() feedbackLayoutSize;
  final ValueGetter<HeroPressHighlightAnimation> highlightAnimation;
  final ValueGetter<HeroPressRippleAnimation> rippleAnimation;
  final BorderRadius borderRadius;
  final ShapeBorder? clipShape;
  final VoidCallback onChanged;
  late final AnimationController _progress;
  final _highlightHold = HeroPressFeedbackHold();
  int? _highlightReleaseFrame;
  bool _released = true;
  bool _disposed = false;

  double get _diagonal {
    final size = referenceBox.size;
    return math.sqrt(size.width * size.width + size.height * size.height);
  }

  Duration get _duration => effect == _PressInkEffect.highlight
      ? highlightAnimation().duration
      : rippleAnimation()._durationFor(_diagonal);

  Curve get _curve => effect == _PressInkEffect.highlight
      ? highlightAnimation().curve
      : heroNativeEaseInOutQuad;

  void _repaint() {
    controller.markNeedsPaint();
    if (foreground) onChanged();
  }

  void press({bool reentering = false}) {
    if (effect == _PressInkEffect.highlight) {
      if (!reentering) _cancelHighlightRelease();
      _highlightHold.start(reentering: reentering);
    }
    if (!_released) return;
    _released = false;
    _progress.animateTo(1, duration: _duration, curve: _curve);
  }

  @override
  void confirm() {
    if (_released || _disposed) return;
    _highlightHold.release(() {
      if (effect == _PressInkEffect.highlight && _progress.isAnimating) {
        // Sample the current frame before easing out from the press opacity.
        _highlightReleaseFrame ??= SchedulerBinding.instance
            .scheduleFrameCallback((_) {
              _highlightReleaseFrame = null;
              _release();
            });
      } else {
        _release();
      }
    });
  }

  void _cancelHighlightRelease() {
    if (_highlightReleaseFrame case final frame?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(frame);
      _highlightReleaseFrame = null;
    }
  }

  void _release() {
    _released = true;
    final target = effect == _PressInkEffect.highlight ? 0.0 : 2.0;
    // An equal target can finish synchronously, without a status change.
    if (_progress.value == target) {
      _finishRelease();
      return;
    }
    _progress.animateTo(target, duration: _duration, curve: _curve);
  }

  void _finishRelease() {
    if (effect == _PressInkEffect.ripple) {
      final animation = rippleAnimation();
      if (animation.opacity.end > 0 && animation.scale.end > 0) return;
    }
    dispose();
  }

  @override
  void cancel() => confirm();

  @override
  void paintFeature(Canvas canvas, Matrix4 transform) {
    if (!foreground) paintLayer(canvas, transform);
  }

  void paintLayer(Canvas canvas, Matrix4 transform) {
    final value = _progress.value;
    if (effect == _PressInkEffect.ripple) {
      final animation = rippleAnimation();
      final opacity = _rippleValue(animation.opacity, value).clamp(0.0, 1.0);
      if (opacity <= 0) return;
      final scale = _rippleValue(animation.scale, value);
      // CSS radial-gradient(circle at center, tint 30%, transparent 70%)
      // uses the farthest corner of the square as its radius.
      final gradientRadius = _diagonal * 1.25 * scale * math.sqrt2;
      if (gradientRadius <= 0) return;
      paintInkCircle(
        canvas: canvas,
        transform: transform,
        paint: Paint()
          ..shader = ui.Gradient.radial(
            center,
            gradientRadius,
            [
              color.withValues(alpha: color.a * opacity),
              color.withValues(alpha: 0),
            ],
            [.3, .7],
          ),
        center: center,
        radius: gradientRadius * .7,
        textDirection: textDirection,
        customBorder: clipShape,
        borderRadius: borderRadius,
        clipCallback: clipCallback,
      );
      return;
    }

    final highlight = highlightAnimation();
    final opacity = ui.lerpDouble(
      highlight.restingOpacity,
      highlight.opacity,
      1 - (1 - value).abs(),
    )!;
    if (opacity <= 0) return;
    _paintHighlight(
      canvas,
      rect: clipCallback(),
      color: color.withValues(alpha: color.a * opacity),
      transform: transform,
      layoutSize: feedbackLayoutSize(),
      shape: clipShape,
      borderRadius: borderRadius,
      textDirection: textDirection,
    );
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _highlightHold.cancel();
    _cancelHighlightRelease();
    _progress.dispose();
    super.dispose();
    if (foreground) onChanged();
  }
}

double _rippleValue(HeroRippleStops stops, double progress) => progress <= 1
    ? ui.lerpDouble(stops.start, stops.peak, progress)!
    : ui.lerpDouble(stops.peak, stops.end, progress - 1)!;

void _paintHighlight(
  Canvas canvas, {
  required Rect rect,
  required Color color,
  required Size? layoutSize,
  required ShapeBorder? shape,
  required TextDirection textDirection,
  BorderRadius borderRadius = BorderRadius.zero,
  Matrix4? transform,
}) {
  canvas.save();
  if (transform != null) canvas.transform(transform.storage);
  if (layoutSize != null &&
      (layoutSize.width < rect.width || layoutSize.height < rect.height)) {
    canvas.clipRect(rect.topLeft & layoutSize);
  }
  final paint = Paint()..color = color;
  if (shape != null) {
    canvas.clipPath(shape.getOuterPath(rect, textDirection: textDirection));
    canvas.drawRect(rect, paint);
  } else {
    canvas.drawRRect(borderRadius.toRRect(rect), paint);
  }
  canvas.restore();
}

class _RestingPressHighlight extends CustomPainter {
  _RestingPressHighlight({
    required this.layers,
    required this.color,
    required this.layoutSize,
    required this.shape,
    required this.textDirection,
  }) : super(repaint: layers);

  final _PressInkLayers layers;
  final Color color;
  final Size? layoutSize;
  final ShapeBorder? shape;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (layers.hasHighlight) return;
    _paintHighlight(
      canvas,
      rect: Offset.zero & size,
      color: color,
      layoutSize: layoutSize,
      shape: shape,
      textDirection: textDirection,
    );
  }

  @override
  bool shouldRepaint(_RestingPressHighlight oldDelegate) =>
      oldDelegate.layers != layers ||
      oldDelegate.color != color ||
      oldDelegate.layoutSize != layoutSize ||
      oldDelegate.shape != shape ||
      oldDelegate.textDirection != textDirection;
}

class _ForegroundPressInk extends CustomPainter {
  _ForegroundPressInk(this.layers, this.key) : super(repaint: layers);

  final _PressInkLayers layers;
  final GlobalKey key;

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = key.currentContext?.findRenderObject();
    if (overlay is! RenderBox || !overlay.attached) return;
    for (final ink in layers.features) {
      if (!ink.referenceBox.attached) continue;
      final origin = overlay.globalToLocal(
        ink.referenceBox.localToGlobal(Offset.zero),
      );
      ink.paintLayer(
        canvas,
        Matrix4.translationValues(origin.dx, origin.dy, 0),
      );
    }
  }

  @override
  bool shouldRepaint(_ForegroundPressInk oldDelegate) =>
      oldDelegate.layers != layers || oldDelegate.key != key;
}

// A nested control owns its touch instead of animating its parent.
enum _PressableAspect { pointer, scale }

class _PressableScope extends InheritedModel<_PressableAspect> {
  const _PressableScope({
    required this.owner,
    required this.scale,
    required super.child,
  });

  final _PressableState owner;
  final ({
    bool pressed,
    bool enabled,
    double width,
    double pressedScale,
    HeroPressScaleAnimation? animation,
  })
  scale;

  @override
  bool updateShouldNotify(_PressableScope oldWidget) =>
      owner != oldWidget.owner || scale != oldWidget.scale;

  @override
  bool updateShouldNotifyDependent(
    _PressableScope oldWidget,
    Set<_PressableAspect> dependencies,
  ) =>
      owner != oldWidget.owner ||
      (dependencies.contains(_PressableAspect.scale) &&
          scale != oldWidget.scale);
}

class _Pressable extends StatefulWidget {
  const _Pressable({
    this.onPressed,
    this.onLongPress,
    this.onPressIn,
    this.onPressOut,
    this.focusNode,
    this.onFocusChange,
    this.semanticLabel,
    required this.effect,
    required this.tint,
    required this.background,
    required this.foregroundFeedback,
    required this.scaleContentOnly,
    required this.scaleAutomatically,
    required this.scale,
    required this.pressedScale,
    required this.scaleAnimation,
    required this.highlightAnimation,
    required this.rippleAnimation,
    required this.pressRetentionOffset,
    required this.feedbackLayoutSize,
    required this.style,
    required this.child,
  });
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final VoidCallback? onPressIn, onPressOut;
  final FocusNode? focusNode;
  final ValueChanged<bool>? onFocusChange;
  final String? semanticLabel;
  final _PressInkEffect? effect;
  final Color tint;
  final Widget? background;
  final bool foregroundFeedback, scaleContentOnly, scaleAutomatically;
  final bool scale;
  final double pressedScale;
  final HeroPressScaleAnimation? scaleAnimation;
  final HeroPressHighlightAnimation highlightAnimation;
  final HeroPressRippleAnimation rippleAnimation;
  final EdgeInsets pressRetentionOffset;
  final Size? feedbackLayoutSize;
  final ButtonStyle style;
  final Widget child;

  bool get hasAction => onPressed != null || onLongPress != null;

  bool get tracksPress => hasAction || onPressIn != null || onPressOut != null;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  // A retiring InkWell can still report cancellation while its replacement
  // is mounted. Keep those state notifications on the retiring controller.
  final _tapStates = WidgetStatesController();
  final _longPressStates = _LongPressStatesController();
  WidgetStatesController get _states =>
      widget.onLongPress == null ? _tapStates : _longPressStates;
  final _focusManager = FocusManager.instance;
  final _layers = _PressInkLayers();
  final _overlayKey = GlobalKey();
  final _scrollActivity = <ValueNotifier<bool>>{};
  // Nested controls are tracked for InkWell but own their press separately.
  final _feedbackPointers = <int, _PressTouch>{};

  final _pressHold = HeroPressFeedbackHold();
  bool _interactionPressed = false;
  bool _pressed = false;
  double _pressWidth = 0;
  Duration? _pressWidthChangedAt;
  bool _dispatchingPointerEnd = false;
  _ReleaseTap _releaseTap = _ReleaseTap.allow;
  bool _deferredTap = false;
  bool _longPressActivated = false;
  Timer? _longPressContinuation;
  Offset? _longPressOrigin;
  int? _nestedPressPointer;
  int? _ignoredRipplePointer;
  ({PointerDownEvent down, Rect region, bool inside})? _pointerPress;
  _PressInk? _pointerInk;

  bool get _handlesPointerFeedback =>
      _dispatchingPointerEnd || _feedbackPointers.isNotEmpty;

  double get _laidOutWidth => switch (context.findRenderObject()) {
    RenderBox box when box.hasSize => box.size.width,
    _ => _pressWidth,
  };

  @override
  void initState() {
    super.initState();
    _tapStates.addListener(_onStates);
    _longPressStates.addListener(_onStates);
    _focusManager.addHighlightModeListener(_onFocusHighlightMode);
  }

  @override
  void didUpdateWidget(_Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.onLongPress == null) != (widget.onLongPress == null)) {
      _states.value = <WidgetState>{};
    }
    if (widget.feedbackLayoutSize != oldWidget.feedbackLayoutSize) {
      _pressWidthChangedAt = null;
    }
    if (widget.onLongPress == null && oldWidget.onLongPress != null) {
      _cancelLongPressContinuation();
    }
    if (!widget.tracksPress && oldWidget.tracksPress) {
      _clearFeedback();
    } else if (widget.effect != oldWidget.effect ||
        widget.foregroundFeedback != oldWidget.foregroundFeedback ||
        (widget.background == null) != (oldWidget.background == null)) {
      _pointerInk = null;
      _feedbackPointers.updateAll(
        (_, touch) =>
            (down: touch.down, position: touch.position, ripple: false),
      );
      _layers.clear();
    } else if (widget.tint != oldWidget.tint ||
        widget.feedbackLayoutSize != oldWidget.feedbackLayoutSize ||
        widget.highlightAnimation.opacity !=
            oldWidget.highlightAnimation.opacity ||
        widget.highlightAnimation.restingOpacity !=
            oldWidget.highlightAnimation.restingOpacity ||
        widget.rippleAnimation != oldWidget.rippleAnimation) {
      for (final layer in _layers.features) {
        layer.color = widget.tint;
        layer._repaint();
      }
    }
  }

  void _clearFeedback() {
    _feedbackPointers.clear();
    _nestedPressPointer = null;
    _ignoredRipplePointer = null;
    _pointerPress = null;
    _pointerInk = null;
    _deferredTap = false;
    _longPressActivated = false;
    _cancelLongPressContinuation();
    _pressHold.cancel();
    _pressed = false;
    _stopWatchingScroll();
    _layers.clear();
  }

  void _startPointerFeedback(
    BuildContext context,
    _PressInkFactory? ink,
    PointerDownEvent event,
  ) {
    final nestedPress = _nestedPressPointer == event.pointer;
    final suppressRipple = _ignoredRipplePointer == event.pointer;
    _nestedPressPointer = null;
    _ignoredRipplePointer = null;
    if (event.buttons != kPrimaryButton) return;
    final ripple = ink?.effect == _PressInkEffect.ripple;
    final touchesRipple = ripple && !nestedPress && !suppressRipple;
    final startsPress =
        !nestedPress &&
        !_feedbackPointers.values.any((touch) => touch.down != null);
    // InkWell's splash and pressed state can arrive later, after the tap
    // recognizer's deadline or on pointer up.
    _feedbackPointers[event.pointer] = (
      down: nestedPress ? null : event,
      position: event.position,
      ripple: touchesRipple,
    );
    if (nestedPress) return;
    if (startsPress) {
      _pointerPress = (
        down: event,
        region: heroPressRetentionRect(
          context,
          insets: widget.pressRetentionOffset,
        ),
        inside: true,
      );
      _scheduleLongPressContinuation(event);
      _beginPress(pointer: true);
    } else if (!ripple) {
      return;
    }
    if (ink != null && (!ripple || touchesRipple)) {
      _startPointerInk(context, ink, event);
    }
    // The nearest scroll view can be too short to scroll, leaving a more
    // distant pager on the same axis to receive the drag.
    context.visitAncestorElements((element) {
      if (element case StatefulElement(
        state: ScrollableState(:final position),
      )) {
        final activity = position.isScrollingNotifier;
        if (_scrollActivity.add(activity)) {
          activity.addListener(_onScrollActivity);
        }
      }
      return true;
    });
  }

  void _startPointerInk(
    BuildContext context,
    _PressInkFactory ink,
    PointerDownEvent event, {
    bool reentering = false,
  }) {
    _pointerInk = ink.start(
      controller: Material.of(context),
      referenceBox: context.findRenderObject()! as RenderBox,
      position: event.localPosition,
      textDirection: Directionality.of(context),
      customBorder: context.findAncestorWidgetOfExactType<Material>()?.shape,
      reentering: reentering,
    );
  }

  void _onScrollActivity() {
    if (_scrollActivity.any((activity) => activity.value)) {
      _releasePointerPress();
      _releasePointerInk();
      _stopWatchingScroll();
    }
  }

  void _movePointerFeedback(
    BuildContext context,
    _PressInkFactory? ink,
    PointerMoveEvent event,
  ) {
    if (event.synthesized) return;
    final press = _pointerPress;
    final touch = _feedbackPointers[event.pointer];
    if (press == null || touch == null || touch.down == null) return;
    _feedbackPointers[event.pointer] = (
      down: touch.down,
      position: event.position,
      ripple: touch.ripple,
    );
    if (press.down.pointer == event.pointer &&
        press.down.buttons != event.buttons) {
      _releasePointerPress();
      _releasePointerInk();
      return;
    }
    final position = _feedbackPointers[press.down.pointer]!.position;
    final inside = heroPressRegionContains(press.region, position);
    if (_longPressOrigin case final origin?
        when !inside ||
            (position - origin).distanceSquared >
                _longPressMovementTolerance * _longPressMovementTolerance) {
      _cancelLongPressContinuation();
    }
    if (inside == press.inside) return;
    _pointerPress = (down: press.down, region: press.region, inside: inside);
    if (inside) {
      _beginPress(pointer: true, reentering: true);
      if (ink?.effect == _PressInkEffect.highlight) {
        _startPointerInk(context, ink!, press.down, reentering: true);
      }
    } else {
      _releasePress(pointer: true);
      if (ink?.effect == _PressInkEffect.highlight) _releasePointerInk();
    }
  }

  void _endPointerFeedback(PointerEvent event) {
    final touch = _feedbackPointers.remove(event.pointer);
    if (touch == null) return;
    // InkWell can recognize a quick tap during the same pointer-up dispatch.
    _dispatchingPointerEnd = true;
    _releaseTap = _ReleaseTap.allow;
    scheduleMicrotask(() {
      _dispatchingPointerEnd = false;
      _releaseTap = _ReleaseTap.allow;
    });
    final tap = touch.down != null && _endPressTouch(event);
    final ink = _pointerInk;
    if (ink != null &&
        (ink.effect == _PressInkEffect.ripple
            ? touch.ripple
            : touch.down != null && _releaseTap != _ReleaseTap.defer)) {
      _releasePointerInk();
    }
    if (_pointerPress == null && _pointerInk == null) _stopWatchingScroll();
    if (tap) widget.onPressed?.call();
  }

  bool _endPressTouch(PointerEvent event) {
    final press = _pointerPress;
    if (press == null || event is PointerCancelEvent) {
      _releaseTap = _ReleaseTap.suppress;
      _releasePointerPress();
      return false;
    }
    if (press.down.pointer != event.pointer) {
      _releaseTap = _ReleaseTap.defer;
      return false;
    }

    final next = _feedbackPointers.values
        .map((touch) => touch.down)
        .whereType<PointerDownEvent>()
        .firstOrNull;
    if (next != null) {
      // The remaining touch takes over the same press and retention area.
      _pointerPress = (down: next, region: press.region, inside: press.inside);
      _releaseTap = _ReleaseTap.defer;
      return false;
    }

    final tap = _deferredTap && press.inside && !_longPressActivated;
    if (tap || !press.inside || _longPressActivated) {
      _releaseTap = _ReleaseTap.suppress;
    }
    _releasePointerPress();
    return tap;
  }

  void _cancelDraggedPress(int pointer) {
    if (_pointerPress?.down.pointer != pointer) return;
    _releasePointerPress();
    _releasePointerInk();
    _stopWatchingScroll();
  }

  void _activate() {
    if (_releaseTap == _ReleaseTap.suppress) return;
    if (_releaseTap == _ReleaseTap.defer) {
      if (!_longPressActivated) _deferredTap = true;
      return;
    }
    widget.onPressed?.call();
  }

  void _activateLongPress() {
    if (_pointerPress != null) {
      if (_longPressActivated) return;
      _longPressActivated = true;
    }
    _cancelLongPressContinuation();
    widget.onLongPress?.call();
  }

  bool _canHoldPointer(int pointer) =>
      _longPressOrigin != null && _pointerPress?.down.pointer == pointer;

  void _scheduleLongPressContinuation(PointerDownEvent first) {
    if (widget.onLongPress == null) return;
    _longPressOrigin = first.position;
    _longPressContinuation = Timer(kLongPressTimeout, () {
      _longPressContinuation = null;
      final press = _pointerPress;
      // When the first touch lifts, keep its deadline for the touch that took
      // over the press.
      if (press != null &&
          press.inside &&
          press.down.pointer != first.pointer) {
        _activateLongPress();
      }
    });
  }

  void _cancelLongPressContinuation() {
    _longPressContinuation?.cancel();
    _longPressContinuation = null;
    _longPressOrigin = null;
  }

  void _releasePointerPress() {
    if (_pointerPress?.inside == true) _releasePress(pointer: true);
    _pointerPress = null;
    _deferredTap = false;
    _longPressActivated = false;
    _cancelLongPressContinuation();
  }

  void _releasePointerInk() {
    _pointerInk?.confirm();
    _pointerInk = null;
  }

  void _stopWatchingScroll() {
    for (final activity in _scrollActivity) {
      activity.removeListener(_onScrollActivity);
    }
    _scrollActivity.clear();
  }

  void _onStates() {
    final pressed = _states.value.contains(WidgetState.pressed);
    if (pressed == _interactionPressed) return;
    _interactionPressed = pressed;
    if (_handlesPointerFeedback || !widget.scale) return;
    if (pressed) {
      _beginPress();
    } else {
      _releasePress();
    }
  }

  void _beginPress({bool pointer = false, bool reentering = false}) {
    if (widget.scale || widget.onPressIn != null || widget.onPressOut != null) {
      _pressHold.start(reentering: reentering);
      if (widget.scale) {
        _pressWidth = _laidOutWidth;
        _pressWidthChangedAt = null;
        _setPressed(true);
      }
      if (pointer) widget.onPressIn?.call();
    }
  }

  void _releasePress({bool pointer = false}) => _pressHold.release(() {
    _setPressed(false);
    if (pointer) widget.onPressOut?.call();
  });

  void _setPressed(bool pressed) {
    if (pressed == _pressed) return;
    // ButtonStyleButton can publish a state during its own build.
    if (WidgetsBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      _pressed = pressed;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() => _pressed = pressed);
    }
  }

  void _onFocusHighlightMode(FocusHighlightMode _) {
    if (_states.value.contains(WidgetState.focused)) setState(() {});
  }

  bool _onLayoutChanged(SizeChangedLayoutNotification _) {
    if (_pressed) {
      // The scale parts use the control's width. Read it after layout so a
      // resize can retarget their animation during the same press.
      WidgetsBinding.instance.addPostFrameCallback((frameTime) {
        if (!mounted || !_pressed) return;
        final width = _laidOutWidth;
        if (width == _pressWidth) return;
        if (widget.feedbackLayoutSize == null) {
          setState(() {
            _pressWidth = width;
            _pressWidthChangedAt = frameTime;
          });
        } else {
          _pressWidth = width;
        }
      });
    }
    return false;
  }

  @override
  void deactivate() {
    // Pointer ink is independent of InkWell's lifecycle, but still uses the
    // button Material's ticker. Clear it before that Material is detached.
    _clearFeedback();
    _interactionPressed = false;
    super.deactivate();
  }

  @override
  void dispose() {
    _pressHold.cancel();
    _focusManager.removeHighlightModeListener(_onFocusHighlightMode);
    _tapStates.dispose();
    _longPressStates.dispose();
    _layers.dispose();
    super.dispose();
  }

  Widget _scaled(Widget child, {HeroPressScaleAnimation? animation}) {
    final settings = animation ?? widget.scaleAnimation;
    final enabled = widget.scale && (settings?.enabled ?? true);
    final width = widget.feedbackLayoutSize?.width ?? _pressWidth;
    final coefficient = settings?.adjustToWidth != false && width > 0
        ? 300 / width
        : 1.0;
    final pressedScale = settings?.value ?? widget.pressedScale;
    final scale = enabled && _pressed
        ? math.max(0.0, 1 - (1 - pressedScale) * coefficient)
        : 1.0;
    return HeroIndicatorTransition<double>(
      target: scale,
      createTween: (begin) => Tween(begin: begin),
      layoutChangeTime: _pressed ? _pressWidthChangedAt : null,
      duration: enabled
          ? settings?.duration ?? const Duration(milliseconds: 300)
          : Duration.zero,
      curve: settings?.curve ?? Curves.easeOut,
      builder: (value, child) => Transform.scale(
        scale: math.max(0.0, value),
        transformHitTests: false,
        child: child,
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final effect = widget.effect;
    final listensForPress = widget.tracksPress;
    final hasLongPress = widget.onLongPress != null;
    final pointerFeedback = listensForPress && (widget.scale || effect != null);
    final hasBackground = widget.background != null;
    final paintAboveBackground = hasBackground && !widget.foregroundFeedback;
    final restingOpacity = widget.highlightAnimation.restingOpacity;
    final showRestingTint =
        effect == _PressInkEffect.highlight && restingOpacity > 0;
    final ink = effect == null
        ? null
        : _PressInkFactory(
            layers: _layers,
            effect: effect,
            tint: widget.tint,
            foreground: widget.foregroundFeedback || paintAboveBackground,
            hasPointerFeedback: () => _handlesPointerFeedback,
            feedbackLayoutSize: () => widget.feedbackLayoutSize,
            highlightAnimation: () => widget.highlightAnimation,
            rippleAnimation: () => widget.rippleAnimation,
          );
    final parent = context.dependOnInheritedWidgetOfExactType<_PressableScope>(
      aspect: _PressableAspect.pointer,
    );
    final slop =
        MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    final themeStyle = TextButtonTheme.of(context).style;
    final side = widget.style.side;
    final decoratedBackground =
        widget.style.backgroundBuilder ?? themeStyle?.backgroundBuilder;
    final foreground =
        widget.style.foregroundBuilder ?? themeStyle?.foregroundBuilder;
    final child = widget.scaleAutomatically && widget.scaleContentOnly
        ? _scaled(widget.child)
        : widget.child;
    final content = widget.semanticLabel == null
        ? child
        : Semantics(
            label: widget.semanticLabel,
            excludeSemantics: true,
            child: child,
          );

    void activateLongPress() {
      if (widget.style.enableFeedback ?? themeStyle?.enableFeedback ?? true) {
        Feedback.forLongPress(context);
      }
      _activateLongPress();
    }

    BorderSide? resolveSide(Set<WidgetState> states) {
      // Keep focus for navigation while painting the touch border.
      if (_focusManager.highlightMode == FocusHighlightMode.touch &&
          states.contains(WidgetState.focused)) {
        return side?.resolve(states.difference(const {WidgetState.focused}));
      }
      return side?.resolve(states);
    }

    Widget paintFeedback() => Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          key: _overlayKey,
          painter: _ForegroundPressInk(_layers, _overlayKey),
        ),
      ),
    );

    Widget paintRestingHighlight() => Positioned.fill(
      child: IgnorePointer(
        child: Builder(
          builder: (context) => CustomPaint(
            painter: _RestingPressHighlight(
              layers: _layers,
              color: widget.tint.withValues(
                alpha: widget.tint.a * restingOpacity,
              ),
              layoutSize: widget.feedbackLayoutSize,
              shape: context.findAncestorWidgetOfExactType<Material>()?.shape,
              textDirection: Directionality.of(context),
            ),
          ),
        ),
      ),
    );

    Widget buildBackground(
      BuildContext context,
      Set<WidgetState> states,
      Widget? child,
    ) {
      Widget layer = child!;
      if (hasBackground || showRestingTint) {
        final border = resolveSide(states);
        final inset = border == null || border.color.a == 0
            ? 0.0
            : border.strokeInset;
        layer = Stack(
          fit: StackFit.passthrough,
          children: [
            if (widget.background case final background?)
              Positioned.fill(
                child: IgnorePointer(
                  child: Padding(
                    padding: EdgeInsets.all(inset),
                    child: background,
                  ),
                ),
              ),
            if (effect != null && paintAboveBackground) paintFeedback(),
            if (showRestingTint && !widget.foregroundFeedback)
              paintRestingHighlight(),
            layer,
            if (showRestingTint && widget.foregroundFeedback)
              paintRestingHighlight(),
          ],
        );
      }
      layer = decoratedBackground?.call(context, states, layer) ?? layer;
      if (hasLongPress) {
        layer = Semantics(onLongPress: activateLongPress, child: layer);
      }
      if (!listensForPress) return layer;
      return Builder(
        builder: (context) {
          final control = RawGestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            gestures: {
              if (widget.onPressed != null)
                _RetainedTap:
                    GestureRecognizerFactoryWithHandlers<_RetainedTap>(
                      _RetainedTap.new,
                      (recognizer) => recognizer
                        ..slop = slop
                        ..regionForPointer = (pointer) {
                          final press = _pointerPress;
                          return press?.down.pointer == pointer
                              ? press?.region
                              : null;
                        }
                        ..pressContinues = (() =>
                            _releaseTap == _ReleaseTap.defer)
                        ..onDragRejected = _cancelDraggedPress
                        ..onTap = _activate,
                    ),
              if (hasLongPress)
                _PressLongPressRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      _PressLongPressRecognizer
                    >(
                      _PressLongPressRecognizer.new,
                      (recognizer) => recognizer
                        ..canHold = _canHoldPointer
                        ..onLongPress = activateLongPress,
                    ),
            },
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (event) =>
                  _startPointerFeedback(context, ink, event),
              onPointerMove: (event) =>
                  _movePointerFeedback(context, ink, event),
              onPointerUp: _endPointerFeedback,
              onPointerCancel: _endPointerFeedback,
              child: layer,
            ),
          );
          if (!hasLongPress) return control;

          final defaults = const TextButton(
            onPressed: null,
            child: SizedBox.shrink(),
          ).defaultStyleOf(context);
          T? resolve<T>(T? Function(ButtonStyle) property) =>
              property(widget.style) ??
              (themeStyle == null ? null : property(themeStyle)) ??
              property(defaults);
          return InkWell(
            onTap: widget.onPressed == null ? null : _activate,
            // A long-only button still has ink and focus.
            onTapDown: widget.onPressed == null ? (_) {} : null,
            focusNode: widget.focusNode,
            onFocusChange: widget.onFocusChange,
            enableFeedback: resolve((style) => style.enableFeedback) ?? true,
            statesController: _states,
            overlayColor: WidgetStateProperty.resolveWith(
              (states) =>
                  resolve((style) => style.overlayColor?.resolve(states)),
            ),
            mouseCursor: resolve((style) => style.mouseCursor?.resolve(states)),
            splashFactory: ink ?? resolve((style) => style.splashFactory),
            highlightColor: Colors.transparent,
            customBorder: context
                .findAncestorWidgetOfExactType<Material>()
                ?.shape,
            child: control,
          );
        },
      );
    }

    // The listener occupies the button's painted area, including padding.
    final clipBehavior =
        pointerFeedback &&
            !hasBackground &&
            decoratedBackground == null &&
            foreground == null
        ? Clip.none
        : null;
    final style = widget.style.copyWith(
      side: side == null ? null : WidgetStateProperty.resolveWith(resolveSide),
      splashFactory: ink,
      backgroundBuilder: listensForPress || hasBackground || showRestingTint
          ? buildBackground
          : null,
    );
    final buttonContent = listensForPress
        ? _PressableScope(
            owner: this,
            scale: (
              pressed: _pressed,
              enabled: widget.scale,
              width: widget.feedbackLayoutSize?.width ?? _pressWidth,
              pressedScale: widget.pressedScale,
              animation: widget.scaleAnimation,
            ),
            child: content,
          )
        : content;
    final button = hasLongPress
        ? _LongPressTextButton(
            statesController: _states,
            clipBehavior: clipBehavior,
            style: style,
            child: buttonContent,
          )
        : TextButton(
            onPressed: widget.onPressed == null ? null : _activate,
            isSemanticButton: widget.hasAction || !listensForPress,
            focusNode: widget.focusNode,
            onFocusChange: widget.onFocusChange,
            statesController: _states,
            clipBehavior: clipBehavior,
            style: style,
            child: buttonContent,
          );
    final target = parent == null || !listensForPress
        ? button
        : Listener(
            onPointerDown: (event) =>
                parent.owner._nestedPressPointer = event.pointer,
            child: button,
          );
    final painted = widget.foregroundFeedback
        ? Stack(
            fit: StackFit.passthrough,
            children: [target, if (effect != null) paintFeedback()],
          )
        : target;
    final control = !widget.scaleAutomatically || widget.scaleContentOnly
        ? painted
        : _scaled(painted);
    return NotificationListener<SizeChangedLayoutNotification>(
      onNotification: _onLayoutChanged,
      child: SizeChangedLayoutNotifier(child: control),
    );
  }
}

class _LongPressTextButton extends TextButton {
  const _LongPressTextButton({
    required super.statesController,
    super.clipBehavior,
    required super.style,
    required super.child,
  }) : super(onPressed: null);

  @override
  bool get enabled => true;
}

class _LongPressStatesController extends WidgetStatesController {
  @override
  void update(WidgetState state, bool add) {
    // Keep the button enabled when TextButton initializes its passive InkWell.
    if (state == WidgetState.disabled && add) return;
    super.update(state, add);
  }
}

// The pointer listener checks Native's retention area and movement tolerance.
// Rejecting in the arena lets a tap or scroll continue after a cancelled hold.
class _PressLongPressRecognizer extends PrimaryPointerGestureRecognizer {
  _PressLongPressRecognizer()
    : super(
        deadline: kLongPressTimeout,
        preAcceptSlopTolerance: null,
        postAcceptSlopTolerance: null,
      );

  late bool Function(int pointer) canHold;
  late VoidCallback onLongPress;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      state == GestureRecognizerState.ready &&
      canHold(event.pointer) &&
      super.isPointerAllowed(event);

  // An additional touch must not reject the original pointer's gesture.
  @override
  void handleNonAllowedPointer(PointerDownEvent event) {}

  // The platform tap recognizer may leave the arena before this deadline.
  // Keep waiting for the long press even if the arena accepts it early.
  @override
  void acceptGesture(int pointer) {}

  @override
  void handlePrimaryPointer(PointerEvent event) {
    if (event is PointerUpEvent ||
        event is PointerCancelEvent ||
        (event is PointerMoveEvent && !canHold(event.pointer))) {
      resolve(GestureDisposition.rejected);
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void didExceedDeadline() {
    final pointer = primaryPointer!;
    if (canHold(pointer)) {
      resolve(GestureDisposition.accepted);
      super.acceptGesture(pointer);
      invokeCallback<void>('onLongPress', onLongPress);
    } else {
      resolve(GestureDisposition.rejected);
    }
  }

  @override
  String get debugDescription => 'Hero long press';
}

// InkWell owns ordinary taps. If a touch has moved past its tap slop, keep
// competing until release so a scrollable can still take over the gesture.
class _RetainedTap extends TapGestureRecognizer {
  _RetainedTap()
    : super(
        preAcceptSlopTolerance: double.infinity,
        postAcceptSlopTolerance: double.infinity,
      );

  late double slop;
  late Rect? Function(int pointer) regionForPointer;
  late ValueGetter<bool> pressContinues;
  ValueChanged<int>? onDragRejected;
  late Offset _origin;
  late Rect _region;
  bool _dragged = false;
  bool _inside = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (state != GestureRecognizerState.ready) return;
    final region = regionForPointer(event.pointer);
    if (region == null) return;
    _origin = event.position;
    _region = region;
    _dragged = false;
    _inside = true;
    super.addAllowedPointer(event);
  }

  @override
  void handlePrimaryPointer(PointerEvent event) {
    if (event is PointerMoveEvent) {
      // Flutter can synthesize a move to update the final release position.
      // InkWell still applies its tap slop to that move.
      _dragged = _dragged || (event.position - _origin).distance > slop;
      if (!event.synthesized) {
        _inside = heroPressRegionContains(_region, event.position);
      }
    }
    if (event is PointerUpEvent &&
        (!_dragged || !_inside) &&
        !pressContinues()) {
      resolve(GestureDisposition.rejected);
      return;
    }
    super.handlePrimaryPointer(event);
  }

  @override
  void rejectGesture(int pointer) {
    final dragLostArena = _dragged && pointer == primaryPointer;
    super.rejectGesture(pointer);
    if (dragLostArena) onDragRejected?.call(pointer);
  }
}
