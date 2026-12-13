import 'dart:math' as math;
import 'dart:ui' show ColorSpace;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'checkbox.dart'
    show HeroBooleanControl, heroBooleanFieldShadow, heroBooleanTiming;
import 'indicator_transition.dart';
import 'spring_curve.dart';
import 'theme.dart';
import 'theme_background.dart';

/// Timing for a switch color transition or press scale.
@immutable
class HeroSwitchTiming {
  const HeroSwitchTiming({
    this.duration = const Duration(milliseconds: 175),
    this.curve = const Cubic(.25, .1, .25, 1),
  });

  final Duration duration;
  final Curve curve;
}

/// Geometry, colors, and motion for a switch.
@immutable
class HeroSwitchStyle {
  const HeroSwitchStyle({
    this.size = const Size(48, 24),
    this.thumbSize = const Size(28, 20),
    this.thumbInset = 2,
    this.startInset = 2,
    this.endInset = 2,
    this.trackOff,
    this.trackOn,
    this.thumbOff,
    this.thumbOn,
    this.trackTiming = const HeroSwitchTiming(),
    this.thumbTiming = const HeroSwitchTiming(),
    this.pressTiming = const HeroSwitchTiming(
      duration: Duration(milliseconds: 150),
      curve: heroBooleanTiming,
    ),
    this.restingScale = 1,
    this.pressedScale = .96,
    this.animateRoot = true,
    this.animateThumb = true,
    this.spring = const SpringDescription(
      mass: 2,
      stiffness: 1600,
      damping: 120,
    ),
  }) : assert(restingScale > 0),
       assert(pressedScale > 0);

  final Size size, thumbSize;
  final double thumbInset, startInset, endInset;
  final Color? trackOff, trackOn, thumbOff, thumbOn;
  final HeroSwitchTiming trackTiming, thumbTiming, pressTiming;
  final double restingScale, pressedScale;
  final SpringDescription spring;

  /// Enables track color and press motion.
  final bool animateRoot;

  /// Enables thumb movement and its color transition.
  final bool animateThumb;
}

/// A controlled on/off switch. A null [onChanged] disables the control.
class HeroSwitch extends StatelessWidget {
  const HeroSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.focusNode,
    this.style = const HeroSwitchStyle(),
    this.thumbContent,
    this.startContent,
    this.endContent,
    this.background = defaultHeroThemeBackground,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final HeroSwitchStyle style;
  final Widget? thumbContent, startContent, endContent;
  final Widget? background;

  @override
  Widget build(BuildContext context) => HeroBooleanControl(
    value: value,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    toggle: true,
    pressedScale: 1,
    builder: (_, pressed) => HeroSwitchIndicator(
      value: value,
      enabled: onChanged != null,
      pressed: pressed,
      style: style,
      thumbContent: thumbContent,
      startContent: startContent,
      endContent: endContent,
      background: background,
    ),
  );
}

/// A non-interactive switch appearance for composing larger controls.
class HeroSwitchIndicator extends StatelessWidget {
  const HeroSwitchIndicator({
    super.key,
    required this.value,
    this.enabled = true,
    this.pressed = false,
    this.style = const HeroSwitchStyle(),
    this.thumbContent,
    this.startContent,
    this.endContent,
    this.background = defaultHeroThemeBackground,
  });

  final bool value, enabled, pressed;
  final HeroSwitchStyle style;
  final Widget? thumbContent, startContent, endContent;
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final radius = BorderRadius.circular(999);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animateRoot = !reduceMotion && style.animateRoot;
    final animateThumb = !reduceMotion && style.animateThumb;
    // Android applies the disabled alpha to the track and its contents separately.
    final dimLayers =
        !enabled &&
        !kIsWeb &&
        Theme.of(context).platform == TargetPlatform.android;
    Widget paintLayer(Widget child) =>
        dimLayers ? Opacity(opacity: .5, child: child) : child;
    final layer = resolveHeroThemeBackground(
      context,
      background,
      fallbackColor: value ? null : t.neutral,
    );
    return HeroIndicatorTransition<double>(
      target: !style.animateRoot
          ? 1
          : enabled && pressed && animateRoot
          ? style.pressedScale
          : style.restingScale,
      createTween: (scale) => Tween(begin: scale),
      duration: animateRoot ? style.pressTiming.duration : Duration.zero,
      curve: style.pressTiming.curve,
      builder: (scale, child) => Transform.scale(scale: scale, child: child),
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled || dimLayers ? 1 : .5,
          child: HeroIndicatorTransition<Color>(
            target: value
                ? style.trackOn ?? t.accent
                : style.trackOff ?? t.neutral,
            createTween: _SwitchColorTween.new,
            duration: animateRoot ? style.trackTiming.duration : Duration.zero,
            curve: style.trackTiming.curve,
            builder: (color, child) => SizedBox.fromSize(
              size: style.size,
              child: ClipRRect(
                borderRadius: radius,
                child: ColoredBox(
                  color: dimLayers
                      ? color.withValues(alpha: color.a * .5)
                      : color,
                  child: child,
                ),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final trackWidth = constraints.maxWidth;
                final width = math.min(
                  style.thumbSize.width,
                  math.max(0.0, trackWidth - 2 * style.thumbInset),
                );
                final start = value
                    ? trackWidth - width - style.thumbInset
                    : style.thumbInset;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (layer != null)
                      Positioned.fill(
                        child: IgnorePointer(child: paintLayer(layer)),
                      ),
                    _SwitchThumbPosition(
                      key: const ValueKey(#switchThumbPosition),
                      start: start,
                      width: width,
                      hasTrack: trackWidth > 0,
                      animate: animateThumb,
                      spring: style.spring,
                      child: HeroIndicatorTransition<Color>(
                        target: value
                            ? style.thumbOn ?? t.accentForeground
                            : style.thumbOff ?? Colors.white,
                        createTween: _SwitchColorTween.new,
                        duration: animateThumb
                            ? style.thumbTiming.duration
                            : Duration.zero,
                        curve: style.thumbTiming.curve,
                        builder: (color, child) => paintLayer(
                          Container(
                            height: style.thumbSize.height,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: radius,
                              boxShadow: heroBooleanFieldShadow(context),
                            ),
                            child: child,
                          ),
                        ),
                        child: thumbContent ?? const SizedBox.shrink(),
                      ),
                    ),
                    if (startContent case final content?)
                      PositionedDirectional(
                        key: const ValueKey('startContent'),
                        start: style.startInset,
                        top: 0,
                        bottom: 0,
                        child: Center(child: paintLayer(content)),
                      ),
                    if (endContent case final content?)
                      PositionedDirectional(
                        key: const ValueKey('endContent'),
                        end: style.endInset,
                        top: 0,
                        bottom: 0,
                        child: Center(child: paintLayer(content)),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchThumbPosition extends StatefulWidget {
  const _SwitchThumbPosition({
    super.key,
    required this.start,
    required this.width,
    required this.hasTrack,
    required this.animate,
    required this.spring,
    required this.child,
  });

  final double start, width;
  final bool hasTrack, animate;
  final SpringDescription spring;
  final Widget child;

  @override
  State<_SwitchThumbPosition> createState() => _SwitchThumbPositionState();
}

class _SwitchThumbPositionState extends State<_SwitchThumbPosition>
    with SingleTickerProviderStateMixin {
  late final _position = AnimationController.unbounded(
    vsync: this,
    value: widget.start,
  );

  @override
  void didUpdateWidget(_SwitchThumbPosition oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The first measurable track already places the thumb at its resting
    // edge. Only start a spring between laid-out positions.
    if (!widget.animate || !oldWidget.hasTrack || !widget.hasTrack) {
      if (_position.isAnimating || _position.value != widget.start) {
        _position.value = widget.start;
      }
    } else if (widget.start != oldWidget.start) {
      // Native animates the measured leading offset. Resizing the track
      // changes the destination while the current position stays in place.
      _position.animateWith(
        HeroNativeSpringSimulation(
          widget.spring,
          _position.value,
          widget.start,
          _position.velocity,
        ).withFrameStepLimit(),
      );
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _position,
    builder: (_, child) => PositionedDirectional(
      start: _position.value,
      width: widget.width,
      top: 0,
      bottom: 0,
      child: Center(child: child),
    ),
    child: widget.child,
  );
}

class _SwitchColorTween extends Tween<Color> {
  _SwitchColorTween(Color color) : super(begin: color);

  @override
  Color lerp(double t) {
    final from = begin!.withValues(colorSpace: ColorSpace.sRGB);
    final to = end!.withValues(colorSpace: ColorSpace.sRGB);
    // Reanimated interpolates the channels in linear light with a 2.2 gamma.
    double mix(double a, double b) {
      final start = math.pow(a.clamp(0, 1), 2.2);
      final end = math.pow(b.clamp(0, 1), 2.2);
      final linear = (start + (end - start) * t).clamp(0, 1);
      return math.pow(linear, 1 / 2.2).toDouble();
    }

    return Color.from(
      alpha: (from.a + (to.a - from.a) * t).clamp(0, 1),
      red: mix(from.r, to.r),
      green: mix(from.g, to.g),
      blue: mix(from.b, to.b),
    );
  }
}
