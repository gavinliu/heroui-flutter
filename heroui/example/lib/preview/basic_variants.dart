part of '../main.dart';

final _labelVariants = <_UsageVariant>[
  (
    label: 'Basic & Required',
    content: Builder(
      builder: (context) => AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: _SampleColumn(
          children: [
            HeroTextField(
              label: _previewText(context, 'Username'),
              placeholder: _previewText(context, 'Choose a username'),
              autofillHints: const [],
            ),
            _LabeledPreviewField(
              label: 'Password',
              requiredField: true,
              input: HeroInput(
                semanticLabel: _previewText(context, 'Password'),
                placeholder: _previewText(context, 'Create a password'),
                obscureText: true,
                autofillHints: const [],
              ),
            ),
          ],
        ),
      ),
    ),
  ),
  (
    label: 'Invalid & Disabled',
    content: Builder(
      builder: (context) => _SampleColumn(
        children: [
          HeroTextField(
            label: _previewText(context, 'Confirm password'),
            placeholder: _previewText(context, 'Confirm your password'),
            initialValue: 'different',
            errorText: _previewText(context, 'Passwords do not match'),
            editable: false,
            obscureText: true,
          ),
          HeroTextField(
            label: _previewText(context, 'Subscription plan'),
            initialValue: _previewText(context, 'Premium'),
            enabled: false,
          ),
        ],
      ),
    ),
  ),
];

final _descriptionVariants = <_UsageVariant>[
  (
    label: 'Basic',
    content: Builder(
      builder: (context) => AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: _SampleColumn(
          children: [
            HeroTextField(
              label: _previewText(context, 'Email address'),
              focusOnLabelTap: false,
              placeholder: _previewText(context, 'Enter your email'),
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [],
              description: _previewText(
                context,
                "We'll never share your email with anyone else.",
              ),
            ),
            HeroTextField(
              label: _previewText(context, 'Password'),
              focusOnLabelTap: false,
              placeholder: _previewText(context, 'Create a password'),
              obscureText: true,
              autofillHints: const [],
              description: _previewText(
                context,
                'Use at least 8 characters with a mix of letters, numbers, and symbols.',
              ),
            ),
          ],
        ),
      ),
    ),
  ),
];

const _closeButtonVariants = <_UsageVariant>[
  (label: 'Basic usage', content: HeroCloseButton(enabled: true)),
  (label: 'Custom icon color', content: _CloseButtonColors()),
  (
    label: 'Custom children',
    content: _SampleRow(
      children: [
        HeroCloseButton(
          enabled: true,
          icon: Icon(
            IconData(
              0xf127,
              fontFamily: 'PreviewIonicons',
              matchTextDirection: true,
            ),
            size: 20,
          ),
        ),
        HeroCloseButton(
          enabled: true,
          icon: Icon(IconData(0xf24b, fontFamily: 'PreviewIonicons'), size: 28),
        ),
        HeroCloseButton(
          enabled: true,
          icon: Icon(IconData(0xf24a, fontFamily: 'PreviewIonicons'), size: 24),
        ),
      ],
    ),
  ),
  (
    label: 'Disabled state',
    content: _SampleRow(
      children: [
        HeroCloseButton(enabled: true),
        HeroCloseButton(enabled: false),
      ],
    ),
  ),
];

class _CloseButtonColors extends StatelessWidget {
  const _CloseButtonColors();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return _SampleRow(
      children: [
        HeroCloseButton(enabled: true, iconColor: tokens.danger),
        HeroCloseButton(enabled: true, iconColor: tokens.accent),
        const HeroCloseButton(enabled: true),
      ],
    );
  }
}

const _surfaceVariants = <_UsageVariant>[
  (label: 'Variants', content: _SurfaceVariants()),
];

class _SurfaceVariants extends StatelessWidget {
  const _SurfaceVariants();

  Widget _title(BuildContext context, TextStyle style) {
    final text = _previewText(context, 'Surface Content');
    if (kIsWeb || Theme.of(context).platform != TargetPlatform.android) {
      return _measuredSampleText(
        context,
        text,
        style.copyWith(fontWeight: FontWeight.w500),
      );
    }
    final media = MediaQuery.of(context);
    final density = media.devicePixelRatio;
    final scaler = AndroidTextScaler(media.textScaler, density);
    final fontSize = style.fontSize!;
    final padding = scaler.fontPaddingInPixels(fontSize);
    // Native uses a padded Android line box for the unstyled title.
    return AndroidTextPixelLayout(
      density: density,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (padding.ascent + padding.descent).toDouble(),
        ),
        child: Baseline(
          baseline: padding.ascent.toDouble(),
          baselineType: TextBaseline.alphabetic,
          child: Text(
            text,
            style: style.copyWith(
              fontSize: scaler.scale(fontSize),
              height: kTextHeightNone,
              fontWeight: FontWeight.w400,
            ),
            textScaler: TextScaler.linear(density),
          ),
        ),
      ),
    );
  }

  Widget _description(
    BuildContext context,
    HeroSurfaceVariant variant,
    TextStyle style,
  ) {
    final description = _previewText(context, switch (variant) {
      HeroSurfaceVariant.defaultSurface =>
        'This is a default surface variant. It uses bg-surface styling.',
      HeroSurfaceVariant.secondary => 'This is a secondary surface variant. It uses bg-surface-secondary styling.',
      HeroSurfaceVariant.tertiary => 'This is a tertiary surface variant. It uses bg-surface-tertiary styling.',
      HeroSurfaceVariant.transparent => 'This is a transparent surface variant. It uses bg-transparent styling.',
    });
    if (!kIsWeb && Theme.of(context).platform == TargetPlatform.android) {
      return AndroidParagraphText(
        description,
        style: style,
        includeFontPadding: true,
      );
    }
    return _measuredSampleText(context, description, style);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final copy = TextStyle(
      fontSize: 14,
      height: ios ? kTextHeightNone : 18 / 14,
      letterSpacing: 0,
    );
    final radius = BorderRadius.circular(tokens.surfaceRadius);
    final border = BorderSide(color: tokens.border);
    return _SampleColumn(
      spacing: 16,
      children: [
        for (final variant in HeroSurfaceVariant.values)
          Container(
            decoration: variant == HeroSurfaceVariant.transparent
                ? ShapeDecoration(
                    shape: ios
                        ? RoundedSuperellipseBorder(
                            borderRadius: radius,
                            side: border,
                          )
                        : RoundedRectangleBorder(
                            borderRadius: radius,
                            side: border,
                          ),
                  )
                : null,
            child: HeroSurface(
              variant: variant,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Builder(
                  builder: (context) => Column(
                    spacing: 8,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _title(context, copy.copyWith(color: tokens.foreground)),
                      _description(
                        context,
                        variant,
                        copy.copyWith(color: tokens.muted),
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

const _separatorVariants = <_UsageVariant>[
  (label: 'Separator in action', content: _SeparatorSurface()),
  (
    label: 'Variants',
    content: _SampleColumn(
      children: [
        _SeparatorSample('Thin (default)', HeroSeparator()),
        _SeparatorSample(
          'Thick',
          HeroSeparator(variant: HeroSeparatorVariant.thick),
        ),
      ],
    ),
  ),
  (
    label: 'Orientation',
    content: _SampleColumn(
      children: [
        _SeparatorSample('Horizontal (default)', HeroSeparator()),
        _SeparatorSample(
          'Vertical',
          SizedBox(
            height: 80,
            child: Center(child: HeroSeparator(orientation: Axis.vertical)),
          ),
        ),
      ],
    ),
  ),
  (label: 'Custom thickness', content: _SeparatorThickness()),
  (label: 'Custom colors', content: _SeparatorColors()),
];

class _SeparatorSurface extends StatelessWidget {
  const _SeparatorSurface();

  @override
  Widget build(BuildContext context) {
    const copy = TextStyle(fontSize: 14, height: 20 / 14, letterSpacing: 0);
    final dividerHeight = 1 / MediaQuery.devicePixelRatioOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: HeroSurface(
        variant: HeroSurfaceVariant.secondary,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Stack(
          alignment: AlignmentDirectional.topStart,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.4,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HeroUI Native',
                        style: _previewPlatformLabelStyle(
                          const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            height: 1.5,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                      _PreviewText(
                        'A modern React Native component library.',
                        style: copy.copyWith(
                          color: HeroTheme.of(context).muted,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 32 + dividerHeight),
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.2,
                  child: SizedBox(
                    height: 20,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 12,
                      children: const [
                        Flexible(
                          child: _PreviewText('Components', style: copy),
                        ),
                        HeroSeparator(orientation: Axis.vertical),
                        Flexible(child: _PreviewText('Themes', style: copy)),
                        HeroSeparator(orientation: Axis.vertical),
                        Flexible(child: _PreviewText('Examples', style: copy)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 36,
              child: HeroSeparator(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeparatorSample extends StatelessWidget {
  const _SeparatorSample(this.label, this.line);

  final String label;
  final Widget line;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      _measuredSampleText(
        context,
        _previewText(context, label),
        TextStyle(
          color: HeroTheme.of(context).muted,
          fontSize: 14,
          height: 20 / 14,
          letterSpacing: 0,
        ),
      ),
      line,
    ],
  );
}

Widget _measuredSampleText(
  BuildContext context,
  String text,
  TextStyle style, {
  String? semanticsLabel,
}) {
  final media = MediaQuery.of(context);
  final scaler = !kIsWeb && Theme.of(context).platform == TargetPlatform.android
      ? AndroidTextScaler(media.textScaler, media.devicePixelRatio)
      : null;
  return IosTextLayout(
    child: Text(
      text,
      style: scaler?.roundStyle(style) ?? style,
      textScaler: scaler != null ? TextScaler.noScaling : null,
      semanticsLabel: semanticsLabel,
    ),
  );
}

class _SeparatorThickness extends StatelessWidget {
  const _SeparatorThickness();

  @override
  Widget build(BuildContext context) => _SampleColumn(
    children: [
      const _SeparatorSample('Default (hairline width)', HeroSeparator()),
      for (final thickness in const [1, 2, 5, 10])
        _SeparatorSample(
          '${thickness}px',
          HeroSeparator(thickness: thickness.toDouble()),
        ),
    ],
  );
}

class _SeparatorColors extends StatelessWidget {
  const _SeparatorColors();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return _SampleColumn(
      children: [
        for (final (label, color) in [
          ('Custom Background Color', tokens.accent),
          ('Success Color', tokens.success),
          ('Warning Color', tokens.warning),
          ('Danger Color', tokens.danger),
        ])
          _SeparatorSample(label, HeroSeparator(thickness: 2, color: color)),
      ],
    );
  }
}

class _SampleColumn extends StatelessWidget {
  const _SampleColumn({
    required this.children,
    this.spacing = 32,
    this.alignment = CrossAxisAlignment.stretch,
  });

  final List<Widget> children;
  final double spacing;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      spacing: spacing,
      children: children,
    ),
  );
}

final _inputVariants = <_UsageVariant>[
  (
    label: 'Basic Input',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroInput(
            semanticLabel: _previewText(context, 'Email'),
            placeholder: _previewText(context, 'Enter your email'),
            keyboardType: TextInputType.emailAddress,
          ),
        ],
      ),
    ),
  ),
  (
    label: 'With Label & Description',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroTextField(
            label: _previewText(context, 'Email'),
            placeholder: _previewText(context, 'Enter your email'),
            keyboardType: TextInputType.emailAddress,
            description: _previewText(
              context,
              "We'll never share your email with anyone else.",
            ),
          ),
        ],
      ),
    ),
  ),
  (
    label: 'Variants',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroTextField(
            label: _previewText(context, 'Primary Variant'),
            placeholder: _previewText(context, 'Primary style input'),
            description: _previewText(
              context,
              'Default variant with primary styling',
            ),
          ),
          HeroTextField(
            label: _previewText(context, 'Secondary Variant'),
            placeholder: _previewText(context, 'Secondary style input'),
            description: _previewText(
              context,
              'Secondary variant for surfaces',
            ),
            variant: HeroFieldVariant.secondary,
          ),
        ],
      ),
    ),
  ),
  (
    label: 'States',
    content: Builder(
      builder: (context) {
        final captionScaler = _previewTextScaler(context, 1.4);
        return _InputSampleColumn(
          children: [
            HeroTextField(
              label: _previewText(context, 'Default State'),
              labelAndCaptionTextScaler: captionScaler,
              placeholder: _previewText(context, 'Enter your email'),
              keyboardType: TextInputType.emailAddress,
              description: _previewText(context, 'Normal input state'),
            ),
            HeroTextField(
              label: _previewText(context, 'Disabled State'),
              labelAndCaptionTextScaler: captionScaler,
              placeholder: _previewText(context, 'Cannot edit'),
              initialValue: 'Read only value',
              description: _previewText(
                context,
                'Input is disabled and cannot be edited',
              ),
              enabled: false,
            ),
            HeroTextField(
              label: _previewText(context, 'Invalid State'),
              labelAndCaptionTextScaler: captionScaler,
              placeholder: _previewText(context, 'Enter your email'),
              keyboardType: TextInputType.emailAddress,
              errorText: _previewText(
                context,
                'Please enter a valid email address',
              ),
            ),
          ],
        );
      },
    ),
  ),
];

final _typographyVariants = <_UsageVariant>[
  (
    label: 'Types',
    content: Builder(
      builder: (context) => _TypographyExamples(
        children: [
          _PreviewHeading.preset('Heading 1', HeroTypographyType.h1),
          _PreviewHeading.preset('Heading 2', HeroTypographyType.h2),
          _PreviewHeading.preset('Heading 3', HeroTypographyType.h3),
          _PreviewHeading.preset('Heading 4', HeroTypographyType.h4),
          _PreviewHeading.preset('Heading 5', HeroTypographyType.h5),
          _PreviewHeading.preset('Heading 6', HeroTypographyType.h6),
          HeroTypography(_previewText(context, 'Body text')),
          HeroTypography(
            _previewText(context, 'Small body text'),
            type: HeroTypographyType.bodySm,
          ),
          HeroTypography(
            _previewText(context, 'Extra-small body text'),
            type: HeroTypographyType.bodyXs,
          ),
          HeroTypography.code('const x = 42;'),
        ],
      ),
    ),
  ),
  (
    label: 'Headings',
    content: _TypographyExamples(
      children: [
        _PreviewHeading('Page Title', HeroTypographyType.h1),
        _PreviewHeading('Section Title', HeroTypographyType.h2),
        _PreviewHeading('Subsection', HeroTypographyType.h3),
        _PreviewHeading('Group Title', HeroTypographyType.h4),
        _PreviewHeading('Label Heading', HeroTypographyType.h5),
        _PreviewHeading('Small Heading', HeroTypographyType.h6),
      ],
    ),
  ),
  (
    label: 'Paragraphs',
    content: Builder(
      builder: (context) => _TypographyExamples(
        children: [
          HeroTypography.paragraph(
            _previewText(
              context,
              'This is a default body paragraph. It uses the base font size and normal weight for comfortable reading.',
            ),
          ),
          HeroTypography.paragraph(
            _previewText(
              context,
              'This is a smaller paragraph, useful for captions, footnotes, or secondary descriptions.',
            ),
            type: HeroTypographyType.bodySm,
          ),
          HeroTypography.paragraph(
            _previewText(
              context,
              'Extra-small text for disclaimers or fine print. lore',
            ),
            type: HeroTypographyType.bodyXs,
          ),
        ],
      ),
    ),
  ),
  (
    label: 'Code',
    content: _TypographyExamples(
      children: [
        HeroTypography.code('npm install heroui-native'),
        HeroTypography.code('const greeting = "Hello, world!";'),
        HeroTypography.code('export default function App() { }'),
      ],
    ),
  ),
];

class _PreviewHeading extends StatelessWidget {
  const _PreviewHeading(this.label, this.type) : _isPreset = false;

  const _PreviewHeading.preset(this.label, this.type) : _isPreset = true;

  final String label;
  final HeroTypographyType type;
  final bool _isPreset;

  @override
  Widget build(BuildContext context) {
    final text = _previewText(context, label);
    final weight = defaultTargetPlatform == TargetPlatform.android
        ? FontWeight.w400
        : null;
    return _isPreset
        ? HeroTypography(text, type: type, weight: weight)
        : HeroTypography.heading(text, type: type, weight: weight);
  }
}

class _TypographyExamples extends StatelessWidget {
  const _TypographyExamples({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _SampleColumn(
    spacing: 16,
    children: [
      for (final child in children)
        Align(alignment: AlignmentDirectional.centerStart, child: child),
    ],
  );
}
