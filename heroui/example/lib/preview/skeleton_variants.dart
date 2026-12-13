part of '../main.dart';

const _skeletonVariants = <_UsageVariant>[
  (label: 'Card skeleton', content: _SkeletonExample(_SkeletonCase.card)),
  (label: 'List skeleton', content: _SkeletonExample(_SkeletonCase.list)),
  (label: 'Text skeletons', content: _SkeletonExample(_SkeletonCase.text)),
  (
    label: 'Circular skeletons',
    content: _SkeletonExample(_SkeletonCase.avatar),
  ),
  (
    label: 'Custom shimmer configuration',
    content: _SkeletonExample(_SkeletonCase.shimmer),
  ),
  (
    label: 'Custom pulse configuration',
    content: _SkeletonExample(_SkeletonCase.pulse),
  ),
];

enum _SkeletonCase { card, list, text, avatar, shimmer, pulse }

class _SkeletonExample extends StatefulWidget {
  const _SkeletonExample(this.example);

  final _SkeletonCase example;

  @override
  State<_SkeletonExample> createState() => _SkeletonExampleState();
}

class _SkeletonExampleState extends State<_SkeletonExample> {
  bool _loading = true;
  HeroSkeletonVariant _motion = HeroSkeletonVariant.shimmer;

  @override
  Widget build(BuildContext context) {
    final custom =
        widget.example == _SkeletonCase.shimmer ||
        widget.example == _SkeletonCase.pulse;
    final sample = switch (widget.example) {
      _SkeletonCase.card => _SkeletonCard(loading: _loading, motion: _motion),
      _SkeletonCase.list => _SkeletonList(loading: _loading, motion: _motion),
      _SkeletonCase.text => _SkeletonText(loading: _loading, motion: _motion),
      _SkeletonCase.avatar => _SkeletonAvatars(
        loading: _loading,
        motion: _motion,
      ),
      _SkeletonCase.shimmer => _SkeletonCustomMotion(
        loading: _loading,
        pulse: false,
      ),
      _SkeletonCase.pulse => _SkeletonCustomMotion(
        loading: _loading,
        pulse: true,
      ),
    };

    return _PreviewStateToggle(
      label: 'Loading',
      description: 'Toggle skeleton loading state',
      value: _loading,
      onChanged: (value) => setState(() => _loading = value),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                primary: false,
                child: sample,
              ),
            ),
          ),
          if (!custom) ...[
            HeroRadioGroup<HeroSkeletonVariant>(
              value: _motion,
              onChanged: (value) => setState(() => _motion = value),
              child: Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  for (final (label, value) in const [
                    ('Shimmer', HeroSkeletonVariant.shimmer),
                    ('Pulse', HeroSkeletonVariant.pulse),
                    ('None', HeroSkeletonVariant.none),
                  ])
                    HeroRadio(
                      value: value,
                      compact: true,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 12,
                        children: [
                          const HeroRadioIndicator(),
                          MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1,
                            child: HeroLabel(
                              label: _previewText(context, label),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: HeroSeparator(),
            ),
          ],
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.loading, required this.motion});

  final bool loading;
  final HeroSkeletonVariant motion;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 360,
    child: Align(
      alignment: AlignmentDirectional.topCenter,
      child: HeroSkeletonGroup(
        isLoading: loading,
        variant: motion,
        borderRadius: BorderRadius.circular(6),
        child: _buildCard(context),
      ),
    ),
  );

  Widget _buildCard(BuildContext context) {
    // Keep the image bone's leading inset in its immediate layout parent,
    // where Native measures the shimmer origin.
    Widget inset(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: child,
    );

    return HeroCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          inset(
            Row(
              spacing: 12,
              children: [
                HeroSkeletonGroupItem(
                  width: 40,
                  height: 40,
                  borderRadius: BorderRadius.circular(20),
                  child: const HeroAvatar(
                    size: HeroSize.small,
                    semanticLabel: 'Sarah Mitchell',
                    image: AssetImage('assets/native/avatar-portrait-4.jpg'),
                  ),
                ),
                _SkeletonCardProfile(loading: loading),
              ],
            ),
          ),
          if (loading)
            // The Native header's two percentage-width bones reserve height
            // inside a leading-aligned, intrinsically zero-width column.
            const SizedBox(height: 32)
          else
            inset(
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1,
                child: Semantics(
                  container: true,
                  child: const _PreviewText(
                    'Bridging the Future',
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
            ),
          inset(
            HeroSkeletonGroupItem(
              width: double.infinity,
              height: 192,
              borderRadius: BorderRadius.circular(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ColoredBox(
                  color: HeroTheme.of(context).surfaceSecondary,
                  child: Image.asset(
                    'assets/native/robot1.jpeg',
                    width: double.infinity,
                    height: 192,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    frameBuilder: _previewRemoteImageFrame,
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

class _SkeletonCardProfile extends StatelessWidget {
  const _SkeletonCardProfile({required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    final ios = !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS;
    return Stack(
      alignment: AlignmentDirectional.centerStart,
      children: [
        if (!loading)
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PreviewText(
                  'Sarah Mitchell',
                  style: _previewPlatformLabelStyle(
                    const TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                Transform.translate(
                  // React Native raises the text inside this fixed-height
                  // line without moving the next view.
                  offset: ios ? const Offset(0, -5 / 3) : Offset.zero,
                  child: const HeroDescription('@mitchell'),
                ),
              ],
            ),
          ),
        // Keep the bones mounted so they fade over the newly displayed text.
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            HeroSkeletonGroupItem(
              width: 128,
              height: 10,
              child: SizedBox(width: 128, height: 10),
            ),
            HeroSkeletonGroupItem(
              width: 96,
              height: 10,
              child: SizedBox(width: 96, height: 10),
            ),
          ],
        ),
      ],
    );
  }
}

class _SkeletonList extends StatelessWidget {
  const _SkeletonList({required this.loading, required this.motion});

  final bool loading;
  final HeroSkeletonVariant motion;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 175,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Column(
          spacing: 12,
          children: [
            for (var index = 0; index < 3; index++)
              HeroSkeletonGroup(
                isLoading: loading,
                isSkeletonOnly: true,
                variant: motion,
                semanticLabel: null,
                borderRadius: BorderRadius.circular(6),
                child: Row(
                  spacing: 12,
                  children: [
                    HeroSkeletonGroupItem(
                      width: 48,
                      height: 48,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          HeroSkeletonGroupItem(
                            width: double.infinity,
                            height: 16,
                          ),
                          FractionallySizedBox(
                            widthFactor: 2 / 3,
                            child: HeroSkeletonGroupItem(
                              width: double.infinity,
                              height: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (!loading)
          Center(
            child: _PreviewText(
              'No Data',
              style: TextStyle(
                color: HeroTheme.of(context).muted,
                fontFamily: Theme.of(context).platform == TargetPlatform.iOS
                    ? 'CupertinoSystemText'
                    : null,
                fontSize: 18,
                height: 28 / 18,
                letterSpacing: Theme.of(context).platform == TargetPlatform.iOS
                    ? -.5
                    : 0,
              ),
            ),
          ),
      ],
    ),
  );
}

class _SkeletonText extends StatelessWidget {
  const _SkeletonText({required this.loading, required this.motion});

  final bool loading;
  final HeroSkeletonVariant motion;

  static final _enter = _slideFrom(-25);
  static final _exit = _slideFrom(25);

  static HeroSkeletonTransition _slideFrom(double dx) => HeroSkeletonTransition(
    builder: (_, opacity, child) => FadeTransition(
      opacity: opacity,
      alwaysIncludeSemantics: true,
      child: AnimatedBuilder(
        animation: opacity,
        builder: (_, child) => Transform.translate(
          offset: Offset(dx * (1 - opacity.value), 0),
          child: child,
        ),
        child: child,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final placeholders = HeroSkeletonGroup(
      key: const ValueKey('text placeholders'),
      isLoading: loading,
      isSkeletonOnly: true,
      variant: motion,
      enterDuration: const Duration(milliseconds: 200),
      enterTransition: _enter,
      exitDuration: const Duration(milliseconds: 200),
      exitTransition: _exit,
      borderRadius: BorderRadius.circular(6),
      child: Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final width in const [1.0, .75, .5])
            FractionallySizedBox(
              widthFactor: width,
              child: const HeroSkeletonGroupItem(
                width: double.infinity,
                height: 16,
              ),
            ),
        ],
      ),
    );
    final text = LayoutTransition(
      key: const ValueKey('text paragraph'),
      animateOnMount: true,
      alwaysIncludeSemantics: true,
      enterDuration: const Duration(milliseconds: 200),
      enterCurve: heroNativeEaseInOutQuad,
      enterOffset: const Offset(-25, 0),
      exitDuration: const Duration(milliseconds: 200),
      exitCurve: heroNativeEaseInOutQuad,
      exitOffset: const Offset(25, 0),
      child: loading
          ? null
          : const _PreviewText(
              'The new productivity dashboard makes it easy to track daily tasks and goals. You can customize widgets and set smart reminders.',
              style: TextStyle(fontSize: 16, height: 1.5, letterSpacing: 0),
            ),
    );
    return SizedBox(
      height: 100,
      child: Stack(
        alignment: AlignmentDirectional.topStart,
        clipBehavior: Clip.none,
        children: loading ? [text, placeholders] : [placeholders, text],
      ),
    );
  }
}

class _SkeletonAvatars extends StatelessWidget {
  const _SkeletonAvatars({required this.loading, required this.motion});

  final bool loading;
  final HeroSkeletonVariant motion;

  @override
  Widget build(BuildContext context) => HeroSkeletonGroup(
    isLoading: loading,
    variant: motion,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 16,
      children: [
        for (final (size, diameter, id) in const [
          (HeroSize.small, 40.0, 3),
          (HeroSize.medium, 48.0, 5),
          (HeroSize.large, 64.0, 20),
        ])
          HeroSkeletonGroupItem(
            width: diameter,
            height: diameter,
            borderRadius: BorderRadius.circular(diameter / 2),
            child: HeroAvatar(
              size: size,
              semanticLabel: 'Avatar $id',
              initials: '',
              image: AssetImage('assets/native/avatar-portrait-$id.jpg'),
            ),
          ),
      ],
    ),
  );
}

class _SkeletonCustomMotion extends StatelessWidget {
  const _SkeletonCustomMotion({required this.loading, required this.pulse});

  final bool loading, pulse;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      for (final (index, (label, color, highlight, ms))
          in (pulse
                  ? const [
                      ('Fast Pulse', Color(0xffad46ff), null, 500),
                      ('Slow Subtle Pulse', Color(0xffff6900), null, 1000),
                    ]
                  : const [
                      (
                        'Blue Shimmer',
                        Color(0xff2b7fff),
                        Color(0xff3b82f6),
                        2000,
                      ),
                      (
                        'Fast Green Shimmer',
                        Color(0xff00c950),
                        Color(0xff22c55e),
                        1000,
                      ),
                    ])
              .indexed)
        HeroSkeleton(
          width: double.infinity,
          height: 64,
          borderRadius: BorderRadius.circular(16),
          color: pulse ? color : null,
          highlightColor: highlight?.withValues(alpha: .3),
          duration: Duration(milliseconds: ms),
          shimmerSpeed: !pulse && index == 1 ? 2 : 1,
          isLoading: loading,
          variant: pulse
              ? HeroSkeletonVariant.pulse
              : HeroSkeletonVariant.shimmer,
          pulseMinOpacity: index == 0 ? .2 : .5,
          pulseMaxOpacity: index == 0 ? .8 : 1,
          child: Container(
            height: 64,
            alignment: Alignment.center,
            decoration: Theme.of(context).platform == TargetPlatform.iOS
                ? ShapeDecoration(
                    color: color,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  )
                : BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(16),
                  ),
            child: _PreviewText(
              label,
              style: TextStyle(
                color: Colors.white,
                fontFamily: Theme.of(context).platform == TargetPlatform.iOS
                    ? 'CupertinoSystemText'
                    : null,
                fontSize: 14,
                height: Theme.of(context).platform == TargetPlatform.iOS
                    ? ui.kTextHeightNone
                    : 20 / 14,
                letterSpacing: Theme.of(context).platform == TargetPlatform.iOS
                    ? -.2
                    : 0,
              ),
            ),
          ),
        ),
    ],
  );
}
