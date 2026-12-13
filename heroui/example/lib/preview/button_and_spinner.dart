part of '../main.dart';

void _sampleAction() {}

const _spinnerVariants = <_UsageVariant>[
  (
    label: 'Sizes',
    content: _SampleRow(
      children: [
        HeroSpinner(
          size: HeroSize.small,
          semanticLabel: 'Small loading indicator',
        ),
        HeroSpinner(semanticLabel: 'Medium loading indicator'),
        HeroSpinner(
          size: HeroSize.large,
          semanticLabel: 'Large loading indicator',
        ),
      ],
    ),
  ),
  (label: 'Colors', content: _SpinnerColors()),
  (
    label: 'Custom colors',
    content: _SampleRow(
      children: [
        HeroSpinner(color: Color(0xff8b5cf6)),
        HeroSpinner(color: Color(0xffec4899)),
        HeroSpinner(color: Color(0xff10b981)),
      ],
    ),
  ),
  (label: 'With custom content', content: _SpinnerCustomContent()),
  (label: 'Animation speed', content: _SpinnerSpeeds()),
];

class _SpinnerColors extends StatelessWidget {
  const _SpinnerColors();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return _SampleRow(
      children: [
        const HeroSpinner(),
        HeroSpinner(color: tokens.success),
        HeroSpinner(color: tokens.warning),
        HeroSpinner(color: tokens.danger),
      ],
    );
  }
}

class _SpinnerCustomContent extends StatelessWidget {
  const _SpinnerCustomContent();

  @override
  Widget build(BuildContext context) {
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    // Match the Apple Color Emoji metrics of the native 28-point text line.
    final fontSize = ios ? 22.0 : 20.0;
    return _SampleRow(
      children: [
        HeroSpinner(
          speed: .7,
          indicator: Icon(
            const IconData(0xf51a, fontFamily: 'PreviewIonicons'),
            size: 24,
            color: HeroTheme.of(context).foreground,
          ),
        ),
        HeroSpinner(
          size: HeroSize.large,
          speed: .7,
          indicator: Transform.translate(
            offset: ios ? const Offset(-1 / 3, -1 / 3) : Offset.zero,
            child: _PreviewText(
              '⏳',
              layoutInDevicePixels: true,
              style: TextStyle(
                fontSize: fontSize,
                height: 28 / fontSize,
                letterSpacing: 0,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SpinnerSpeeds extends StatelessWidget {
  const _SpinnerSpeeds();

  @override
  Widget build(BuildContext context) => _SampleRow(
    children: [
      for (final (speed, title) in const [
        (.5, '0.5x'),
        (1.0, '1x'),
        (2.0, '2x'),
      ])
        Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            HeroSpinner(speed: speed),
            _PreviewText(
              title,
              style: TextStyle(
                color: HeroTheme.of(context).muted,
                fontSize: 12,
                height: 16 / 12,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
    ],
  );
}

class _SampleRow extends StatelessWidget {
  const _SampleRow({
    required this.children,
    this.spacing = 16,
    this.crossAxisAlignment = WrapCrossAlignment.start,
  });

  final List<Widget> children;
  final double spacing;
  final WrapCrossAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: crossAxisAlignment,
    spacing: spacing,
    runSpacing: spacing,
    children: children,
  );
}

class _PreviewButtonText extends StatelessWidget {
  const _PreviewButtonText(this.label, {this.style});

  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) =>
      _PreviewText(label, style: _previewPlatformLabelStyle(style));
}

final _buttonVariants = <_UsageVariant>[
  (
    label: 'Sizes',
    content: _ButtonColumn(
      children: [
        HeroButton(
          size: HeroSize.small,
          onPressed: _sampleAction,
          child: _PreviewButtonText('Small Button'),
        ),
        HeroButton(
          onPressed: _sampleAction,
          child: _PreviewButtonText('Medium Button'),
        ),
        HeroButton(
          size: HeroSize.large,
          onPressed: _sampleAction,
          child: _PreviewButtonText('Large Button'),
        ),
      ],
    ),
  ),
  (
    label: 'Variants',
    content: _ButtonColumn(
      spacing: 24,
      children: [
        HeroButton(
          onPressed: _sampleAction,
          child: _PreviewButtonText('Primary'),
        ),
        HeroButton(
          variant: HeroButtonVariant.secondary,
          onPressed: _sampleAction,
          child: _PreviewButtonText('Secondary'),
        ),
        HeroButton(
          variant: HeroButtonVariant.tertiary,
          onPressed: _sampleAction,
          child: _PreviewButtonText('Tertiary'),
        ),
        HeroButton(
          variant: HeroButtonVariant.outline,
          onPressed: _sampleAction,
          child: _PreviewButtonText('Outline'),
        ),
        HeroButton(
          variant: HeroButtonVariant.ghost,
          onPressed: _sampleAction,
          child: _PreviewButtonText('Ghost'),
        ),
        HeroButton(
          variant: HeroButtonVariant.danger,
          onPressed: _sampleAction,
          child: _PreviewButtonText('Danger'),
        ),
        HeroButton(
          variant: HeroButtonVariant.dangerSoft,
          onPressed: _sampleAction,
          child: _PreviewButtonText('Danger Soft'),
        ),
      ],
    ),
  ),
  (label: 'Disabled state', content: _DisabledButtons()),
  (label: 'Width/alignment control', content: _ButtonAlignment()),
  (
    label: 'With icons',
    content: _ButtonColumn(
      children: [
        HeroButton(
          onPressed: _sampleAction,
          icon: _PreviewTintedGlyph('button-plus', size: 16),
          child: _PreviewButtonText('Add Member'),
        ),
        HeroButton(
          onPressed: _sampleAction,
          variant: HeroButtonVariant.secondary,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              _PreviewButtonText('Download'),
              Builder(
                builder: (context) => _PreviewTintedGlyph(
                  'button-arrow-down-to-square',
                  size: 16,
                  color: HeroTheme.of(context).accent,
                ),
              ),
            ],
          ),
        ),
        HeroButton(
          onPressed: _sampleAction,
          variant: HeroButtonVariant.danger,
          icon: _PreviewTintedGlyph('button-trash', size: 15),
          child: _PreviewButtonText('Delete'),
        ),
      ],
    ),
  ),
  (
    label: 'Icon only',
    content: Builder(
      builder: (context) => _SampleRow(
        spacing: 32,
        children: [
          HeroButton(
            onPressed: _sampleAction,
            size: HeroSize.small,
            isIconOnly: true,
            semanticLabel: 'Attach file',
            child: _PreviewTintedGlyph('button-paper-clip', size: 16),
          ),
          HeroButton(
            onPressed: _sampleAction,
            variant: HeroButtonVariant.secondary,
            isIconOnly: true,
            semanticLabel: 'Favorite',
            child: _PreviewTintedGlyph(
              'button-heart-fill',
              size: 18,
              color: HeroTheme.of(context).danger,
            ),
          ),
          HeroButton(
            onPressed: _sampleAction,
            size: HeroSize.large,
            variant: HeroButtonVariant.danger,
            isIconOnly: true,
            semanticLabel: _previewText(context, 'Delete'),
            child: _PreviewTintedGlyph('button-trash', size: 18),
          ),
        ],
      ),
    ),
  ),
  (label: 'Custom styling', content: _StyledButtons()),
  (label: 'Layout transitions demo', content: _DownloadButton()),
];

class _DisabledButtons extends StatelessWidget {
  const _DisabledButtons();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return _ButtonColumn(
      children: [
        HeroButton(
          icon: HeroSpinner(
            size: HeroSize.small,
            color: tokens.accentForeground,
            semanticLabel: null,
          ),
          child: const _PreviewButtonText('Loading'),
        ),
        HeroButton(
          variant: HeroButtonVariant.secondary,
          icon: HeroSpinner(
            size: HeroSize.small,
            color: tokens.accent,
            semanticLabel: null,
          ),
          child: const _PreviewButtonText('Loading'),
        ),
        HeroButton(
          variant: HeroButtonVariant.tertiary,
          icon: _PreviewTintedGlyph(
            'button-circle-info-fill',
            size: 16,
            color: tokens.muted,
          ),
          child: const _PreviewButtonText('Access Denied'),
        ),
      ],
    );
  }
}

class _ButtonColumn extends StatelessWidget {
  const _ButtonColumn({required this.children, this.spacing = 32});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: children,
    ),
  );
}

class _ButtonAlignment extends StatelessWidget {
  const _ButtonAlignment();

  @override
  Widget build(BuildContext context) => _ButtonColumn(
    children: [
      const HeroButton(
        onPressed: _sampleAction,
        child: _PreviewButtonText('Full Width Button'),
      ),
      Column(
        children: [
          for (final (alignment, title) in const [
            (AlignmentDirectional.centerStart, 'Start'),
            (AlignmentDirectional.center, 'Center'),
            (AlignmentDirectional.centerEnd, 'End'),
          ])
            Align(
              alignment: alignment,
              child: HeroButton(
                size: HeroSize.small,
                variant: HeroButtonVariant.secondary,
                onPressed: _sampleAction,
                child: _PreviewButtonText(title),
              ),
            ),
        ],
      ),
    ],
  );
}

class _StyledButtons extends StatelessWidget {
  const _StyledButtons();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    const gradientLabel = _PreviewButtonText(
      'Gradient',
      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
    );
    return _ButtonColumn(
      children: [
        HeroTheme(
          light: tokens.copyWith(
            accent: const Color(0xff9810fa),
            accentForeground: Colors.white,
          ),
          dark: tokens.copyWith(
            accent: const Color(0xff9810fa),
            accentForeground: Colors.white,
          ),
          child: const HeroButton(
            onPressed: _sampleAction,
            highlightAnimation: HeroPressHighlightAnimation(
              color: Color(0xffc084fc),
              opacity: .5,
            ),
            child: _PreviewButtonText(
              'Custom Purple',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        HeroButton(
          onPressed: _sampleAction,
          feedback: HeroFeedback.ripple,
          pressColor: Colors.white,
          rippleAnimation: const HeroPressRippleAnimation(
            opacity: (start: 0, peak: .5, end: 0),
          ),
          backgroundDecoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff0d9488), Color(0xffec4899)],
            ),
          ),
          // Native Android's text intercepts the sibling ripple overlay.
          child: Theme.of(context).platform == TargetPlatform.android
              ? const HeroIgnoreRipple(child: gradientLabel)
              : gradientLabel,
        ),
        HeroTheme(
          light: tokens.copyWith(
            accent: const Color(0xff0a0a0a),
            accentForeground: const Color(0xfffafafa),
            surfaceRadius: 6,
          ),
          dark: tokens.copyWith(
            accent: const Color(0xfffafafa),
            accentForeground: const Color(0xff0a0a0a),
            surfaceRadius: 6,
          ),
          child: const HeroButton(
            onPressed: _sampleAction,
            feedback: HeroFeedback.scale,
            icon: _PreviewTintedGlyph('button-shopping-cart', size: 18),
            child: _PreviewButtonText('Add to Cart'),
          ),
        ),
      ],
    );
  }
}

class _DownloadButton extends StatefulWidget {
  const _DownloadButton();

  @override
  State<_DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<_DownloadButton>
    implements TickerProvider {
  static const _downloadDuration = Duration(seconds: 3);
  static const _spring = SpringDescription(
    mass: 4,
    stiffness: 900,
    damping: 120,
  );
  late final _morph = AnimationController.unbounded(vsync: this);
  final _completions = <Timer>{};
  bool _working = false;

  // The layout spring finishes while another variant is selected. The
  // spinner itself still follows the page's ticker mode.
  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);

  void _settleWidth(double target) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _morph.value = target;
      return;
    }
    _morph.animateWith(
      HeroNativeSpringSimulation(
        _spring,
        _morph.value,
        target,
        _morph.velocity,
      ).withFrameStepLimit(),
    );
  }

  void _start() {
    // Every press starts its own completion timer in the Native demo.
    late final Timer completion;
    completion = Timer(_downloadDuration, () {
      _completions.remove(completion);
      if (_working) _finish();
    });
    _completions.add(completion);
    if (_working) return;
    setState(() => _working = true);
    _settleWidth(1);
  }

  void _finish() {
    setState(() => _working = false);
    _settleWidth(0);
  }

  @override
  void dispose() {
    for (final completion in _completions) {
      completion.cancel();
    }
    _morph.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = _previewText(context, 'Download now');
    final media = MediaQuery.of(context);
    final androidTextScaler =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android
        ? AndroidTextScaler(media.textScaler, media.devicePixelRatio)
        : null;
    final style = Theme.of(context).textTheme.labelLarge!.copyWith(
      color: HeroTheme.of(context).accentForeground,
      fontSize: 16,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      height: androidTextScaler?.lineHeightFactor(16, 24) ?? 1.5,
    );
    final labelStyle = _previewPlatformLabelStyle(style) ?? style;
    final direction = Directionality.of(context);
    final measurement = TextPainter(
      text: TextSpan(text: label, style: labelStyle),
      textDirection: direction,
      textScaler: androidTextScaler ?? media.textScaler,
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final labelWidth = measurement.width;
    measurement.dispose();

    final radius = BorderRadius.circular(HeroTheme.of(context).surfaceRadius);
    final shape = Theme.of(context).platform == TargetPlatform.iOS
        ? RoundedSuperellipseBorder(borderRadius: radius)
        : RoundedRectangleBorder(borderRadius: radius);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final restingWidth = math.min(labelWidth + 32, maxWidth);
        final loadingWidth = math.min(48.0, maxWidth);
        final labelLimit = math.max(0.0, restingWidth - 32);
        return AnimatedBuilder(
          animation: _morph,
          child: ClipPath(
            clipper: ShapeBorderClipper(shape: shape),
            child: HeroButton(
              key: const ValueKey('download-demo-action'),
              fullWidth: true,
              feedbackLayoutSize: Size(
                _working ? loadingWidth : restingWidth,
                48,
              ),
              onPressed: _start,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (!_working)
                    OverflowBox(
                      key: const ValueKey('download-label'),
                      alignment: Alignment.centerLeft,
                      maxWidth: labelLimit,
                      child: Text(
                        label,
                        style: labelStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  OverflowBox(
                    key: const ValueKey('download-spinner'),
                    alignment: Alignment.centerLeft,
                    minWidth: 24,
                    maxWidth: 24,
                    child: Transform.translate(
                      // Native interpolates the frame while the child stays
                      // centered in the leftmost 48 points.
                      offset: const Offset(-4, 0),
                      child: HeroSpinner(
                        visible: _working,
                        color: Colors.white,
                        semanticLabel: null,
                        entering: const HeroSpinnerMotion(
                          delay: Duration(milliseconds: 50),
                          duration: Duration(milliseconds: 300),
                          curve: heroNativeEaseInOutQuad,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          builder: (context, child) => SizedBox(
            width: ui.lerpDouble(
              restingWidth,
              loadingWidth,
              _morph.value.clamp(0.0, 1.0),
            ),
            height: 48,
            child: child,
          ),
        );
      },
    );
  }
}
