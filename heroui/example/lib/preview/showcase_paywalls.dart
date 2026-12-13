part of '../main.dart';

class _SuperPaywall extends StatefulWidget {
  const _SuperPaywall();

  @override
  State<_SuperPaywall> createState() => _SuperPaywallState();
}

class _SuperPaywallState extends State<_SuperPaywall> {
  late final Timer _presentation;
  final _dragStart = _PreviewDragStart();

  @override
  void initState() {
    super.initState();
    _presentation = Timer(const Duration(milliseconds: 250), _present);
  }

  @override
  void dispose() {
    _presentation.cancel();
    super.dispose();
  }

  Future<void> _present() async {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final navigator = Navigator.of(context);
    final tokens = HeroTheme.of(context);
    final sheet = HeroBottomSheet.route<void>(
      context,
      detents: defaultTargetPlatform == TargetPlatform.iOS
          ? const [1]
          : const [.9],
      showDragHandle: false,
      useBottomSafeArea: false,
      footerPosition: HeroSheetFooterPosition.absolute,
      footer: _ShowcaseContentScope(
        child: Builder(
          builder: (context) {
            // The sheet and footer each retain one bottom safe inset.
            return _SuperPaywallFooter(
              bottomInset: 2 * MediaQuery.paddingOf(context).bottom,
            );
          },
        ),
      ),
      backgroundColor: tokens.background,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      semanticLabel: 'Super App Paywall',
      builder: (context, controller) {
        final media = MediaQuery.of(context);
        final platform = Theme.of(context).platform;
        final android = platform == TargetPlatform.android;
        final ios = platform == TargetPlatform.iOS;
        final mobile = !kIsWeb && (android || ios);
        final touchSlop = ios
            ? _previewListTouchSlop
            : media.gestureSettings.touchSlop ?? 8;
        final basePhysics = AlwaysScrollableScrollPhysics(
          parent: android
              ? const AndroidScrollPhysics()
              : const ClampingScrollPhysics(),
        );
        final plans = _ShowcaseContentScope(
          child: ListView(
            controller: controller,
            dragStartBehavior: mobile
                ? DragStartBehavior.down
                : DragStartBehavior.start,
            physics: mobile
                ? _PreviewTouchSlopPhysics(
                    dragStart: _dragStart,
                    touchSlop: touchSlop,
                    discardMove: android,
                    parent: basePhysics,
                  )
                : basePhysics,
            padding: EdgeInsets.only(
              bottom: media.padding.bottom + media.viewPadding.bottom + 150,
            ),
            children: [
              SizedBox(
                height: media.size.height * .4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/native/super-app-paywall-hero.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Color(0xffebc855)),
                    ),
                    PositionedDirectional(
                      top: 16,
                      end: 16,
                      child: HeroCloseButton(
                        semanticLabel: 'Close paywall',
                        iconColor: const Color(0xff808080),
                        onPressed: () => navigator.pop(),
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 24),
                child: _SuperPaywallPlans(),
              ),
            ],
          ),
        );
        return mobile
            ? MediaQuery(
                data: media.copyWith(
                  gestureSettings: DeviceGestureSettings(touchSlop: touchSlop),
                ),
                child: NotificationListener<ScrollNotification>(
                  onNotification: _dragStart.track,
                  child: ScrollConfiguration(
                    behavior:
                        (android
                                ? const _PreviewListScrollBehavior()
                                : ScrollConfiguration.of(context))
                            .copyWith(scrollbars: false, overscroll: false),
                    child: plans,
                  ),
                ),
              )
            : plans;
      },
    );
    await navigator.push(sheet);
    await sheet.completed;
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: HeroTheme.of(context).background);
}

const _superPaywallYellow = Color(0xfff0b100);
const _superPaywallPurple = Color(0xffad46ff);
const _superPaywallBlackWeight = FontWeight.w900;
const _superPaywallNeutral300 = Color(0xffd4d4d4);

class _SuperPaywallPlans extends StatefulWidget {
  const _SuperPaywallPlans();

  @override
  State<_SuperPaywallPlans> createState() => _SuperPaywallPlansState();
}

class _SuperPaywallPlansState extends State<_SuperPaywallPlans> {
  bool _super = false;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final accent = _super ? _superPaywallPurple : _superPaywallYellow;
    final adjusted = tokens.copyWith(
      accent: accent,
      accentForeground: Colors.white,
      muted: dark ? _superPaywallNeutral300 : const Color(0xff262626),
      neutral: dark
          ? const Color(0xff171717)
          : Color.alphaBlend(const Color(0xbfe7e5e4), tokens.background),
    );
    return HeroTheme(
      light: adjusted,
      dark: adjusted,
      child: HeroTabs<bool>(
        value: _super,
        expands: true,
        listPadding: EdgeInsets.zero,
        listBackground: null,
        tabHeight: 40,
        panelGap: 24,
        animatePanel: false,
        indicatorColor: accent,
        selectedLabelColor: Colors.white,
        selectedLabelStyle: const TextStyle(
          fontWeight: _superPaywallBlackWeight,
        ),
        onChanged: (value) => setState(() => _super = value),
        items: const [
          HeroTab(
            value: false,
            label: 'App',
            panel: _SuperPaywallPlan(
              title: 'Lifetime',
              description: r'$14.99 one-time purchase',
              selected: true,
            ),
          ),
          HeroTab(
            value: true,
            label: 'Super',
            panel: _SuperPaywallSubscriptions(),
          ),
        ],
      ),
    );
  }
}

class _SuperPaywallSubscriptions extends StatefulWidget {
  const _SuperPaywallSubscriptions();

  @override
  State<_SuperPaywallSubscriptions> createState() =>
      _SuperPaywallSubscriptionsState();
}

class _SuperPaywallSubscriptionsState
    extends State<_SuperPaywallSubscriptions> {
  bool _yearly = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      _SuperPaywallPlan(
        title: 'Super Monthly',
        description: r'5 apps for $7.99/mo',
        selected: !_yearly,
        onSelected: () => setState(() => _yearly = false),
      ),
      _SuperPaywallPlan(
        title: 'Super Yearly',
        description: r'5 apps for $49.99/year ($4.17/month)',
        selected: _yearly,
        onSelected: () => setState(() => _yearly = true),
        badge: '48% OFF',
      ),
    ],
  );
}

class _SuperPaywallFooter extends StatelessWidget {
  const _SuperPaywallFooter({required this.bottomInset});

  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final tokens = HeroTheme.of(context).copyWith(
      accent: dark ? Colors.white : Colors.black,
      accentForeground: dark ? Colors.black : Colors.white,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -50,
          left: 0,
          right: 0,
          height: 50,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tokens.background.withValues(alpha: 0),
                    tokens.background,
                  ],
                ),
              ),
            ),
          ),
        ),
        ColoredBox(
          color: tokens.background,
          child: HeroTheme(
            light: tokens,
            dark: tokens,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  const HeroButton(
                    size: HeroSize.large,
                    feedback: HeroFeedback.scale,
                    onPressed: HapticFeedback.lightImpact,
                    child: _PreviewText(
                      'Continue',
                      style: TextStyle(
                        fontSize: 20,
                        height: 1.4,
                        fontWeight: _superPaywallBlackWeight,
                      ),
                    ),
                  ),
                  Center(
                    child: HeroButton(
                      variant: HeroButtonVariant.ghost,
                      feedback: HeroFeedback.none,
                      onPressed: HapticFeedback.lightImpact,
                      child: _PreviewText(
                        'All plans',
                        style: TextStyle(
                          color: dark
                              ? _superPaywallNeutral300
                              : tokens.foreground,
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
      ],
    );
  }
}

class _SuperPaywallPlan extends StatelessWidget {
  const _SuperPaywallPlan({
    required this.title,
    required this.description,
    required this.selected,
    this.onSelected,
    this.badge,
  });

  final String title, description;
  final bool selected;
  final VoidCallback? onSelected;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final side = BorderSide(
      color: selected ? tokens.accent : _superPaywallNeutral300,
      width: 2,
    );
    const radius = BorderRadius.all(Radius.circular(24));
    final shape = ios
        ? RoundedSuperellipseBorder(borderRadius: radius, side: side)
        : RoundedRectangleBorder(borderRadius: radius, side: side);
    final indicatorBase = dark
        ? const Color(0xff404040)
        : const Color(0xffe5e5e5);
    return Stack(
      children: [
        HeroBooleanControl(
          value: selected,
          onChanged: (value) {
            if (value) onSelected?.call();
          },
          semanticLabel: '$title, $description',
          focusNode: null,
          pressedScale: 1,
          compact: true,
          builder: (context, pressed) => Container(
            decoration: ShapeDecoration(
              shape: shape,
              color: dark ? const Color(0xff171717) : const Color(0xfffafafa),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    AnimatedScale(
                      scale: pressed ? .96 : 1,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 150),
                      curve: heroBooleanTiming,
                      child: HeroCheckboxIndicator(
                        value: selected,
                        variant: HeroCheckboxVariant.secondary,
                        background: ColoredBox(color: indicatorBase),
                        style: const HeroCheckboxStyle(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                          markSize: 16,
                          indicatorTranslateX: 0,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _PreviewText(
                        title,
                        style: TextStyle(
                          color: tokens.foreground,
                          fontSize: 18,
                          height: 28 / 18,
                          fontWeight: _superPaywallBlackWeight,
                        ),
                      ),
                    ),
                  ],
                ),
                _PreviewText(
                  description,
                  style: TextStyle(
                    color: tokens.foreground.withValues(alpha: .8),
                    fontSize: 16,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (badge case final label?)
          PositionedDirectional(
            end: 10,
            top: 8,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: dark ? indicatorBase : _superPaywallNeutral300,
                  borderRadius: const BorderRadius.all(Radius.circular(999)),
                ),
                child: _PreviewText(
                  label,
                  style: TextStyle(
                    color: tokens.foreground,
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: _superPaywallBlackWeight,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
