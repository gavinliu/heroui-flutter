part of '../main.dart';

class _MarqueeShowcase extends StatelessWidget {
  const _MarqueeShowcase();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final platform = Theme.of(context).platform;
    final android = !kIsWeb && platform == TargetPlatform.android;
    // Gesture Handler on Android begins traversal at 10% opacity. On iOS the
    // recognizer follows UIKit's hit-testing threshold.
    final carouselHitOpacity = switch (platform) {
      TargetPlatform.android when !kIsWeb => .1,
      TargetPlatform.iOS when !kIsWeb => .01,
      _ => 0.0,
    };
    final controlTokens = tokens.copyWith(
      accent: dark ? const Color(0x33ffffff) : const Color(0x1a000000),
      accentForeground: dark ? Colors.white : Colors.black,
    );
    final nextTokens = tokens.copyWith(
      accent: const Color(0xfff8dd00),
      accentForeground: Colors.black,
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _OnboardingEntrance(
              duration: const Duration(milliseconds: 500),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: HeroTheme(
                  light: controlTokens,
                  dark: controlTokens,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _OnboardingNavigationButton(close: false),
                      _OnboardingNavigationButton(close: true),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: _OnboardingEntrance(
                delay: const Duration(milliseconds: 300),
                displacement: -25,
                minimumHitOpacity: carouselHitOpacity,
                child: const _OnboardingCarousel(),
              ),
            ),
            _OnboardingEntrance(
              delay: const Duration(milliseconds: 300),
              displacement: 25,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  spacing: 8,
                  children: [
                    _PreviewText(
                      'LESSON 1',
                      layoutInDevicePixels: true,
                      style: _previewPlatformLabelStyle(
                        TextStyle(
                          color: tokens.muted,
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: .6,
                        ),
                      ),
                    ),
                    _PreviewText(
                      'Setting Up a Show',
                      layoutInDevicePixels: true,
                      textAlign: TextAlign.start,
                      style: _previewPlatformLabelStyle(
                        TextStyle(
                          color: tokens.foreground,
                          fontSize: 30,
                          height: 36 / 30,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    AndroidParagraphText(
                      "It's fast and simple, and we've got a few pointers to help you get started successfully.",
                      textAlign: TextAlign.center,
                      layoutInDevicePixels: true,
                      style: TextStyle(
                        color: tokens.foreground.withValues(alpha: .75),
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _OnboardingEntrance(
              delay: const Duration(milliseconds: 350),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: HeroSeparator(
                  variant: HeroSeparatorVariant.thick,
                  color: tokens.separator.withValues(alpha: .2),
                ),
              ),
            ),
            _OnboardingEntrance(
              delay: const Duration(milliseconds: 400),
              displacement: 25,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: HeroTheme(
                  light: nextTokens,
                  dark: nextTokens,
                  child: HeroButton(
                    feedback: HeroFeedback.scale,
                    onPressed: _sampleAction,
                    child: _PreviewText(
                      'Next',
                      layoutInDevicePixels: true,
                      style: _previewPlatformLabelStyle(
                        TextStyle(
                          fontSize: 18,
                          height: android ? 28 / 18 : null,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingEntrance extends StatefulWidget {
  const _OnboardingEntrance({
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 300),
    this.displacement = 0,
    this.minimumHitOpacity = 0,
  });

  final Widget child;
  final Duration delay, duration;
  final double displacement, minimumHitOpacity;

  @override
  State<_OnboardingEntrance> createState() => _OnboardingEntranceState();
}

class _OnboardingEntranceState extends State<_OnboardingEntrance>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 4,
    stiffness: 900,
    damping: 120,
  );
  late final _progress = AnimationController(vsync: this);
  Timer? _delayedStart;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _delayedStart?.cancel();
      _delayedStart = null;
      _progress.value = 1;
    } else if (_delayedStart == null &&
        !_progress.isAnimating &&
        _progress.value < 1) {
      if (widget.delay == Duration.zero) {
        _start();
      } else {
        _delayedStart = Timer(widget.delay, _start);
      }
    }
  }

  void _start() {
    _delayedStart = null;
    // The first animation frame after the delay starts at the initial pose.
    if (widget.displacement == 0) {
      _progress.animateTo(
        1,
        duration: widget.duration,
        curve: heroNativeEaseInOutQuad,
      );
    } else {
      _progress.animateWith(
        HeroNativeSpringSimulation(_spring, 0, 1, 0).withFrameStepLimit(),
      );
    }
  }

  @override
  void dispose() {
    _delayedStart?.cancel();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    child: widget.child,
    builder: (context, child) {
      final progress = _progress.value;
      return IgnorePointer(
        ignoring: progress == 0 || progress < widget.minimumHitOpacity,
        child: Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, widget.displacement * (1 - progress)),
            child: child,
          ),
        ),
      );
    },
  );
}

class _OnboardingNavigationButton extends StatelessWidget {
  const _OnboardingNavigationButton({required this.close});

  final bool close;

  @override
  Widget build(BuildContext context) => HeroButton(
    size: HeroSize.small,
    isIconOnly: true,
    semanticLabel: close ? 'Close onboarding' : 'Back',
    feedback: HeroFeedback.scale,
    onPressed: () => Navigator.of(context).pop(),
    child: SizedBox.square(
      dimension: 24,
      child: CustomPaint(
        painter: _OnboardingNavigationIcon(
          close: close,
          color: HeroTheme.of(context).accentForeground,
        ),
      ),
    ),
  );
}

class _OnboardingNavigationIcon extends CustomPainter {
  const _OnboardingNavigationIcon({required this.close, required this.color});

  final bool close;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (close) {
      path
        ..moveTo(6, 6)
        ..lineTo(18, 18)
        ..moveTo(18, 6)
        ..lineTo(6, 18);
    } else {
      path
        ..moveTo(15, 6)
        ..lineTo(9, 12)
        ..lineTo(15, 18);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_OnboardingNavigationIcon oldDelegate) =>
      oldDelegate.close != close || oldDelegate.color != color;
}

typedef _OnboardingItem = ({
  String title,
  String category,
  String brand,
  String image,
  int liveCount,
});

class _OnboardingCarousel extends StatefulWidget {
  const _OnboardingCarousel();

  @override
  State<_OnboardingCarousel> createState() => _OnboardingCarouselState();
}

class _OnboardingPanRecognizer extends PanGestureRecognizer {
  _OnboardingPanRecognizer() : super() {
    // The marquee uses every release velocity, even after a short or slow pan.
    minFlingDistance = 0;
    minFlingVelocity = 0;
    maxFlingVelocity = double.infinity;
    onlyAcceptDragOnThreshold = true;
    velocityTrackerBuilder = (event) =>
        android && event.kind == PointerDeviceKind.touch
        ? AndroidScrollVelocityTracker(event.kind)
        : VelocityTracker.withKind(event.kind);
  }

  final _origins = <int, Offset>{};
  final _lastMoves = <int, Duration>{};
  Offset _displacement = Offset.zero;
  double _travelBeforeHandoff = 0;
  bool _movesNewestPointer = true;
  bool _stopped = false;
  Duration? endTime;
  bool android = false;
  double fallbackSlop = 10;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (android) _travelBeforeHandoff = _displacement.dx;
    _origins[event.pointer] = event.position;
    super.addAllowedPointer(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    switch (event) {
      case PointerMoveEvent():
        final origin = _origins[event.pointer];
        if (android) {
          _movesNewestPointer =
              origin != null && _origins.keys.last == event.pointer;
          if (_movesNewestPointer) _displacement += event.delta;
          _lastMoves[event.pointer] = event.timeStamp;
        } else if (origin != null) {
          _displacement = event.position - origin;
        }
      case PointerPanZoomUpdateEvent(:final pan):
        _displacement = pan;
      case PointerUpEvent():
        endTime = event.timeStamp;
        if (android && _origins.length > 1) {
          _travelBeforeHandoff = _displacement.dx;
        }
        // Android clears its velocity history after a stationary lift.
        final lastMove = _lastMoves[event.pointer];
        _stopped =
            lastMove != null &&
            event.timeStamp - lastMove > const Duration(milliseconds: 40);
      case PointerCancelEvent() || PointerPanZoomEndEvent():
        endTime = event.timeStamp;
      default:
        break;
    }
    super.handleEvent(event);
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _origins.remove(event.pointer);
      _lastMoves.remove(event.pointer);
      _stopped = false;
    }
    _movesNewestPointer = true;
    endTime = null;
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _origins.clear();
    _displacement = Offset.zero;
    _travelBeforeHandoff = 0;
    super.didStopTrackingLastPointer(pointer);
    _lastMoves.clear();
  }

  @override
  DragEndDetails? considerFling(
    VelocityEstimate estimate,
    PointerDeviceKind kind,
  ) => _stopped ? null : super.considerFling(estimate, kind);

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    final slop = deviceTouchSlop ?? fallbackSlop;
    return _displacement.distanceSquared >= slop * slop;
  }
}

class _OnboardingCarouselState extends State<_OnboardingCarousel>
    with SingleTickerProviderStateMixin {
  static const _items = <_OnboardingItem>[
    (
      title: 'My First Show',
      category: 'Sneakers',
      brand: 'AetherStep',
      image: 'sneakers-1',
      liveCount: 23,
    ),
    (
      title: 'Fashion Week Special',
      category: 'Fashion',
      brand: 'Maison Orrix',
      image: 'fashion',
      liveCount: 45,
    ),
    (
      title: 'Tech Gadgets',
      category: 'Electronics',
      brand: 'QuantaLabs',
      image: 'headphones',
      liveCount: 12,
    ),
    (
      title: 'Air Collection',
      category: 'Collectibles',
      brand: 'CurioVault',
      image: 'sneakers-2',
      liveCount: 8,
    ),
  ];
  static const _idleSpeed = 40.0;
  static const _releaseDuration = 1.0;

  late final _ticker = createTicker(_tick);
  final _offset = ValueNotifier(0.0);
  Duration? _lastFrame;
  Duration? _releaseTime;
  double _frameInterval = 1 / 60;
  double _speed = _idleSpeed;
  double _releaseSpeed = _idleSpeed;
  double _sinceRelease = _releaseDuration;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final refreshRate = View.of(context).display.refreshRate;
    _frameInterval = refreshRate.isFinite && refreshRate > 0
        ? 1 / refreshRate
        : 1 / 60;
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _ticker.stop();
      _lastFrame = null;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final previous = _lastFrame ?? elapsed;
    _lastFrame = elapsed;
    final seconds = (elapsed - previous).inMicroseconds / 1e6;
    if (seconds == 0 || _sinceRelease >= _releaseDuration) {
      _offset.value += _speed * seconds;
      return;
    }

    final releaseTime = _releaseTime;
    _releaseTime = null;
    final frameTime = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final releaseSeconds = releaseTime == null
        ? seconds
        : ((frameTime - releaseTime).inMicroseconds / 1e6).clamp(0.0, seconds);
    final frames = math.max(1, (seconds / _frameInterval).round());
    final step = seconds / frames;
    final beforeRelease = seconds - releaseSeconds;
    final first = math.min(frames - 1, (beforeRelease / step).floor());
    final previousRelease = _sinceRelease;
    var distance = 0.0;
    // Reanimated advances the offset before updating the speed for each frame.
    // Sample that same order across any display frames Flutter missed.
    for (var frame = first; frame < frames; frame++) {
      distance += _speed * step;
      final sinceRelease = math.max(0.0, (frame + 1) * step - beforeRelease);
      _sinceRelease = math.min(
        previousRelease + sinceRelease,
        _releaseDuration,
      );
      final tail = 1 - _sinceRelease / _releaseDuration;
      _speed = _idleSpeed + (_releaseSpeed - _idleSpeed) * tail * tail;
      if (_sinceRelease >= _releaseDuration) {
        distance += _idleSpeed * (frames - frame - 1) * step;
        break;
      }
    }
    _offset.value += distance;
  }

  void _hold() {
    _speed = 0;
    _sinceRelease = _releaseDuration;
    _releaseTime = null;
  }

  void _release(double speed, Duration? timeStamp) {
    _speed = speed;
    _releaseSpeed = speed;
    _sinceRelease = 0;
    _releaseTime = timeStamp;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final android = Theme.of(context).platform == TargetPlatform.android;
    return RawGestureDetector(
      key: const ValueKey('onboarding-carousel'),
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: {
        _OnboardingPanRecognizer:
            GestureRecognizerFactoryWithHandlers<_OnboardingPanRecognizer>(
              _OnboardingPanRecognizer.new,
              (pan) {
                pan
                  ..android = android
                  ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
                  ..fallbackSlop = android ? 8 : 10
                  ..dragStartBehavior = android
                      ? DragStartBehavior.start
                      : DragStartBehavior.down
                  // Keep every delta available for the newest-finger filter.
                  ..multitouchDragStrategy = android
                      ? MultitouchDragStrategy.sumAllPointers
                      : MultitouchDragStrategy.averageBoundaryPointers;
                pan.onDown = (_) => _hold();
                pan.onStart = (_) {
                  // Activation resets travel from the current finger's origin.
                  // Travel accumulated before a pointer change is reported.
                  if (android) _offset.value -= pan._travelBeforeHandoff;
                };
                pan.onUpdate = (details) {
                  if (pan._movesNewestPointer) {
                    _offset.value -= details.delta.dx;
                  }
                };
                pan.onEnd = (details) =>
                    _release(-details.velocity.pixelsPerSecond.dx, pan.endTime);
                pan.onCancel = () => _release(0, pan.endTime);
              },
            ),
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.maxWidth;
          if (viewport == 0) return const SizedBox.shrink();
          final itemWidth = viewport * .7;
          final cardWidth = itemWidth * .9;
          return Semantics(
            onScrollLeft: () => _offset.value += viewport * .8,
            onScrollRight: () => _offset.value -= viewport * .8,
            child: Flow(
              delegate: _OnboardingCardLayout(
                offset: _offset,
                itemWidth: itemWidth,
                cardSize: Size(cardWidth, cardWidth / .6),
              ),
              children: [
                for (final item in _items)
                  _OnboardingPreviewCard(key: ValueKey(item.image), item: item),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OnboardingCardLayout extends FlowDelegate {
  _OnboardingCardLayout({
    required this.offset,
    required this.itemWidth,
    required this.cardSize,
  }) : super(repaint: offset);

  final ValueListenable<double> offset;
  final double itemWidth;
  final Size cardSize;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tight(cardSize);

  @override
  void paintChildren(FlowPaintingContext context) {
    final cycle = context.childCount * itemWidth;
    final shift = (cycle - context.size.width) / 2;
    final phase = offset.value % cycle;
    final y = (context.size.height - cardSize.height) / 2;
    for (var index = 0; index < context.childCount; index++) {
      final x =
          (index * itemWidth - shift - phase).remainder(cycle) +
          shift +
          itemWidth * .05;
      context.paintChild(index, transform: Matrix4.translationValues(x, y, 0));
    }
  }

  @override
  bool shouldRelayout(_OnboardingCardLayout oldDelegate) =>
      oldDelegate.cardSize != cardSize;

  @override
  bool shouldRepaint(_OnboardingCardLayout oldDelegate) =>
      oldDelegate.offset != offset || oldDelegate.itemWidth != itemWidth;
}

class _OnboardingPreviewCard extends StatelessWidget {
  const _OnboardingPreviewCard({super.key, required this.item});

  final _OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final scaler = _previewTextScaler(context, double.infinity);
    final androidScaler = scaler is AndroidTextScaler ? scaler : null;
    final density = androidScaler?.devicePixelRatio ?? 1.0;
    final captionStyle = TextStyle(
      color: tokens.muted,
      fontSize: 16,
      height: 1.5,
    );
    final caption = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: item.category,
            style: _previewPlatformLabelStyle(
              const TextStyle(
                color: Color(0xff2b7fff),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextSpan(text: ' • ${item.brand}'),
        ],
      ),
      style: androidScaler?.roundStyle(captionStyle) ?? captionStyle,
      textScaler: androidScaler == null ? null : TextScaler.linear(density),
    );
    const imageRadius = BorderRadius.all(Radius.circular(12));
    final imageShape = ios
        ? const RoundedSuperellipseBorder(borderRadius: imageRadius)
        : const RoundedRectangleBorder(borderRadius: imageRadius);
    final image = ClipPath(
      clipper: ShapeBorderClipper(shape: imageShape),
      child: Image.asset(
        'assets/native/showcase-onboarding-${item.image}.png',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
    final card = HeroCard(
      padding: EdgeInsets.all(dark ? 17 : 16),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PreviewText(
            item.title,
            layoutInDevicePixels: true,
            style: _previewPlatformLabelStyle(
              TextStyle(
                color: tokens.foreground,
                fontSize: 18,
                height: 28 / 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (density == 1)
            caption
          else
            AndroidTextPixelLayout(density: density, child: caption),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            PositionedDirectional(
              top: 8,
              start: 8,
              child: HeroChip(
                label: 'Live • ${item.liveCount}',
                color: HeroChipColor.danger,
                decoration: BoxDecoration(
                  color: tokens.danger,
                  borderRadius: BorderRadius.circular(6),
                ),
                labelStyle: _previewPlatformLabelStyle(
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (!dark) return card;
    final radius = BorderRadius.circular(tokens.surfaceRadius);
    final side = BorderSide(color: tokens.border.withValues(alpha: .5));
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ShapeDecoration(
        shape: ios
            ? RoundedSuperellipseBorder(borderRadius: radius, side: side)
            : RoundedRectangleBorder(borderRadius: radius, side: side),
      ),
      child: card,
    );
  }
}
