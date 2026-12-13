part of '../main.dart';

const _navigationMoon = IconData(0xf55d, fontFamily: 'PreviewAntDesign');
const _navigationSettings = IconData(0xf56c, fontFamily: 'PreviewIonicons');
const _homeCardArrow = IconData(0xf117, fontFamily: 'PreviewFeather');
const _previewPresentationAccessibility = OptionalMethodChannel(
  'dev.heroui.example/presentation_accessibility',
);

// The component order follows example/src/helpers/data/components.ts at v1.1.1.
const _nativeCatalog = [
  Demo.accordion,
  Demo.alert,
  Demo.avatar,
  Demo.bottomSheet,
  Demo.button,
  Demo.card,
  Demo.checkbox,
  Demo.chip,
  Demo.closeButton,
  Demo.controlField,
  Demo.description,
  Demo.dialog,
  Demo.fieldError,
  Demo.input,
  Demo.inputGroup,
  Demo.inputOtp,
  Demo.label,
  Demo.linkButton,
  Demo.listGroup,
  Demo.menu,
  Demo.popover,
  Demo.pressable,
  Demo.radio,
  Demo.scrollShadow,
  Demo.searchField,
  Demo.select,
  Demo.separator,
  Demo.skeleton,
  Demo.slider,
  Demo.spinner,
  Demo.surface,
  Demo.toggleSwitch,
  Demo.tabs,
  Demo.tagGroup,
  Demo.typography,
  Demo.textArea,
  Demo.textField,
  Demo.toast,
];

typedef _PreviewFormSheetButton = Widget Function(
  String label,
  String title,
  Widget content, {
  double? top,
});

class _PreviewFormSheetRoute extends CupertinoSheetRoute<void> {
  _PreviewFormSheetRoute({
    required super.topGap,
    required this.reduceMotion,
    required Widget child,
  }) : super(scrollableBuilder: (_, _) => child);

  final bool reduceMotion;
  final _innerSheetMotion = ValueNotifier<Animation<double>?>(null);

  @override
  Color get barrierColor => const Color(0x34000000);

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : super.transitionDuration;

  void showInnerSheet(PopupRoute<void> sheet) {
    navigator!.push(sheet);
    final motion = sheet.animation;
    _innerSheetMotion.value = motion;
    sheet.completed.then((_) {
      if (isActive && identical(_innerSheetMotion.value, motion)) {
        _innerSheetMotion.value = null;
      }
    });
  }

  @override
  Widget buildContent(BuildContext context) => ClipRSuperellipse(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
    child: Stack(
      fit: StackFit.expand,
      children: [
        super.buildContent(context),
        IgnorePointer(
          child: ValueListenableBuilder<Animation<double>?>(
            valueListenable: _innerSheetMotion,
            builder: (_, motion, _) => motion == null
                ? const SizedBox.shrink()
                : FadeTransition(
                    opacity: motion,
                    child: const ColoredBox(color: Color(0x1E000000)),
                  ),
          ),
        ),
      ],
    ),
  );

  @override
  void dispose() {
    _innerSheetMotion.dispose();
    super.dispose();
  }
}

class _NativeGallery extends StatefulWidget {
  const _NativeGallery({
    required this.palette,
    required this.history,
    required this.onMode,
  });

  final ValueNotifier<int> palette;
  final _PreviewNavigationHistory history;
  final ValueChanged<ThemeMode> onMode;

  @override
  State<_NativeGallery> createState() => _NativeGalleryState();
}

class _NativeGalleryState extends State<_NativeGallery> {
  ValueNotifier<int> get _palette => widget.palette;

  final _language = ValueNotifier('en');
  final _reduceTransparency = ValueNotifier<bool?>(null);
  final _liquidGlassNavigation = ValueNotifier(false);
  final _nativeBackHistory = ValueNotifier(false);
  final _ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  bool _checkedStartupMotion = false;

  @override
  void initState() {
    super.initState();
    if (_ios) {
      _previewPresentationAccessibility.setMethodCallHandler((call) async {
        if (call.method == 'reduceTransparency' && call.arguments is bool) {
          _reduceTransparency.value = call.arguments as bool;
        }
      });
      unawaited(_readTransparencyPreference());
      unawaited(_readNavigationAppearance());
    }
  }

  Future<void> _readTransparencyPreference() async {
    final value = await _previewPresentationAccessibility.invokeMethod<bool>(
      'reduceTransparency',
    );
    if (mounted && _reduceTransparency.value == null) {
      _reduceTransparency.value = value;
    }
  }

  Future<void> _readNavigationAppearance() async {
    final value = await _previewPresentationAccessibility.invokeMethod<bool>(
      'liquidGlassNavigation',
    );
    final backHistory =
        value == true ||
        await _previewPresentationAccessibility.invokeMethod<bool>(
              'nativeBackHistory',
            ) ==
            true;
    if (!mounted) return;
    _liquidGlassNavigation.value = value ?? false;
    _nativeBackHistory.value = backHistory;
  }

  @override
  void dispose() {
    if (_ios) _previewPresentationAccessibility.setMethodCallHandler(null);
    _reduceTransparency.dispose();
    _liquidGlassNavigation.dispose();
    _nativeBackHistory.dispose();
    _language.dispose();
    super.dispose();
  }

  Widget _page({
    String? title,
    required Widget content,
    bool home = false,
    bool fullScreen = false,
    bool showNavigation = true,
    bool formSheet = false,
    bool translateTitle = true,
    bool resizeForKeyboard = true,
  }) => ListenableBuilder(
    listenable: Listenable.merge([
      _palette,
      _language,
      _reduceTransparency,
      _liquidGlassNavigation,
      _nativeBackHistory,
    ]),
    builder: (context, child) {
      final (light, dark, font) = _previewPalettes[_palette.value];
      final navigationDirection = Directionality.of(context);
      return _PreviewLanguage(
        language: _language.value,
        child: Directionality(
          textDirection: _previewDirection(_language.value),
          child: HeroTheme(
            light: light.copyWith(fieldBorder: Colors.transparent),
            dark: dark.copyWith(fieldBorder: Colors.transparent),
            child: Builder(
              builder: (context) {
                final tokens = HeroTheme.of(context);
                final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
                final theme = Theme.of(context);
                final ios = theme.platform == TargetPlatform.iOS;
                final android =
                    !kIsWeb && theme.platform == TargetPlatform.android;
                final iosHome = home && ios;
                final showcaseBack = iosHome
                    ? _ShowcaseBackTransition.maybeOf(context)
                    : null;
                final reducedTransparency = _reduceTransparency.value ?? false;
                final scrollBehindHeader =
                    _ios && ios && showNavigation && !formSheet;
                final blurHeader = scrollBehindHeader && !reducedTransparency;
                final nativeGlassActions =
                    scrollBehindHeader && _liquidGlassNavigation.value;
                final toolbarRoute = nativeGlassActions
                    ? ModalRoute.of(context)
                    : null;
                final nativeBackAction =
                    scrollBehindHeader && _nativeBackHistory.value;
                final brightDarkButton = nativeGlassActions && dark;
                final headerColor = formSheet
                    ? Color.lerp(tokens.background, tokens.surface, .3)
                    : ios
                    ? tokens.surface.withValues(
                        alpha: reducedTransparency ? 1 : (dark ? .94 : .97),
                      )
                    : tokens.background;
                final actionColor = tokens.foreground.withValues(
                  alpha: brightDarkButton ? .52 : .015,
                );
                final actionStroke = BorderSide(
                  color: tokens.foreground.withValues(
                    alpha: brightDarkButton ? .03 : .12,
                  ),
                  width: 1 / MediaQuery.devicePixelRatioOf(context),
                );
                final actionStyle = ios
                    ? IconButton.styleFrom(
                        minimumSize: Size.square(formSheet ? 50 : 44),
                        shape: const CircleBorder(),
                        backgroundColor: actionColor,
                        side: actionStroke,
                      )
                    : null;
                final actionDecoration = ios
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        color: actionColor,
                        border: Border.fromBorderSide(actionStroke),
                      )
                    : null;
                final actionSize = formSheet
                    ? const Size.square(50)
                    : Size(android ? 44 : 48, ios ? 44 : 48);
                final reduceMotion = MediaQuery.disableAnimationsOf(context);
                final textTheme = theme.textTheme.apply(
                  // The Native example's CSS font names resolve to the
                  // system face on Android. Its iOS palettes use registered
                  // font faces.
                  fontFamily: theme.platform == TargetPlatform.android
                      ? 'Roboto'
                      : font,
                  bodyColor: tokens.foreground,
                  displayColor: tokens.foreground,
                );
                final navigationTitle = translateTitle
                    ? _previewOptionalText(context, title)
                    : title;
                final appBar = showNavigation
                    ? AppBar(
                        centerTitle: true,
                        toolbarHeight: formSheet ? 70 : (ios ? 44 : 56),
                        leadingWidth: ios
                            ? (home && nativeGlassActions ? 80 : 76)
                            : (home || android ? 72 : 56),
                        titleSpacing: android ? 0 : null,
                        bottom: ios && !formSheet
                            ? const PreferredSize(
                                preferredSize: Size.fromHeight(10),
                                child: SizedBox(height: 10),
                              )
                            : null,
                        automaticallyImplyLeading: false,
                        elevation: 0,
                        scrolledUnderElevation: 0,
                        backgroundColor: blurHeader
                            ? Colors.transparent
                            : headerColor,
                        flexibleSpace: blurHeader
                            ? IgnorePointer(
                                child: HeroGlassView(
                                  intensity: 100,
                                  tint: dark
                                      ? HeroGlassTint.dark
                                      : HeroGlassTint.light,
                                  overlayColor: tokens.surface.withValues(
                                    alpha: .44,
                                  ),
                                ),
                              )
                            : null,
                        foregroundColor: tokens.foreground,
                        systemOverlayStyle: dark
                            ? SystemUiOverlayStyle.light
                            : SystemUiOverlayStyle.dark,
                        title: home
                            ? Image.asset(
                                'assets/native/logo-${dark ? 'light' : 'dark'}.png',
                                width: 80,
                                height: 24,
                                semanticLabel: 'HeroUI',
                              )
                            : Padding(
                                padding: EdgeInsets.only(
                                  top: formSheet ? 6 : 0,
                                ),
                                child: android
                                    ? _PreviewAndroidNavigationTitle(
                                        navigationTitle!,
                                        // Read the system scale outside
                                        // AppBar's Material title clamp.
                                        scaler: AndroidTextScaler(
                                          MediaQuery.textScalerOf(context),
                                          MediaQuery.devicePixelRatioOf(
                                            context,
                                          ),
                                        ),
                                      )
                                    : Text(
                                        navigationTitle!,
                                        maxLines: 1,
                                        textScaler: ios
                                            ? TextScaler.noScaling
                                            : null,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: ios ? 17 : 20,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0,
                                        ),
                                      ),
                              ),
                        leading: formSheet
                            ? null
                            : Builder(
                                builder: (toolbarContext) => Center(
                                  child: _previewToolbarFlight(
                                    slot: _PreviewToolbarSlot.leading,
                                    enabled: nativeGlassActions,
                                    child: home
                                        ? _PreviewToolbarAction(
                                            label: _previewText(
                                              context,
                                              'Open settings',
                                            ),
                                            icon: _navigationSettings,
                                            color: tokens.foreground,
                                            size: actionSize,
                                            decoration: actionDecoration,
                                            useUIKit: nativeGlassActions,
                                            reduceMotion: reduceMotion,
                                            onPressed: () =>
                                                _showSettings(toolbarContext),
                                          )
                                        : nativeBackAction
                                        ? _buildNativeBackAction(
                                            toolbarContext,
                                            color:
                                                brightDarkButton &&
                                                    MediaQuery.platformBrightnessOf(
                                                          context,
                                                        ) ==
                                                        Brightness.light
                                                ? tokens.background
                                                : tokens.foreground,
                                            size: actionSize,
                                            reduceMotion: reduceMotion,
                                          )
                                        : Padding(
                                            // Android reserves a gutter after
                                            // the 56 dp navigation button.
                                            padding: EdgeInsetsDirectional.only(
                                              end: android ? 16 : 0,
                                            ),
                                            child: IconButton(
                                              tooltip: 'Back',
                                              style: actionStyle,
                                              icon: Icon(
                                                ios
                                                    ? Icons.arrow_back_ios_new
                                                    : Icons.arrow_back,
                                                size: android ? 24 : 20,
                                              ),
                                              onPressed: () {
                                                Navigator.of(context)
                                                    .maybePop();
                                              },
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                        actions: [
                          Padding(
                            padding: EdgeInsets.only(top: formSheet ? 6 : 0),
                            child: _previewToolbarFlight(
                              slot: _PreviewToolbarSlot.trailing,
                              enabled: nativeGlassActions,
                              swipeRoute: toolbarRoute is _PreviewBackSwipeRoute
                                  ? toolbarRoute
                                  : null,
                              child: _PreviewToolbarAction(
                                key: toolbarRoute == null
                                    ? null
                                    : _PreviewThemeActionKey(toolbarRoute),
                                label: dark
                                    ? 'Light appearance'
                                    : 'Dark appearance',
                                icon: dark ? _controlSun : _navigationMoon,
                                animateIcon: true,
                                color: tokens.foreground,
                                size: actionSize,
                                decoration: actionDecoration,
                                useUIKit: nativeGlassActions,
                                reduceMotion: reduceMotion,
                                onPressed: () => widget.onMode(
                                  dark ? ThemeMode.light : ThemeMode.dark,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: formSheet ? 13 : 16),
                        ],
                      )
                    : null;
                final scaffold = Scaffold(
                  backgroundColor: tokens.background,
                  resizeToAvoidBottomInset: resizeForKeyboard,
                  extendBodyBehindAppBar: fullScreen || scrollBehindHeader,
                  appBar: appBar == null
                      ? null
                      : PreferredSize(
                          preferredSize: appBar.preferredSize,
                          child: Directionality(
                            textDirection: navigationDirection,
                            child: iosHome
                                ? SlideTransition(
                                    position:
                                        showcaseBack?.navigationOffset ??
                                        const AlwaysStoppedAnimation(
                                          Offset.zero,
                                        ),
                                    textDirection: navigationDirection,
                                    child: appBar,
                                  )
                                : appBar,
                          ),
                        ),
                  body: appBar == null
                      ? AnnotatedRegion<SystemUiOverlayStyle>(
                          value: dark
                              ? SystemUiOverlayStyle.light
                              : SystemUiOverlayStyle.dark,
                          child: child!,
                        )
                      : iosHome
                      ? Stack(
                          fit: StackFit.passthrough,
                          children: [
                            child!,
                            // Let the navigation bar's glass sample the dimmed page.
                            Positioned.fill(
                              child: _ShowcasePageShade(
                                opacity:
                                    showcaseBack?.contentShade ??
                                    const AlwaysStoppedAnimation(0.0),
                              ),
                            ),
                          ],
                        )
                      : child,
                );
                return Theme(
                  data: theme.copyWith(
                    textTheme: textTheme.copyWith(
                      bodyMedium: textTheme.bodyMedium?.copyWith(
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  child: scrollBehindHeader && !fullScreen
                      ? _PreviewListScrollScope(child: scaffold)
                      : scaffold,
                );
              },
            ),
          ),
        ),
      );
    },
    child: content,
  );

  Widget _buildNativeBackAction(
    BuildContext context, {
    required Color color,
    required Size size,
    required bool reduceMotion,
  }) {
    final source = ModalRoute.of(context);
    final history = widget.history;
    return ValueListenableBuilder(
      valueListenable: history.entries,
      builder: (context, _, _) => _PreviewToolbarAction(
        label: 'Back',
        icon: Icons.arrow_back_ios_new,
        color: color,
        size: size,
        useUIKit: true,
        nativeBack: true,
        reduceMotion: reduceMotion,
        onPressed: () {
          if (source?.isCurrent == true) source?.navigator?.maybePop();
        },
        backHistory: [
          for (final entry in history.pagesBefore(source))
            (id: entry.id, title: _historyTitle(context, entry.route)),
        ],
        onHistorySelected: (id) => history.select(source, id),
      ),
    );
  }

  String _historyTitle(BuildContext context, Route<dynamic> route) =>
      switch (route) {
        _PreviewStackRoute(:final title?, translateTitle: true) => _previewText(
          context,
          title,
        ),
        CupertinoPageRoute(:final title?) => title,
        _ =>
          route.settings.name == Navigator.defaultRouteName
              ? 'index'
              : route.settings.name ?? 'index',
      };

  void _push(
    BuildContext context,
    String name,
    Widget content, {
    bool fullScreen = false,
    bool showNavigation = true,
    bool translateTitle = true,
    bool resizeForKeyboard = true,
  }) {
    final page = _page(
      title: name,
      content: content,
      fullScreen: fullScreen,
      showNavigation: showNavigation,
      translateTitle: translateTitle,
      resizeForKeyboard: resizeForKeyboard,
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final androidTransitions = Theme.of(context)
        .pageTransitionsTheme
        .builders[TargetPlatform.android];
    final route = switch (defaultTargetPlatform) {
      TargetPlatform.iOS => _PreviewStackRoute(
        builder: (_) => page,
        title: name,
        translateTitle: translateTitle,
        reduceMotion: reduceMotion,
        liquidGlassNavigation: _liquidGlassNavigation.value,
      ),
      TargetPlatform.android
          when androidTransitions is _PreviewAndroidPageTransitions &&
              androidTransitions.modern &&
              !reduceMotion =>
        _PreviewAndroidStackRoute(builder: (_) => page),
      _ => MaterialPageRoute<void>(builder: (_) => page),
    };
    Navigator.of(context).push<void>(route);
  }

  void _openShowcaseGallery(BuildContext context) {
    final page = _page(
      title: 'Showcases',
      showNavigation: false,
      content: _ShowcaseContentScope(
        child: _ShowcaseGallery(
          onComponent: (demo) => _openDemo(context, demo),
          onShowcase: (item) => _openShowcase(context, item),
          liquidGlassNavigation: _liquidGlassNavigation,
        ),
      ),
    );
    final theme = Theme.of(context);
    final transitions = theme.pageTransitionsTheme.builders[theme.platform];
    final androidTransition = transitions is _PreviewAndroidPageTransitions
        ? transitions
        : null;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : androidTransition?.bottomSlideDuration ??
              const Duration(milliseconds: 300);
    final route = theme.platform == TargetPlatform.iOS
        ? _ShowcaseRoute(
            builder: (_) => page,
            title: 'showcases',
            platform: theme.platform,
            background: HeroTheme.of(context).background,
            liquidGlassNavigation: _liquidGlassNavigation.value,
            transitionDuration: duration,
            slidesFromBottom: true,
          )
        : PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => page,
            transitionDuration: duration,
            reverseTransitionDuration: duration,
            transitionsBuilder: (_, animation, _, child) => SlideTransition(
              position: animation
                  .drive(
                    CurveTween(
                      curve: androidTransition == null
                          ? Curves.easeOutCubic
                          : const _PreviewAndroidAccelerateDecelerate(),
                    ),
                  )
                  .drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
              child: child,
            ),
          );
    Navigator.of(context).push<void>(route);
  }

  void _openShowcase(BuildContext context, _Showcase showcase) {
    final platform = Theme.of(context).platform;
    final fades = showcase.fades && !MediaQuery.disableAnimationsOf(context);
    Navigator.of(context).push<void>(
      _ShowcaseRoute(
        title: showcase.title,
        platform: platform,
        background: HeroTheme.of(context).background,
        liquidGlassNavigation: _liquidGlassNavigation.value,
        transitionDuration: fades
            ? Duration(milliseconds: platform == TargetPlatform.iOS ? 500 : 150)
            : Duration.zero,
        builder: (_) => _page(
          content: _ShowcaseContentScope(
            key: ValueKey('showcase-${showcase.title}'),
            child: showcase.content,
          ),
          showNavigation: false,
        ),
      ),
    );
  }

  void _openDemo(BuildContext context, Demo demo) {
    final variants = switch (demo) {
      Demo.button => _buttonVariants,
      Demo.spinner => _spinnerVariants,
      Demo.closeButton => _closeButtonVariants,
      Demo.label => _labelVariants,
      Demo.description => _descriptionVariants,
      Demo.surface => _surfaceVariants,
      Demo.separator => _separatorVariants,
      Demo.input => _inputVariants,
      Demo.typography => _typographyVariants,
      Demo.checkbox => _checkboxVariants,
      Demo.toggleSwitch => _switchVariants,
      Demo.chip => _chipVariants,
      Demo.accordion => _accordionVariants,
      Demo.searchField => _searchVariants,
      Demo.linkButton => _linkVariants,
      Demo.tabs => _tabVariants,
      Demo.dialog =>
        defaultTargetPlatform == TargetPlatform.iOS
            ? _dialogVariants(_formSheetButton)
            : _androidDialogVariants,
      Demo.skeleton => _skeletonVariants,
      Demo.alert => _alertVariants,
      Demo.avatar => _avatarVariants,
      Demo.card => _cardVariants,
      Demo.textArea => _textAreaVariants,
      Demo.textField => _textFieldVariants,
      Demo.inputGroup => _inputGroupVariants,
      Demo.controlField => _controlFieldVariants,
      Demo.fieldError => _fieldErrorVariants,
      Demo.radio => _radioVariants,
      Demo.listGroup => _listGroupVariants,
      Demo.scrollShadow => _scrollShadowVariants,
      Demo.slider => _sliderVariants,
      Demo.inputOtp => _otpVariants,
      Demo.tagGroup => _tagVariants,
      Demo.pressable => _pressableVariants,
      Demo.menu => _menuVariants,
      Demo.bottomSheet => _bottomSheetVariants(
        () => _push(context, 'Sheet Navigator', const _SheetNavigationPage()),
        formSheet: defaultTargetPlatform == TargetPlatform.iOS
            ? _formSheetButton
            : null,
      ),
      Demo.select =>
        defaultTargetPlatform == TargetPlatform.iOS
            ? _selectVariants(_formSheetButton)
            : _androidSelectVariants,
      Demo.popover =>
        defaultTargetPlatform == TargetPlatform.iOS
            ? _popoverVariants(_formSheetButton)
            : _androidPopoverVariants,
      Demo.toast =>
        defaultTargetPlatform == TargetPlatform.iOS
            ? _toastVariants(_formSheetButton)
            : _androidToastVariants,
      Demo.overview || Demo.form || Demo.skeletonGroup => null,
    };
    final content = variants == null
        ? _PreviewScroll(
            child: _demoContent(demo, (target) => _openDemo(context, target)),
          )
        : ValueListenableBuilder<bool?>(
            valueListenable: _reduceTransparency,
            builder: (_, reduceTransparency, _) => _VariantPreview(
              key: ValueKey(demo),
              variants: variants,
              reduceTransparency: reduceTransparency ?? false,
              scrollEnabled: demo != Demo.scrollShadow,
              contentAlignment: demo == Demo.tabs
                  ? AlignmentDirectional.topCenter
                  : AlignmentDirectional.center,
            ),
          );
    final handlesKeyboard = switch (demo) {
      Demo.input ||
      Demo.inputGroup ||
      Demo.textArea ||
      Demo.textField ||
      Demo.searchField => true,
      Demo.description ||
      Demo.label => Theme.of(context).platform == TargetPlatform.android,
      _ => false,
    };
    final resizeForKeyboard = switch (demo) {
      Demo.description ||
      Demo.label ||
      Demo.dialog ||
      Demo.select ||
      Demo.toast ||
      Demo.inputOtp => false,
      _ => !handlesKeyboard,
    };
    final preview = switch (demo) {
      Demo.tabs || Demo.inputOtp => _PreviewEditorTapDismissal(child: content),
      _ when handlesKeyboard => _InputKeyboardPreview(child: content),
      _ => content,
    };
    _push(
      context,
      demo.title,
      preview,
      fullScreen: variants != null,
      translateTitle: false,
      resizeForKeyboard: resizeForKeyboard,
    );
  }

  Widget _formSheetButton(
    String label,
    String title,
    Widget content, {
    double? top = 96,
  }) => Builder(
    builder: (context) => HeroButton(
      variant: HeroButtonVariant.secondary,
      onPressed: () {
        final screen = MediaQueryData.fromView(View.of(context));
        Navigator.of(context).push<void>(
          _PreviewFormSheetRoute(
            topGap: (screen.viewPadding.top / screen.size.height).clamp(
              0.0,
              .9,
            ),
            reduceMotion: MediaQuery.disableAnimationsOf(context),
            child: _page(
              title: title,
              fullScreen: true,
              formSheet: true,
              content: Padding(
                padding: EdgeInsets.fromLTRB(20, top ?? 0, 20, 0),
                child: Align(
                  alignment: top == null
                      ? Alignment.center
                      : Alignment.topCenter,
                  child: content,
                ),
              ),
            ),
          ),
        );
      },
      child: _PreviewText(label),
    ),
  );

  void _showSettings(BuildContext context) {
    HeroBottomSheet.show<void>(
      context,
      semanticLabel: _previewText(context, 'Settings'),
      fitContent: true,
      builder: (_, _) => _SettingsSheet(language: _language),
    );
  }

  void _checkStartupMotion(BuildContext context) {
    if (_checkedStartupMotion) return;
    _checkedStartupMotion = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted || !MediaQuery.disableAnimationsOf(context)) return;
      final toast = HeroToastHost.of(context);
      late final int handle;
      handle = toast.show(
        _previewText(context, 'Reduce motion enabled'),
        description: _previewText(context, 'All animations will be disabled'),
        variant: HeroToastVariant.warning,
        duration: null,
        actionLabel: _previewText(context, 'Close'),
        onAction: () => toast.dismiss(handle),
      );
    });
  }

  @override
  Widget build(BuildContext context) => _page(
    home: true,
    content: Builder(
      builder: (context) {
        _checkStartupMotion(context);
        final tokens = HeroTheme.of(context);
        return _PreviewScroll(
          top: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'v1.1.1',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: tokens.muted,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              _PreviewHomeCard(
                index: 0,
                asset: 'components',
                title: 'Components',
                description: 'Explore all components',
                count: _nativeCatalog.length,
                onPressed: () => _push(
                  context,
                  'Components',
                  _NativeComponentList(
                    onSelect: (demo) => _openDemo(context, demo),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _PreviewHomeCard(
                index: 1,
                asset: 'themes',
                title: 'Themes',
                description: 'Try different themes',
                count: _previewPalettes.length,
                onPressed: () => _push(
                  context,
                  'Themes',
                  ValueListenableBuilder<bool>(
                    valueListenable: _liquidGlassNavigation,
                    builder: (_, liquidGlass, _) => _PreviewThemes(
                      palette: _palette,
                      liquidGlassNavigation: liquidGlass,
                      onMode: widget.onMode,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _PreviewHomeCard(
                index: 2,
                asset: 'showcases',
                title: 'Showcases',
                description: 'View components in action',
                count: _showcases.length,
                onPressed: () => _openShowcaseGallery(context),
              ),
            ],
          ),
        );
      },
    ),
  );
}

void _lightImpact() {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    HapticFeedback.lightImpact();
  }
}

class _NativeComponentList extends StatelessWidget {
  const _NativeComponentList({required this.onSelect});

  final ValueChanged<Demo> onSelect;

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.isCurrentOf(context) == true &&
        HeroToastHost.hasVisibleToastOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && ModalRoute.isCurrentOf(context) == true) {
          HeroToastHost.of(context).dismissAll();
        }
      });
    }
    return _PreviewScroll(
      horizontal: 16,
      child: HeroListGroup(
        children: [
          for (final (index, demo) in _nativeCatalog.indexed) ...[
            if (index > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Opacity(
                  opacity: defaultTargetPlatform == TargetPlatform.android
                      ? .4
                      : 1,
                  child: HeroSeparator(
                    thickness: defaultTargetPlatform == TargetPlatform.android
                        ? 1
                        : null,
                  ),
                ),
              ),
            HeroPressableFeedback(
              key: ValueKey('catalog-${demo.name}'),
              onPressed: () {
                _lightImpact();
                onSelect(demo);
              },
              feedback: HeroFeedback.scale,
              scaleContentOnly: true,
              style: const ButtonStyle(
                padding: WidgetStatePropertyAll(EdgeInsets.zero),
                visualDensity: VisualDensity.standard,
              ),
              child: HeroListGroupItem(
                title: Text(
                  demo.title,
                  style: const TextStyle(fontWeight: FontWeight.w400),
                ),
                trailing: const HeroListGroupChevron(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

const _previewListTouchSlop = 10.0;

class _PreviewListScrollScope extends StatefulWidget {
  const _PreviewListScrollScope({required this.child});

  final Widget child;

  @override
  State<_PreviewListScrollScope> createState() =>
      _PreviewListScrollScopeState();
}

class _PreviewListScrollScopeState extends State<_PreviewListScrollScope> {
  final _controller = _PreviewListScrollController();

  @override
  Widget build(BuildContext context) =>
      PrimaryScrollController(controller: _controller, child: widget.child);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _PreviewListScrollController extends ScrollController {
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _PreviewListScrollPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _PreviewListScrollBehavior extends MaterialScrollBehavior {
  const _PreviewListScrollBehavior({
    this.androidTouchTracker,
    this.iosTouchTracker,
  });

  final GestureVelocityTrackerBuilder? androidTouchTracker;
  final GestureVelocityTrackerBuilder? iosTouchTracker;

  @override
  GestureVelocityTrackerBuilder velocityTrackerBuilder(BuildContext context) {
    final fallback = super.velocityTrackerBuilder(context);
    final android = getPlatform(context) == TargetPlatform.android;
    return (event) => switch (event.kind) {
      PointerDeviceKind.touch when android =>
        androidTouchTracker?.call(event) ??
            AndroidScrollVelocityTracker(event.kind),
      PointerDeviceKind.touch =>
        iosTouchTracker?.call(event) ?? _PreviewHeldVelocityTracker(event.kind),
      _ => fallback(event),
    };
  }
}

class _PreviewHeldVelocityTracker extends IOSScrollViewFlingVelocityTracker {
  _PreviewHeldVelocityTracker(super.kind);

  VelocityEstimate? _latest;

  @override
  void addPosition(Duration time, Offset position) {
    super.addPosition(time, position);
    // UIKit retains the last estimate when the finger is held still.
    // Refresh on every new position so braking and reversals still take effect.
    _latest = super.getVelocityEstimate();
  }

  @override
  VelocityEstimate getVelocityEstimate() =>
      _latest ?? super.getVelocityEstimate();
}

class _PreviewListScrollPhysics extends ScrollPhysics {
  const _PreviewListScrollPhysics({this.minFlingVelocity = 310, super.parent});

  static const _rubberBandResistance = .55;
  static const _edgeReturnRate = 9.0;
  static final _heldPullSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: _edgeReturnRate * _edgeReturnRate,
    ratio: 1,
  );
  static final _flingSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 121,
    ratio: 1,
  );

  SpringDescription get _heldEdgeSpring => _heldPullSpring;

  @override
  _PreviewListScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _PreviewListScrollPhysics(
        minFlingVelocity: minFlingVelocity,
        parent: buildParent(ancestor),
      );

  // The touch drag applies UIKit's threshold once, before moving the list.
  @override
  double? get dragStartDistanceMotionThreshold => null;

  // A sufficiently slow release should leave the list at its dragged offset.
  @override
  final double minFlingVelocity;

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final minimum = position.minScrollExtent;
    final maximum = position.maxScrollExtent;
    final viewport = position.viewportDimension;
    final current = position.pixels;
    final edge = current.clamp(minimum, maximum).toDouble();
    final outside = current - edge;
    if (outside.abs() >= viewport) {
      return super.applyPhysicsToUserOffset(position, offset);
    }

    // Undo the rubber band to accumulate real finger travel, then reapply
    // it to the new position. The result is independent of sample size.
    final travel =
        viewport *
        outside /
        (_rubberBandResistance * (viewport - outside.abs()));
    final target = edge + travel - offset;
    final bound = target.clamp(minimum, maximum).toDouble();
    final distance = (target - bound) * _rubberBandResistance;
    final resisted = viewport * distance / (viewport + distance.abs());
    return current - (bound + resisted);
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      final edge = position.pixels
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      return _createEdgeReturn(position, edge, velocity);
    }
    final tolerance = toleranceFor(position);
    if (velocity.abs() < tolerance.velocity) return null;
    return BouncingScrollSimulation(
      position: position.pixels,
      velocity: velocity,
      leadingExtent: position.minScrollExtent,
      trailingExtent: position.maxScrollExtent,
      spring: _flingSpring,
      tolerance: tolerance,
    );
  }

  Simulation _createEdgeReturn(
    ScrollMetrics position,
    double edge,
    double velocity,
  ) {
    final tolerance = toleranceFor(position);
    final distance = position.pixels - edge;
    final held = velocity.abs() < tolerance.velocity;
    final remaining =
        (1 - distance.abs() / math.max(1.0, position.viewportDimension)).clamp(
          0.0,
          1.0,
        );
    // Releasing a held pull starts returning immediately with exponential
    // decay. A moving release retains a fraction of the rubber-band speed.
    return ScrollSpringSimulation(
      held ? _heldEdgeSpring : _flingSpring,
      position.pixels,
      edge,
      held
          ? -distance * _edgeReturnRate
          : velocity * .8 * _rubberBandResistance * remaining * remaining,
      tolerance: tolerance,
    );
  }
}

class _PreviewListScrollPosition extends ScrollPositionWithSingleContext {
  _PreviewListScrollPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  bool _interruptedAndroidScroll = false;

  @override
  ScrollHoldController hold(VoidCallback holdCancelCallback) {
    _interruptedAndroidScroll =
        physics is _PreviewAndroidListScrollPhysics &&
        (activity?.isScrolling ?? false);
    return super.hold(holdCancelCallback);
  }

  @override
  Drag drag(DragStartDetails details, VoidCallback dragCancelCallback) {
    final drag = super.drag(details, dragCancelCallback);
    if (details.kind != PointerDeviceKind.touch) return drag;
    return switch (physics) {
      _PreviewListScrollPhysics() => _PreviewListTouchDrag(drag, axis),
      _PreviewAndroidListScrollPhysics(:final touchSlop) =>
        _PreviewAndroidListTouchDrag(
          drag,
          axis,
          devicePixelRatio: devicePixelRatio,
          touchSlop: touchSlop,
          start: axis == Axis.horizontal
              ? details.globalPosition.dx
              : details.globalPosition.dy,
          interruptedScroll: _interruptedAndroidScroll,
        ),
      _ => drag,
    };
  }
}

class _PreviewListTouchDrag implements Drag {
  _PreviewListTouchDrag(this._drag, this._axis);

  final Drag _drag;
  final Axis _axis;
  double? _travel = 0;

  @override
  void update(DragUpdateDetails details) {
    final travel = _travel;
    if (travel == null) {
      _drag.update(details);
      return;
    }

    final distance = travel + details.primaryDelta!;
    if (distance.abs() <= _previewListTouchSlop) {
      _travel = distance;
      return;
    }

    // DragStartBehavior.down includes travel before recognition in the first
    // update. Keep the distance beyond the threshold even on a coarse sample.
    _travel = null;
    final delta = distance - distance.sign * _previewListTouchSlop;
    _drag.update(
      DragUpdateDetails(
        globalPosition: details.globalPosition,
        localPosition: details.localPosition,
        sourceTimeStamp: details.sourceTimeStamp,
        delta: _axis == Axis.horizontal ? Offset(delta, 0) : Offset(0, delta),
        primaryDelta: delta,
        kind: details.kind,
      ),
    );
  }

  @override
  void end(DragEndDetails details) => _drag.end(details);

  @override
  void cancel() => _drag.cancel();
}

class _PreviewAndroidListScrollPhysics extends AndroidScrollPhysics {
  const _PreviewAndroidListScrollPhysics({
    required this.touchSlop,
    super.parent,
  });

  final double touchSlop;

  @override
  _PreviewAndroidListScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _PreviewAndroidListScrollPhysics(
        touchSlop: touchSlop,
        parent: buildParent(ancestor),
      );
}

class _PreviewAndroidListTouchDrag implements Drag {
  _PreviewAndroidListTouchDrag(
    this._drag,
    this._axis, {
    required this.devicePixelRatio,
    required double touchSlop,
    required double start,
    required bool interruptedScroll,
  }) : _touchSlopPixels = (touchSlop * devicePixelRatio).round(),
       _pointer = start * devicePixelRatio,
       _lastPixel = (start * devicePixelRatio).floor(),
       _intercepted = interruptedScroll;

  final Drag _drag;
  final Axis _axis;
  final double devicePixelRatio;
  final int _touchSlopPixels;
  double _pointer;
  int _lastPixel;
  bool _intercepted;

  @override
  void update(DragUpdateDetails details) {
    _pointer += details.primaryDelta! * devicePixelRatio;
    final pixel = _pointer.floor();
    final deltaPixels = pixel - _lastPixel;
    if (!_intercepted) {
      if (deltaPixels.abs() > _touchSlopPixels) {
        // Android ScrollView establishes a new origin when it intercepts MOVE.
        _intercepted = true;
        _lastPixel = pixel;
      }
      return;
    }
    if (deltaPixels == 0) return;
    _lastPixel = pixel;
    final delta = deltaPixels / devicePixelRatio;
    _drag.update(
      DragUpdateDetails(
        globalPosition: details.globalPosition,
        localPosition: details.localPosition,
        sourceTimeStamp: details.sourceTimeStamp,
        delta: _axis == Axis.horizontal ? Offset(delta, 0) : Offset(0, delta),
        primaryDelta: delta,
        kind: details.kind,
      ),
    );
  }

  @override
  void end(DragEndDetails details) {
    if (_intercepted) {
      _drag.end(details);
    } else {
      _drag.cancel();
    }
  }

  @override
  void cancel() => _drag.cancel();
}

class _PreviewScroll extends StatelessWidget {
  const _PreviewScroll({
    required this.child,
    this.top = 20,
    this.horizontal = 20,
    this.bottom = 32,
    this.showScrollIndicator = false,
    this.liquidGlassNavigation = false,
  });

  final Widget child;
  final double top, horizontal, bottom;
  final bool showScrollIndicator;
  final bool liquidGlassNavigation;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final padding = media.padding;
    final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final content = Center(
      child: switch ((ios, android)) {
        (true, _) => MediaQuery(data: media, child: child),
        (_, true) => ScrollConfiguration(
          behavior: ScrollConfiguration.of(context),
          child: child,
        ),
        _ => child,
      },
    );
    final insets = EdgeInsets.fromLTRB(
      horizontal,
      top,
      horizontal,
      padding.bottom + bottom,
    );
    final scroll = ios && padding.top > 0
        ? MediaQuery(
            // UIKit starts moving these lists after about ten points of travel.
            data: media.copyWith(
              gestureSettings: const DeviceGestureSettings(
                touchSlop: _previewListTouchSlop,
              ),
            ),
            child: CustomScrollView(
              primary: true,
              dragStartBehavior: DragStartBehavior.down,
              physics: const _PreviewListScrollPhysics(),
              scrollBehavior: const _PreviewListScrollBehavior(),
              slivers: [
                // Keep scroll-to-visible below the toolbar and paint behind it.
                PinnedHeaderSliver(child: SizedBox(height: padding.top)),
                SliverPadding(
                  padding: insets,
                  sliver: SliverToBoxAdapter(child: content),
                ),
              ],
            ),
          )
        : SingleChildScrollView(
            padding: insets,
            primary: android ? true : null,
            dragStartBehavior: android
                ? DragStartBehavior.down
                : DragStartBehavior.start,
            physics: android
                ? _PreviewAndroidListScrollPhysics(
                    touchSlop: media.gestureSettings.touchSlop ?? 8,
                  )
                : null,
            child: content,
          );
    if (android) {
      return _PreviewListScrollScope(
        child: ScrollConfiguration(
          behavior: const _PreviewListScrollBehavior(),
          child: showScrollIndicator ? Scrollbar(child: scroll) : scroll,
        ),
      );
    }
    if (!showScrollIndicator) return scroll;
    return switch (Theme.of(context).platform) {
      TargetPlatform.iOS when ios && liquidGlassNavigation =>
        _PreviewThemeScrollbar(child: scroll),
      TargetPlatform.iOS => CupertinoScrollbar(child: scroll),
      TargetPlatform.android => Scrollbar(child: scroll),
      _ => scroll,
    };
  }
}

class _PreviewHomeCard extends StatefulWidget {
  const _PreviewHomeCard({
    required this.index,
    required this.asset,
    required this.title,
    required this.description,
    required this.count,
    required this.onPressed,
  });

  final int index;
  final String asset;
  final String title;
  final String description;
  final int count;
  final VoidCallback onPressed;

  @override
  State<_PreviewHomeCard> createState() => _PreviewHomeCardState();
}

class _PreviewHomeCardState extends State<_PreviewHomeCard>
    with SingleTickerProviderStateMixin {
  static const _fadeMilliseconds = 300;
  late final _delayMilliseconds = widget.index * 100;
  late final _totalMilliseconds = _delayMilliseconds + _fadeMilliseconds;
  late final _entrance = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _totalMilliseconds),
  );
  late final _progress = _entrance.drive(
    CurveTween(
      curve: Interval(
        _delayMilliseconds / _totalMilliseconds,
        1,
        curve: _variantButtonTiming,
      ),
    ),
  );
  // The background starts fading at mount, including on staggered cards.
  late final _artworkProgress = _entrance.drive(
    CurveTween(
      curve: Interval(
        0,
        _fadeMilliseconds / _totalMilliseconds,
        curve: heroNativeEaseInOutQuad,
      ),
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final radius = BorderRadius.circular(24);
    final border = BorderSide(
      color: dark ? const Color(0xff18181b) : const Color(0xffe4e4e7),
    );
    final platform = Theme.of(context).platform;
    final labelWeight = platform == TargetPlatform.android
        ? FontWeight.w400
        : FontWeight.w500;
    final shape = platform == TargetPlatform.iOS
        ? RoundedSuperellipseBorder(borderRadius: radius, side: border)
        : RoundedRectangleBorder(borderRadius: radius, side: border);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: _fadeMilliseconds);
    return FadeTransition(
      opacity: _progress,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, 25 * (1 - _progress.value)),
          child: child,
        ),
        child: Material(
          color: tokens.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: shape,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            onTap: widget.onPressed,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: FadeTransition(
                      opacity: _artworkProgress,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          for (final isDark in [false, true])
                            AnimatedOpacity(
                              opacity: isDark == dark ? .4 : 0,
                              duration: isDark == dark
                                  ? duration
                                  : Duration.zero,
                              curve: heroNativeEaseInOutQuad,
                              child: Image.asset(
                                'assets/native/home-${widget.asset}-${isDark ? 'dark' : 'light'}.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          color: tokens.background.withValues(alpha: .25),
                          shape: const StadiumBorder(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          child: Text(
                            _previewText(
                              context,
                              '{count} total',
                              values: {'count': '${widget.count}'},
                            ),
                            style: TextStyle(
                              color: tokens.foreground.withValues(alpha: .85),
                              fontSize: 12,
                              fontWeight: labelWeight,
                              height: 16 / 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 108),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MediaQuery.withClampedTextScaling(
                                  maxScaleFactor: 1.75,
                                  child: _PreviewText(
                                    widget.title,
                                    style: TextStyle(
                                      fontSize: 24,
                                      height: 32 / 24,
                                      fontWeight: labelWeight,
                                      color: tokens.foreground.withValues(
                                        alpha: .85,
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    start: 2,
                                  ),
                                  child: _PreviewText(
                                    widget.description,
                                    style: TextStyle(
                                      fontSize: 16,
                                      height: 1.5,
                                      color: tokens.foreground.withValues(
                                        alpha: .65,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox.square(
                            dimension: 36,
                            child: DecoratedBox(
                              decoration: ShapeDecoration(
                                color: tokens.background.withValues(alpha: .25),
                                shape: const CircleBorder(),
                              ),
                              child: Transform.flip(
                                flipX:
                                    Directionality.of(context) ==
                                    TextDirection.rtl,
                                child: Icon(
                                  _homeCardArrow,
                                  size: 20,
                                  color: tokens.foreground,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _PreviewThemes extends StatefulWidget {
  const _PreviewThemes({
    required this.palette,
    required this.liquidGlassNavigation,
    required this.onMode,
  });

  final ValueNotifier<int> palette;
  final bool liquidGlassNavigation;
  final ValueChanged<ThemeMode> onMode;

  @override
  State<_PreviewThemes> createState() => _PreviewThemesState();
}

class _PreviewThemesState extends State<_PreviewThemes> {
  Brightness? _brightness;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = HeroTheme.brightnessOf(context);
    final changed = _brightness != null && _brightness != brightness;
    _brightness = brightness;
    if (!changed || kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    final controller = PrimaryScrollController.maybeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          ModalRoute.of(context)?.isCurrent == true &&
          controller != null &&
          controller.hasClients) {
        controller.jumpTo(controller.position.minScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final mode = HeroTheme.brightnessOf(context) == Brightness.dark
        ? ThemeMode.dark
        : ThemeMode.light;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return _PreviewScroll(
      top: 24,
      bottom: 12,
      showScrollIndicator: true,
      liquidGlassNavigation: widget.liquidGlassNavigation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 48,
        children: [
          ValueListenableBuilder<int>(
            valueListenable: widget.palette,
            builder: (context, selected, _) => Wrap(
              alignment: WrapAlignment.spaceAround,
              runSpacing: 16,
              children: [
                for (final (index, (label, from, to)) in const [
                  ('Default', Color(0xff5da2e7), Color(0xff0900ff)),
                  ('Lavender', Color(0xffef84f6), Color(0xff7b00ff)),
                  ('Mint', Color(0xff52debe), Color(0xff208976)),
                  ('Sky', Color(0xff5dd6e7), Color(0xff0062ff)),
                ].indexed)
                  HeroPressableFeedback(
                    animate: false,
                    feedback: HeroFeedback.none,
                    onPressed: () {
                      _lightImpact();
                      widget.palette.value = index;
                      // Native selects the current light or dark palette
                      // explicitly, including when selecting Default.
                      widget.onMode(mode);
                    },
                    style: const ButtonStyle(
                      padding: WidgetStatePropertyAll(EdgeInsets.zero),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Semantics(
                      selected: selected == index,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          SizedBox(
                            width: 68,
                            height: 68,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: DecoratedBox(
                                    decoration: ShapeDecoration(
                                      shape: const CircleBorder(),
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [from, to],
                                      ),
                                    ),
                                  ),
                                ),
                                if (selected == index)
                                  TweenAnimationBuilder<double>(
                                    duration: duration,
                                    curve: heroNativeEaseInOutQuad,
                                    tween: Tween(begin: 0, end: 1),
                                    builder: (_, opacity, child) =>
                                        Opacity(opacity: opacity, child: child),
                                    child: DecoratedBox(
                                      decoration: ShapeDecoration(
                                        shape: CircleBorder(
                                          side: BorderSide(
                                            color: tokens.accent,
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            _previewText(context, label),
                            style: _previewPlatformLabelStyle(
                              const TextStyle(
                                fontSize: 12,
                                height: 16 / 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const _PressableCommunityCards(themePreview: true),
          const _ThemeControls(),
          const _ThemeControls(checkbox: true),
          const _ThemeNotificationFrequency(),
          const _ThemeSettingsForm(),
        ],
      ),
    );
  }
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.language});

  final ValueNotifier<String> language;

  Widget _description(
    BuildContext context,
    String text, {
    double fontSize = 14,
    double lineHeight = 20,
  }) {
    final style = TextStyle(
      fontSize: fontSize,
      height: lineHeight / fontSize,
      letterSpacing: 0,
      color: HeroTheme.of(context).muted,
    );
    if (kIsWeb || Theme.of(context).platform != TargetPlatform.android) {
      return _PreviewDescription(text, style: style);
    }
    // Fabric holds the caption's line height even when it draws fallback
    // glyphs for a different script.
    return Builder(
      builder: (context) => AndroidParagraphText(
        _previewText(context, text),
        layoutInDevicePixels: true,
        forceStrutHeight: true,
        style: style.copyWith(fontFamily: 'Roboto'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: language,
    builder: (context, code, _) => _PreviewLanguage(
      language: code,
      child: Directionality(
        textDirection: _previewDirection(code),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SheetHeading('Settings'),
              const SizedBox(height: 4),
              IosTextLayout(
                child: _description(
                  context,
                  'Preview the component library in a different layout direction and language.',
                  fontSize: 16,
                  lineHeight: 24,
                ),
              ),
              const SizedBox(height: 24),
              const _PreviewLabel(label: 'Language'),
              const SizedBox(height: 12),
              HeroRadioGroup<String>(
                value: code,
                onChanged: (value) => language.value = value,
                child: Column(
                  children: [
                    for (final (id, label) in const [
                      ('en', 'English'),
                      ('ar', 'العربية'),
                      ('he', 'עברית'),
                    ]) ...[
                      if (id != 'en')
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: HeroSeparator(),
                        ),
                      HeroRadio<String>(
                        value: id,
                        variant: HeroRadioVariant.secondary,
                        child: Row(
                          spacing: 12,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  HeroLabel(label: label),
                                  _description(
                                    context,
                                    id == 'en'
                                        ? 'Left-to-right layout'
                                        : 'Right-to-left layout',
                                  ),
                                ],
                              ),
                            ),
                            const HeroRadioIndicator(),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
