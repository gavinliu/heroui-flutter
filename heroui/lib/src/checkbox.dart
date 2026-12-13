import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsValidationResult;

import 'animation_curve.dart';
import 'hit_slop.dart';
import 'indicator_transition.dart';
import 'press_gesture.dart';
import 'surface.dart';
import 'theme.dart';
import 'theme_background.dart';

/// The unchecked treatment of a [HeroCheckbox].
enum HeroCheckboxVariant { primary, secondary }

/// The unchecked and checked values of one indicator property.
@immutable
class HeroCheckboxIndicatorMotion {
  const HeroCheckboxIndicatorMotion(
    this.unchecked,
    this.checked, {
    this.duration = const Duration(milliseconds: 100),
    this.curve = heroBooleanTiming,
  });

  final double unchecked, checked;
  final Duration duration;
  final Curve curve;
}

/// Controls the checkbox indicator's fade, movement, scale, and corners.
@immutable
class HeroCheckboxIndicatorAnimation {
  const HeroCheckboxIndicatorAnimation({
    this.enabled = true,
    this.opacity = const HeroCheckboxIndicatorMotion(0, 1),
    this.translateX = const HeroCheckboxIndicatorMotion(-4, 0),
    this.scale = const HeroCheckboxIndicatorMotion(.8, 1),
    this.borderRadius = const HeroCheckboxIndicatorMotion(
      8,
      0,
      duration: Duration(milliseconds: 50),
    ),
  });

  final bool enabled;
  final HeroCheckboxIndicatorMotion opacity, translateX, scale, borderRadius;
}

/// Geometry for the standard checkbox and its animated mark.
@immutable
class HeroCheckboxStyle {
  const HeroCheckboxStyle({
    this.dimension = 24,
    this.borderRadius,
    double? markSize,
    this.indicatorTranslateX = -4,
    this.indicatorAnimation,
  }) : assert(dimension > 0),
       assert(markSize == null || markSize > 0),
       _markSize = markSize;

  final double dimension;
  final BorderRadius? borderRadius;
  final double? _markSize;

  /// Entrance offset when [indicatorAnimation] is omitted.
  final double indicatorTranslateX;
  final HeroCheckboxIndicatorAnimation? indicatorAnimation;

  double get markSize => _markSize ?? 18;
}

/// A controlled binary checkbox. A null [onChanged] disables the control.
class HeroCheckbox extends StatelessWidget {
  const HeroCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    HeroCheckboxVariant? variant,
    this.invalid = false,
    this.semanticLabel,
    this.focusNode,
    this.indicator,
    this.indicatorBuilder,
    this.onPressIn,
    this.onPressOut,
    this.animatePress = true,
    this.pressedScale = .96,
    this.compact = false,
    this.style = const HeroCheckboxStyle(),
    this.background = defaultHeroThemeBackground,
  }) : _variant = variant,
       assert(indicator == null || indicatorBuilder == null),
       assert(pressedScale > 0);

  final bool value;
  final ValueChanged<bool>? onChanged;
  final HeroCheckboxVariant? _variant;
  HeroCheckboxVariant get variant => _variant ?? HeroCheckboxVariant.primary;
  final bool invalid;
  final String? semanticLabel;
  final FocusNode? focusNode;

  /// Overrides the theme layer of the standard indicator.
  final Widget? background;

  /// Replaces the indicator visual while preserving the checkbox interaction.
  final Widget? indicator;

  /// Builds a custom indicator with the current pointer press state.
  final Widget Function(BuildContext context, bool pressed)? indicatorBuilder;

  /// Called when a pointer starts a press or returns to its retention area.
  final VoidCallback? onPressIn;

  /// Called after a pointer leaves or ends a press and its minimum hold elapses.
  final VoidCallback? onPressOut;

  /// Runs the built-in press scale independently of the indicator and callbacks.
  final bool animatePress;

  /// Scale applied while pressed. Set to 1 to supply custom press feedback.
  final double pressedScale;

  /// Uses the indicator's own size for inline controls within a larger field.
  final bool compact;
  final HeroCheckboxStyle style;

  @override
  Widget build(BuildContext context) {
    final builder = indicatorBuilder;
    final enabled = onChanged != null;
    final control = HeroBooleanControl(
      value: value,
      onChanged: onChanged,
      invalid: invalid,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      onPressIn: onPressIn,
      onPressOut: onPressOut,
      animatePress: animatePress,
      pressedScale: pressedScale,
      compact: compact,
      builder: builder == null
          ? null
          : (context, pressed) => Opacity(
              opacity: enabled ? 1 : .5,
              child: builder(context, pressed),
            ),
      child: builder == null
          ? indicator == null
                ? HeroCheckboxIndicator(
                    value: value,
                    enabled: enabled,
                    invalid: invalid,
                    variant: _variant,
                    style: style,
                    background: background,
                  )
                : Opacity(opacity: enabled ? 1 : .5, child: indicator)
          : null,
    );
    return compact
        ? HeroHitSlop(insets: const EdgeInsets.all(6), child: control)
        : control;
  }
}

/// A non-interactive checkbox appearance for composing larger controls.
class HeroCheckboxIndicator extends StatelessWidget {
  const HeroCheckboxIndicator({
    super.key,
    required this.value,
    this.enabled = true,
    this.invalid = false,
    HeroCheckboxVariant? variant,
    this.style = const HeroCheckboxStyle(),
    this.background = defaultHeroThemeBackground,
  }) : _variant = variant;

  final bool value, enabled, invalid;
  final HeroCheckboxVariant? _variant;
  final Widget? background;
  final HeroCheckboxStyle style;
  HeroCheckboxVariant get variant => _variant ?? HeroCheckboxVariant.primary;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final variant =
        _variant ??
        (HeroSurface.isOnSurface(context)
            ? HeroCheckboxVariant.secondary
            : HeroCheckboxVariant.primary);
    final layer = resolveHeroThemeBackground(
      context,
      background,
      fallbackColor: variant == HeroCheckboxVariant.secondary && !invalid
          ? t.neutral
          : null,
    );
    final fill = invalid
        ? Colors.transparent
        : switch (variant) {
            HeroCheckboxVariant.primary => t.field,
            HeroCheckboxVariant.secondary => t.neutral,
          };
    final radius =
        style.borderRadius ?? BorderRadius.circular(t.surfaceRadius / 3);
    final animation =
        style.indicatorAnimation ??
        HeroCheckboxIndicatorAnimation(
          translateX: HeroCheckboxIndicatorMotion(style.indicatorTranslateX, 0),
        );
    return ExcludeSemantics(
      child: Opacity(
        opacity: enabled ? 1 : .5,
        child: SizedBox.square(
          dimension: style.dimension,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: radius,
              boxShadow: variant == HeroCheckboxVariant.primary && !invalid
                  ? heroBooleanFieldShadow(context)
                  : null,
            ),
            position: DecorationPosition.background,
            child: ClipRRect(
              borderRadius: radius,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: invalid ? Border.all(color: t.danger) : null,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (layer != null)
                      Positioned.fill(child: IgnorePointer(child: layer)),
                    HeroCheckboxIndicatorTransition(
                      value: value,
                      animation: animation,
                      color: invalid ? t.danger : t.accent,
                      child: Center(
                        child: HeroCheckboxMark(
                          value: value,
                          color: t.accentForeground,
                          size: style._markSize,
                          animate: animation.enabled,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animates custom checkbox indicator content with the standard motion.
class HeroCheckboxIndicatorTransition extends StatelessWidget {
  const HeroCheckboxIndicatorTransition({
    super.key,
    required this.value,
    required this.child,
    this.animation = const HeroCheckboxIndicatorAnimation(),
    this.color,
  });

  final bool value;
  final Widget child;
  final HeroCheckboxIndicatorAnimation animation;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final enabled =
        animation.enabled &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    double target(HeroCheckboxIndicatorMotion motion) =>
        value ? motion.checked : motion.unchecked;
    Duration duration(HeroCheckboxIndicatorMotion motion) =>
        enabled ? motion.duration : Duration.zero;
    Widget transition(
      HeroCheckboxIndicatorMotion motion,
      Widget Function(double, Widget) build,
      Widget child,
    ) => HeroIndicatorTransition<double>(
      target: target(motion),
      createTween: (begin) => Tween(begin: begin),
      duration: duration(motion),
      curve: motion.curve,
      builder: build,
      child: child,
    );

    final corners = animation.borderRadius;
    final content = HeroIndicatorTransition<Decoration>(
      duration: duration(corners),
      curve: corners.curve,
      createTween: (begin) => DecorationTween(begin: begin),
      target: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(target(corners)),
      ),
      builder: (decoration, child) =>
          DecoratedBox(decoration: decoration, child: child),
      child: child,
    );
    final scaled = transition(
      animation.scale,
      (scale, child) => Transform.scale(scale: scale, child: child),
      content,
    );
    final translated = transition(
      animation.translateX,
      (x, child) => Transform.translate(offset: Offset(x, 0), child: child),
      scaled,
    );
    return transition(
      animation.opacity,
      (opacity, child) =>
          Opacity(opacity: opacity.clamp(0.0, 1.0), child: child),
      translated,
    );
  }
}

/// The animated stroke used in a checkbox indicator.
class HeroCheckboxMark extends StatefulWidget {
  const HeroCheckboxMark({
    super.key,
    required this.value,
    this.color,
    double? size,
    this.strokeWidth = 2.5,
    this.enterDuration = const Duration(milliseconds: 150),
    this.exitDuration = const Duration(milliseconds: 150),
    this.animate = true,
  }) : assert(size == null || size > 0),
       assert(strokeWidth > 0),
       _size = size;

  final bool value;
  final Color? color;
  final double? _size;
  final double strokeWidth;
  final bool animate;

  double get size => _size ?? 18;

  /// Time to draw the mark after the indicator's 100 ms entrance.
  final Duration enterDuration;
  final Duration exitDuration;

  @override
  State<HeroCheckboxMark> createState() => _HeroCheckboxMarkState();
}

class _HeroCheckboxMarkState extends State<HeroCheckboxMark>
    with TickerProviderStateMixin {
  late final _stroke = AnimationController(vsync: this, value: _target);
  AnimationController? _delay;
  bool _reduceMotion = false;

  bool get _animationsDisabled => _reduceMotion || !widget.animate;

  double get _target => widget.value ? 1 : 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion == reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _delay?.reset();
      _stroke.value = _target;
    }
  }

  @override
  void didUpdateWidget(HeroCheckboxMark oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value &&
        widget.animate == oldWidget.animate) {
      return;
    }
    if (!_animationsDisabled && widget.value == oldWidget.value) return;
    _delay?.reset();
    if (_animationsDisabled) {
      _stroke.value = _target;
    } else if (widget.value) {
      // Let an interrupted exit keep running while the new stroke waits.
      final delay = _delay ??= (AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 100),
      )..addStatusListener(_startStroke));
      delay.forward();
    } else {
      _stroke.animateTo(
        0,
        duration: widget.exitDuration,
        curve: heroBooleanTiming,
      );
    }
  }

  void _startStroke(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _stroke.animateTo(
      1,
      duration: widget.enterDuration,
      curve: const Cubic(0, 0, .58, 1),
    );
  }

  @override
  void dispose() {
    _delay?.dispose();
    _stroke.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(_animationsDisabled ? widget._size ?? 16 : widget.size),
    painter: _CheckboxCheckPainter(
      _stroke,
      widget.color ?? HeroTheme.of(context).foreground,
      widget.strokeWidth,
      widget.size,
      _animationsDisabled,
    ),
  );
}

class _CheckboxCheckPainter extends CustomPainter {
  _CheckboxCheckPainter(
    this.stroke,
    this.color,
    this.strokeWidth,
    this.dashLength,
    this.reduceMotion,
  ) : super(repaint: stroke);

  final Animation<double> stroke;
  final Color color;
  final double strokeWidth, dashLength;
  final bool reduceMotion;

  // The filled 24-unit CheckIcon used by HeroUI Native without animation.
  static final _filledCheck = Path()
    ..moveTo(20.732, 4.645)
    ..relativeArcToPoint(
      const Offset(.163, 2.116),
      radius: const Radius.circular(1.5),
    )
    ..relativeLineTo(-9, 10.5)
    ..relativeArcToPoint(
      const Offset(-2.2, .084),
      radius: const Radius.circular(1.5),
    )
    ..relativeLineTo(-5.25, -5.25)
    ..relativeArcToPoint(
      const Offset(2.121, -2.121),
      radius: const Radius.circular(1.5),
    )
    ..relativeLineTo(3.892, 3.891)
    ..relativeLineTo(7.96, -9.287)
    ..relativeArcToPoint(
      const Offset(2.114, -.163),
      radius: const Radius.circular(1.5),
    )
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final progress = stroke.value;
    if (progress == 0) return;
    if (reduceMotion) {
      canvas.save();
      canvas.translate(0, 1);
      canvas.scale(size.width / 24, size.height / 24);
      canvas.drawPath(_filledCheck, Paint()..color = color);
      canvas.restore();
      return;
    }
    final check = Path()
      ..moveTo(4, 9.5)
      ..lineTo(8, 13)
      ..lineTo(14, 6);
    final metric = check.computeMetrics().first;
    canvas.save();
    canvas.scale(size.width / 18, size.height / 18);
    canvas.drawPath(
      metric.extractPath(0, (dashLength * progress).clamp(0, metric.length)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CheckboxCheckPainter oldDelegate) =>
      oldDelegate.stroke != stroke ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.dashLength != dashLength ||
      oldDelegate.reduceMotion != reduceMotion;
}

const Curve heroBooleanTiming = heroNativeEaseInOutQuad;

// Shared visuals and interaction for the boolean controls.
List<BoxShadow> heroBooleanFieldShadow(BuildContext context) =>
    HeroTheme.brightnessOf(context) == Brightness.dark
    ? const []
    : const [
        BoxShadow(
          color: Color(0x0a000000),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
        BoxShadow(
          color: Color(0x0f000000),
          blurRadius: 2,
          offset: Offset(0, 1),
        ),
        BoxShadow(color: Color(0x0f000000), blurRadius: 1),
      ];

class HeroBooleanControl extends StatefulWidget {
  const HeroBooleanControl({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    required this.focusNode,
    this.child,
    this.builder,
    this.onPressIn,
    this.onPressOut,
    this.animatePress = true,
    this.pressedScale = .96,
    this.toggle = false,
    this.invalid = false,
    this.compact = false,
  }) : assert((child == null) != (builder == null));

  final bool value, toggle, invalid, compact, animatePress;
  final ValueChanged<bool>? onChanged;
  final VoidCallback? onPressIn, onPressOut;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final Widget? child;
  final Widget Function(BuildContext context, bool pressed)? builder;
  final double pressedScale;

  @override
  State<HeroBooleanControl> createState() => _HeroBooleanControlState();
}

class _HeroBooleanControlState extends State<HeroBooleanControl> {
  final _localFocus = FocusNode();
  final _pressHold = HeroPressFeedbackHold();
  FocusNode get _focus => widget.focusNode ?? _localFocus;

  bool _focused = false;
  bool _showFocus = false;
  bool _hovered = false;
  bool _pressed = false;

  void _activate() => widget.onChanged?.call(!widget.value);

  void _beginPress(bool reentering) {
    _pressHold.start(reentering: reentering);
    if (!_pressed) setState(() => _pressed = true);
    widget.onPressIn?.call();
  }

  void _endPress() {
    _pressHold.release(() {
      if (_pressed) setState(() => _pressed = false);
      widget.onPressOut?.call();
    });
  }

  @override
  void didUpdateWidget(HeroBooleanControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onChanged == null) {
      _pressHold.cancel();
      _pressed = false;
    }
  }

  @override
  void deactivate() {
    _pressHold.cancel();
    _pressed = false;
    super.deactivate();
  }

  @override
  void dispose() {
    _localFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final t = HeroTheme.of(context);
    final duration =
        !widget.animatePress ||
            (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    final radius = BorderRadius.circular(12);
    final focusBorder = Border.all(
      width: 2,
      color: enabled && _showFocus ? t.accent : Colors.transparent,
    );
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      checked: widget.toggle ? null : widget.value,
      toggled: widget.toggle ? widget.value : null,
      enabled: enabled,
      focusable: enabled ? true : null,
      focused: enabled ? _focused : null,
      validationResult: widget.invalid
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      onTap: enabled ? _activate : null,
      onFocus: enabled ? _focus.requestFocus : null,
      child: ExcludeSemantics(
        child: FocusableActionDetector(
          enabled: enabled,
          focusNode: _focus,
          mouseCursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onFocusChange: (value) => setState(() => _focused = value),
          onShowFocusHighlight: (value) => setState(() => _showFocus = value),
          onShowHoverHighlight: (value) => setState(() => _hovered = value),
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => _activate(),
            ),
          },
          child: Builder(
            builder: (context) => HeroPressGestureDetector(
              onTap: enabled
                  ? () {
                      if (FocusManager.instance.highlightMode ==
                          FocusHighlightMode.traditional) {
                        Focus.of(context).requestFocus();
                      }
                      _activate();
                    }
                  : null,
              onPressStart: enabled ? _beginPress : null,
              onPressEnd: enabled ? _endPress : null,
              child: Container(
                constraints: widget.compact
                    ? null
                    : const BoxConstraints(minWidth: 48, minHeight: 48),
                padding: widget.compact
                    ? EdgeInsets.zero
                    : const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: enabled && _hovered
                      ? t.foreground.withValues(alpha: .05)
                      : null,
                  borderRadius: radius,
                  border: widget.compact ? null : focusBorder,
                ),
                foregroundDecoration: widget.compact && _showFocus
                    ? BoxDecoration(borderRadius: radius, border: focusBorder)
                    : null,
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: HeroIndicatorTransition<double>(
                    target: enabled && _pressed && duration != Duration.zero
                        ? widget.pressedScale
                        : 1,
                    createTween: (begin) => Tween(begin: begin),
                    duration: duration,
                    curve: heroBooleanTiming,
                    builder: (scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child:
                        widget.builder?.call(context, enabled && _pressed) ??
                        widget.child!,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
