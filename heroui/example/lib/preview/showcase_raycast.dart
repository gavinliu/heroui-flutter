part of '../main.dart';

const _raycastSearch = IconData(0xf1d0, fontFamily: 'PreviewFeather');
const _raycastPlus = IconData(0xf1c0, fontFamily: 'PreviewFeather');
const _raycastExpand = IconData(0xf238, fontFamily: 'PreviewIonicons');
const _raycastAttach = IconData(0xf0c6, fontFamily: 'PreviewSolidGlyphs');

const _raycastModels = [
  ('Raycast AI', '⚡'),
  ('ChatGPT', '🤖'),
  ('Claude', '🎭'),
  ('Gemini', '✨'),
  ('Perplexity', '🔍'),
  ('DeepSeek', '🌊'),
  ('Llama', '🦙'),
  ('Grok', '🚀'),
  ('Mistral', '🌬️'),
  ('Moonshot AI', '🌙'),
  ('Qwen', '🎯'),
];

OutlinedBorder _raycastShape(
  BuildContext context,
  double radius, {
  BorderSide side = BorderSide.none,
}) {
  final corners = BorderRadius.circular(radius);
  return Theme.of(context).platform == TargetPlatform.iOS
      ? RoundedSuperellipseBorder(borderRadius: corners, side: side)
      : RoundedRectangleBorder(borderRadius: corners, side: side);
}

class _ModelSelectorShowcase extends StatefulWidget {
  const _ModelSelectorShowcase();

  @override
  State<_ModelSelectorShowcase> createState() => _ModelSelectorShowcaseState();
}

class _ModelSelectorShowcaseState extends State<_ModelSelectorShowcase> {
  int _model = 0;
  bool _presetsOpen = false;

  Future<void> _chooseModel() async {
    if (_presetsOpen) return;
    final navigator = Navigator.of(context);
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    if (Theme.of(context).platform == TargetPlatform.iOS) _lightImpact();
    setState(() => _presetsOpen = true);
    final result = await navigator.push(
      _RaycastPresetRoute(
        selected: _model,
        themes: themes,
        reduceMotion: MediaQuery.disableAnimationsOf(context),
      ),
    );
    if (!mounted) return;
    setState(() {
      _model = result ?? _model;
      _presetsOpen = false;
    });
  }

  Future<void> _comingSoon() async {
    const heading = 'Coming soon!';
    if (await _showNativeSystemAlert(heading) || !mounted) return;
    const title = Text(heading);
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: title,
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: title,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final (name, emoji) = _raycastModels[_model];
    final panel = (dark ? const Color(0xff171717) : const Color(0xffd4d4d4))
        .withValues(alpha: .5);
    final panelBorder = dark
        ? const Color(0xff525252)
        : const Color(0xffa3a3a3);
    final searchShape = _raycastShape(context, 14);
    final voiceShape = _raycastShape(context, 16);
    final body = TextStyle(
      color: tokens.muted,
      fontSize: 18,
      height: 28 / 18,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 80,
                  child: _RaycastAction(
                    label: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    child: Icon(
                      _showcaseChevronLeft,
                      size: 32,
                      color: tokens.foreground.withValues(alpha: .8),
                    ),
                  ),
                ),
                Expanded(
                  child: _RaycastAction(
                    label: 'Search Raycast',
                    onPressed: _lightImpact,
                    shape: searchShape,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: panel,
                        shape: searchShape,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          spacing: 8,
                          children: [
                            Icon(_raycastSearch, size: 18, color: tokens.muted),
                            Flexible(
                              child: Text('Search Raycast', style: body),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(
                  width: 80,
                  child: _RaycastAction(
                    onPressed: _lightImpact,
                    child: HeroAvatar(
                      dimension: 32,
                      semanticLabel: 'Junior',
                      initials: 'JG',
                      fallbackStyle: TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                      image: AssetImage('assets/native/junior-avatar.jpg'),
                    ),
                  ),
                ),
              ],
            ),
            const Expanded(child: _RaycastFavorites()),
            DecoratedBox(
              decoration: ShapeDecoration(
                color: panel,
                shape: _raycastShape(
                  context,
                  tokens.surfaceRadius,
                  side: BorderSide(color: panelBorder.withValues(alpha: .1)),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: Column(
                  spacing: 28,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Semantics(
                              label: '$emoji  $name',
                              expanded: _presetsOpen,
                              excludeSemantics: true,
                              button: true,
                              onTap: _chooseModel,
                              child: HeroPressableFeedback(
                                onPressed: _chooseModel,
                                pressColor: tokens.neutralHover.withValues(
                                  alpha: .3,
                                ),
                                style: ButtonStyle(
                                  padding: const WidgetStatePropertyAll(
                                    EdgeInsets.symmetric(horizontal: 17),
                                  ),
                                  minimumSize: const WidgetStatePropertyAll(
                                    Size(0, 44),
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  visualDensity: VisualDensity.standard,
                                  side: WidgetStatePropertyAll(
                                    BorderSide(
                                      color: panelBorder.withValues(alpha: .25),
                                    ),
                                  ),
                                  shape: WidgetStatePropertyAll(
                                    _raycastShape(context, 22),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 6,
                                  children: [
                                    Text(
                                      emoji,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        height: 20 / 14,
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        name,
                                        style: _previewPlatformLabelStyle(
                                          TextStyle(
                                            color: tokens.foreground,
                                            fontSize: 14,
                                            height: 20 / 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          _RaycastAction(
                            onPressed: _comingSoon,
                            child: Row(
                              spacing: 6,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Auto',
                                  style: body.copyWith(
                                    color: dark
                                        ? const Color(0xffd4d4d4)
                                        : const Color(0xff262626),
                                  ),
                                ),
                                Icon(
                                  _raycastExpand,
                                  size: 16,
                                  color: tokens.muted,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      spacing: 12,
                      children: [
                        _RaycastAction(
                          label: 'Attach',
                          onPressed: _lightImpact,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Icon(
                              _raycastAttach,
                              size: 20,
                              color: tokens.foreground.withValues(alpha: .8),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _RaycastAction(
                            onPressed: _lightImpact,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text('Ask $name...', style: body),
                            ),
                          ),
                        ),
                        _RaycastAction(
                          label: 'Voice',
                          onPressed: _lightImpact,
                          shape: voiceShape,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: dark ? const Color(0x80404040) : panel,
                              shape: voiceShape.copyWith(
                                side: BorderSide(
                                  color: panelBorder.withValues(alpha: .3),
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 29,
                                vertical: 17,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 4,
                                children: [
                                  for (final height in const [
                                    6.0,
                                    16.0,
                                    12.0,
                                    4.0,
                                  ])
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: tokens.foreground,
                                        borderRadius: BorderRadius.circular(1),
                                      ),
                                      child: SizedBox(width: 2, height: height),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RaycastFavorites extends StatelessWidget {
  const _RaycastFavorites();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final muted = tokens.muted;
    final favoriteShape = _raycastShape(context, tokens.surfaceRadius * 2 / 3);
    final blockRadius = tokens.surfaceRadius / 2;
    Widget placeholder(
      double width,
      double height,
      double radius, {
      double alpha = .2,
    }) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: muted.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 64, 12, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      for (final color in const [
                        0xff4d0218,
                        0xff7e2a0c,
                        0xff312c85,
                        0xff00598a,
                      ])
                        Expanded(
                          child: Column(
                            spacing: 12,
                            children: [
                              DecoratedBox(
                                decoration: ShapeDecoration(
                                  color: Color(color),
                                  shape: favoriteShape,
                                ),
                                child: const SizedBox.square(dimension: 56),
                              ),
                              placeholder(32, 8, 4),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  placeholder(width, 32, blockRadius, alpha: .05),
                  const SizedBox(height: 4),
                  placeholder(width, 32, blockRadius, alpha: .05),
                  const SizedBox(height: 40),
                  placeholder(width * .75, 12, 6),
                  const SizedBox(height: 8),
                  placeholder(width * .5, 12, 6),
                  const SizedBox(height: 16),
                  placeholder(128, 32, blockRadius),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RaycastAction extends StatelessWidget {
  const _RaycastAction({
    required this.onPressed,
    required this.child,
    this.label,
    this.shape,
  });

  final String? label;
  final OutlinedBorder? shape;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => HeroPressableFeedback(
    feedback: HeroFeedback.none,
    onPressed: onPressed,
    semanticLabel: label,
    style: ButtonStyle(
      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
      minimumSize: const WidgetStatePropertyAll(Size.zero),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      shape: switch (shape) {
        final outline? => WidgetStatePropertyAll(outline),
        null => null,
      },
    ),
    child: child,
  );
}

class _RaycastPresetRoute extends PopupRoute<int> {
  _RaycastPresetRoute({
    required this.selected,
    required this.themes,
    required this.reduceMotion,
  });

  final int selected;
  final CapturedThemes themes;
  final bool reduceMotion;

  static const _entryFadeDuration = Duration(milliseconds: 200);
  static const _exitDuration = Duration(milliseconds: 150);
  Duration? _entranceElapsedAtExit;

  Duration get _entranceElapsed {
    final progress = animation!.value;
    final atExit = _entranceElapsedAtExit;
    return atExit == null
        ? _entryFadeDuration * progress
        : atExit + _exitDuration * (1 - progress);
  }

  double get _entryFadeProgress =>
      (_entranceElapsed.inMicroseconds / _entryFadeDuration.inMicroseconds)
          .clamp(0.0, 1.0);

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => 'Close presets';

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : _entryFadeDuration;

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : _exitDuration;

  @override
  Simulation? createSimulation({required bool forward}) {
    if (forward || reduceMotion) {
      return super.createSimulation(forward: forward);
    }
    // The exit fade starts at full opacity. The entering scale and list
    // spring continue from the instant the portal starts closing.
    _entranceElapsedAtExit = _entranceElapsed;
    return _RaycastPresetExitSimulation(_exitDuration);
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => themes.wrap(_ShowcaseContentScope(child: _RaycastPresets(route: this)));
}

class _RaycastPresetExitSimulation extends Simulation {
  _RaycastPresetExitSimulation(Duration duration)
    : _seconds = duration.inMicroseconds / Duration.microsecondsPerSecond;

  final double _seconds;

  @override
  double x(double time) => (1 - time / _seconds).clamp(0.0, 1.0);

  @override
  double dx(double time) => isDone(time) ? 0 : -1 / _seconds;

  @override
  bool isDone(double time) => time > _seconds;
}

class _RaycastPresets extends StatefulWidget {
  const _RaycastPresets({required this.route});

  final _RaycastPresetRoute route;

  @override
  State<_RaycastPresets> createState() => _RaycastPresetsState();
}

class _RaycastReleaseVelocityTracker extends _PreviewHeldVelocityTracker {
  _RaycastReleaseVelocityTracker(super.kind);

  static const _sampleInterval = Duration(microseconds: 16667);
  final _samples = <({Duration time, Offset position})>[];

  @override
  void addPosition(Duration time, Offset position) {
    super.addPosition(time, position);
    _samples.add((time: time, position: position));
    final windowStart = time - _sampleInterval * 3;
    while (_samples.length > 4 && _samples[1].time <= windowStart) {
      _samples.removeAt(0);
    }
  }

  @override
  VelocityEstimate getVelocityEstimate() {
    final estimate = super.getVelocityEstimate();
    if (_samples.length < 4) return estimate;
    final endTime = _samples.last.time;
    if (endTime - _samples[_samples.length - 4].time <=
        const Duration(milliseconds: 60)) {
      return estimate;
    }

    // Coalesced events can include several frames of braking in one sample.
    // Feed evenly spaced positions to the iOS estimator in that case.
    final tracker = IOSScrollViewFlingVelocityTracker(kind);
    var index = 0;
    for (var remaining = 3; remaining >= 0; remaining--) {
      final time = endTime - _sampleInterval * remaining;
      while (index < _samples.length - 2 && _samples[index + 1].time <= time) {
        index++;
      }
      final start = _samples[index];
      final end = _samples[index + 1];
      final elapsed = (end.time - start.time).inMicroseconds;
      final fraction = elapsed == 0
          ? 1.0
          : ((time - start.time).inMicroseconds / elapsed).clamp(0.0, 1.0);
      tracker.addPosition(
        time,
        Offset.lerp(start.position, end.position, fraction)!,
      );
    }
    return VelocityEstimate(
      pixelsPerSecond: tracker.getVelocityEstimate().pixelsPerSecond,
      confidence: estimate.confidence,
      duration: estimate.duration,
      offset: estimate.offset,
    );
  }
}

class _RaycastPresetsState extends State<_RaycastPresets>
    with TickerProviderStateMixin {
  static const _swipeSpring = SpringDescription(
    mass: 4,
    stiffness: 900,
    damping: 120,
  );
  static const _entrySpring = SpringDescription(
    mass: 4,
    stiffness: 1000,
    damping: 70,
  );
  static const _listStartOffset = 100.0;

  late final _listOffset = AnimationController.unbounded(
    vsync: this,
    value: widget.route.reduceMotion ? 0 : _listStartOffset,
  );
  late final _pull = AnimationController.unbounded(vsync: this);
  final _iosListController = _PreviewListScrollController();
  double? _dismissOffset;
  Timer? _swipeDismissal;

  @override
  void initState() {
    super.initState();
    if (!widget.route.reduceMotion) {
      _listOffset.animateWith(
        HeroNativeSpringSimulation(
          _entrySpring,
          _listStartOffset,
          0,
          0,
        ).withFrameStepLimit(),
      );
    }
  }

  void _close([int? result]) {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop(result);
    }
  }

  void _finishHeaderDrag(double height, {bool dismissible = true}) {
    final dismiss = dismissible && _pull.value > height * .1;
    _dismissOffset = dismiss ? _pull.value : null;
    _pull.animateWith(
      HeroNativeSpringSimulation(
        _swipeSpring,
        _pull.value,
        dismiss ? height : 0,
        0,
      ).withFrameStepLimit(),
    );
    if (dismiss) {
      _swipeDismissal = Timer(const Duration(milliseconds: 300), () {
        _pull.value = height;
        _close();
      });
    }
  }

  ({double offset, double scale, double opacity}) _pullAppearance(
    double height,
  ) {
    final progress = (_pull.value / height).clamp(0.0, 1.0);
    final start = _dismissOffset;
    if (start == null) {
      return (
        offset: _pull.value < 0 ? _pull.value * 50 / height : _pull.value,
        scale: 1 - .05 * progress,
        opacity: 1,
      );
    }

    // The dialog moves a short distance past the release point, then
    // contracts and fades near that point while the backdrop clears.
    final startProgress = (start / height).clamp(0.0, 1.0);
    final released = (progress - startProgress).clamp(0.0, 1.0);
    final remaining = 1 - startProgress;
    final offset = released <= .1
        ? start + 50 * (released / .1)
        : start + 50 - 200 * ((released - .1) / (remaining - .1));
    return (
      offset: offset,
      scale: ui.lerpDouble(
        1 - .05 * startProgress,
        .75,
        remaining == 0 ? 1 : released / remaining,
      )!,
      opacity: 1 - ((progress - .5) / .25).clamp(0.0, 1.0),
    );
  }

  @override
  void dispose() {
    _swipeDismissal?.cancel();
    _listOffset.dispose();
    _pull.dispose();
    _iosListController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final media = MediaQuery.of(context);
    final insets = media.viewPadding;
    final height = media.size.height;
    const gutter = 20.0;
    final viewport = (Offset.zero & media.size).deflate(gutter);
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    final density = media.devicePixelRatio;
    double alignEdge(double point) => (point * density).round() / density;
    final listBounds = android
        ? Rect.fromLTRB(
            alignEdge(viewport.left),
            alignEdge(viewport.top),
            alignEdge(viewport.right),
            alignEdge(viewport.bottom),
          )
        : viewport;
    final listMedia = ios
        ? media.copyWith(
            gestureSettings: const DeviceGestureSettings(
              touchSlop: _previewListTouchSlop,
            ),
          )
        : media;
    final listBehavior = ios
        ? _PreviewListScrollBehavior(
            iosTouchTracker: (event) =>
                _RaycastReleaseVelocityTracker(event.kind),
          )
        : ScrollConfiguration.of(context);
    final route = widget.route;
    final motion = route.animation!;
    final reduceMotion = route.reduceMotion;
    final titleStyle = TextStyle(
      color: tokens.foreground,
      fontSize: 18,
      height: 28 / 18,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
    );
    final presetStyle = titleStyle.copyWith(
      fontSize: 20,
      height: 28 / 20,
      fontWeight: dark ? FontWeight.w700 : FontWeight.w600,
    );

    final models = MediaQuery(
      data: listMedia,
      child: ScrollConfiguration(
        behavior: listBehavior.copyWith(scrollbars: false, overscroll: false),
        child: LayoutBuilder(
          builder: (_, constraints) => ListView.separated(
            key: const ValueKey('raycast-preset-list'),
            controller: ios ? _iosListController : null,
            dragStartBehavior: ios
                ? DragStartBehavior.down
                : DragStartBehavior.start,
            physics: ios
                ? const _PreviewListScrollPhysics(minFlingVelocity: 250)
                : const ClampingScrollPhysics(),
            padding: EdgeInsets.only(bottom: insets.bottom + 80),
            itemCount: _raycastModels.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, position) {
              if (position == 0) {
                // The Native close part retains a square aspect ratio in the list.
                return _RaycastAction(
                  label: 'Close',
                  onPressed: _close,
                  child: SizedBox(height: constraints.maxWidth),
                );
              }
              final index = position - 1;
              return _RaycastPresetItem(
                index: index,
                selected: route.selected == index,
                onPressed: () => _close(index),
              );
            },
          ),
        ),
      ),
    );

    final viewportContent = Stack(
      children: [
        Positioned.fromRect(
          rect: listBounds,
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _listOffset,
              builder: (_, child) => Transform.translate(
                offset: Offset(0, _listOffset.value),
                child: child,
              ),
              child: models,
            ),
          ),
        ),
        _RaycastEdgeFade(
          top: true,
          height: insets.top + 100,
          surface: tokens.surface,
        ),
        _RaycastEdgeFade(
          top: false,
          height: insets.bottom + 100,
          surface: tokens.surface,
        ),
        Positioned(
          top: insets.top + 8,
          left: 32,
          right: 32,
          child: RawGestureDetector(
            behavior: HitTestBehavior.translucent,
            gestures: {
              if (!reduceMotion)
                VerticalDragGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      VerticalDragGestureRecognizer
                    >(VerticalDragGestureRecognizer.new, (recognizer) {
                      recognizer.gestureSettings = android
                          ? DeviceGestureSettings(
                              touchSlop: media.gestureSettings.touchSlop ?? 8,
                            )
                          : media.gestureSettings;
                      // Android's native pan starts at the activation point.
                      recognizer.onlyAcceptDragOnThreshold = android;
                      recognizer.dragStartBehavior = android
                          ? DragStartBehavior.start
                          : DragStartBehavior.down;
                      recognizer.onStart = (_) => _pull.stop();
                      recognizer.onUpdate = (event) {
                        _pull.value = (_pull.value + event.delta.dy).clamp(
                          -height,
                          height,
                        );
                      };
                      recognizer.onEnd = (_) => _finishHeaderDrag(height);
                      recognizer.onCancel = () =>
                          _finishHeaderDrag(height, dismissible: false);
                    }),
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Row(
                    children: [
                      _RaycastAction(
                        onPressed: _lightImpact,
                        child: _raycastPresetText(
                          context,
                          'Edit',
                          _previewPlatformLabelStyle(titleStyle) ?? titleStyle,
                        ),
                      ),
                      const Spacer(),
                      _RaycastAction(
                        label: 'Add preset',
                        onPressed: _lightImpact,
                        child: Icon(
                          _raycastPlus,
                          size: 20,
                          color: tokens.foreground,
                        ),
                      ),
                    ],
                  ),
                  _RaycastAction(
                    onPressed: _lightImpact,
                    child: _raycastPresetText(
                      context,
                      'Presets',
                      _previewPlatformLabelStyle(presetStyle) ?? presetStyle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([motion, _pull]),
            builder: (_, child) {
              final closing = motion.status == AnimationStatus.reverse;
              final remaining = 1 - (_pull.value / height).clamp(0.0, 1.0);
              if (ios) {
                // The Native portal removes its backdrop as the presets exit.
                if (closing || remaining == 0) return const SizedBox.expand();
                return HeroGlassView(
                  key: const ValueKey('raycast-preset-backdrop'),
                  tint: dark ? HeroGlassTint.dark : HeroGlassTint.light,
                  intensity: (dark ? 75 : 50) * remaining,
                );
              }
              final t = reduceMotion
                  ? 1.0
                  : closing
                  ? motion.value
                  : route._entryFadeProgress;
              return ColoredBox(
                key: const ValueKey('raycast-preset-backdrop'),
                color: tokens.background.withValues(
                  alpha: heroNativeEaseInOutQuad.transform(t) * remaining,
                ),
              );
            },
          ),
          GestureDetector(behavior: HitTestBehavior.opaque, onTap: _close),
          AnimatedBuilder(
            animation: Listenable.merge([motion, _pull]),
            child: viewportContent,
            builder: (_, child) {
              final closing = motion.status == AnimationStatus.reverse;
              final entry = reduceMotion
                  ? 1.0
                  : Curves.easeOut.transform(route._entryFadeProgress);
              // Native retains one outer FadeOut after the portal unmounts.
              final exit = motion.value * motion.value;
              final pull = _pullAppearance(height);
              return IgnorePointer(
                ignoring: closing || _swipeDismissal != null,
                child: Opacity(
                  opacity: (closing ? exit : entry) * pull.opacity,
                  child: Transform.translate(
                    offset: Offset(0, pull.offset),
                    child: Transform.scale(
                      scale: (.96 + .04 * entry) * pull.scale,
                      child: child,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RaycastEdgeFade extends StatelessWidget {
  const _RaycastEdgeFade({
    required this.top,
    required this.height,
    required this.surface,
  });

  final bool top;
  final double height;
  final Color surface;

  @override
  Widget build(BuildContext context) => Positioned(
    top: top ? 0 : null,
    bottom: top ? null : 0,
    left: 0,
    right: 0,
    child: IgnorePointer(
      child: SizedBox(
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [surface, surface.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    ),
  );
}

class _RaycastPresetItem extends StatelessWidget {
  const _RaycastPresetItem({
    required this.index,
    required this.selected,
    required this.onPressed,
  });

  final int index;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    final (name, emoji) = _raycastModels[index];
    final highlight = dark ? const Color(0x66262626) : const Color(0x66a3a3a3);
    final radius = tokens.surfaceRadius * 2 / 3;
    final shape = _raycastShape(context, radius);
    final labelStyle = TextStyle(
      fontSize: 18,
      height: 28 / 18,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: tokens.foreground,
    );
    final emojiLabel = _raycastPresetText(
      context,
      emoji,
      const TextStyle(fontSize: 24, height: 32 / 24),
    );
    return Semantics(
      label: name,
      selected: selected,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      onTap: onPressed,
      excludeSemantics: true,
      child: _RaycastAction(
        onPressed: onPressed,
        shape: shape,
        child: Stack(
          children: [
            if (selected)
              Positioned.fill(
                child: ios
                    ? ClipRSuperellipse(
                        borderRadius: BorderRadius.circular(radius),
                        // A second UIKit view interferes with compositing the
                        // list over the full-screen UIKit backdrop.
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                          child: ColoredBox(
                            color: dark
                                ? const Color(0x09ffffff)
                                : const Color(0x10000000),
                          ),
                        ),
                      )
                    : DecoratedBox(
                        decoration: ShapeDecoration(
                          color: highlight,
                          shape: shape,
                        ),
                      ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
              child: Row(
                children: [
                  if (android)
                    emojiLabel
                  else
                    SizedBox(width: ios ? 26 : 30, child: emojiLabel),
                  const SizedBox(width: 24),
                  Expanded(
                    child: _raycastPresetText(
                      context,
                      name,
                      _previewPlatformLabelStyle(labelStyle) ?? labelStyle,
                    ),
                  ),
                  if (selected)
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dark ? tokens.foreground : tokens.muted,
                      ),
                      child: Icon(
                        _checkboxCheck,
                        size: 10,
                        color: tokens.background,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _raycastPresetText(BuildContext context, String text, TextStyle style) {
  if (kIsWeb || Theme.of(context).platform != TargetPlatform.android) {
    return _measuredSampleText(context, text, style);
  }

  final media = MediaQuery.of(context);
  final density = media.devicePixelRatio;
  final scaler = AndroidTextScaler(media.textScaler, density);
  final scaledStyle = scaler.roundStyle(style);
  final fontPixels = (scaledStyle.fontSize! * density).round();
  final linePixels =
      (scaler.unrounded.scale(style.fontSize! * style.height!) * density)
          .ceil();
  // Android's line-height span rounds Roboto's font metrics, then puts an
  // odd pixel of half-leading above the baseline.
  const unitsPerEm = 2048;
  final ascent = (fontPixels * 1900 / unitsPerEm).round();
  final descent = (fontPixels * 500 / unitsPerEm).round();
  final baseline = ascent + ((linePixels - ascent - descent) / 2).ceil();

  return LayoutBuilder(
    builder: (context, constraints) {
      final paragraph = TextPainter(
        text: TextSpan(text: text, style: scaledStyle),
        textDirection: Directionality.of(context),
      )..layout(minWidth: constraints.minWidth, maxWidth: constraints.maxWidth);
      final width = (paragraph.width * density).ceil() / density;
      final height =
          linePixels * paragraph.computeLineMetrics().length / density;
      paragraph.dispose();
      return SizedBox(
        width: width,
        height: height,
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Baseline(
            baseline: baseline / density,
            baselineType: TextBaseline.alphabetic,
            child: Text(
              text,
              style: scaledStyle,
              textScaler: TextScaler.noScaling,
            ),
          ),
        ),
      );
    },
  );
}
