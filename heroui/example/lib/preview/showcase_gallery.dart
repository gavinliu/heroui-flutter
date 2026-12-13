part of '../main.dart';

typedef _Showcase = ({
  String title,
  String description,
  String light,
  String dark,
  List<Demo> components,
  Widget content,
  bool fades,
});

const _showcases = <_Showcase>[
  (
    title: 'Super App Paywall',
    description: 'Modern subscription paywall, featuring animated bottom sheet, tab navigation, and flexible plan options.',
    light: 'super-app-paywall-light.png',
    dark: 'super-app-paywall-dark.png',
    components: [
      Demo.bottomSheet,
      Demo.tabs,
      Demo.controlField,
      Demo.button,
      Demo.chip,
    ],
    content: _SuperPaywall(),
    fades: true,
  ),
  (
    title: 'Raycast Model Select',
    description: 'AI model selector with animated blur backdrop, progressive blurs, and smooth spring transitions inspired by Raycast.',
    light: 'raycast-showcase-light.png',
    dark: 'raycast-showcase-dark.png',
    components: [Demo.select, Demo.button, Demo.avatar],
    content: _ModelSelectorShowcase(),
    fades: true,
  ),
  (
    title: 'Cooking Onboarding',
    description: 'Multi-step onboarding experience with automated popover sequences, state management, and interactive recipe features.',
    light: 'cooking-onboarding-light-1.png',
    dark: 'cooking-onboarding-dark-1.png',
    components: [Demo.popover, Demo.avatar, Demo.button, Demo.separator],
    content: _CookingShowcase(),
    fades: false,
  ),
  (
    title: 'Linear Issue',
    description: 'Interactive task management interface inspired by Linear, featuring dynamic dialogs and status updates.',
    light: 'linear-task-light.png',
    dark: 'linear-task-dark.png',
    components: [
      Demo.dialog,
      Demo.card,
      Demo.chip,
      Demo.radio,
      Demo.controlField,
      Demo.checkbox,
      Demo.button,
      Demo.avatar,
    ],
    content: _IssueShowcase(),
    fades: false,
  ),
  (
    title: 'Hero Paywall',
    description: 'Modern, animated paywall with free trial, secure checkout, and flexible plans.',
    light: 'showcase-paywall.png',
    dark: 'showcase-paywall.png',
    components: [Demo.toggleSwitch, Demo.controlField, Demo.radio, Demo.button],
    content: _HeroPaywallShowcase(),
    fades: false,
  ),
  (
    title: 'Onboarding',
    description: 'Onboarding step with marquee carousel of shadowed cards.',
    light: 'showcases-onboarding-light-1.png',
    dark: 'showcases-onboarding-dark-1.png',
    components: [Demo.button, Demo.card, Demo.separator],
    content: _MarqueeShowcase(),
    fades: false,
  ),
];

class _ShowcaseContentScope extends StatelessWidget {
  const _ShowcaseContentScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final content = _PreviewLanguage(
      language: 'en',
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    );
    final platform = Theme.of(context).platform;
    final dynamicType = !kIsWeb && platform == TargetPlatform.iOS
        ? heroIosDynamicType(context)
        : null;
    if (dynamicType == null) return content;
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(dynamicType.multiplier)),
      child: content,
    );
  }
}

class _ShowcaseBackTransition extends InheritedWidget {
  const _ShowcaseBackTransition({
    required this.navigationOffset,
    required this.contentShade,
    required super.child,
  });

  final Animation<Offset> navigationOffset;
  final Animation<double> contentShade;

  static _ShowcaseBackTransition? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShowcaseBackTransition>();

  @override
  bool updateShouldNotify(_ShowcaseBackTransition oldWidget) =>
      navigationOffset != oldWidget.navigationOffset ||
      contentShade != oldWidget.contentShade;
}

class _ShowcasePageShade extends StatelessWidget {
  const _ShowcasePageShade({required this.opacity});

  final Animation<double> opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: FadeTransition(
      opacity: opacity,
      child: const ColoredBox(color: Colors.black),
    ),
  );
}

class _ShowcaseRoute extends _PreviewBackSwipeRoute {
  _ShowcaseRoute({
    required super.builder,
    super.title,
    required this.transitionDuration,
    required this.platform,
    required this.background,
    required super.liquidGlassNavigation,
    this.slidesFromBottom = false,
  });

  @override
  final Duration transitionDuration;
  final TargetPlatform platform;
  final Color background;
  final bool slidesFromBottom;

  static const _settled = AlwaysStoppedAnimation(1.0);
  static const _idle = AlwaysStoppedAnimation(0.0);
  static final _bottomOffset = Tween(
    begin: const Offset(0, 1),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeInOut));
  static const _previousPageParallax = .3;
  static final _previousPageOffset = Tween(
    begin: Offset.zero,
    end: const Offset(-_previousPageParallax, 0),
  );
  // UIKit moves the navigation bar by a full width during the swipe.
  static final _previousNavigationOffset = Tween(
    begin: Offset.zero,
    end: const Offset(_previousPageParallax - 1, 0),
  );
  static final _previousPageShade = Tween(begin: 0.0, end: .1);

  bool get _ios => platform == TargetPlatform.iOS;
  bool get _android => platform == TargetPlatform.android;
  bool get _fades => transitionDuration != Duration.zero;
  bool get _usesLiquidGlassDetailSwipe =>
      liquidGlassNavigation && !slidesFromBottom;

  @override
  (Duration, Curve) get _backSwipeSettle => _usesLiquidGlassDetailSwipe
      ? _previewLiquidGlassSettle
      : super._backSwipeSettle;

  @override
  Color? get barrierColor => null;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _ios || (_android && _fades) ? _buildPreviousPageTransition : null;

  Widget? _buildPreviousPageTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    bool allowSnapshotting,
    Widget? child,
  ) {
    if (_android) {
      return ColoredBox(
        color: background,
        child: FadeTransition(
          opacity: ReverseAnimation(
            secondaryAnimation.drive(
              CurveTween(curve: const _PreviewAndroidAccelerateDecelerate()),
            ),
          ),
          child: child,
        ),
      );
    }
    return ColoredBox(
      color: background,
      child: ValueListenableBuilder(
        valueListenable: navigator!.userGestureInProgressNotifier,
        builder: (context, swiping, child) {
          final progress = swiping ? secondaryAnimation : _idle;
          final shade = progress.drive(_previousPageShade);
          final page = SlideTransition(
            position: progress.drive(_previousPageOffset),
            textDirection: Directionality.of(context),
            child: slidesFromBottom && child != null
                ? _ShowcaseBackTransition(
                    navigationOffset: progress.drive(_previousNavigationOffset),
                    contentShade: shade,
                    child: child,
                  )
                : child,
          );
          return slidesFromBottom
              ? page
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    page,
                    _ShowcasePageShade(opacity: shade),
                  ],
                );
        },
        child: child,
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final opacity = _fades
        ? animation.drive(
            CurveTween(
              curve: _android
                  ? const _PreviewAndroidAccelerateDecelerate()
                  : Curves.easeInOut,
            ),
          )
        : _settled;
    if (!_ios) return FadeTransition(opacity: opacity, child: child);

    final transition = ValueListenableBuilder(
      valueListenable: navigator!.userGestureInProgressNotifier,
      builder: (context, swiping, child) {
        final slide = swiping ? animation : _settled;
        final clip = swiping && _ownsBackSwipe && liquidGlassNavigation
            ? Clip.antiAlias
            : Clip.none;
        final content = slidesFromBottom
            ? ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(48)),
                clipBehavior: clip,
                child: child,
              )
            : ClipRSuperellipse(
                borderRadius: _previewSwipeCorners,
                clipBehavior: clip,
                child: child,
              );
        final page = CupertinoPageTransition(
          primaryRouteAnimation: slide,
          secondaryRouteAnimation: _idle,
          linearTransition: swiping,
          child: content,
        );
        if (slidesFromBottom) {
          return SlideTransition(
            position: (swiping ? _settled : animation).drive(_bottomOffset),
            child: page,
          );
        }
        return FadeTransition(
          opacity: swiping ? _settled : opacity,
          child: page,
        );
      },
      child: child,
    );
    return _buildBackSwipe(
      context,
      transition,
      slop: liquidGlassNavigation ? (slidesFromBottom ? 16.0 : 14.0) : null,
    );
  }
}

class _ShowcaseGallery extends StatefulWidget {
  const _ShowcaseGallery({
    required this.onShowcase,
    required this.onComponent,
    required this.liquidGlassNavigation,
  });

  final ValueChanged<_Showcase> onShowcase;
  final ValueChanged<Demo> onComponent;
  final ValueListenable<bool> liquidGlassNavigation;

  @override
  State<_ShowcaseGallery> createState() => _ShowcaseGalleryState();
}

class _ShowcasePageController extends PageController
    implements ValueListenable<double> {
  @override
  double get value => hasClients ? page ?? 0 : 0;
}

class _ShowcaseGalleryState extends State<_ShowcaseGallery> {
  final _pages = _ShowcasePageController();
  final _dragStart = _PreviewDragStart(onlyAtPageBoundary: true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Theme.of(context).platform == TargetPlatform.android) {
      // Like the native image loader, finish the blur before the entry fade.
      _HeroPaywallPhoto.warmAndroidPhoto();
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _close() {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final platform = Theme.of(context).platform;
    final android = !kIsWeb && platform == TargetPlatform.android;
    final ios = !kIsWeb && platform == TargetPlatform.iOS;
    final phone = android || ios;
    final media = MediaQuery.of(context);
    // React Native's Android text spans size the font in whole device pixels.
    final chipFontSize =
        (12 * media.devicePixelRatio).ceil() / media.devicePixelRatio;
    final chipLabelStyle = android
        ? _previewPlatformLabelStyle(
            TextStyle(fontSize: chipFontSize, height: 16 / chipFontSize),
          )
        : null;
    final screenHeight = media.size.height;
    const clamping = ClampingScrollPhysics();
    final basePhysics = android
        ? const _AndroidSnapScrollPhysics()
        : ios
        ? const _ShowcaseIosScrollPhysics(parent: clamping)
        : clamping;
    return Stack(
      fit: StackFit.expand,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _dragStart.track,
          child: PageView.builder(
            key: const ValueKey('showcase-pages'),
            controller: _pages,
            scrollDirection: Axis.vertical,
            pageSnapping: !phone,
            dragStartBehavior: phone
                ? DragStartBehavior.down
                : DragStartBehavior.start,
            scrollBehavior: phone ? const _PreviewListScrollBehavior() : null,
            physics: phone
                ? _PreviewTouchSlopPhysics(
                    dragStart: _dragStart,
                    touchSlop: ios
                        ? _previewListTouchSlop
                        : media.gestureSettings.touchSlop ?? 8,
                    discardMove: android,
                    parent: basePhysics,
                  )
                : basePhysics,
            itemCount: _showcases.length,
            itemBuilder: (context, index) {
              final item = _showcases[index];
              final asset = dark ? item.dark : item.light;
              final image = AssetImage('assets/native/$asset');
              final backdrop = AssetImage(
                'assets/native/showcase-backdrop-$asset',
              );
              final backdropOpacity = Animation<double>.fromValueListenable(
                _pages,
                transformer: (page) {
                  final distance = (page - index).abs().clamp(0.0, 1.0);
                  return (dark ? .15 : .30) * (reduceMotion ? 1 : 1 - distance);
                },
              );
              return AnimatedBuilder(
                animation: _pages,
                child: SafeArea(
                  top: false,
                  bottom: false,
                  minimum: const EdgeInsets.all(32),
                  // The native iOS gallery centers cards taller than a page.
                  child: OverflowBox(
                    minWidth: 0,
                    minHeight: 0,
                    maxHeight: ios ? double.infinity : null,
                    child: SingleChildScrollView(
                      primary: false,
                      physics: const NeverScrollableScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            style: ButtonStyle(
                              minimumSize: const WidgetStatePropertyAll(
                                Size.zero,
                              ),
                              padding: const WidgetStatePropertyAll(
                                EdgeInsets.zero,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.standard,
                              splashFactory: NoSplash.splashFactory,
                              overlayColor: WidgetStateProperty.resolveWith(
                                (states) => states.contains(WidgetState.pressed)
                                    ? Colors.transparent
                                    : null,
                              ),
                            ),
                            onPressed: () => widget.onShowcase(item),
                            child: _PreviewText(
                              item.title,
                              style: _previewPlatformLabelStyle(
                                TextStyle(
                                  fontSize: 24,
                                  height: 28 / 24,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0,
                                  color: tokens.foreground,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Semantics(
                            button: true,
                            label: _previewOptionalText(
                              context,
                              'Open ${item.title}',
                            ),
                            child: GestureDetector(
                              onTap: () => widget.onShowcase(item),
                              child: FractionallySizedBox(
                                widthFactor: .62,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight:
                                        MediaQuery.sizeOf(context).height * .57,
                                  ),
                                  child: AspectRatio(
                                    aspectRatio: .5,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                          color: tokens.border,
                                        ),
                                        boxShadow: [
                                          if (!dark)
                                            const BoxShadow(
                                              color: Color(0x15000000),
                                              blurRadius: 28,
                                              offset: Offset(0, 10),
                                            ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(24),
                                        child: _ShowcaseCover(image: image),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          FractionallySizedBox(
                            widthFactor: .82,
                            child: Column(
                              spacing: 20,
                              children: [
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final demo in item.components)
                                      HeroChip(
                                        label: _previewText(
                                          context,
                                          demo.title,
                                        ),
                                        size: HeroSize.small,
                                        variant: HeroChipVariant.secondary,
                                        labelStyle: chipLabelStyle,
                                        onPressed: () =>
                                            widget.onComponent(demo),
                                      ),
                                  ],
                                ),
                                _PreviewText(
                                  item.description,
                                  textAlign: TextAlign.center,
                                  style: _previewPlatformLabelStyle(
                                    TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      height: 1.5,
                                      color: tokens.foreground.withValues(
                                        alpha: .60,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                builder: (context, child) {
                  final delta = (_pages.value - index).clamp(-1.0, 1.0);
                  final visibility = reduceMotion ? 1.0 : 1.0 - delta.abs();
                  final pageHeight =
                      _pages.hasClients && _pages.position.hasViewportDimension
                      ? _pages.position.viewportDimension
                      : screenHeight;
                  final outgoingTravel = reduceMotion
                      ? 0.0
                      : math.max(delta, 0.0) * pageHeight;
                  final backdropScale = reduceMotion
                      ? 1.0
                      : 1.0 - 4 * math.min(delta, 0.0);
                  final backdropImage = android
                      // Expo Image blurs the bitmap before compositing it.
                      ? Image(
                          image: backdrop,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          filterQuality: FilterQuality.low,
                          opacity: backdropOpacity,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        )
                      : Opacity(
                          opacity: backdropOpacity.value,
                          child: ClipRect(
                            child: ImageFiltered(
                              imageFilter: ui.ImageFilter.blur(
                                sigmaX: 60,
                                sigmaY: 60,
                              ),
                              child: Image(
                                image: image,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        );
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Transform.translate(
                        offset: Offset(0, outgoingTravel),
                        child: Transform.scale(
                          scale: backdropScale,
                          child: backdropImage,
                        ),
                      ),
                      Opacity(
                        opacity: visibility,
                        child: Transform.translate(
                          offset: Offset(0, ios ? outgoingTravel : 0),
                          child: Transform.scale(
                            scale: reduceMotion
                                ? 1.0
                                : delta < 0
                                ? 1.0 - delta * .2
                                : 1.0 - delta * .5,
                            child: child,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: widget.liquidGlassNavigation,
          builder: (_, available, _) {
            final glass = ios && available;
            return PositionedDirectional(
              end: glass ? 16 : 0,
              top: media.viewPadding.top + (glass ? 12 : 0),
              child: glass
                  ? _ShowcaseGlassClose(color: tokens.muted, onPressed: _close)
                  : _ShowcaseClose(tokens: tokens, onPressed: _close),
            );
          },
        ),
        PositionedDirectional(
          top: screenHeight * .5,
          end: 12,
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _pages,
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 6,
                  children: [
                    for (var i = 0; i < _showcases.length; i++)
                      _ShowcasePageLine(
                        distance: (_pages.value - i).abs(),
                        color: tokens.foreground,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShowcaseCover extends StatefulWidget {
  const _ShowcaseCover({required this.image});

  final AssetImage image;

  @override
  State<_ShowcaseCover> createState() => _ShowcaseCoverState();
}

class _ShowcaseCoverState extends State<_ShowcaseCover>
    with SingleTickerProviderStateMixin {
  static final _iosCurve = CurveTween(curve: Curves.easeInOut);
  static final _androidCurve = CurveTween(
    curve: const _PreviewAndroidAccelerateDecelerate(),
  );

  late final _fade = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 200),
  )..addStatusListener(_finishFade);
  late final _listener = ImageStreamListener(_showImage, onError: _showError);
  ImageStream? _stream;
  ImageInfo? _current;
  ImageInfo? _outgoing;
  bool _failed = false;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _fade.value = 1;
    _resolveImage();
  }

  @override
  void didUpdateWidget(_ShowcaseCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) _resolveImage();
  }

  void _resolveImage() {
    final stream = widget.image.resolve(createLocalImageConfiguration(context));
    if (_stream?.key == stream.key) return;
    _stream?.removeListener(_listener);
    _stream = stream;
    stream.addListener(_listener);
  }

  void _showImage(ImageInfo image, bool _) {
    if (_current?.isCloneOf(image) ?? false) {
      image.dispose();
      return;
    }
    var start = 0.0;
    final previous = _outgoing;
    setState(() {
      _failed = false;
      _outgoing = _current;
      if (previous != null && previous.isCloneOf(image)) {
        // Both curves are symmetric, so complementary progress preserves the
        // image opacities when the appearance changes again mid-fade.
        start = 1 - _fade.value;
        _current = previous;
        image.dispose();
      } else {
        previous?.dispose();
        _current = image;
      }
    });
    // Present the first bundled bitmap as soon as it is available. The slide
    // already animates the card into view when entering or paging the gallery.
    if (_reduceMotion || _outgoing == null) {
      _fade.value = 1;
    } else {
      _fade.forward(from: start);
    }
  }

  void _showError(Object error, StackTrace? stack) {
    if (_current == null) setState(() => _failed = true);
  }

  void _finishFade(AnimationStatus status) {
    if (status != AnimationStatus.completed || _outgoing == null) return;
    setState(() {
      _outgoing!.dispose();
      _outgoing = null;
    });
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _current?.dispose();
    _outgoing?.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return ColoredBox(
        color: HeroTheme.of(context).surfaceSecondary,
        child: const Icon(Icons.phone_iphone_outlined, size: 48),
      );
    }
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    final opacity = _fade.drive(android ? _androidCurve : _iosCurve);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_outgoing case final image?)
          _bitmap(image, android ? ReverseAnimation(opacity) : null),
        if (_current case final image?) _bitmap(image, opacity),
      ],
    );
  }

  Widget _bitmap(ImageInfo image, Animation<double>? opacity) => RawImage(
    image: image.image,
    debugImageLabel: image.debugLabel,
    scale: image.scale,
    opacity: opacity,
    fit: BoxFit.cover,
  );
}

class _ShowcaseClose extends StatelessWidget {
  const _ShowcaseClose({required this.tokens, required this.onPressed});

  final HeroTokens tokens;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Close showcases',
    child: IconButton(
      onPressed: onPressed,
      style: const ButtonStyle(
        fixedSize: WidgetStatePropertyAll(Size.square(64)),
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStatePropertyAll(Colors.transparent),
      ),
      icon: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.foreground.withValues(alpha: .1),
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Icon(_controlClose, size: 20, color: tokens.muted),
        ),
      ),
    ),
  );
}

class _ShowcaseGlassClose extends StatefulWidget {
  const _ShowcaseGlassClose({required this.color, required this.onPressed});

  final Color color;
  final VoidCallback onPressed;

  @override
  State<_ShowcaseGlassClose> createState() => _ShowcaseGlassCloseState();
}

class _ShowcaseGlassCloseState extends State<_ShowcaseGlassClose> {
  static const _viewType = 'dev.heroui.example/showcase_glass_close';
  MethodChannel? _channel;

  void _setColor() {
    _channel?.invokeMethod<void>('setColor', widget.color.toARGB32());
  }

  @override
  void didUpdateWidget(_ShowcaseGlassClose oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color) _setColor();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Close showcases',
    button: true,
    onTap: widget.onPressed,
    child: FocusableActionDetector(
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onPressed();
            return null;
          },
        ),
      },
      child: SizedBox.square(
        dimension: 40,
        child: UiKitView(
          viewType: _viewType,
          creationParams: widget.color.toARGB32(),
          creationParamsCodec: const StandardMessageCodec(),
          gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
            Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
          },
          onPlatformViewCreated: (id) {
            if (!mounted) return;
            final channel = MethodChannel('$_viewType/$id');
            _channel = channel;
            channel.setMethodCallHandler((call) async {
              if (mounted && call.method == 'close') widget.onPressed();
            });
            _setColor();
          },
        ),
      ),
    ),
  );
}

class _ShowcasePageLine extends StatelessWidget {
  const _ShowcasePageLine({required this.distance, required this.color});

  final double distance;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final first = distance.clamp(0.0, 1.0);
    final second = (distance - 1).clamp(0.0, 1.0);
    return SizedBox(
      width: 24 - 7.2 * first - 4.8 * second,
      height: 2,
      child: ColoredBox(
        color: color.withValues(alpha: 1 - .5 * first - .3 * second),
      ),
    );
  }
}

const _showcaseChevronLeft = IconData(0xf12f, fontFamily: 'PreviewFeather');
