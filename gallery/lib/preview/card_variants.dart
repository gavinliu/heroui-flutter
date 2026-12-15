part of '../main.dart';

const _cardVariants = <_UsageVariant>[
  (label: 'Basic card', content: _SofaCard()),
  (label: 'Card with image', content: _CommunityCards()),
  (label: 'Horizontal card with image', content: _HorizontalCards()),
  (label: 'Background image card', content: _RobotCard()),
  (label: 'Variants', content: _CardAppearances()),
];
const _cardSmallText = TextStyle(fontSize: 14, height: 20 / 14);

class _SofaCard extends StatelessWidget {
  const _SofaCard();

  @override
  Widget build(BuildContext context) => _SampleColumn(
    children: [
      HeroCard(
        spacing: 32,
        footer: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            HeroButton(
              onPressed: _sampleAction,
              child: _PreviewButtonText('Buy now'),
            ),
            HeroButton(
              onPressed: _sampleAction,
              variant: HeroButtonVariant.ghost,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [_PreviewButtonText('Add to cart'), _CardBasket()],
              ),
            ),
          ],
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PreviewCardTitle(r'$450', color: Color(0xfffb64b6)),
            SizedBox(height: 4),
            _PreviewCardTitle('Living room Sofa'),
            SizedBox(height: 8),
            _PreviewCardDescription(
              'This sofa is perfect for modern tropical spaces, baroque inspired spaces.',
              style: TextStyle(letterSpacing: 0),
            ),
          ],
        ),
      ),
    ],
  );
}

class _CardBasket extends StatelessWidget {
  const _CardBasket();

  @override
  Widget build(BuildContext context) => Icon(
    const IconData(0xf17c, fontFamily: 'PreviewIonicons'),
    color: HeroTheme.of(context).muted,
    size: 16,
  );
}

class _CommunityCards extends StatelessWidget {
  const _CommunityCards();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(
      spacing: 16,
      children: [
        for (final (file, title, count, handle, status) in const [
          (
            'demo1.jpg',
            'Indie Hackers',
            '148 members',
            '@indiehackers',
            Color(0xffff637e),
          ),
          (
            'demo2.jpg',
            'AI Builders',
            '362 members',
            '@aibuilders',
            Color(0xff00d492),
          ),
        ])
          Expanded(
            child: _CommunityTile(
              file: file,
              title: title,
              count: count,
              handle: handle,
              status: status,
            ),
          ),
      ],
    ),
  );
}

class _CommunityTile extends StatelessWidget {
  const _CommunityTile({
    required this.file,
    required this.title,
    required this.count,
    required this.handle,
    required this.status,
  });

  final String file, title, count, handle;
  final Color status;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1 / 1.3,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: HeroCard(
          spacing: 16,
          header: _PreviewCardImage(file, size: 64, radius: 12),
          footer: Row(
            spacing: 8,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: status,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 12),
              ),
              Expanded(
                child: OverflowBox(
                  alignment: AlignmentDirectional.centerStart,
                  fit: OverflowBoxFit.deferToChild,
                  maxWidth: double.infinity,
                  child: _PreviewText(
                    handle,
                    maxLines: 1,
                    style: _previewPlatformLabelStyle(
                      _cardSmallText.copyWith(fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => OverflowBox(
              alignment: AlignmentDirectional.topStart,
              maxHeight: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The title measures against the body height. The
                  // description can paint into the gap before the footer.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: constraints.maxHeight,
                    ),
                    child: _PreviewCardTitle(title, truncate: true),
                  ),
                  _PreviewCardDescription(
                    count,
                    maxLines: 1,
                    style: _cardSmallText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HorizontalCards extends StatelessWidget {
  const _HorizontalCards();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: _SampleColumn(
        spacing: 16,
        children: [
          for (final (file, title, date) in const [
            ('avocado.jpeg', 'Avocado Hackathon', 'Today, 6:30 PM'),
            ('oranges.jpeg', 'Sound Electro', 'Wed, 4:30 PM'),
          ])
            HeroCard(
              variant: HeroCardVariant.tertiary,
              child: IntrinsicHeight(
                child: Row(
                  spacing: 16,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.topStart,
                      child: _PreviewCardImage(file, size: 112, radius: 16),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _PreviewCardTitle(title, truncate: true),
                          _PreviewCardDescription(
                            date,
                            maxLines: 2,
                            style: _cardSmallText,
                          ),
                          const Spacer(),
                          const SizedBox(height: 16),
                          Row(
                            spacing: 4,
                            children: [
                              Flexible(
                                child: _PreviewText(
                                  'View Details',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _previewPlatformLabelStyle(
                                    _cardSmallText.copyWith(
                                      color: tokens.accent,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                              Icon(
                                const IconData(
                                  0xf488,
                                  fontFamily: 'PreviewIonicons',
                                ),
                                size: 12,
                                color: tokens.accent,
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
        ],
      ),
    );
  }
}

class _RobotCard extends StatelessWidget {
  const _RobotCard();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    const light = Color(0xfffafafa);
    const copy = TextStyle(color: Colors.white, fontSize: 16, height: 1.5);
    final title = _previewPlatformLabelStyle(
      copy.copyWith(color: light, fontWeight: FontWeight.w500),
    );
    return _SampleColumn(
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: HeroCard(
              background: const Stack(
                fit: StackFit.expand,
                children: [
                  _PreviewCardImage('neo2.jpeg'),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x1a000000), Color(0x80000000)],
                      ),
                    ),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HeroCardTitle('NEO', style: title),
                  const SizedBox(height: 2),
                  _PreviewCardDescription('Home robot', style: title),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _PreviewText('Available soon', style: copy),
                            _PreviewText(
                              'Get notified',
                              style: copy.copyWith(
                                color: const Color(0xffd4d4d8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      HeroTheme(
                        light: tokens.copyWith(
                          accent: Colors.white,
                          accentForeground: Colors.black,
                        ),
                        dark: tokens.copyWith(
                          accent: Colors.white,
                          accentForeground: Colors.black,
                        ),
                        child: const HeroButton(
                          onPressed: _sampleAction,
                          size: HeroSize.small,
                          feedback: HeroFeedback.scale,
                          child: _PreviewButtonText('Notify me'),
                        ),
                      ),
                    ],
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

class _CardAppearances extends StatelessWidget {
  const _CardAppearances();

  @override
  Widget build(BuildContext context) => _SampleColumn(
    spacing: 8,
    children: [
      for (final (title, description, variant) in const [
        (
          'Default',
          'Standard card appearance (surface-secondary). The default card variant for most use cases',
          HeroCardVariant.defaultSurface,
        ),
        (
          'Secondary',
          'Medium prominence (surface-tertiary). Use to draw moderate attention.',
          HeroCardVariant.secondary,
        ),
        (
          'Tertiary',
          'Higher prominence (surface-tertiary). Use for important content.',
          HeroCardVariant.tertiary,
        ),
        (
          'Transparent',
          'Minimal prominence with transparent background. Use for less important content or nested cards.',
          HeroCardVariant.transparent,
        ),
      ])
        Container(
          decoration: variant == HeroCardVariant.transparent
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    HeroTheme.of(context).surfaceRadius,
                  ),
                  border: Border.all(color: HeroTheme.of(context).border),
                )
              : null,
          child: HeroCard(
            variant: variant,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                _CardAppearanceText(title, title: true),
                _CardAppearanceText(description),
              ],
            ),
          ),
        ),
    ],
  );
}

class _CardAppearanceText extends StatelessWidget {
  const _CardAppearanceText(this.label, {this.title = false});

  final String label;
  final bool title;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    const size = 14.0;
    final android = Theme.of(context).platform == TargetPlatform.android;
    final scale = MediaQuery.textScalerOf(context).scale(size) / size;
    return Padding(
      // Android TextView includes font padding at the two ends of the
      // paragraph. Keep the natural baseline spacing between wrapped lines.
      padding: android
          ? EdgeInsets.only(top: 2.25 * scale, bottom: 1.25 * scale)
          : EdgeInsets.zero,
      child: _PreviewText(
        label,
        style: _previewPlatformLabelStyle(
          TextStyle(
            color: title ? tokens.foreground : tokens.muted,
            fontSize: size,
            height: ui.kTextHeightNone,
            fontWeight: title ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _PreviewCardTitle extends StatelessWidget {
  const _PreviewCardTitle(this.title, {this.truncate = false, this.color});

  final String title;
  final bool truncate;
  final Color? color;

  @override
  Widget build(BuildContext context) => HeroCardTitle(
    _previewText(context, title),
    maxLines: truncate ? 1 : null,
    style: _previewPlatformLabelStyle(TextStyle(color: color)),
  );
}

class _PreviewCardDescription extends StatelessWidget {
  const _PreviewCardDescription(this.text, {this.maxLines, this.style});

  final String text;
  final int? maxLines;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => HeroCardDescription(
    _previewText(context, text),
    maxLines: maxLines,
    style: style,
  );
}

class _PreviewCardImage extends StatelessWidget {
  const _PreviewCardImage(this.file, {this.size, this.radius = 0});

  final String file;
  final double? size;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Image.asset(
      'assets/native/$file',
      width: size,
      height: size,
      fit: BoxFit.cover,
      frameBuilder: _previewRemoteImageFrame,
    ),
  );
}

Widget _previewRemoteImageFrame(
  BuildContext context,
  Widget image,
  int? frame,
  bool synchronous,
) {
  if (frame == null ||
      kIsWeb ||
      Theme.of(context).platform != TargetPlatform.android) {
    return image;
  }
  // Keep the native fade for remote photos even though the Example bundles them.
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 300),
    builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
    child: image,
  );
}
