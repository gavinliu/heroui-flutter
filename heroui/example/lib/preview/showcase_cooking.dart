part of '../main.dart';

const _cookingShare = IconData(0xf1d4, fontFamily: 'PreviewFeather');
const _cookingSave = IconData(0xf181, fontFamily: 'PreviewFeather');
const _cookingFire = IconData(0xf485, fontFamily: 'PreviewAntDesign');
const _cookingPlus = IconData(0xf21a, fontFamily: 'PreviewEntypo');
const _cookingAsk = IconData(0xf58e, fontFamily: 'PreviewIonicons');
const _cookingChevron = IconData(0xf130, fontFamily: 'PreviewFeather');
const _cookingOrange = Color(0xffffb86a);

const _cookingSteps = [
  ('Share', _cookingShare, 'Share your recipes with friends and family'),
  ('Save', _cookingSave, 'Save your favorite recipes to your collection'),
  ('Cook', _cookingFire, 'Start cooking with step-by-step instructions'),
  ('Plan', _cookingPlus, 'Create and organize your meal plans'),
  (
    'Ask',
    _cookingAsk,
    'Chat with AI to get recipe suggestions and cooking tips',
  ),
];

class _CookingShowcase extends StatefulWidget {
  const _CookingShowcase();

  @override
  State<_CookingShowcase> createState() => _CookingShowcaseState();
}

class _CookingShowcaseState extends State<_CookingShowcase>
    with TickerProviderStateMixin {
  static const _firstTipDelay = Duration(seconds: 1);
  static const _nextTipDelay = Duration(milliseconds: 500);
  static const _tipHoldAfterPop = Duration(milliseconds: 175);

  final _viewport = GlobalKey();
  final _anchors = List.generate(_cookingSteps.length, (_) => GlobalKey());
  late final _page = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final _scrim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final _scrimOpacity = _scrim.drive(
    CurveTween(curve: heroNativeEaseInOutQuad),
  );
  Timer? _pageTimer, _scrimTimer, _stepTimer;
  int _step = 0;
  ({OverlayEntry entry, GlobalKey<_CookingTipLayerState> key})? _tip;
  ModalRoute<dynamic>? _route;
  bool _routePopped = false;
  bool _reduceMotion = false;
  late TargetPlatform _platform;

  bool get _guiding => _step < _cookingSteps.length;
  bool get _dismissTipOnBack =>
      _platform == TargetPlatform.android && _tip != null;

  @override
  void initState() {
    super.initState();
    _pageTimer = Timer(const Duration(milliseconds: 300), () {
      if (!_reduceMotion) _page.forward();
    });
    _scrimTimer = Timer(_firstTipDelay, () {
      if (_guiding && !_routePopped) {
        if (_reduceMotion) {
          _scrim.value = 1;
        } else {
          _scrim.forward();
        }
      }
    });
    _scheduleTip(_firstTipDelay);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _platform = Theme.of(context).platform;
    if (_reduceMotion) _page.value = 1;
    final route = ModalRoute.of(context);
    if (route != _route) {
      _route = route;
      _routePopped = false;
      route?.popped.then((_) {
        if (!mounted || route != _route) return;
        _routePopped = true;
        _stepTimer?.cancel();
        _tip?.key.currentState?.stopInteraction();
      });
    }
    if (_tip case final tip?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _tip != tip || _routePopped) return;
        final anchor = _measureAnchor(_step);
        if (anchor != null) tip.key.currentState?.moveAnchor(anchor);
      });
    }
  }

  Rect? _measureAnchor(int step) {
    final target = _anchors[step].currentContext?.findRenderObject();
    final viewport = _viewport.currentContext?.findRenderObject();
    if (target is! RenderBox || viewport is! RenderBox || !target.hasSize) {
      return null;
    }
    // The detail fills the window. Use its layout coordinates so its paint
    // translation during an interactive pop never moves the tip.
    final start = target.localToGlobal(Offset.zero, ancestor: viewport);
    return start & target.size;
  }

  void _scheduleTip(Duration delay) {
    final step = _step;
    _stepTimer = Timer(delay, () {
      if (!mounted || _routePopped || !_guiding || _step != step) return;
      final anchor = _measureAnchor(step);
      if (anchor == null) return;
      _showTip(step, anchor);
    });
  }

  void _showTip(int step, Rect anchor) {
    final overlay = Overlay.of(context, rootOverlay: true);
    final key = GlobalKey<_CookingTipLayerState>();
    final tokens = HeroTheme.of(context);
    final mode = HeroTheme.brightnessOf(context) == Brightness.dark
        ? ThemeMode.dark
        : ThemeMode.light;
    final appearance = HeroTheme.appearanceOf(context);
    final reduceMotion = _reduceMotion;
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Directionality(
        textDirection: TextDirection.ltr,
        child: HeroTheme(
          mode: mode,
          light: tokens.copyWith(overlay: tokens.foreground),
          dark: tokens.copyWith(overlay: tokens.foreground),
          appearance: appearance,
          child: _CookingTipLayer(
            key: key,
            step: step,
            anchor: anchor,
            reduceMotion: reduceMotion,
            onDismissed: () {
              entry.remove();
              entry.dispose();
            },
          ),
        ),
      ),
    );
    overlay.insert(entry);
    setState(() => _tip = (entry: entry, key: key));
  }

  void _hideTip({bool animate = true, Duration hold = Duration.zero}) {
    final tip = _tip;
    _tip = null;
    if (tip == null) return;
    final layer = tip.key.currentState;
    if (layer != null && animate && !_reduceMotion) {
      layer.dismiss(hold);
    } else {
      tip.entry.remove();
      tip.entry.dispose();
    }
  }

  void _advance() {
    if (!_guiding) return;
    _stepTimer?.cancel();
    setState(() {
      _step++;
      _hideTip();
    });
    if (_guiding) {
      _scheduleTip(_nextTipDelay);
    } else if (_reduceMotion) {
      _scrim.value = 0;
    } else {
      // The native FadeOut starts at full opacity, even during the entrance.
      _scrim.reverse(from: 1);
    }
  }

  @override
  void dispose() {
    _pageTimer?.cancel();
    _scrimTimer?.cancel();
    _stepTimer?.cancel();
    _page.dispose();
    _scrim.dispose();
    final leaveTip = _routePopped && _platform == TargetPlatform.iOS;
    _hideTip(animate: leaveTip, hold: _tipHoldAfterPop);
    super.dispose();
  }

  Widget _action(int index) {
    final (name, icon, _) = _cookingSteps[index];
    return _CookingAction(
      key: _anchors[index],
      name: name,
      icon: icon,
      featured: index == 2,
      iconOnly: index < 2,
      iconSize: index == 4 ? 14 : 16,
      onPressed: () {
        if (!_guiding) _lightImpact();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final top = MediaQuery.viewPaddingOf(context).top;
    return PopScope<void>(
      canPop: !_dismissTipOnBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _dismissTipOnBack) setState(_hideTip);
      },
      child: FadeTransition(
        opacity: _page.drive(CurveTween(curve: heroNativeEaseInOutQuad)),
        child: Stack(
          key: _viewport,
          fit: StackFit.expand,
          children: [
            _CookingRecipe(
              scrollEnabled: !_guiding,
              actions: [
                for (var i = 2; i < _cookingSteps.length; i++) _action(i),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 300,
              child: IgnorePointer(
                child: _CookingGradient(color: tokens.background, top: true),
              ),
            ),
            AnimatedBuilder(
              animation: _scrimOpacity,
              builder: (context, child) {
                // UIKit excludes nearly transparent views from hit testing.
                final hiddenOnIos =
                    !kIsWeb &&
                    _platform == TargetPlatform.iOS &&
                    _scrimOpacity.value < .01;
                final inactive = !_guiding || hiddenOnIos;
                return IgnorePointer(
                  ignoring: inactive,
                  child: ExcludeSemantics(excluding: inactive, child: child),
                );
              },
              child: Semantics(
                label: 'Continue cooking guide',
                button: true,
                onTap: _advance,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: _advance,
                  child: FadeTransition(
                    opacity: _scrimOpacity,
                    child: const ColoredBox(color: Color(0x40000000)),
                  ),
                ),
              ),
            ),
            Positioned(
              top: top + 8,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Semantics(
                    label: 'Back',
                    button: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(),
                      child: Icon(
                        _showcaseChevronLeft,
                        size: 26,
                        color: tokens.foreground,
                      ),
                    ),
                  ),
                  Row(spacing: 8, children: [_action(0), _action(1)]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CookingTipLayer extends StatefulWidget {
  const _CookingTipLayer({
    super.key,
    required this.step,
    required this.anchor,
    required this.reduceMotion,
    required this.onDismissed,
  });

  final int step;
  final Rect anchor;
  final bool reduceMotion;
  final VoidCallback onDismissed;

  @override
  State<_CookingTipLayer> createState() => _CookingTipLayerState();
}

class _CookingTipLayerState extends State<_CookingTipLayer>
    with TickerProviderStateMixin {
  late Rect _anchor = widget.anchor;
  late final _entrance = AnimationController(
    vsync: this,
    value: widget.reduceMotion ? 1 : 0,
    duration: const Duration(milliseconds: 200),
  );
  late final _departure = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 150),
  );
  Timer? _dismissTimer;
  bool _interactive = true;

  @override
  void initState() {
    super.initState();
    if (!widget.reduceMotion) {
      // Wait until the anchored panel has completed its initial layout.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _interactive) _entrance.forward();
      });
    }
  }

  void moveAnchor(Rect anchor) {
    if (anchor != _anchor) setState(() => _anchor = anchor);
  }

  void stopInteraction() {
    if (_interactive) setState(() => _interactive = false);
  }

  void dismiss(Duration hold) {
    if (hold == Duration.zero) {
      _startExit();
    } else {
      _dismissTimer = Timer(hold, _startExit);
    }
  }

  void _startExit() {
    stopInteraction();
    // The portal exits independently of the panel's last painted entrance.
    _entrance.stop();
    _departure.reverse().then((_) {
      if (mounted) widget.onDismissed();
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _entrance.dispose();
    _departure.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final step = widget.step;
    return IgnorePointer(
      ignoring: !_interactive,
      child: ExcludeSemantics(
        excluding: !_interactive,
        child: HeroPopoverPanel(
          semanticLabel: _cookingSteps[step].$1,
          constraints: step == 4
              ? const BoxConstraints.tightFor(width: 240)
              : const BoxConstraints(),
          anchor: _anchor,
          placement: step < 2
              ? HeroPopoverPlacement.bottom
              : HeroPopoverPlacement.top,
          alignment: HeroPopoverAlignment.center,
          showArrow: true,
          outlineColor: tokens.foreground,
          animation: _entrance,
          exitAnimation: _departure,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                _cookingSteps[step].$3,
                style: _previewPlatformLabelStyle(
                  TextStyle(
                    color: tokens.background,
                    fontSize: 14,
                    height: 17 / 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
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

class _CookingGradient extends StatelessWidget {
  const _CookingGradient({required this.color, required this.top});

  final Color color;
  final bool top;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: top ? Alignment.topCenter : Alignment.bottomCenter,
        end: top ? Alignment.bottomCenter : Alignment.topCenter,
        colors: [color, color.withValues(alpha: 0)],
      ),
    ),
  );
}

class _CookingAction extends StatelessWidget {
  const _CookingAction({
    super.key,
    required this.name,
    required this.icon,
    required this.onPressed,
    this.featured = false,
    this.iconOnly = false,
    this.iconSize = 16,
    this.toolbar = false,
  });

  final String name;
  final IconData icon;
  final VoidCallback onPressed;
  final bool featured, iconOnly, toolbar;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final fill = featured
        ? _cookingOrange
        : toolbar
        ? tokens.neutral
        : tokens.surfaceTertiary;
    final foreground = featured ? Colors.black : tokens.foreground;
    final radius = BorderRadius.circular(
      toolbar
          ? tokens.surfaceRadius
          : iconOnly
          ? 12
          : 14,
    );
    final glyph = Icon(
      icon,
      size: iconSize,
      color: featured || iconOnly ? foreground : _cookingOrange,
    );
    return HeroPressableFeedback(
      semanticLabel: name,
      onPressed: onPressed,
      feedback: featured ? HeroFeedback.scale : HeroFeedback.highlight,
      pressColor: tokens.neutralHover,
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(
          iconOnly ? const Size.square(40) : const Size(0, 48),
        ),
        padding: WidgetStatePropertyAll(
          iconOnly
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 16),
        ),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: WidgetStatePropertyAll(
          ios
              ? RoundedSuperellipseBorder(borderRadius: radius)
              : RoundedRectangleBorder(borderRadius: radius),
        ),
        backgroundColor: WidgetStatePropertyAll(fill),
      ),
      child: iconOnly
          ? glyph
          : Row(
              spacing: 4,
              mainAxisSize: MainAxisSize.min,
              children: [
                glyph,
                Text(
                  name,
                  style: _previewPlatformLabelStyle(
                    TextStyle(
                      color: foreground,
                      fontSize: 18,
                      height: 28 / 18,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _CookingRecipe extends StatefulWidget {
  const _CookingRecipe({required this.scrollEnabled, required this.actions});

  final bool scrollEnabled;
  final List<Widget> actions;

  @override
  State<_CookingRecipe> createState() => _CookingRecipeState();
}

class _CookingRecipeState extends State<_CookingRecipe> {
  final _scroll = _PreviewListScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final media = MediaQuery.of(context);
    final header = media.size.height * .6;
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    final scrollBehavior = android
        ? const _PreviewListScrollBehavior()
        : ScrollConfiguration.of(context);
    final recipe = Stack(
      children: [
        AnimatedBuilder(
          animation: _scroll,
          child: RepaintBoundary(
            child: SizedBox(
              height: header,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/native/pancakes.jpg',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 200,
                    child: _CookingGradient(
                      color: tokens.background,
                      top: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
          builder: (_, child) {
            final y = _scroll.hasClients ? _scroll.offset : 0.0;
            return Opacity(
              opacity: (1 - y * 2 / header).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, y < 0 ? -y * .5 : -y * .25),
                child: Transform.scale(
                  scale: y < 0 ? 1 - y / header : 1.0,
                  child: child,
                ),
              ),
            );
          },
        ),
        ScrollConfiguration(
          behavior: scrollBehavior.copyWith(
            scrollbars: false,
            overscroll: false,
          ),
          child: SingleChildScrollView(
            key: const ValueKey('cooking-recipe-scroll'),
            controller: _scroll,
            dragStartBehavior: android
                ? DragStartBehavior.down
                : DragStartBehavior.start,
            physics: !widget.scrollEnabled
                ? const NeverScrollableScrollPhysics()
                : android
                ? _PreviewAndroidListScrollPhysics(
                    touchSlop: media.gestureSettings.touchSlop ?? 8,
                  )
                : null,
            padding: EdgeInsets.only(bottom: media.viewPadding.bottom + 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: math.max(0, header - 100)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'Blueberry Pancakes',
                    style: _previewPlatformLabelStyle(
                      TextStyle(
                        color: tokens.foreground,
                        fontSize: 36,
                        height: 40 / 36,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: _CookingAuthor(),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(spacing: 8, children: widget.actions),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: _CookingDetails(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    return android
        ? StretchingOverscrollIndicator(
            axisDirection: AxisDirection.down,
            child: recipe,
          )
        : recipe;
  }
}

class _CookingAuthor extends StatelessWidget {
  const _CookingAuthor();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return GestureDetector(
      onTap: _lightImpact,
      child: Row(
        children: [
          DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: tokens.foreground.withValues(alpha: .2),
              ),
            ),
            child: const HeroAvatar(
              dimension: 32,
              semanticLabel: 'Junior',
              initials: 'JG',
              image: AssetImage('assets/native/junior-avatar.jpg'),
              fallbackStyle: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Junior Garcia',
              style: _cookingText(tokens.foreground),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(_cookingChevron, size: 16, color: tokens.foreground),
          ),
        ],
      ),
    );
  }
}

TextStyle _cookingText(Color color, {bool emphasized = false}) =>
    _previewPlatformLabelStyle(
      TextStyle(
        color: color,
        fontSize: 16,
        height: 1.5,
        letterSpacing: 0,
        fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
      ),
    )!;

class _CookingDetails extends StatelessWidget {
  const _CookingDetails();

  static const _highlights = [
    ('Level', 'Beginner'),
    ('Cooking', '15m'),
    ('Overall', '35m'),
    ('Ready', '3:03pm'),
  ];
  static const _ingredients = [
    ('All-purpose flour', '250g'),
    ('Baking powder', '2 tsp'),
    ('Sugar', '2 tbsp'),
    ('Salt', 'to taste'),
    ('Milk', '300ml'),
    ('Eggs', '2 large'),
    ('Butter', '50g, melted'),
    ('Fresh blueberries', '150g'),
    ('Vanilla extract', '1 tsp'),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Blueberry pancakes are a delicious and healthy breakfast option. They are made with blueberries, flour, butter, and eggs. Blueberries are a great source of antioxidants and fiber, making them a healthy choice for breakfast.',
          style: _cookingText(tokens.foreground),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: HeroSeparator(),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (label, value) in _highlights)
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: _cookingText(tokens.muted)),
                    Text(
                      value,
                      style: _cookingText(tokens.foreground, emphasized: true),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 52),
        Text(
          'Ingredients',
          style: _previewPlatformLabelStyle(
            TextStyle(
              color: tokens.foreground,
              fontSize: 20,
              height: 28 / 20,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final (index, (name, amount)) in _ingredients.indexed) ...[
          if (index > 0) const HeroSeparator(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: _cookingText(tokens.foreground)),
                      Text(
                        amount,
                        style: TextStyle(
                          color: tokens.muted,
                          fontSize: 14,
                          height: 20 / 14,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  spacing: 8,
                  children: [
                    _CookingAction(
                      name: 'Ask about $name',
                      icon: _cookingAsk,
                      iconSize: 14,
                      onPressed: _lightImpact,
                      iconOnly: true,
                      toolbar: true,
                    ),
                    _CookingAction(
                      name: 'Add $name',
                      icon: _cookingPlus,
                      onPressed: _lightImpact,
                      iconOnly: true,
                      toolbar: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
