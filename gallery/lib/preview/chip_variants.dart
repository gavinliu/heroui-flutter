part of '../main.dart';

final _chipVariants = <_UsageVariant>[
  (
    label: 'Sizes',
    content: Builder(
      builder: (context) => _SampleRow(
        children: [
          HeroChip(
            labelStyle: _previewPlatformLabelStyle(),
            label: _previewText(context, 'Small'),
            size: HeroSize.small,
          ),
          HeroChip(
            label: _previewText(context, 'Medium'),
            labelStyle: _previewPlatformLabelStyle(),
          ),
          HeroChip(
            labelStyle: _previewPlatformLabelStyle(),
            label: _previewText(context, 'Large'),
            size: HeroSize.large,
          ),
        ],
      ),
    ),
  ),
  (
    label: 'Variants',
    content: Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          HeroChip(
            label: _previewText(context, 'Primary'),
            labelStyle: _previewPlatformLabelStyle(),
          ),
          HeroChip(
            labelStyle: _previewPlatformLabelStyle(),
            label: _previewText(context, 'Secondary'),
            variant: HeroChipVariant.secondary,
          ),
          HeroChip(
            labelStyle: _previewPlatformLabelStyle(),
            label: _previewText(context, 'Tertiary'),
            variant: HeroChipVariant.tertiary,
          ),
          HeroChip(
            labelStyle: _previewPlatformLabelStyle(),
            label: _previewText(context, 'Soft'),
            variant: HeroChipVariant.soft,
          ),
        ],
      ),
    ),
  ),
  (
    label: 'Primary variant colors',
    content: _ChipColors(HeroChipVariant.primary),
  ),
  (
    label: 'Secondary variant colors',
    content: _ChipColors(HeroChipVariant.secondary),
  ),
  (
    label: 'Tertiary variant colors',
    content: _ChipColors(HeroChipVariant.tertiary),
  ),
  (label: 'Soft variant colors', content: _ChipColors(HeroChipVariant.soft)),
  (label: 'With start content', content: _ChipLeadingContent()),
  (label: 'With end content', content: _ChipTrailingContent()),
  (label: 'Custom styling', content: _ChipCustomStyling()),
];

class _ChipColors extends StatelessWidget {
  const _ChipColors(this.variant);

  final HeroChipVariant variant;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      for (final group in const [
        [
          ('Accent', HeroChipColor.accent),
          ('Default', HeroChipColor.neutral),
          ('Success', HeroChipColor.success),
        ],
        [('Warning', HeroChipColor.warning), ('Danger', HeroChipColor.danger)],
      ])
        _SampleRow(
          children: [
            for (final (label, color) in group)
              HeroChip(
                labelStyle: _previewPlatformLabelStyle(),
                label: _previewText(context, label),
                color: color,
                variant: variant,
              ),
          ],
        ),
    ],
  );
}

class _ChipLeadingContent extends StatelessWidget {
  const _ChipLeadingContent();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 32,
        children: [
          _SampleRow(
            children: [
              HeroChip(
                labelStyle: _previewPlatformLabelStyle(),
                label: _previewText(context, 'Featured'),
                variant: HeroChipVariant.tertiary,
                leading: const _PreviewTintedGlyph('chip-bell-fill', size: 11),
              ),
              HeroChip(
                labelStyle: _previewPlatformLabelStyle(),
                label: _previewText(context, 'New'),
                variant: HeroChipVariant.secondary,
                color: HeroChipColor.success,
                leading: const _PreviewTintedGlyph('chip-plus', size: 12),
              ),
              HeroChip(
                labelStyle: _previewPlatformLabelStyle(),
                label: _previewText(context, 'Premium'),
                size: HeroSize.large,
                variant: HeroChipVariant.tertiary,
                color: HeroChipColor.warning,
                leading: const _PreviewTintedGlyph('chip-star-fill', size: 11),
              ),
            ],
          ),
          _SampleRow(
            children: [
              for (final (label, color, dot) in [
                ('Information', HeroChipColor.accent, tokens.accent),
                ('Completed', HeroChipColor.success, null),
                ('Pending', HeroChipColor.warning, null),
                ('Failed', HeroChipColor.danger, null),
              ])
                HeroChip(
                  labelStyle: _previewPlatformLabelStyle(),
                  label: _previewText(context, label),
                  color: color,
                  variant: HeroChipVariant.secondary,
                  leading: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: Builder(
                      builder: (context) => DecoratedBox(
                        decoration: BoxDecoration(
                          color: dot ?? IconTheme.of(context).color,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox.square(dimension: 6),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChipTrailingContent extends StatelessWidget {
  const _ChipTrailingContent();

  @override
  Widget build(BuildContext context) {
    final muted = HeroTheme.of(context).muted;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: _SampleRow(
        children: [
          HeroChip(
            label: _previewText(context, 'Close'),
            size: HeroSize.small,
            variant: HeroChipVariant.secondary,
            labelStyle: _previewPlatformLabelStyle(TextStyle(color: muted)),
            trailing: _PreviewTintedGlyph(
              'chip-x-mark',
              size: 12,
              color: muted,
            ),
          ),
          HeroChip(
            labelStyle: _previewPlatformLabelStyle(),
            label: _previewText(context, 'Remove'),
            color: HeroChipColor.danger,
            padding: EdgeInsetsDirectional.fromSTEB(12, 4, 6, 4),
            trailing: const _PreviewTintedGlyph('chip-x-mark', size: 14),
          ),
          HeroChip(
            label: _previewText(context, 'Clear'),
            size: HeroSize.large,
            variant: HeroChipVariant.secondary,
            color: HeroChipColor.neutral,
            padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 16, 6),
            spacing: 8,
            labelStyle: _previewPlatformLabelStyle(TextStyle(color: muted)),
            trailing: DecoratedBox(
              decoration: BoxDecoration(
                color: muted.withValues(alpha: .2),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: _PreviewTintedGlyph(
                  'chip-x-mark',
                  size: 12,
                  color: muted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipCustomStyling extends StatelessWidget {
  const _ChipCustomStyling();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: _SampleRow(
        children: [
          HeroChip(
            label: _previewText(context, 'Custom'),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xff9810fa),
              borderRadius: BorderRadius.circular(tokens.surfaceRadius * 2 / 3),
            ),
            labelStyle: _previewPlatformLabelStyle(
              TextStyle(color: tokens.background, fontSize: 16, height: 1.5),
            ),
          ),
          HeroChip(
            label: _previewText(context, 'Purple'),
            decoration: BoxDecoration(
              color: const Color(0xfff3e8ff),
              borderRadius: BorderRadius.circular(tokens.surfaceRadius / 6),
            ),
            labelStyle: _previewPlatformLabelStyle(
              const TextStyle(color: Color(0xff6e11b0)),
            ),
          ),
          for (final (label, colors, end, large) in const [
            (
              'Gradient',
              [Color(0xffec4899), Color(0xff8b5cf6)],
              Alignment.centerRight,
              false,
            ),
            (
              'Premium',
              [Color(0xff10b981), Color(0xff3b82f6)],
              Alignment.bottomRight,
              true,
            ),
            (
              'Hot',
              [Color(0xfff59e0b), Color(0xffef4444)],
              Alignment.centerRight,
              false,
            ),
          ])
            HeroChip(
              label: _previewText(context, label),
              size: large ? HeroSize.large : HeroSize.medium,
              background: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: large ? Alignment.topLeft : Alignment.centerLeft,
                    end: end,
                    colors: colors,
                  ),
                ),
              ),
              labelStyle: _previewPlatformLabelStyle(
                TextStyle(
                  color: Colors.white,
                  fontWeight: large ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

TextStyle? _previewPlatformLabelStyle([TextStyle? style]) {
  if (defaultTargetPlatform != TargetPlatform.android) return style;
  // Expo's CSS font names fall back to Android's system face in this demo.
  return (style ?? const TextStyle()).copyWith(
    fontFamily: 'Roboto',
    fontWeight: FontWeight.w400,
  );
}

class _PreviewTintedGlyph extends StatelessWidget {
  const _PreviewTintedGlyph(
    this.name, {
    super.key,
    required this.size,
    this.color,
  });

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/native/$name.png',
    width: size,
    height: size,
    color: color ?? IconTheme.of(context).color,
    excludeFromSemantics: true,
    filterQuality: FilterQuality.low,
  );
}
