part of '../main.dart';

const _heroPaywallShield = IconData(0xf578, fontFamily: 'PreviewIonicons');
const _heroPaywallWhite = Color(0xfff9fafb);
const _heroPaywallDetail = Color(0xffd1d5dc);
const _heroPaywallFooterInk = Color(0xff99a1af);
const _heroPaywallGutter = 24.0;
const _heroPaywallSafeSpacing = 12.0;
const _heroPaywallTrialStyle = HeroSwitchStyle(
  size: Size(40, 24),
  thumbSize: Size.square(20),
  trackOff: Colors.white,
  trackOn: Colors.white,
  thumbOff: Color(0xff9f9fa9),
  thumbOn: Color(0xff262626),
);

TextStyle _heroPaywallText(
  Color color, {
  double size = 16,
  double line = 24,
  double tracking = 0,
  FontWeight weight = FontWeight.w400,
}) => _previewPlatformLabelStyle(
  TextStyle(
    color: color,
    fontFamily: 'Inter',
    fontSize: size,
    height: line / size,
    letterSpacing: tracking,
    fontWeight: weight,
  ),
)!;

class _HeroPaywallShowcase extends StatefulWidget {
  const _HeroPaywallShowcase();

  @override
  State<_HeroPaywallShowcase> createState() => _HeroPaywallShowcaseState();
}

enum _HeroPaywallAccess { monthly, yearly }

class _HeroPaywallShowcaseState extends State<_HeroPaywallShowcase>
    with SingleTickerProviderStateMixin {
  bool _trial = false;
  _HeroPaywallAccess _access = _HeroPaywallAccess.monthly;
  final _optionsSnapshot = SnapshotController();
  late final _arrival =
      AnimationController(vsync: this, duration: const Duration(seconds: 1))
        ..addStatusListener((status) {
          if (status.isCompleted) _showLiveOptions();
        });
  late final _cover = _arrival.drive(
    CurveTween(curve: heroNativeEaseInOutQuad),
  );
  late final _options = _arrival.drive(
    CurveTween(curve: const Interval(.5, 1, curve: Curves.easeOut)),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _arrival.value = 1;
    } else if (_arrival.status == AnimationStatus.dismissed) {
      _optionsSnapshot.allowSnapshotting =
          !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
      _arrival.forward();
    }
  }

  void _showLiveOptions() => _optionsSnapshot.allowSnapshotting = false;

  @override
  void dispose() {
    _arrival.dispose();
    _optionsSnapshot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    final ios = platform == TargetPlatform.iOS;
    final dark = HeroTokens.dark.copyWith(
      accent: Colors.white,
      accentForeground: const Color(0xff262626),
      field: const Color(0xff18181b),
      fieldBorder: Colors.transparent,
    );
    final safe = MediaQuery.viewPaddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ios ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: HeroTheme(
        mode: ThemeMode.dark,
        dark: dark,
        child: ColoredBox(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _HeroPaywallReveal(
                animation: _cover,
                startY: -25,
                child: const RepaintBoundary(child: _HeroPaywallPhoto()),
              ),
              LayoutBuilder(
                builder: (_, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        FadeTransition(
                          opacity: _cover,
                          child: _HeroPaywallHeader(safeTop: safe.top),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            _heroPaywallGutter,
                            0,
                            _heroPaywallGutter,
                            safe.bottom + _heroPaywallSafeSpacing,
                          ),
                          child: _HeroPaywallReveal(
                            animation: _options,
                            startY: 25,
                            snapshotController:
                                !kIsWeb && platform == TargetPlatform.android
                                ? _optionsSnapshot
                                : null,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _HeroPaywallMaterial(
                                  child: HeroControlField(
                                    label: 'Enable Free Trial',
                                    value: _trial,
                                    onChanged: (enabled) {
                                      _showLiveOptions();
                                      setState(() => _trial = enabled);
                                    },
                                    switchStyle: _heroPaywallTrialStyle,
                                    minimumHeight: 80,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    labelStyle: _heroPaywallText(
                                      _heroPaywallWhite,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 32),
                                HeroRadioGroup<_HeroPaywallAccess>(
                                  value: _access,
                                  onChanged: (choice) {
                                    _showLiveOptions();
                                    setState(() => _access = choice);
                                  },
                                  child: Column(
                                    spacing: 16,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _HeroPaywallPlan(
                                        access: _HeroPaywallAccess.yearly,
                                        selected:
                                            _access ==
                                            _HeroPaywallAccess.yearly,
                                      ),
                                      _HeroPaywallPlan(
                                        access: _HeroPaywallAccess.monthly,
                                        selected:
                                            _access ==
                                            _HeroPaywallAccess.monthly,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  spacing: 8,
                                  children: [
                                    const Icon(
                                      _heroPaywallShield,
                                      size: 20,
                                      color: _heroPaywallWhite,
                                    ),
                                    Flexible(
                                      child: _PreviewText(
                                        'Secure payment with Stripe',
                                        layoutInDevicePixels: true,
                                        style: _heroPaywallText(
                                          _heroPaywallWhite,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                HeroButton(
                                  size: HeroSize.large,
                                  fullWidth: true,
                                  feedback: HeroFeedback.scale,
                                  onPressed: HapticFeedback.lightImpact,
                                  child: _PreviewText(
                                    'Continue',
                                    layoutInDevicePixels: true,
                                    style: _heroPaywallText(
                                      Colors.black,
                                      size: 18,
                                      line: 28,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                const _HeroPaywallLinks(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPaywallReveal extends StatelessWidget {
  const _HeroPaywallReveal({
    required this.animation,
    required this.startY,
    required this.child,
    this.snapshotController,
  });

  final Animation<double> animation;
  final double startY;
  final Widget child;
  final SnapshotController? snapshotController;

  Widget _surface() {
    final controller = snapshotController;
    if (controller == null) return child;
    // Reuse the raster during the entrance until a control needs to repaint.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) {
        if (focused) controller.allowSnapshotting = false;
      },
      child: Listener(
        onPointerDown: (_) => controller.allowSnapshotting = false,
        child: SnapshotWidget(
          controller: controller,
          mode: SnapshotMode.permissive,
          autoresize: true,
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Android dispatches touches during the fade delay. UIKit skips views
    // whose alpha is below one percent.
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    final minimumHitOpacity = android ? 0.0 : .01;
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        child: _surface(),
        builder: (_, child) => IgnorePointer(
          ignoring: animation.value < minimumHitOpacity,
          child: Transform.translate(
            offset: Offset(0, startY * (1 - animation.value)),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _HeroPaywallPhoto extends StatelessWidget {
  const _HeroPaywallPhoto();

  static const _asset = 'assets/native/paywall-showcase-bg.jpeg';
  static const _androidSigma = 50.0;
  static final _androidPhoto = _renderAndroidPhoto();
  static ui.Image? _cachedAndroidPhoto;

  static void warmAndroidPhoto() => _androidPhoto.ignore();

  static Future<ui.Image> _renderAndroidPhoto() async {
    final data = await rootBundle.load(_asset);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    try {
      final source = (await codec.getNextFrame()).image;
      try {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawImage(
          source,
          Offset.zero,
          Paint()
            ..imageFilter = ui.ImageFilter.blur(
              sigmaX: _androidSigma,
              sigmaY: _androidSigma,
              tileMode: TileMode.clamp,
            ),
        );
        final picture = recorder.endRecording();
        try {
          return _cachedAndroidPhoto = await picture.toImage(
            source.width,
            source.height,
          );
        } finally {
          picture.dispose();
        }
      } finally {
        source.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform == TargetPlatform.android) {
      if (_cachedAndroidPhoto case final image?) {
        return RawImage(image: image, fit: BoxFit.cover);
      }
      return FutureBuilder<ui.Image>(
        future: _androidPhoto,
        builder: (_, snapshot) => snapshot.hasError
            ? _blurredAsset(_androidSigma)
            : RawImage(image: snapshot.data, fit: BoxFit.cover),
      );
    }
    return _blurredAsset(25);
  }

  Widget _blurredAsset(double sourceSigma) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final scale = math.max(
          constraints.maxWidth / 736,
          constraints.maxHeight / 1308,
        );
        final sigma = sourceSigma * scale;
        return ImageFiltered(
          imageFilter: ui.ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: TileMode.clamp,
          ),
          child: Image.asset(
            _asset,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        );
      },
    );
  }
}

class _HeroPaywallHeader extends StatelessWidget {
  const _HeroPaywallHeader({required this.safeTop});

  final double safeTop;

  @override
  Widget build(BuildContext context) {
    const backHitSlop = 16.0;
    const chevronSize = 28.0;
    final android = Theme.of(context).platform == TargetPlatform.android;
    return Stack(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            _heroPaywallGutter,
            safeTop + _heroPaywallSafeSpacing,
            _heroPaywallGutter,
            0,
          ),
          child: Column(
            spacing: 12,
            children: [
              Center(
                child: Opacity(
                  opacity: .9,
                  child: Image.asset(
                    'assets/native/logo-dark.png',
                    height: 24,
                    semanticLabel: 'HeroUI',
                  ),
                ),
              ),
              _PreviewText(
                'UNLOCK PREMIUM FEATURES',
                layoutInDevicePixels: true,
                textAlign: TextAlign.center,
                style: _heroPaywallText(
                  const Color(0xff3f3f46),
                  size: 14,
                  line: 20,
                  tracking: .7,
                  weight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: safeTop,
          left: _heroPaywallGutter - backHitSlop,
          child: Semantics(
            container: true,
            label: 'Back',
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: Navigator.of(context).pop,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  backHitSlop,
                  _heroPaywallSafeSpacing,
                  backHitSlop,
                  backHitSlop,
                ),
                child: SizedBox(
                  width: chevronSize,
                  // The Android Feather glyph has a taller line box.
                  height: android ? 29.5 : chevronSize,
                  child: const Center(
                    child: Icon(
                      _showcaseChevronLeft,
                      color: Colors.black,
                      size: chevronSize,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroPaywallMaterial extends StatelessWidget {
  const _HeroPaywallMaterial({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 80,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (ios)
              const HeroGlassView(
                intensity: 100,
                tint: HeroGlassTint.systemThinMaterialDark,
              )
            else
              const ColoredBox(color: Color(0xb2252525)),
            // Match the fixed-height native glass container and clip its
            // content if accessibility text needs more room.
            OverflowBox(maxHeight: double.infinity, child: child),
          ],
        ),
      ),
    );
  }
}

class _HeroPaywallPlan extends StatelessWidget {
  const _HeroPaywallPlan({required this.access, required this.selected});

  final _HeroPaywallAccess access;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final yearly = access == _HeroPaywallAccess.yearly;
    final title = yearly ? 'Yearly Access' : 'Monthly Access';
    final detail = yearly ? r'Just $120.00 per year' : r'Just $12.00 per month';
    final price = yearly ? r'$10.00' : r'$12.00';
    final label = _heroPaywallText(_heroPaywallWhite, weight: FontWeight.w600);
    final note = _heroPaywallText(_heroPaywallDetail, size: 14, line: 20);
    Widget copy(String heading, String caption) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PreviewText(heading, style: label, layoutInDevicePixels: true),
        _PreviewText(caption, style: note, layoutInDevicePixels: true),
      ],
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? _heroPaywallWhite : const Color(0xff364153),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: _HeroPaywallMaterial(
              child: HeroRadio<_HeroPaywallAccess>(
                value: access,
                semanticLabel: '$title, $detail, $price per month',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    spacing: 12,
                    children: [
                      const HeroRadioIndicator(),
                      Expanded(
                        child: OverflowBox(
                          alignment: AlignmentDirectional.centerStart,
                          fit: OverflowBoxFit.deferToChild,
                          maxWidth: double.infinity,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            spacing: 12,
                            children: [
                              copy(title, detail),
                              copy(price, 'per month'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (yearly)
          Positioned(
            top: -10,
            right: 24,
            child: IgnorePointer(
              child: HeroChip(
                label: 'BEST OFFER',
                size: HeroSize.small,
                decoration: const ShapeDecoration(
                  color: Color(0xffe60046),
                  shape: StadiumBorder(),
                ),
                labelStyle: _heroPaywallText(
                  Colors.white,
                  size: 12,
                  line: 16,
                  weight: FontWeight.w500,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HeroPaywallLinks extends StatelessWidget {
  const _HeroPaywallLinks();

  @override
  Widget build(BuildContext context) {
    const fontSize = 14.0;
    final style = _heroPaywallText(
      _heroPaywallFooterInk,
      size: fontSize,
      line: 20,
    );
    final scaler = _previewTextScaler(context, double.infinity);
    final separator = ExcludeSemantics(
      child: scaler is AndroidTextScaler
          ? _androidSeparator(style, scaler, fontSize)
          : _PreviewText('•', style: style, layoutInDevicePixels: true),
    );
    return OverflowBox(
      minWidth: 0,
      maxWidth: double.infinity,
      fit: OverflowBoxFit.deferToChild,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          HeroLinkButton(
            size: HeroSize.small,
            animate: false,
            onPressed: HapticFeedback.lightImpact,
            child: _PreviewText(
              'Terms of Use',
              style: style,
              layoutInDevicePixels: true,
            ),
          ),
          separator,
          HeroLinkButton(
            size: HeroSize.small,
            animate: false,
            onPressed: HapticFeedback.lightImpact,
            child: _PreviewText(
              'Privacy Policy',
              style: style,
              layoutInDevicePixels: true,
            ),
          ),
          separator,
          HeroLinkButton(
            size: HeroSize.small,
            animate: false,
            onPressed: HapticFeedback.lightImpact,
            child: _PreviewText(
              'Restore Purchases',
              style: style,
              layoutInDevicePixels: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _androidSeparator(
    TextStyle style,
    AndroidTextScaler scaler,
    double fontSize,
  ) {
    final density = scaler.devicePixelRatio;
    final size = scaler.scale(fontSize);
    if (size == 0) return const SizedBox.shrink();
    final padding = scaler.fontPaddingInPixels(fontSize);
    final height = (padding.ascent + padding.descent).toDouble();
    // Native renders these as unstyled text with padding above and below
    // the baseline. The explicit link line height only applies to the links.
    return AndroidTextPixelLayout(
      density: density,
      child: SizedBox(
        height: height,
        child: Baseline(
          baseline: padding.ascent.toDouble(),
          baselineType: TextBaseline.alphabetic,
          child: Text(
            '•',
            style: style.copyWith(
              fontSize: size,
              height: height / (size * density),
            ),
            textScaler: TextScaler.linear(density),
          ),
        ),
      ),
    );
  }
}
