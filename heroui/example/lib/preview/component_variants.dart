part of '../main.dart';

typedef _UsageVariant = ({String label, Widget content});

class _VariantPreview extends StatefulWidget {
  const _VariantPreview({
    super.key,
    required this.variants,
    required this.reduceTransparency,
    this.contentAlignment = AlignmentDirectional.center,
    this.scrollEnabled = true,
  });

  final List<_UsageVariant> variants;
  final AlignmentGeometry contentAlignment;
  final bool scrollEnabled;
  final bool reduceTransparency;

  @override
  State<_VariantPreview> createState() => _VariantPreviewState();
}

class _VariantPreviewState extends State<_VariantPreview>
    with WidgetsBindingObserver {
  final _ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  final _pages = PageController();
  late final _dragStart = _PreviewDragStart(onlyAtPageBoundary: true);
  final _selected = ValueNotifier<int>(0);
  PageRoute<int>? _pickerRoute;

  bool get _pickerOpen => _pickerRoute != null;

  double get _visualPage {
    final page = _pages.hasClients ? _pages.page : null;
    if (page == null) return _selected.value.toDouble();
    final position = _pages.position;
    if (!_ios || !position.outOfRange || position.viewportDimension <= 0) {
      return page;
    }
    final edge = position.pixels.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    return page + (position.pixels - edge) / position.viewportDimension;
  }

  @override
  void initState() {
    super.initState();
    if (_ios) WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    if (_ios) WidgetsBinding.instance.removeObserver(this);
    _selected.dispose();
    _pages.dispose();
    super.dispose();
  }

  @override
  void handleStatusBarTap() {
    if (!widget.scrollEnabled ||
        !_pages.hasClients ||
        (ModalRoute.isCurrentOf(context) != true &&
            _pickerRoute?.isCurrent != true)) {
      return;
    }

    final page = _pages.page;
    if (page == null || page <= 0) return;
    const settleDistance = .002;
    if (page <= settleDistance || MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(0);
      return;
    }

    // UIKit's return follows the same decay from adjacent and distant pages.
    const timeConstantMs = 100;
    final decay = math.log(page / settleDistance);
    unawaited(
      _pages.animateToPage(
        0,
        duration: Duration(milliseconds: (decay * timeConstantMs).ceil()),
        curve: _VariantReturnCurve(decay),
      ),
    );
  }

  Future<void> _showVariants(BuildContext context) async {
    if (_pickerOpen) return;
    _lightImpact();
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final theme = Theme.of(context);
    final editor = FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<EditableText>();
    final keepEditorFocus =
        !kIsWeb &&
        theme.platform == TargetPlatform.android &&
        editor != null &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
    final direction = Directionality.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final labels = [
      for (final variant in widget.variants)
        _previewText(context, variant.label),
    ];
    final exitDuration = reduceMotion
        ? Duration.zero
        : theme.platform == TargetPlatform.iOS
        ? _variantPickerBackdropTiming
        : _variantPickerContentExit;
    final route = _VariantPickerRoute(
      // Android can dismiss the keyboard and leave its editor focused.
      // Restoring that focus after the picker would reopen the keyboard.
      requestFocus: !keepEditorFocus,
      transitionDuration: reduceMotion ? Duration.zero : _variantPickerEntry,
      reverseTransitionDuration: exitDuration,
      pageBuilder: (context, animation, _) => Directionality(
        textDirection: direction,
        child: Theme(
          data: theme,
          child: ValueListenableBuilder<int>(
            valueListenable: _selected,
            builder: (_, selected, _) => _VariantPicker(
              animation: animation,
              labels: labels,
              selected: selected,
              tokens: tokens,
              dark: dark,
              reduceMotion: reduceMotion,
              exitDuration: exitDuration,
            ),
          ),
        ),
      ),
    );
    setState(() => _pickerRoute = route);
    final selected = await Navigator.of(
      context,
      rootNavigator: true,
    ).push(route);
    if (!mounted) return;
    setState(() => _pickerRoute = null);
    if (selected != null && _pages.hasClients) {
      if (keepEditorFocus && selected != _selected.value) {
        editor.focusNode.unfocus();
      }
      _pages.jumpToPage(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final safe = MediaQuery.viewPaddingOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final blurPages = _ios && !widget.reduceTransparency;
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final media = MediaQuery.of(context);
    final touchPaging = (_ios || android) && widget.scrollEnabled;
    final iosTouchPaging = _ios && touchPaging;
    final hasVariantChoice = widget.variants.length > 1;
    final triggerOpacity = hasVariantChoice ? 1.0 : .5;
    final pager = PageView.builder(
      key: const ValueKey('variant-pages'),
      controller: _pages,
      scrollDirection: Axis.vertical,
      pageSnapping: !_ios && !android,
      dragStartBehavior: touchPaging
          ? DragStartBehavior.down
          : DragStartBehavior.start,
      scrollBehavior: _ios || android
          ? const _PreviewListScrollBehavior()
          : null,
      physics: widget.scrollEnabled
          ? touchPaging
                ? _PreviewTouchSlopPhysics(
                    dragStart: _dragStart,
                    touchSlop: android
                        ? media.gestureSettings.touchSlop ?? 8
                        : _previewListTouchSlop,
                    discardMove: android,
                    parent: android
                        ? const _AndroidSnapScrollPhysics(
                            // Native checks release speed after interception.
                            minFlingDistance: -double.minPositive,
                            idleSnapDelay: Duration(milliseconds: 20),
                          )
                        : const _IosVariantPagePhysics(),
                  )
                : const PageScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      onPageChanged: (index) {
        if (_selected.value == index) return;
        _lightImpact();
        _selected.value = index;
      },
      itemCount: widget.variants.length,
      itemBuilder: (context, index) {
        final content = _VariantContent(
          alignment: widget.contentAlignment,
          child: widget.variants[index].content,
        );
        return AnimatedBuilder(
          animation: _pages,
          child: iosTouchPaging
              ? MediaQuery(data: media, child: content)
              : content,
          builder: (_, child) {
            final distance = _visualPage - index;
            final halfway = (distance.abs() * 2).clamp(0.0, 1.0);
            return TickerMode(
              enabled: distance.abs() < 1,
              child: Transform.scale(
                scale: 1 - .1 * halfway,
                child: blurPages
                    ? child
                    : Opacity(opacity: 1 - halfway, child: child),
              ),
            );
          },
        );
      },
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (touchPaging) _dragStart.track(notification);
            if (notification is ScrollUpdateNotification &&
                notification.depth == 0 &&
                notification.scrollDelta != 0 &&
                HeroToastHost.hasVisibleToastOf(context)) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) HeroToastHost.maybeOf(context)?.dismissAll();
              });
            }
            return false;
          },
          child: iosTouchPaging
              ? MediaQuery(
                  data: media.copyWith(
                    gestureSettings: const DeviceGestureSettings(
                      touchSlop: _previewListTouchSlop,
                    ),
                  ),
                  child: pager,
                )
              : pager,
        ),
        if (blurPages && widget.variants.length > 1)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _pages,
              builder: (_, _) {
                final page = _pages.hasClients ? _pages.page ?? 0 : 0.0;
                final interpolated = 1 - (1 - (page - page.floor()) * 2).abs();
                return interpolated == 0
                    ? const SizedBox.shrink()
                    : HeroGlassView(
                        intensity: 30 * interpolated,
                        tint: dark
                            ? HeroGlassTint.systemUltraThinMaterialDark
                            : HeroGlassTint.systemUltraThinMaterialLight,
                      );
              },
            ),
          ),
        PositionedDirectional(
          start: 24,
          end: 88,
          bottom: safe.bottom + 34,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _pages,
              builder: (context, _) {
                final page = _visualPage;
                return MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.2,
                  child: Column(
                    key: const ValueKey('variant-indicator'),
                    spacing: 4,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (index, variant) in widget.variants.indexed)
                        _VariantPageMarker(
                          distance: (index - page).abs(),
                          label: _previewText(context, variant.label),
                          color: tokens.foreground,
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        PositionedDirectional(
          end: 12,
          bottom: safe.bottom + 12,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: reduceMotion ? triggerOpacity : 0,
              end: _pickerOpen ? 0 : triggerOpacity,
            ),
            duration: Duration(milliseconds: reduceMotion ? 0 : 200),
            curve: _variantButtonTiming,
            builder: (_, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: _VariantButton(
              tooltip: 'Show variants',
              background: tokens.accent,
              foreground: tokens.accentForeground,
              onPressed: hasVariantChoice && !_pickerOpen
                  ? () => _showVariants(context)
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _VariantReturnCurve extends Curve {
  const _VariantReturnCurve(this.decay);

  final double decay;

  @override
  double transformInternal(double t) =>
      (1 - math.exp(-decay * t)) / (1 - math.exp(-decay));
}

class _IosVariantPagePhysics extends _PreviewListScrollPhysics {
  const _IosVariantPagePhysics({super.parent});

  static const _projectionSeconds =
      _iosFastDecelerationRate / (1000 * (1 - _iosFastDecelerationRate));
  static final _variantEdgeSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 144,
    ratio: 1,
  );
  static final _variantFlingSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 169,
    ratio: 1,
  );

  @override
  _IosVariantPagePhysics applyTo(ScrollPhysics? ancestor) =>
      _IosVariantPagePhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get _heldEdgeSpring => _variantEdgeSpring;

  @override
  Simulation _createEdgeReturn(
    ScrollMetrics position,
    double edge,
    double velocity,
  ) {
    final stretch = position.pixels - edge;
    final tolerance = toleranceFor(position);
    if (velocity.abs() < tolerance.velocity || velocity.sign != stretch.sign) {
      return super._createEdgeReturn(position, edge, velocity);
    }

    // At an edge, the fast paging spring pulls inward in proportion to the
    // stretch. A fast release from a short pull can still move briefly outward.
    return ScrollSpringSimulation(
      _variantFlingSpring,
      position.pixels,
      edge,
      velocity - 11.5 * stretch,
      tolerance: tolerance,
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final start = position.pixels;
    final viewport = position.viewportDimension;
    if (viewport == 0 || position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }

    // React Native rounds the projected offset in the direction of the fling.
    final projectedPage = (start + velocity * _projectionSeconds) / viewport;
    final page = velocity > 0
        ? projectedPage.ceil()
        : velocity < 0
        ? projectedPage.floor()
        : projectedPage.round();
    final target = (page * viewport).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == start) return null;
    return _IosIntervalSnapSimulation(
      start,
      target,
      tolerance: toleranceFor(position),
    );
  }
}

class _PreviewVariantLabel extends StatelessWidget {
  const _PreviewVariantLabel(this.label, {required this.style, this.overflow});

  final String label;
  final TextStyle style;
  final TextOverflow? overflow;

  static final _firstLetter = RegExp(r'\p{L}', unicode: true);
  static final _latin = RegExp(r'[A-Za-z]');

  @override
  Widget build(BuildContext context) {
    final letter = _firstLetter.stringMatch(label);
    final direction = letter != null && _latin.hasMatch(letter)
        ? TextDirection.ltr
        : Directionality.of(context);
    return Text(
      label,
      style: style,
      textDirection: direction,
      textAlign: Directionality.of(context) == TextDirection.rtl
          ? TextAlign.right
          : TextAlign.left,
      overflow: overflow,
      maxLines: overflow == null ? null : 1,
    );
  }
}

class _VariantContent extends StatefulWidget {
  const _VariantContent({required this.child, required this.alignment});

  final Widget child;
  final AlignmentGeometry alignment;

  @override
  State<_VariantContent> createState() => _VariantContentState();
}

class _VariantContentState extends State<_VariantContent>
    with AutomaticKeepAliveClientMixin<_VariantContent> {
  // Native keeps the rendered variants mounted within the component list.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final safe = MediaQuery.viewPaddingOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep samples centered in the viewport. On a short window, reserve
        // extra room for the header and preview controls and let tall samples scroll.
        final margin = _variantMargin(safe);
        final top = widget.alignment == AlignmentDirectional.topCenter
            ? MediaQuery.paddingOf(context).top + 20
            : margin;
        final viewportHeight = (constraints.maxHeight - margin - top).clamp(
          0.0,
          constraints.maxHeight,
        );
        final sample = widget.child;
        // Keep the top of a fixed-height Native sample in place when its
        // contents grow. Let the scroll view lay out the full overflow.
        final content = sample is PreferredSizeWidget
            ? Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(
                    top: math.max(
                      0,
                      (viewportHeight - sample.preferredSize.height) / 2,
                    ),
                  ),
                  child: sample,
                ),
              )
            : Align(alignment: widget.alignment, child: sample);
        return NotificationListener<ScrollUpdateNotification>(
          onNotification: (notification) {
            final focus = FocusScope.of(context);
            if (notification.depth == 0 &&
                notification.dragDetails != null &&
                focus.hasFocus &&
                !focus.hasPrimaryFocus) {
              FocusManager.instance.primaryFocus?.unfocus();
            }
            return false;
          },
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.only(top: top, bottom: margin),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: viewportHeight),
              child: content,
            ),
          ),
        );
      },
    );
  }
}

double _variantMargin(EdgeInsets safe) =>
    60 + (safe.top > safe.bottom ? safe.top : safe.bottom);

class _PreviewStateToggle extends StatelessWidget {
  const _PreviewStateToggle({
    required this.label,
    required this.description,
    required this.value,
    required this.onChanged,
    required this.child,
  });

  final String label, description;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final margin = _variantMargin(safe);
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final top = (MediaQuery.paddingOf(context).top + 20 - margin).clamp(
      0.0,
      double.infinity,
    );
    final bottom = (safe.bottom + (ios ? 110 : 150) - margin).clamp(
      0.0,
      double.infinity,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        height: (size.height - 2 * margin).clamp(
          top + bottom + 200,
          double.infinity,
        ),
        child: Padding(
          padding: EdgeInsets.only(top: top, bottom: bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: child),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: _withMaxFontSizeMultiplier(
                  context,
                  1.2,
                  HeroControlField(
                    label: _previewText(context, label),
                    description: _previewText(context, description),
                    value: value,
                    onChanged: onChanged,
                    padding: EdgeInsets.zero,
                    minimumHeight: 0,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const HeroSeparator(),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewStateField extends StatelessWidget {
  const _PreviewStateField({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      primary: false,
      padding: EdgeInsets.only(
        top: (constraints.maxWidth * .55).clamp(
          0.0,
          (constraints.maxHeight - 180).clamp(0.0, double.infinity),
        ),
      ),
      child: child,
    ),
  );
}

class _PreviewBlur extends StatelessWidget {
  const _PreviewBlur({required this.sigma});

  final double sigma;

  @override
  Widget build(BuildContext context) => BackdropFilter(
    filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    child: const SizedBox.expand(),
  );
}

class _VariantPageMarker extends StatelessWidget {
  const _VariantPageMarker({
    required this.distance,
    required this.label,
    required this.color,
  });

  final double distance;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final near = distance.clamp(0.0, 1.0);
    final far = (distance - 1).clamp(0.0, 1.0);
    final scale = 2 - .6 * near - .4 * far;
    final leading = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return SizedBox(
      height: 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ColoredBox(
              color: color.withValues(alpha: 1 - .5 * near - .3 * far),
              child: SizedBox(width: 12 * scale, height: 2),
            ),
          ),
          if (distance < .5)
            PositionedDirectional(
              start: 32,
              end: 0,
              top: 0,
              bottom: 0,
              child: OverflowBox(
                alignment: AlignmentDirectional.centerStart,
                minHeight: 0,
                maxHeight: double.infinity,
                child: Transform.translate(
                  offset: Offset(leading * scale, 0),
                  child: Opacity(
                    opacity: 1 - 2 * distance,
                    child: _PreviewVariantLabel(
                      label,
                      style: TextStyle(
                        fontSize: 18,
                        height: 28 / 18,
                        color: color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const _variantPickerEntry = Duration(milliseconds: 250);
const _variantPickerContentExit = Duration(milliseconds: 150);
const _variantPickerBackdropTiming = Duration(milliseconds: 200);
// Reanimated Easing.out(Easing.ease).
const _variantButtonTiming = Cubic(0, 0, .58, 1);
const _variantListIcon = IconData(0xf0ca, fontFamily: 'PreviewSolidGlyphs');
const _variantCloseIcon = IconData(0xf24a, fontFamily: 'PreviewIonicons');

class _VariantPickerRoute extends PageRouteBuilder<int> {
  _VariantPickerRoute({
    required super.pageBuilder,
    required super.requestFocus,
    required super.transitionDuration,
    required super.reverseTransitionDuration,
  }) : super(
         opaque: false,
         barrierDismissible: true,
         barrierLabel: 'Dismiss variants',
         barrierColor: Colors.transparent,
       );

  @override
  Simulation? createSimulation({required bool forward}) {
    if (forward || reverseTransitionDuration == Duration.zero) return null;
    final start = animation!.value;
    if (start == 0) return null;
    // A layout exit keeps its duration even when it interrupts the entrance.
    return _PreviewLinearExitSimulation(start, reverseTransitionDuration);
  }
}

class _PreviewLinearExitSimulation extends Simulation {
  _PreviewLinearExitSimulation(this._start, Duration duration)
    : _seconds = duration.inMicroseconds / Duration.microsecondsPerSecond;

  final double _start;
  final double _seconds;

  @override
  double x(double time) => _start * (1 - time / _seconds).clamp(0.0, 1.0);

  @override
  double dx(double time) => isDone(time) ? 0 : -_start / _seconds;

  @override
  bool isDone(double time) => time >= _seconds;
}

class _VariantPicker extends StatefulWidget {
  const _VariantPicker({
    required this.animation,
    required this.labels,
    required this.selected,
    required this.tokens,
    required this.dark,
    required this.reduceMotion,
    required this.exitDuration,
  });

  final Animation<double> animation;
  final List<String> labels;
  final int selected;
  final HeroTokens tokens;
  final bool dark, reduceMotion;
  final Duration exitDuration;

  @override
  State<_VariantPicker> createState() => _VariantPickerState();
}

class _VariantPickerState extends State<_VariantPicker>
    with SingleTickerProviderStateMixin {
  static const _listSpring = SpringDescription(
    mass: 4,
    stiffness: 1000,
    damping: 80,
  );
  static const _initialSlide = 100.0;
  late final _listOffset = AnimationController.unbounded(
    vsync: this,
    value: widget.reduceMotion ? 0 : _initialSlide,
  );
  // The light UIKit blur increases saturation and mixes in white.
  static const _lightBackdropTint = ui.ColorFilter.matrix(<double>[
    1.117716,
    -.243168,
    -.024548,
    0,
    38.25,
    -.072284,
    .946832,
    -.024548,
    0,
    38.25,
    -.072284,
    -.243168,
    1.165452,
    0,
    38.25,
    0,
    0,
    0,
    1,
    0,
  ]);

  double _exitFrom = 1;

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onAnimationStatus);
    if (!widget.reduceMotion) {
      // The list owns its entrance while the panel and backdrop fade out.
      _listOffset.animateWith(
        HeroNativeSpringSimulation(
          _listSpring,
          _initialSlide,
          0,
          0,
        ).withFrameStepLimit(),
      );
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.reverse) _exitFrom = widget.animation.value;
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onAnimationStatus);
    _listOffset.dispose();
    super.dispose();
  }

  void _close([int? index]) {
    if (widget.animation.status != AnimationStatus.reverse) {
      Navigator.of(context).pop(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context);
    final height = MediaQuery.sizeOf(context).height;
    final platform = Theme.of(context).platform;
    final ios = platform == TargetPlatform.iOS;
    final nativeBackdrop =
        ios && !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final tokens = widget.tokens;
    final scrollPhysics = kIsWeb
        ? null
        : switch (platform) {
            TargetPlatform.iOS => const _PreviewListScrollPhysics(
              minFlingVelocity: 200,
            ),
            TargetPlatform.android => _PreviewAndroidListScrollPhysics(
              touchSlop: MediaQuery.gestureSettingsOf(context).touchSlop ?? 8,
            ),
            _ => null,
          };
    // The options portal starts 100 points below the quarter-window spacer.
    final optionStart = safe.top + (height - safe.bottom) * .25 + 100;
    final list = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: ListView(
        primary: scrollPhysics == null ? null : true,
        dragStartBehavior: scrollPhysics == null
            ? DragStartBehavior.start
            : DragStartBehavior.down,
        physics: scrollPhysics,
        padding: EdgeInsets.fromLTRB(16, 0, 16, safe.bottom + 80),
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: SizedBox(height: optionStart),
          ),
          for (final (index, label) in widget.labels.indexed)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _VariantChoice(
                  label: label,
                  selected: widget.selected == index,
                  tokens: tokens,
                  onPressed: () => _close(index),
                ),
              ),
            ),
        ],
      ),
    );
    final options = scrollPhysics == null
        ? list
        : _PreviewListScrollScope(
            child: ScrollConfiguration(
              behavior: _PreviewListScrollBehavior(
                iosTouchTracker: (event) =>
                    _VariantPickerVelocityTracker(event.kind),
              ),
              child: ios
                  ? MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        gestureSettings: const DeviceGestureSettings(
                          touchSlop: _previewListTouchSlop,
                        ),
                      ),
                      child: list,
                    )
                  : list,
            ),
          );

    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: widget.animation,
        child: AnimatedBuilder(
          animation: _listOffset,
          child: options,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, _listOffset.value),
            child: child,
          ),
        ),
        builder: (context, child) {
          final value = widget.animation.value;
          final closing = widget.animation.status == AnimationStatus.reverse;
          final openingMs =
              (closing ? _exitFrom : value) *
              _variantPickerEntry.inMilliseconds;
          final closingMs = closing && _exitFrom > 0
              ? (1 - value / _exitFrom) * widget.exitDuration.inMilliseconds
              : 0.0;
          final fade =
              (1 - closingMs / _variantPickerContentExit.inMilliseconds).clamp(
                0.0,
                1.0,
              );
          final backdropIn =
              (openingMs / _variantPickerBackdropTiming.inMilliseconds).clamp(
                0.0,
                1.0,
              );
          final backdropOut = widget.exitDuration == Duration.zero
              ? 0.0
              : (closingMs / widget.exitDuration.inMilliseconds).clamp(
                  0.0,
                  1.0,
                );
          final backdrop = widget.reduceMotion
              ? 1.0
              : heroNativeEaseInOutQuad.transform(backdropIn) *
                    (1 - heroNativeEaseInOutQuad.transform(backdropOut));
          final content = widget.reduceMotion
              ? 1.0
              : _variantButtonTiming.transform(
                  (openingMs / 200).clamp(0.0, 1.0),
                );
          // The closing portal retains the last icon and scale until its fade ends.
          final button = widget.reduceMotion
              ? 1.0
              : _variantButtonTiming.transform(
                  (openingMs / 250).clamp(0.0, 1.0),
                );

          return Stack(
            fit: StackFit.expand,
            children: [
              if (nativeBackdrop)
                HeroGlassView(
                  key: const ValueKey('variant-picker-backdrop'),
                  intensity: backdrop * (widget.dark ? 75 : 50),
                  tint: widget.dark ? HeroGlassTint.dark : HeroGlassTint.light,
                )
              else
                Opacity(
                  key: const ValueKey('variant-picker-backdrop'),
                  opacity: backdrop,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (ios && !widget.dark)
                        BackdropFilter(
                          filter: ui.ImageFilter.compose(
                            outer: _lightBackdropTint,
                            inner: ui.ImageFilter.blur(
                              sigmaX: 14.67 * backdrop,
                              sigmaY: 14.67 * backdrop,
                            ),
                          ),
                          child: const SizedBox.expand(),
                        )
                      else ...[
                        if (ios) _PreviewBlur(sigma: 20 * backdrop),
                        ColoredBox(
                          color: ios
                              ? tokens.surface.withValues(alpha: .86)
                              : tokens.background,
                        ),
                      ],
                    ],
                  ),
                ),
              IgnorePointer(
                ignoring: closing,
                child: Opacity(
                  key: const ValueKey('variant-picker-panel'),
                  opacity: content * fade * fade,
                  child: Transform.scale(
                    scale: .96 + .04 * content,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        child!,
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: safe.top + 100,
                          child: _VariantEdgeFade(
                            color: tokens.surface,
                            top: true,
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          height: safe.bottom + 100,
                          child: _VariantEdgeFade(
                            color: tokens.surface,
                            top: false,
                          ),
                        ),
                        PositionedDirectional(
                          end: 12,
                          bottom: safe.bottom + 12,
                          child: _VariantButton(
                            tooltip: 'Close variants',
                            background: tokens.accent,
                            foreground: tokens.accentForeground,
                            closeProgress: button,
                            onPressed: () {
                              _lightImpact();
                              _close();
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _VariantPickerVelocityTracker extends _PreviewHeldVelocityTracker {
  _VariantPickerVelocityTracker(super.kind);

  static const _sampleWindow = Duration(microseconds: 83333);
  final _samples = <(Duration, Offset)>[];

  @override
  void addPosition(Duration time, Offset position) {
    super.addPosition(time, position);
    _samples.add((time, position));
    final windowStart = time - _sampleWindow;
    while (_samples.length > 2 && _samples[1].$1 <= windowStart) {
      _samples.removeAt(0);
    }
  }

  @override
  VelocityEstimate getVelocityEstimate() {
    final estimate = super.getVelocityEstimate();
    if (_samples.length < 2) return estimate;
    final (endTime, endPosition) = _samples.last;
    final (firstTime, firstPosition) = _samples.first;
    final windowStart = endTime - _sampleWindow;
    if (firstTime > windowStart) return estimate;

    // iOS may coalesce motion unevenly before a hold. Estimate the release
    // over a consistent interval so one short final delta cannot drop a flick.
    final (nextTime, nextPosition) = _samples[1];
    final fraction =
        (windowStart - firstTime).inMicroseconds /
        (nextTime - firstTime).inMicroseconds;
    final startPosition = Offset.lerp(firstPosition, nextPosition, fraction)!;
    return VelocityEstimate(
      pixelsPerSecond:
          (endPosition - startPosition) *
          (Duration.microsecondsPerSecond / _sampleWindow.inMicroseconds),
      confidence: estimate.confidence,
      duration: estimate.duration,
      offset: estimate.offset,
    );
  }
}

class _VariantEdgeFade extends StatelessWidget {
  const _VariantEdgeFade({required this.color, required this.top});

  final Color color;
  final bool top;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: top ? Alignment.topCenter : Alignment.bottomCenter,
          end: top ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    ),
  );
}

class _VariantChoice extends StatelessWidget {
  const _VariantChoice({
    required this.label,
    required this.selected,
    required this.tokens,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final HeroTokens tokens;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(16));
    final platform = Theme.of(context).platform;
    final android = platform == TargetPlatform.android;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    const lineHeight = 28 / 18;
    final scaledSize = MediaQuery.textScalerOf(context).scale(18);
    final scaledLine = scaledSize * lineHeight * pixelRatio;
    final height = android && scaledLine > 0
        ? scaledLine.ceil() / pixelRatio / scaledSize
        : lineHeight;
    return HeroPressableFeedback(
      onPressed: onPressed,
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(tokens.foreground),
        backgroundColor: WidgetStatePropertyAll(
          selected ? tokens.surface : Colors.transparent,
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
        ),
        minimumSize: const WidgetStatePropertyAll(Size.zero),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: WidgetStatePropertyAll(
          platform == TargetPlatform.iOS
              ? const RoundedSuperellipseBorder(borderRadius: radius)
              : const RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      child: Semantics(
        selected: selected,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Flexible(
              child: _PreviewVariantLabel(
                label,
                style: TextStyle(
                  fontSize: 18,
                  height: height,
                  fontWeight: android ? FontWeight.w400 : FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (selected)
              SizedBox.square(
                dimension: 20,
                child: CustomPaint(
                  painter: _VariantCheckPainter(tokens.accentSoftForeground),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VariantCheckPainter extends CustomPainter {
  const _VariantCheckPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final check = Path()
      ..moveTo(5, 10)
      ..lineTo(8.4, 13.4)
      ..lineTo(15.4, 5.3);
    canvas.drawPath(
      check,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_VariantCheckPainter oldDelegate) =>
      color != oldDelegate.color;
}

class _VariantButton extends StatelessWidget {
  const _VariantButton({
    required this.tooltip,
    required this.background,
    required this.foreground,
    required this.onPressed,
    this.closeProgress,
  });

  final String tooltip;
  final Color background;
  final Color foreground;
  final VoidCallback? onPressed;
  final double? closeProgress;

  @override
  Widget build(BuildContext context) {
    final progress = closeProgress;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 56,
      style: ButtonStyle(
        fixedSize: const WidgetStatePropertyAll(Size.square(80)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? background.withValues(alpha: .14)
              : Colors.transparent,
        ),
      ),
      icon: Transform.scale(
        scale: progress ?? 1,
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: background),
          child: SizedBox.square(
            dimension: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: 1 - (progress ?? 0),
                  child: Transform.rotate(
                    angle: (progress ?? 0) * 2 * math.pi,
                    child: Icon(_variantListIcon, size: 20, color: foreground),
                  ),
                ),
                if (progress != null)
                  Opacity(
                    opacity: progress,
                    child: Transform.rotate(
                      angle: -progress * 2 * math.pi,
                      child: Icon(
                        _variantCloseIcon,
                        size: 24,
                        color: foreground,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
