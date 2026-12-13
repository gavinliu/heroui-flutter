part of '../main.dart';

const _depthLayoutSpring = SpringDescription(
  mass: 2,
  stiffness: 1000,
  damping: 70,
);
const _accordionCustomEntryDuration = Duration(milliseconds: 350);

const _accordionVariants = <_UsageVariant>[
  (label: 'Default variant', content: _AccordionPreview(initiallyOpen: {1})),
  (label: 'Surface variant', content: _AccordionPreview(surface: true)),
  (
    label: 'Multiple selection',
    content: _AccordionPreview(
      surface: true,
      multiple: true,
      limit: 3,
      initiallyOpen: {0, 2},
    ),
  ),
  (
    label: 'Without separators',
    content: _AccordionPreview(hideSeparator: true, limit: 3),
  ),
  (
    label: 'Custom indicator',
    content: _AccordionPreview(surface: true, customIndicator: true, limit: 2),
  ),
  (
    label: 'Custom entering animation',
    content: _AccordionPreview(surface: true, customEntrance: true, limit: 3),
  ),
  (
    label: 'With depth effect',
    content: _AccordionPreview(depthExample: true, initiallyOpen: {1}),
  ),
];

const _orderQuestions = [
  (
    'How do I place an order?',
    'accordion-shopping-bag',
    "Add items to your cart, then open checkout to pay by card or wallet. We'll email your confirmation within a few minutes.",
  ),
  (
    'Can I modify or cancel my order?',
    'accordion-receipt',
    "You can change or cancel an order free of charge within two hours of placing it. After that your parcel may already be packed, so contact support and we'll help where we can.",
  ),
  (
    'How much does shipping cost?',
    'accordion-box',
    r"Standard delivery is free on orders over $50. Below that it's a flat $4.99.",
  ),
  (
    'Do you ship internationally?',
    'accordion-planet-earth',
    'We deliver to more than 60 countries, usually within 7 to 14 business days. Any customs duties are calculated and shown at checkout before you pay.',
  ),
];

const _craftQuestions = [
  (
    'What is design engineering?',
    'accordion-three-diagonal',
    'The intersection of creative vision and technical implementation - empowering you to identify interface challenges and craft solutions from scratch.',
  ),
  (
    'What defines UI craftsmanship?',
    'accordion-cubes-three',
    "The art of building things with excellence - achieving platform mastery so you're never constrained by frameworks or tooling",
  ),
  (
    'Why is craftsmanship important?',
    'accordion-magic-wand',
    "Because it transcends mere functionality - it's about creating experiences that feel intuitive: accessible, robust and maintainable.",
  ),
  (
    'Who should embrace this?',
    'accordion-persons',
    'Creative coders and technical designers - individuals prepared to move beyond copy-paste solutions and evolve into builders who *can create anything*.',
  ),
];

class _AccordionPreview extends StatefulWidget {
  const _AccordionPreview({
    this.surface = false,
    this.multiple = false,
    this.hideSeparator = false,
    this.customIndicator = false,
    this.customEntrance = false,
    this.depthExample = false,
    this.limit = 4,
    this.initiallyOpen = const {},
  });

  final bool surface,
      multiple,
      hideSeparator,
      customIndicator,
      customEntrance,
      depthExample;
  final int limit;
  final Set<int> initiallyOpen;

  @override
  State<_AccordionPreview> createState() => _AccordionPreviewState();
}

class _AccordionPreviewState extends State<_AccordionPreview> {
  static const _answerFontSize = 16.0;
  static const _answerInset = 28.0;

  late Set<int> _open = widget.initiallyOpen;
  Stopwatch? _depthSpinClock;
  bool _depth = true;
  @override
  Widget build(BuildContext context) {
    final horizontalPadding = widget.depthExample || widget.surface
        ? 20.0
        : 12.0;
    final accordion = _withMaxFontSizeMultiplier(
      context,
      1,
      _buildAccordion(context, horizontalPadding),
    );
    if (!widget.depthExample) return _SampleColumn(children: [accordion]);

    return _PreviewStateToggle(
      label: 'Depth',
      description: 'Enable depth effect for the accordion',
      value: _depth,
      onChanged: (value) => setState(() => _depth = value),
      child: SingleChildScrollView(primary: false, child: accordion),
    );
  }

  Widget _buildAccordion(BuildContext context, double horizontalPadding) {
    final tokens = HeroTheme.of(context);
    final isDefault =
        !widget.depthExample && !widget.surface && !widget.hideSeparator;
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final questions = widget.depthExample ? _craftQuestions : _orderQuestions;
    final answerPadding = widget.depthExample
        ? EdgeInsets.zero
        : const EdgeInsets.symmetric(horizontal: _answerInset);
    return HeroAccordion<int>(
      items: [
        for (final (index, (title, icon, answer))
            in questions.take(widget.limit).indexed)
          HeroAccordionItem(
            value: index,
            title: Row(
              spacing: 12,
              children: [
                _PreviewTintedGlyph(icon, size: 16, color: tokens.muted),
                Expanded(
                  child: IosTextLayout(
                    child: _PreviewText(
                      title,
                      style: _previewPlatformLabelStyle(
                        TextStyle(
                          color: tokens.foreground,
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          height: 1.5,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            content: Padding(
              padding: answerPadding,
              child: IosTextLayout(
                child: _PreviewText(
                  answer,
                  style: _previewPlatformLabelStyle(
                    TextStyle(
                      color: tokens.muted,
                      fontSize: _answerFontSize,
                      height: 26 / _answerFontSize,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
            ),
            indicatorBuilder: widget.customIndicator || widget.depthExample
                ? (context, expanded) => _AccordionIcon(
                    expanded: expanded,
                    rotate: widget.depthExample,
                    spinClock: _depthSpinClock,
                  )
                : null,
            indicatorSpring: widget.customEntrance
                ? SpringDescription(
                    mass: 3,
                    stiffness: 900,
                    damping: 60 - index * 10.0,
                  )
                : null,
            contentEnterDuration: widget.customEntrance
                ? _accordionCustomEntryDuration
                : const Duration(milliseconds: 200),
            contentEnterCurve: widget.customEntrance
                ? Curves.linear
                : Curves.easeOut,
            contentTransition: widget.customEntrance
                ? (_, animation, child) => _AccordionEntryMotion(
                    index: index,
                    expanded: true,
                    exitOpacity: animation,
                    child: child,
                  )
                : null,
            contentExitTransition: widget.customEntrance
                ? (_, animation, child) => _AccordionEntryMotion(
                    index: index,
                    expanded: false,
                    exitOpacity: animation,
                    child: child,
                  )
                : null,
          ),
      ],
      expandedValues: widget.depthExample ? _open : null,
      defaultExpandedValues: widget.initiallyOpen,
      onChanged: widget.depthExample ? _updateSelection : null,
      selectionMode: widget.multiple
          ? HeroAccordionSelectionMode.multiple
          : HeroAccordionSelectionMode.single,
      variant: widget.surface
          ? HeroAccordionVariant.surface
          : HeroAccordionVariant.defaultVariant,
      hideSeparator: widget.hideSeparator || widget.depthExample,
      layoutSpring: widget.depthExample
          ? _depthLayoutSpring
          : const SpringDescription(mass: 4, stiffness: 1600, damping: 140),
      horizontalPadding: horizontalPadding,
      scaleTitleOnPress: isDefault,
      pressColor: isDefault
          ? (dark ? const Color(0xffd4d4d8) : const Color(0xff3f3f46))
                .withValues(alpha: .05)
          : null,
      itemBuilder: widget.depthExample ? _depthItem : null,
    );
  }

  void _updateSelection(Set<int> value) {
    setState(() {
      _open = value;
      _depthSpinClock = null;
      if (widget.depthExample && value.isNotEmpty) {
        final clock = GestureBinding.instance.samplingClock.stopwatch()
          ..start();
        _depthSpinClock = clock;
        // Sample before the frame builds so layout work cannot advance it.
        SchedulerBinding.instance.scheduleFrameCallback((_) => clock.stop());
      }
    });
  }

  Widget _depthItem(
    BuildContext context,
    int index,
    bool expanded,
    Widget child,
  ) {
    final tokens = HeroTheme.of(context);
    final last = index == _craftQuestions.length - 1;
    final beforeSelected = _open.contains(index + 1);
    final afterSelected = _open.contains(index - 1);
    final divider = !last && !beforeSelected && !expanded;
    final margin = _depth ? 16.0 : 24.0;
    final medium = Radius.circular(tokens.surfaceRadius * 2 / 3);
    final radius = BorderRadius.vertical(
      top: expanded || index == 0 || afterSelected ? medium : Radius.zero,
      bottom: expanded || beforeSelected
          ? medium
          : last
          ? Radius.circular(tokens.surfaceRadius)
          : Radius.zero,
    );
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final shape = RoundedSuperellipseBorder(borderRadius: radius);
    final surface = DecoratedBox(
      decoration: ios
          ? ShapeDecoration(color: tokens.surface, shape: shape)
          : BoxDecoration(color: tokens.surface, borderRadius: radius),
      child: child,
    );
    return _AccordionDepthScale(
      key: const ValueKey('accordion-depth-scale'),
      scale: _depth && !expanded ? .9 : 1,
      child: _AccordionDepthSpacing(
        spacing: expanded ? margin : 0,
        top: index != 0,
        bottom: !last,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (ios)
              // Fabric masks both the non-uniform background and its view.
              ClipPath(
                clipper: ShapeBorderClipper(shape: shape),
                clipBehavior: radius.topLeft != radius.bottomLeft && _depth
                    ? Clip.antiAliasWithSaveLayer
                    : Clip.none,
                child: surface,
              )
            else
              surface,
            if (divider) _depthDivider(context, ios, tokens),
          ],
        ),
      ),
    );
  }

  Widget _depthDivider(BuildContext context, bool ios, HeroTokens tokens) {
    final density = MediaQuery.devicePixelRatioOf(context);
    final hairline = 1 / density;
    final useTransformedLayer = ios && _depth;
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    final inset = 12 * density;
    final left = inset.round() / density;
    final right = ((2 * inset).round() - inset.round()) / density;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _previewDuration(context, 200),
      curve: heroNativeEaseInOutQuad,
      builder: (_, opacity, child) {
        if (!android) return Opacity(opacity: opacity, child: child);
        if (opacity == 1) return child!;
        // The scaled line needs to repaint as its position changes, even
        // during the fade. A retained opacity layer would cache its coverage.
        return ColorFiltered(
          colorFilter: ColorFilter.mode(
            Colors.white.withValues(alpha: opacity),
            BlendMode.dstIn,
          ),
          child: child,
        );
      },
      child: Stack(
        key: const ValueKey('accordion-depth-divider'),
        clipBehavior: Clip.none,
        children: [
          PositionedDirectional(
            start: 0,
            end: 0,
            top: 0,
            height: hairline + (_depth ? 12 : 0),
            child: useTransformedLayer
                ? CustomPaint(painter: _AccordionLayerFill(tokens.surface))
                : ColoredBox(color: tokens.surface),
          ),
          Padding(
            padding: android
                ? EdgeInsets.only(left: left, right: right)
                : const EdgeInsets.symmetric(horizontal: 12),
            child: useTransformedLayer
                ? SizedBox(
                    height: hairline,
                    child: CustomPaint(
                      painter: _AccordionLayerFill(tokens.separator),
                    ),
                  )
                : const HeroSeparator(),
          ),
        ],
      ),
    );
  }
}

class _AccordionDepthScale extends StatefulWidget {
  const _AccordionDepthScale({
    super.key,
    required this.scale,
    required this.child,
  });

  final double scale;
  final Widget child;

  @override
  State<_AccordionDepthScale> createState() => _AccordionDepthScaleState();
}

class _AccordionDepthScaleState extends State<_AccordionDepthScale>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 200);

  late final _progress = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );
  late double _from = widget.scale;
  double _durationFactor = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && _progress.isAnimating) {
      _progress.value = 1;
    }
  }

  @override
  void didUpdateWidget(_AccordionDepthScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scale == oldWidget.scale) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = 1;
      return;
    }

    final eased = Curves.easeOut.transform(_progress.value);
    _from += (oldWidget.scale - _from) * eased;
    // Both targets alternate, so an in-flight change always reverses the
    // active CSS transition. Keep its shortening factor across reversals.
    _durationFactor = _progress.isAnimating
        ? 1 - _durationFactor * (1 - eased)
        : 1;
    final duration = _duration * _durationFactor;
    if (duration == Duration.zero) {
      _progress.value = 1;
      return;
    }
    _progress.duration = duration;
    _progress.forward(from: 0);
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    builder: (_, child) => Transform.scale(
      scale: _progress.value == 1
          ? widget.scale
          : _from +
                (widget.scale - _from) *
                    Curves.easeOut.transform(_progress.value),
      child: child,
    ),
    child: widget.child,
  );
}

class _AccordionDepthSpacing extends StatefulWidget {
  const _AccordionDepthSpacing({
    required this.spacing,
    required this.top,
    required this.bottom,
    required this.child,
  });

  final double spacing;
  final bool top, bottom;
  final Widget child;

  @override
  State<_AccordionDepthSpacing> createState() => _AccordionDepthSpacingState();
}

class _AccordionDepthSpacingState extends State<_AccordionDepthSpacing>
    with SingleTickerProviderStateMixin {
  late final _spacing = AnimationController.unbounded(
    vsync: this,
    value: widget.spacing,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _spacing.value = widget.spacing;
    }
  }

  @override
  void didUpdateWidget(_AccordionDepthSpacing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.spacing == oldWidget.spacing) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _spacing.value = widget.spacing;
      return;
    }
    _spacing.animateWith(
      HeroNativeSpringSimulation(
        _depthLayoutSpring,
        _spacing.value,
        widget.spacing,
        _spacing.velocity,
      ).withFrameStepLimit(),
    );
  }

  @override
  void dispose() {
    _spacing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _spacing,
    builder: (_, child) {
      final spacing = math.max(0.0, _spacing.value);
      return Padding(
        padding: EdgeInsets.only(
          top: widget.top ? spacing : 0,
          bottom: widget.bottom ? spacing : 0,
        ),
        child: child,
      );
    },
    child: widget.child,
  );
}

class _AccordionLayerFill extends CustomPainter {
  const _AccordionLayerFill(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // These rectangular Fabric layers disable edge AA for pure scale/translation.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = color
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(_AccordionLayerFill oldDelegate) =>
      color != oldDelegate.color;
}

class _AccordionIcon extends StatelessWidget {
  const _AccordionIcon({
    required this.expanded,
    required this.rotate,
    required this.spinClock,
  });

  final bool expanded;
  final bool rotate;
  final Stopwatch? spinClock;

  @override
  Widget build(BuildContext context) {
    final color = HeroTheme.of(context).muted;
    final spinning = expanded && rotate;
    return SizedBox.square(
      dimension: 20,
      child: LayoutTransition(
        alignment: Alignment.center,
        animateOnMount: true,
        enterDuration: const Duration(milliseconds: 200),
        enterCurve: const _AccordionInOutEase(),
        enterScale: spinning ? 1 : 0,
        exitDuration: const Duration(milliseconds: 200),
        exitCurve: const _AccordionInOutEase(),
        exitScale: 0,
        child: spinning
            ? _AccordionCrossSpin(
                key: const ValueKey('spin'),
                clock: spinClock,
                color: color,
              )
            : _PreviewTintedGlyph(
                expanded ? 'accordion-minus' : 'chip-plus',
                key: ValueKey(expanded),
                size: 14,
                color: color,
              ),
      ),
    );
  }
}

class _AccordionCrossSpin extends StatefulWidget {
  const _AccordionCrossSpin({
    super.key,
    required this.clock,
    required this.color,
  });

  final Stopwatch? clock;
  final Color color;

  @override
  State<_AccordionCrossSpin> createState() => _AccordionCrossSpinState();
}

class _AccordionCrossSpinState extends State<_AccordionCrossSpin> {
  // The selection can change before the frame that mounts the cross.
  late final _elapsedOnMount = widget.clock?.elapsed ?? Duration.zero;

  @override
  Widget build(BuildContext context) {
    final duration = _previewDuration(context, 250);
    final remaining = duration > _elapsedOnMount
        ? duration - _elapsedOnMount
        : Duration.zero;
    final initialProgress = duration == Duration.zero
        ? 1.0
        : 1 - remaining.inMicroseconds / duration.inMicroseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: initialProgress, end: 1),
      duration: remaining,
      builder: (_, elapsedProgress, child) {
        final progress = const _AccordionInOutEase().transform(elapsedProgress);
        return Opacity(
          opacity: .5 + .5 * progress,
          child: Transform.rotate(
            angle: (progress - 1) * 210 * math.pi / 180,
            child: child,
          ),
        );
      },
      child: _PreviewTintedGlyph('chip-x-mark', size: 14, color: widget.color),
    );
  }
}

class _AccordionEntryMotion extends StatefulWidget {
  const _AccordionEntryMotion({
    required this.index,
    required this.expanded,
    required this.exitOpacity,
    required this.child,
  });

  final int index;
  final bool expanded;
  final Animation<double> exitOpacity;
  final Widget child;

  @override
  State<_AccordionEntryMotion> createState() => _AccordionEntryMotionState();
}

class _AccordionEntryMotionState extends State<_AccordionEntryMotion>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: _accordionCustomEntryDuration,
  );
  double _start = 0;

  Curve get _curve => Interval(
    1 / 7,
    1,
    curve: widget.index == 2
        ? const _AccordionExpoOut()
        : const _AccordionInOutEase(),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else if (widget.expanded && _entrance.isDismissed) {
      _entrance.forward();
    }
  }

  @override
  void didUpdateWidget(_AccordionEntryMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expanded == oldWidget.expanded) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else if (widget.expanded) {
      _start = 0;
      _entrance.forward(from: 0);
    } else if (!_entrance.isCompleted) {
      // Reanimated's FadeOut keeps the unfinished transform. Its delay
      // restarts with the current transform as the new initial value.
      final progress = _curve.transform(_entrance.value);
      _start += (1 - _start) * progress;
      _entrance.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zoom = widget.index == 2;
    final value = _entrance
        .drive(CurveTween(curve: _curve))
        .drive(Tween(begin: _start, end: 1.0));
    final opacity = widget.expanded
        ? (zoom ? const AlwaysStoppedAnimation(1.0) : value)
        : widget.exitOpacity;
    return FadeTransition(
      opacity: opacity,
      child: zoom
          ? ScaleTransition(scale: value, child: widget.child)
          : AnimatedBuilder(
              animation: value,
              builder: (_, child) => Transform.translate(
                offset: Offset(
                  (widget.index == 0 ? 25 : -25) * (1 - value.value),
                  0,
                ),
                child: child,
              ),
              child: widget.child,
            ),
    );
  }
}

class _AccordionInOutEase extends Curve {
  const _AccordionInOutEase();

  @override
  double transformInternal(double t) => t < .5
      ? Curves.easeIn.transform(t * 2) / 2
      : 1 - Curves.easeIn.transform((1 - t) * 2) / 2;
}

class _AccordionExpoOut extends Curve {
  const _AccordionExpoOut();

  @override
  double transformInternal(double t) => 1 - math.pow(2, -10 * t).toDouble();
}
