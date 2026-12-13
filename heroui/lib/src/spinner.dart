import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart'
    show SemanticsConfiguration, SemanticsNode, SemanticsOwner;

import 'animation_curve.dart';
import 'paint_snapshot.dart';
import 'size.dart';
import 'theme.dart';

final _loadingSpinnerRole = _resolveLoadingSpinnerRole();

ui.SemanticsRole _resolveLoadingSpinnerRole() {
  var role = ui.SemanticsRole.loadingSpinner;
  assert(() {
    // Flutter 3.32 exposes the role but rejects it during debug validation.
    // Check a detached node once so the app's semantics tree is never affected.
    final owner = SemanticsOwner(
      onSemanticsUpdate: (update) => update.dispose(),
    );
    try {
      SemanticsNode.root(owner: owner)
        ..rect = const Rect.fromLTWH(0, 0, 1, 1)
        ..updateWith(config: SemanticsConfiguration()..role = role);
      owner.sendSemanticsUpdate();
    } on FlutterError catch (error) {
      if (!error.toString().contains('Missing checks for role $role')) rethrow;
      role = ui.SemanticsRole.none;
    } finally {
      owner.dispose();
    }
    return true;
  }());
  return role;
}

/// Builds the visual transition around the spinner's indicator.
typedef HeroSpinnerTransitionBuilder =
    Widget Function(
      BuildContext context,
      Animation<double> progress,
      Widget indicator,
    );

/// Motion for presenting or hiding a spinner.
@immutable
class HeroSpinnerMotion {
  const HeroSpinnerMotion({
    this.duration = const Duration(milliseconds: 200),
    this.delay = Duration.zero,
    this.curve = Curves.easeOut,
    this.transition,
  });

  final Duration duration, delay;
  final Curve curve;

  /// Progress runs from zero to one for entrance and one to zero for exit.
  final HeroSpinnerTransitionBuilder? transition;
}

class HeroSpinner extends StatefulWidget {
  const HeroSpinner({
    super.key,
    this.size = HeroSize.medium,
    this.dimension,
    this.color,
    this.semanticLabel = 'Loading',
    this.speed = 1.1,
    this.rotationCurve = Curves.linear,
    this.isLoading = true,
    this.visible = true,
    this.animate = true,
    this.animateEntrance = true,
    this.animateRotation = true,
    this.entering = const HeroSpinnerMotion(),
    this.exiting = const HeroSpinnerMotion(
      duration: Duration(milliseconds: 100),
      curve: heroNativeEaseInOutQuad,
    ),
    this.indicator,
  }) : assert(speed > 0 && speed < double.infinity);

  final HeroSize size;
  final double? dimension;

  /// Tint of the ring. The gradient supplies the individual stop opacities.
  final Color? color;
  final String? semanticLabel;

  /// Revolutions per second.
  final double speed;

  /// Easing applied to each revolution.
  final Curve rotationCurve;

  /// Shows the indicator while loading. Its rotation resets while hidden.
  final bool isLoading;

  /// Shows or hides the spinner with its entrance or exit transition.
  /// The widget keeps its layout size through both transitions.
  final bool visible;

  final bool animate;

  /// Fades in the spinner on mount. Rotation can still run without this fade.
  final bool animateEntrance;

  /// Whether the indicator rotates. The entrance fade can run independently.
  final bool animateRotation;

  final HeroSpinnerMotion entering, exiting;

  /// Replaces the default gradient ring and rotates at the same speed.
  final Widget? indicator;

  @override
  State<HeroSpinner> createState() => _HeroSpinnerState();
}

class _HeroSpinnerState extends State<HeroSpinner>
    with TickerProviderStateMixin {
  late final _rotation = AnimationController.unbounded(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );
  late AnimationController _appearance = _createAppearance();
  late Animation<double> _progress = _appearance;
  Animatable<double>? _entranceMotion;
  final _indicatorBoundary = GlobalKey();
  var _layerKey = GlobalKey<_SpinnerLayerState>();
  final _exits = <_SpinnerExit>[];
  bool _reduceMotion = false;
  bool _rotating = false;

  HeroSpinnerMotion get _motion =>
      widget.visible ? widget.entering : widget.exiting;

  AnimationController _createAppearance() => AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_appearanceChanged);

  void _resetRotation() {
    _rotating = false;
    _rotation.value = 0;
  }

  void _appearanceChanged(AnimationStatus status) {
    if (!widget.visible && status == AnimationStatus.dismissed) {
      _resetRotation();
    }
  }

  void _retainExit(HeroSpinner oldWidget) {
    if (!_appearance.isAnimating ||
        _appearance.value == 0 ||
        _reduceMotion ||
        !widget.animate ||
        !oldWidget.isLoading) {
      return;
    }
    final layer = _layerKey.currentState;
    if (layer == null) return;
    final controller = _appearance;
    final capturesWrapper = heroHasDescendantGlobalKey(
      layer.boundary.currentContext,
      exclude: _indicatorBoundary,
    );
    // The old view can keep animating while the new one enters. Preserve the
    // paint of keyed content so only the new indicator mounts its widget tree.
    final requiresSnapshot = capturesWrapper || oldWidget.indicator != null;
    HeroPaintSnapshot? snapshot;
    if (requiresSnapshot) {
      final boundary = capturesWrapper ? layer.boundary : _indicatorBoundary;
      final render = boundary.currentContext?.findRenderObject();
      if (render is! RenderHeroPaintBoundary) return;
      snapshot = render.capture(View.of(context).devicePixelRatio);
      if (snapshot == null) return;
    }
    final Widget content = snapshot == null
        ? CustomPaint(
            painter: _SpinnerRing(
              oldWidget.color ?? HeroTheme.of(context).accent,
            ),
          )
        : RawImage(image: snapshot.image, fit: BoxFit.fill);
    final exit = _SpinnerExit(
      key: _layerKey,
      controller: controller,
      progress: capturesWrapper
          ? controller.drive(Tween(begin: 0.0, end: 1 / controller.value))
          : _progress,
      dimension: _dimensionOf(oldWidget),
      capturesWrapper: capturesWrapper,
      image: snapshot?.image,
      indicator: capturesWrapper
          ? content
          : RotationTransition(
              turns: AlwaysStoppedAnimation(_rotation.value),
              child: content,
            ),
    );
    _exits.add(exit);
    controller
      ..removeStatusListener(_appearanceChanged)
      ..addStatusListener((status) {
        if (status != AnimationStatus.dismissed || !_exits.remove(exit)) {
          return;
        }
        exit.dispose();
        setState(() {});
      });
    _layerKey = GlobalKey<_SpinnerLayerState>();
    _appearance = _createAppearance();
    _progress = _appearance;
  }

  void _clearExits() {
    for (final exit in _exits) {
      exit.dispose();
    }
    _exits.clear();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _syncRotation();
    _syncAppearance();
  }

  @override
  void didUpdateWidget(HeroSpinner oldWidget) {
    super.didUpdateWidget(oldWidget);
    final timingChanged =
        widget.speed != oldWidget.speed ||
        widget.rotationCurve != oldWidget.rotationCurve;
    final visibilityChanged = widget.visible != oldWidget.visible;
    if (visibilityChanged && widget.visible) {
      _retainExit(oldWidget);
      _resetRotation();
    }
    if (visibilityChanged ||
        widget.isLoading != oldWidget.isLoading ||
        widget.animate != oldWidget.animate ||
        widget.animateRotation != oldWidget.animateRotation ||
        timingChanged) {
      _syncRotation(restart: timingChanged);
    }
    if (visibilityChanged ||
        widget.animate != oldWidget.animate ||
        widget.animateEntrance != oldWidget.animateEntrance ||
        widget.entering != oldWidget.entering ||
        widget.exiting != oldWidget.exiting) {
      _syncAppearance(
        restart: visibilityChanged,
        continuesEntrance:
            oldWidget.entering.transition == widget.exiting.transition,
      );
    }
  }

  void _syncRotation({bool restart = false}) {
    final animated = !_reduceMotion && widget.animate;
    if (!animated || !widget.animateRotation) {
      _resetRotation();
    } else if (!widget.visible) {
      _rotating = false;
      _rotation.stop();
    } else if (widget.isLoading && (!_rotating || restart)) {
      // Reanimated repeats from the angle at which the new rotation started.
      _rotating = true;
      final duration = Duration(
        microseconds: (Duration.microsecondsPerSecond / widget.speed)
            .clamp(1, Duration.microsecondsPerSecond * 1000)
            .round(),
      );
      _rotation.animateWith(
        HeroNativeRepeatSimulation(
          duration: duration,
          begin: _rotation.value,
          curve: widget.rotationCurve,
        ),
      );
    } else if (!widget.isLoading && _rotating) {
      _rotating = false;
      _rotation.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: heroNativeEaseInOutQuad,
      );
    }
  }

  void _syncAppearance({bool restart = false, bool continuesEntrance = false}) {
    final visible = widget.visible;
    final motion = _motion;
    final totalDuration = motion.duration + motion.delay;
    final target = visible ? 1.0 : 0.0;
    if (_reduceMotion || !widget.animate) _clearExits();
    if (_reduceMotion ||
        !widget.animate ||
        (visible && !widget.animateEntrance) ||
        totalDuration == Duration.zero) {
      _progress = _appearance;
      _appearance.value = target;
      return;
    }
    final entrance = _entranceMotion;
    final previousDuration = _appearance.duration;
    final previousProgress = _appearance.value;
    final interruptedEntrance =
        restart &&
        !visible &&
        continuesEntrance &&
        motion.delay > Duration.zero &&
        _appearance.isAnimating;
    if (restart) _appearance.value = 1 - target;
    if (_appearance.value == target || _appearance.isAnimating) return;
    _appearance.duration = totalDuration;
    if (visible) {
      final entrance = CurveTween(
        curve: heroDelayedCurve(motion.curve, motion.delay, totalDuration),
      );
      _entranceMotion = entrance;
      _progress = _appearance.drive(entrance);
      _appearance.forward();
    } else {
      final exit =
          interruptedEntrance && entrance != null && previousDuration != null
          ? HeroInterruptedExit(
              entrance: entrance,
              entranceProgress: previousProgress,
              entranceDuration: previousDuration,
              delay: motion.delay,
              duration: motion.duration,
              curve: motion.curve.flipped,
            )
          : CurveTween(
              curve: heroDelayedCurve(
                motion.curve,
                motion.delay,
                totalDuration,
              ).flipped,
            );
      _progress = _appearance.drive(exit);
      _appearance.reverse();
    }
  }

  @override
  void dispose() {
    _clearExits();
    _appearance.dispose();
    _rotation.dispose();
    super.dispose();
  }

  double _dimensionOf(HeroSpinner spinner) =>
      spinner.dimension ??
      switch (spinner.size) {
        HeroSize.small => 16.0,
        HeroSize.medium => 24.0,
        HeroSize.large => 32.0,
      };

  @override
  Widget build(BuildContext context) {
    final busy = widget.visible && widget.isLoading;
    final indicator = widget.isLoading
        ? RotationTransition(
            turns: _rotation,
            child: widget.indicator == null
                ? CustomPaint(
                    painter: _SpinnerRing(
                      widget.color ?? HeroTheme.of(context).accent,
                    ),
                  )
                : HeroPaintBoundary(
                    key: _indicatorBoundary,
                    child: Center(child: widget.indicator),
                  ),
          )
        : const SizedBox.shrink();
    final motion =
        _reduceMotion ||
            !widget.animate ||
            (widget.visible && !widget.animateEntrance)
        ? null
        : _motion.transition;

    return Semantics(
      label: busy ? widget.semanticLabel : null,
      role: busy && widget.semanticLabel != null
          ? _loadingSpinnerRole
          : ui.SemanticsRole.none,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: _dimensionOf(widget),
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            for (final exit in _exits)
              _SpinnerLayer(
                key: exit.key,
                controller: exit.controller,
                progress: exit.progress,
                indicator: exit.indicator,
                visible: false,
                exitDimension: exit.dimension,
                capturesWrapper: exit.capturesWrapper,
              ),
            _SpinnerLayer(
              key: _layerKey,
              controller: _appearance,
              progress: _progress,
              indicator: indicator,
              visible: widget.visible,
              transition: motion,
            ),
          ],
        ),
      ),
    );
  }
}

class _SpinnerExit {
  const _SpinnerExit({
    required this.key,
    required this.controller,
    required this.progress,
    required this.indicator,
    required this.dimension,
    required this.capturesWrapper,
    required this.image,
  });

  final GlobalKey<_SpinnerLayerState> key;
  final AnimationController controller;
  final Animation<double> progress;
  final Widget indicator;
  final double dimension;
  final bool capturesWrapper;
  final ui.Image? image;

  void dispose() {
    controller.dispose();
    image?.dispose();
  }
}

class _SpinnerLayer extends StatefulWidget {
  const _SpinnerLayer({
    required super.key,
    required this.controller,
    required this.progress,
    required this.indicator,
    required this.visible,
    this.transition,
    this.exitDimension,
    this.capturesWrapper = false,
  });

  final AnimationController controller;
  final Animation<double> progress;
  final Widget indicator;
  final bool visible;
  final HeroSpinnerTransitionBuilder? transition;
  final double? exitDimension;
  final bool capturesWrapper;

  @override
  State<_SpinnerLayer> createState() => _SpinnerLayerState();
}

class _SpinnerLayerState extends State<_SpinnerLayer> {
  final boundary = GlobalKey();
  Widget? _presentation;

  @override
  Widget build(BuildContext context) {
    final dimension = widget.exitDimension;
    if (dimension == null) {
      _presentation = widget.transition?.call(
        context,
        widget.progress,
        const _SpinnerIndicatorSlot(),
      );
    }
    // If a transition itself owns a GlobalKey, keep its captured paint while
    // the caller reuses that key in the new transition.
    final presentation = widget.capturesWrapper ? null : _presentation;
    final content = presentation == null
        ? FadeTransition(opacity: widget.progress, child: widget.indicator)
        : HeroPaintBoundary(
            key: boundary,
            child: _SpinnerIndicatorSource(
              indicator: widget.indicator,
              child: presentation,
            ),
          );
    final visual = AnimatedBuilder(
      animation: widget.controller,
      builder: (_, child) => widget.visible || widget.controller.value > 0
          ? child!
          : const SizedBox.shrink(),
      child: IgnorePointer(ignoring: !widget.visible, child: content),
    );
    return OverflowBox(
      minWidth: dimension,
      maxWidth: dimension,
      minHeight: dimension,
      maxHeight: dimension,
      child: visual,
    );
  }
}

class _SpinnerIndicatorSource extends InheritedWidget {
  const _SpinnerIndicatorSource({
    required this.indicator,
    required super.child,
  });

  final Widget indicator;

  @override
  bool updateShouldNotify(_SpinnerIndicatorSource oldWidget) =>
      indicator != oldWidget.indicator;
}

class _SpinnerIndicatorSlot extends StatelessWidget {
  const _SpinnerIndicatorSlot();

  @override
  Widget build(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_SpinnerIndicatorSource>()!
      .indicator;
}

class _SpinnerRing extends CustomPainter {
  const _SpinnerRing(this.color);

  final Color color;

  // MingCute loading ring used by HeroUI Native. The gradient endpoints below
  // are relative to each half's own SVG bounds.
  static final _leading = Path()
    ..moveTo(8.749, .021)
    ..arcToPoint(const Offset(9.246, 2.979), radius: const Radius.circular(1.5))
    ..arcToPoint(
      const Offset(3, 10.375),
      radius: const Radius.circular(7.5),
      clockwise: false,
    )
    ..arcToPoint(
      const Offset(10.5, 17.875),
      radius: const Radius.circular(7.5),
      clockwise: false,
    )
    ..lineTo(10.5, 20.875)
    ..cubicTo(4.701, 20.875, 0, 16.175, 0, 10.375)
    ..cubicTo(0, 5.23, 3.726, .865, 8.749, .021)
    ..close();

  static final _trailing = Path()
    ..moveTo(15.392, 2.673)
    ..arcToPoint(
      const Offset(17.511, 2.558),
      radius: const Radius.circular(1.5),
    )
    ..arcToPoint(const Offset(21, 10.375), radius: const Radius.circular(10.48))
    ..cubicTo(21, 16.175, 16.299, 20.875, 10.5, 20.875)
    ..lineTo(10.5, 17.875)
    ..arcToPoint(
      const Offset(15.507, 4.791),
      radius: const Radius.circular(7.5),
      clockwise: false,
    )
    ..arcToPoint(
      const Offset(15.392, 2.673),
      radius: const Radius.circular(1.5),
    )
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.translate(1.5, 1.625);
    final solid = color.withValues(alpha: 1);
    final soft = color.withValues(alpha: 140 / 255);
    final transparent = color.withValues(alpha: 0);
    final paint = Paint();
    canvas.drawPath(
      _leading,
      paint
        ..shader = ui.Gradient.linear(
          const Offset(0, 1.1046),
          const Offset(0, 19.1622),
          [solid, soft],
        ),
    );
    canvas.drawPath(
      _trailing,
      paint
        ..shader = ui.Gradient.linear(
          const Offset(0, 5.0242),
          const Offset(0, 18.4719),
          [transparent, soft],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SpinnerRing oldDelegate) => oldDelegate.color != color;
}
