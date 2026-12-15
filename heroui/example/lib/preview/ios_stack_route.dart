part of '../main.dart';

// Match the moving page and the two release paths of the UIKit stack.
const _previewSwipeCorners = BorderRadius.all(Radius.circular(61.5));
const _previewLiquidGlassSettle = (
  Duration(milliseconds: 250),
  Cubic(.25, .1, .25, 1),
);

class _PreviewStackRoute extends _PreviewBackSwipeRoute {
  _PreviewStackRoute({
    required super.builder,
    super.title,
    required super.liquidGlassNavigation,
    required this.translateTitle,
    required this.reduceMotion,
  });

  @override
  Color? get barrierColor => null;

  final bool translateTitle;
  final bool reduceMotion;
  bool _hasCompletedFirstLayout = false;

  static final _previousOffset = Tween(
    begin: Offset.zero,
    end: const Offset(-.3, 0),
  );

  @override
  (Duration, Curve) get _backSwipeSettle => _previewLiquidGlassSettle;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    if (liquidGlassNavigation && !reduceMotion && !_hasCompletedFirstLayout) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _hasCompletedFirstLayout = true;
      });
    }
    return super.buildPage(context, animation, secondaryAnimation);
  }

  @override
  Simulation? createSimulation({required bool forward}) {
    if (!forward || !liquidGlassNavigation || reduceMotion) {
      return super.createSimulation(forward: forward);
    }
    // The destination is laid out offstage before its toolbar Hero is ready.
    // Start the push clock on the first tick after that layout.
    return _PreviewStackPushSimulation(
      transitionDuration,
      () => _hasCompletedFirstLayout && !offstage,
    );
  }

  @override
  DelegatedTransitionBuilder? get delegatedTransition => !liquidGlassNavigation
      ? super.delegatedTransition
      : (context, animation, secondaryAnimation, allowSnapshotting, child) =>
            ValueListenableBuilder(
              valueListenable: navigator!.userGestureInProgressNotifier,
              builder: (context, swiping, child) => swiping
                  ? ColoredBox(
                      color: HeroTheme.of(context).background,
                      child: SlideTransition(
                        position: secondaryAnimation.drive(_previousOffset),
                        textDirection: Directionality.of(context),
                        transformHitTests: false,
                        child: child,
                      ),
                    )
                  : CupertinoPageTransition.delegatedTransition(
                      context,
                      animation,
                      secondaryAnimation,
                      allowSnapshotting,
                      child,
                    )!,
              child: child,
            );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!liquidGlassNavigation) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    final transition = ValueListenableBuilder(
      valueListenable: navigator!.userGestureInProgressNotifier,
      builder: (_, swiping, child) => CupertinoPageTransition(
        primaryRouteAnimation: animation,
        secondaryRouteAnimation: secondaryAnimation,
        linearTransition: swiping,
        child: ClipRSuperellipse(
          borderRadius: _previewSwipeCorners,
          clipBehavior: swiping && _ownsBackSwipe ? Clip.antiAlias : Clip.none,
          child: child,
        ),
      ),
      child: child,
    );
    return _buildBackSwipe(context, transition, slop: 12);
  }
}

class _PreviewStackPushSimulation extends Simulation {
  _PreviewStackPushSimulation(Duration duration, this._canStart)
    : _seconds = duration.inMicroseconds / Duration.microsecondsPerSecond;

  final double _seconds;
  final bool Function() _canStart;
  double? _startTime;

  @override
  double x(double time) {
    if (_startTime == null && !_canStart()) return 0;
    final elapsed = time - (_startTime ??= time);
    return (elapsed / _seconds).clamp(0.0, 1.0);
  }

  @override
  double dx(double time) =>
      _startTime == null || isDone(time) ? 0 : 1 / _seconds;

  @override
  bool isDone(double time) {
    final start = _startTime;
    return start != null && time - start >= _seconds;
  }
}

abstract class _PreviewBackSwipeRoute extends CupertinoPageRoute<void> {
  _PreviewBackSwipeRoute({
    required super.builder,
    super.title,
    required this.liquidGlassNavigation,
  });

  final bool liquidGlassNavigation;
  bool _waitingForBackDrag = false;
  bool _ownsBackSwipe = false;
  int _backDragId = 0;
  NavigatorState? _backDragNavigator;
  static const _nativeBackSwipe = MethodChannel(
    'dev.heroui.example/back_swipe',
  );

  (Duration, Curve) get _backSwipeSettle =>
      const (Duration(milliseconds: 350), Curves.fastEaseInToSlowEaseOut);

  void _updateBackDrag(double delta, double slop) {
    if (_waitingForBackDrag) {
      if (delta == 0) return;
      _waitingForBackDrag = false;
      if (delta < 0 || !isCurrent || !popGestureEnabled) return;
      final nav = navigator!;
      _backDragId++;
      _backDragNavigator = nav;
      _ownsBackSwipe = true;
      nav.didStartUserGesture();
      delta = math.max(0.0, delta - slop);
    }
    if (_backDragNavigator != null && isCurrent) controller!.value -= delta;
  }

  Future<void> _releaseBackDrag(
    double velocity, {
    required int? startedAt,
    required bool rightToLeft,
    required bool reduceMotion,
  }) async {
    if (_backDragNavigator == null) {
      _endBackDrag(velocity, reduceMotion: reduceMotion);
      return;
    }
    final drag = _backDragId;
    bool? nativePop;
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        liquidGlassNavigation &&
        startedAt != null) {
      try {
        nativePop = await _nativeBackSwipe
            .invokeMethod<bool>('decision', {
              'startedAt': startedAt,
              'rightToLeft': rightToLeft,
            })
            .timeout(const Duration(milliseconds: 50), onTimeout: () => null);
      } on MissingPluginException {
        // The Flutter recognizer also runs without a UIKit host.
      } on PlatformException {
        // An unavailable platform reply must still let the drag settle.
      }
    }
    if (_backDragId != drag || _backDragNavigator == null) return;
    _endBackDrag(velocity, reduceMotion: reduceMotion, nativePop: nativePop);
  }

  void _endBackDrag(
    double? velocity, {
    required bool reduceMotion,
    bool? nativePop,
  }) {
    _waitingForBackDrag = false;
    final nav = _backDragNavigator;
    if (nav == null) return;
    _backDragNavigator = null;

    final progress = controller!;
    if (!isCurrent) {
      _stopBackSwipe(nav);
      return;
    }
    final pop =
        velocity != null &&
        (nativePop ?? (1 - progress.value + velocity * .3 > .5));
    final (settleDuration, curve) = _backSwipeSettle;
    final duration = reduceMotion ? Duration.zero : settleDuration;
    if (pop) {
      final reverseDuration = progress.reverseDuration;
      if (liquidGlassNavigation &&
          reverseDuration == Duration.zero &&
          duration != Duration.zero) {
        // An instant programmatic pop would dispose the page before its
        // interactive transition could settle.
        progress.reverseDuration = duration;
        try {
          nav.pop();
        } finally {
          progress.reverseDuration = reverseDuration;
        }
      } else {
        nav.pop();
      }
      if (progress.isDismissed) {
        _stopBackSwipe(nav);
        return;
      }
    }
    final settle = pop
        ? progress.animateBack(0, duration: duration, curve: curve)
        : progress.animateTo(1, duration: duration, curve: curve);
    settle.whenCompleteOrCancel(() => _stopBackSwipe(nav));
  }

  void _stopBackSwipe(NavigatorState nav) {
    _ownsBackSwipe = false;
    if (nav.mounted) nav.didStopUserGesture();
  }

  @override
  void dispose() {
    final nav = _backDragNavigator;
    _backDragNavigator = null;
    if (nav != null) {
      scheduleMicrotask(() => _stopBackSwipe(nav));
    }
    super.dispose();
  }

  Widget _buildBackSwipe(
    BuildContext context,
    Widget child, {
    required double? slop,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final rtl =
        liquidGlassNavigation &&
        Directionality.of(context) == TextDirection.rtl;
    final direction = rtl ? -1.0 : 1.0;
    final padding = MediaQuery.paddingOf(context);
    final edge = math.max(20.0, rtl ? padding.right : padding.left);
    final gestureSettings = MediaQuery.of(context).gestureSettings;
    return Listener(
      // Flutter ends an accepted drag when the pointer is cancelled. Cancel
      // the route gesture before the recognizer can treat it as a release.
      onPointerCancel: (_) => _endBackDrag(null, reduceMotion: reduceMotion),
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        gestures: {
          _PreviewBackDragRecognizer:
              GestureRecognizerFactoryWithHandlers<_PreviewBackDragRecognizer>(
                () => _PreviewBackDragRecognizer(
                  useEventTimeVelocity: liquidGlassNavigation,
                ),
                (swipe) {
                  swipe.gestureSettings = gestureSettings;
                  swipe.slop = slop;
                  swipe.shouldTrack = (event) {
                    final fromEdge = rtl
                        ? width - event.localPosition.dx
                        : event.localPosition.dx;
                    return isCurrent &&
                        popGestureEnabled &&
                        !navigator!.userGestureInProgress &&
                        (!liquidGlassNavigation || fromEdge <= edge);
                  };
                  swipe.onStart = (_) => _waitingForBackDrag = true;
                  swipe.onUpdate = (details) => _updateBackDrag(
                    direction * details.delta.dx / width,
                    (slop ?? 0) / width,
                  );
                  swipe.onEnd = (details) => unawaited(
                    _releaseBackDrag(
                      direction * details.velocity.pixelsPerSecond.dx / width,
                      startedAt: swipe.touchStartedAt,
                      rightToLeft: rtl,
                      reduceMotion: reduceMotion,
                    ),
                  );
                  swipe.onCancel = () =>
                      _endBackDrag(null, reduceMotion: reduceMotion);
                },
              ),
        },
        child: child,
      ),
    );
  }
}

class _PreviewBackDragRecognizer extends HorizontalDragGestureRecognizer {
  _PreviewBackDragRecognizer({required bool useEventTimeVelocity})
    : _useEventTimeVelocity = useEventTimeVelocity,
      super(supportedDevices: const {PointerDeviceKind.touch}) {
    dragStartBehavior = DragStartBehavior.down;
    if (useEventTimeVelocity) {
      velocityTrackerBuilder = (event) =>
          _PreviewBackSwipeVelocityTracker(event.kind);
      minFlingDistance = 0;
      minFlingVelocity = 0;
    }
  }

  final bool _useEventTimeVelocity;
  final _lastHorizontalMove = <int, Duration>{};
  bool _pausedAtRelease = false;
  int? touchStartedAt;
  late bool Function(PointerEvent) shouldTrack;
  double? slop;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_useEventTimeVelocity) {
      touchStartedAt ??= event.timeStamp.inMicroseconds;
    }
    super.addAllowedPointer(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    super.didStopTrackingLastPointer(pointer);
    touchStartedAt = null;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (_useEventTimeVelocity) {
      if (event is PointerMoveEvent && event.delta.dx != 0) {
        _lastHorizontalMove[event.pointer] = event.timeStamp;
      } else if (event is PointerUpEvent) {
        final lastMove = _lastHorizontalMove.remove(event.pointer);
        // Event times distinguish a stationary finger from time spent waiting
        // for Flutter to handle the most recent move.
        _pausedAtRelease =
            lastMove != null &&
            event.timeStamp - lastMove > const Duration(milliseconds: 40);
      } else if (event is PointerCancelEvent) {
        _lastHorizontalMove.remove(event.pointer);
      }
    }
    super.handleEvent(event);
    _pausedAtRelease = false;
  }

  @override
  void rejectGesture(int pointer) {
    _lastHorizontalMove.remove(pointer);
    super.rejectGesture(pointer);
  }

  @override
  DragEndDetails? considerFling(
    VelocityEstimate estimate,
    PointerDeviceKind kind,
  ) => _pausedAtRelease ? null : super.considerFling(estimate, kind);

  @override
  bool isPointerAllowed(PointerEvent event) =>
      super.isPointerAllowed(event) && shouldTrack(event);

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind kind,
    double? deviceTouchSlop,
  ) => switch (slop) {
    final threshold? => globalDistanceMoved.abs() > threshold,
    null => super.hasSufficientGlobalDistanceToAccept(kind, deviceTouchSlop),
  };
}

class _PreviewBackSwipeVelocityTracker extends _PreviewHeldVelocityTracker {
  _PreviewBackSwipeVelocityTracker(super.kind);

  int _sampleCount = 0;
  (Duration, Offset)? _latestSample;
  (Duration, Offset)? _previousSample;

  @override
  void addPosition(Duration time, Offset position) {
    super.addPosition(time, position);
    if (_sampleCount >= 4) return;
    if (_latestSample?.$1 != time) {
      _previousSample = _latestSample;
      _sampleCount++;
    }
    _latestSample = (time, position);
  }

  @override
  VelocityEstimate getVelocityEstimate() {
    final previous = _previousSample;
    final latest = _latestSample;
    if (_sampleCount >= 4 || previous == null || latest == null) {
      return super.getVelocityEstimate();
    }
    // A fast swipe can deliver fewer than four samples to Flutter. Use the
    // latest measured segment when the weighted scroll estimate lacks samples.
    final duration = latest.$1 - previous.$1;
    final offset = latest.$2 - previous.$2;
    return VelocityEstimate(
      pixelsPerSecond:
          offset * (Duration.microsecondsPerSecond / duration.inMicroseconds),
      confidence: 1,
      duration: duration,
      offset: offset,
    );
  }
}
