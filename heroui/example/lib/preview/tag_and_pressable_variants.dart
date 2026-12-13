part of '../main.dart';

const _categories = [
  ('news', 'News', 'tag-square-article', 16.0),
  ('travel', 'Travel', 'menu-globe', 14.0),
  ('gaming', 'Gaming', 'tag-rocket', 14.0),
];

const _tagVariants = <_UsageVariant>[
  (
    label: 'Basic',
    content: _SampleColumn(children: [_TagSelection(icons: true)]),
  ),
  (
    label: 'Variants',
    content: _SampleColumn(
      spacing: 24,
      children: [
        _TagSection('Default', _TagSelection()),
        _TagSection('Surface', _TagSelection(variant: HeroTagVariant.surface)),
      ],
    ),
  ),
  (
    label: 'Sizes',
    content: _SampleColumn(
      spacing: 24,
      children: [
        _TagSection('sm', _TagSelection(size: HeroSize.small)),
        _TagSection('md', _TagSelection()),
        _TagSection('lg', _TagSelection(size: HeroSize.large)),
      ],
    ),
  ),
  (
    label: 'Single selection',
    content: _SampleColumn(
      children: [
        _TagSelection(
          icons: true,
          showSelection: true,
          initialSelection: {'news'},
        ),
      ],
    ),
  ),
  (
    label: 'Multiple selection',
    content: _SampleColumn(
      children: [
        _TagSelection(
          icons: true,
          multiple: true,
          showSelection: true,
          initialSelection: {'news', 'travel'},
        ),
      ],
    ),
  ),
  (
    label: 'Disabled',
    content: _SampleColumn(
      spacing: 24,
      children: [
        _TagSection('Individual disabled', _TagSelection(disabled: {'travel'})),
        _TagSection(
          'Disabled keys',
          _TagSelection(disabled: {'travel', 'gaming'}),
        ),
      ],
    ),
  ),
  (
    label: 'With error message',
    content: _SampleColumn(
      children: [_TagSelection(multiple: true, validate: true)],
    ),
  ),
  (
    label: 'With remove button',
    content: _SampleColumn(
      children: [
        _RemovableTags(title: 'Default Remove Button'),
        _RemovableTags(title: 'Custom Remove Button', frameworks: true),
      ],
    ),
  ),
  (
    label: 'With avatar and remove button',
    content: _SampleColumn(children: [_TeamTags()]),
  ),
];

class _TagSection extends StatelessWidget {
  const _TagSection(this.heading, this.child);

  final String heading;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Center(child: _PreviewDescription(heading)),
      child,
    ],
  );
}

class _TagSelection extends StatefulWidget {
  const _TagSelection({
    this.multiple = false,
    this.validate = false,
    this.icons = false,
    this.disabled = const {},
    this.initialSelection = const {},
    this.showSelection = false,
    this.variant = HeroTagVariant.neutral,
    this.size = HeroSize.medium,
  });

  final bool multiple, validate, icons, showSelection;
  final Set<String> disabled, initialSelection;
  final HeroTagVariant variant;
  final HeroSize size;

  @override
  State<_TagSelection> createState() => _TagSelectionState();
}

class _TagSelectionState extends State<_TagSelection> {
  late Set<String> _selected = widget.initialSelection;

  @override
  Widget build(BuildContext context) {
    final selectedLabel = _selected.isEmpty
        ? _previewText(context, 'None')
        : _selected.join(', ');
    final description = _previewText(
      context,
      'Selected: {selectedLabel}',
      values: {'selectedLabel': selectedLabel},
    );
    if (widget.validate) {
      return Align(
        child: HeroTagGroup<String>(
          label: _previewText(context, 'Amenities'),
          description: description,
          errorText: _previewText(
            context,
            'Please select at least one category',
          ),
          invalid: _selected.isEmpty,
          labelInvalid: false,
          hideDescriptionOnInvalid: true,
          items: [
            for (final (id, label) in const [
              ('laundry', 'Laundry'),
              ('fitness', 'Fitness center'),
              ('parking', 'Parking'),
              ('pool', 'Swimming pool'),
              ('breakfast', 'Breakfast'),
            ])
              HeroTagItem(value: id, label: _previewText(context, label)),
          ],
          selectedValues: _selected,
          selectionMode: HeroTagSelectionMode.multiple,
          onSelectionChanged: (selection) =>
              setState(() => _selected = selection),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        HeroTagGroup<String>(
          items: [
            for (final (id, name, glyph, size) in _categories)
              HeroTagItem(
                value: id,
                label: _previewText(context, name),
                child: widget.icons
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          _PreviewTintedGlyph(glyph, size: size),
                          Flexible(child: _PreviewText(name)),
                        ],
                      )
                    : null,
              ),
          ],
          semanticLabel: widget.icons
              ? _previewText(context, 'Categories')
              : null,
          alignment: WrapAlignment.center,
          selectedValues: widget.showSelection ? _selected : null,
          disabledValues: widget.disabled,
          variant: widget.variant,
          size: widget.size,
          selectionMode: widget.multiple
              ? HeroTagSelectionMode.multiple
              : HeroTagSelectionMode.single,
          onSelectionChanged: widget.showSelection
              ? (selection) => setState(() => _selected = selection)
              : null,
        ),
        if (widget.showSelection) Center(child: HeroDescription(description)),
      ],
    );
  }
}

class _RemovableTags extends StatefulWidget {
  const _RemovableTags({required this.title, this.frameworks = false});

  final String title;
  final bool frameworks;

  @override
  State<_RemovableTags> createState() => _RemovableTagsState();
}

class _RemovableTagsState extends State<_RemovableTags> {
  late final _values = widget.frameworks
      ? ['React', 'Vue', 'Angular', 'Svelte']
      : ['News', 'Travel', 'Gaming'];

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      _PreviewLabel(label: widget.title),
      HeroTagGroup<String>(
        items: [
          for (final name in _values)
            HeroTagItem(
              value: name,
              label: name,
              removeIconBuilder: widget.frameworks
                  ? (context, selected, foreground) {
                      final tokens = HeroTheme.of(context);
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          color: selected ? foreground : tokens.muted,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: HeroTagRemoveIcon(
                            color: selected
                                ? tokens.accentForeground
                                : tokens.background,
                          ),
                        ),
                      );
                    }
                  : null,
            ),
        ],
        animateLayout: true,
        selectionMode: HeroTagSelectionMode.single,
        onRemove: (name) => setState(() => _values.remove(name)),
        emptyState: _TagEmpty(
          widget.frameworks ? 'No frameworks found' : 'No categories found',
        ),
      ),
      _PreviewDescription(
        widget.frameworks
            ? 'Custom remove button styles'
            : 'Tap the X to remove tags',
      ),
    ],
  );
}

class _TagEmpty extends StatelessWidget {
  const _TagEmpty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(4),
    child: _tagPreviewCaption(context, message),
  );
}

Widget _tagPreviewCaption(
  BuildContext context,
  String text, {
  bool label = false,
  FontWeight? weight,
}) {
  if (kIsWeb || Theme.of(context).platform != TargetPlatform.android) {
    return label
        ? _PreviewLabel(label: text)
        : _PreviewDescription(text, style: TextStyle(fontWeight: weight));
  }
  final tokens = HeroTheme.of(context);
  return AndroidParagraphText(
    _previewText(context, text),
    layoutInDevicePixels: true,
    forceStrutHeight: true,
    style: TextStyle(
      fontFamily: 'Roboto',
      fontWeight: FontWeight.w400,
      fontSize: label ? 16 : 14,
      height: label ? 24 / 16 : 20 / 14,
      letterSpacing: 0,
      color: label ? tokens.foreground : tokens.muted,
    ),
  );
}

typedef _TagMember = ({String name, String avatar, String fallback});

class _TeamTags extends StatefulWidget {
  const _TeamTags();

  @override
  State<_TeamTags> createState() => _TeamTagsState();
}

class _TeamTagsState extends State<_TeamTags> {
  final _members = <String, _TagMember>{
    'fred': (name: 'Fred', avatar: 'blue', fallback: 'F'),
    'michael': (name: 'Michael', avatar: 'green', fallback: 'M'),
    'jane': (name: 'Jane', avatar: 'purple', fallback: 'J'),
    'alice': (name: 'Alice', avatar: 'red', fallback: 'A'),
    'bob': (name: 'Bob', avatar: 'orange', fallback: 'B'),
  };
  Set<String> _selected = {'fred', 'michael'};

  @override
  Widget build(BuildContext context) {
    const memberPadding = EdgeInsetsDirectional.fromSTEB(6, 4, 8, 4);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 32,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            _tagPreviewCaption(context, 'Team Members', label: true),
            HeroTagGroup<String>(
              items: [
                for (final entry in _members.entries)
                  HeroTagItem(
                    value: entry.key,
                    label: entry.value.name,
                    padding: memberPadding,
                    child: Row(
                      spacing: 4,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _TagMemberAvatar(entry.value),
                        Flexible(
                          child: AndroidTextLayout(
                            entry.value.name,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 20 / 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              animateLayout: true,
              selectedValues: _selected,
              selectionMode: HeroTagSelectionMode.multiple,
              onSelectionChanged: (values) =>
                  setState(() => _selected = values),
              onRemove: (key) => setState(() {
                _members.remove(key);
                _selected = _selected.difference({key});
              }),
              emptyState: const _TagEmpty('No team members'),
            ),
            _tagPreviewCaption(context, 'Select team members for your project'),
          ],
        ),
        if (_selected.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              _tagPreviewCaption(context, 'Selected:', weight: FontWeight.w500),
              HeroAnimatedWrap(
                children: [
                  for (final key in _selected)
                    if (_members[key] case final member?)
                      HeroChip(
                        key: ValueKey(key),
                        label: member.name,
                        labelStyle: _previewPlatformLabelStyle(),
                        leading: _TagMemberAvatar(member),
                        padding: memberPadding,
                        variant: HeroChipVariant.secondary,
                        color: HeroChipColor.success,
                      ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

class _TagMemberAvatar extends StatelessWidget {
  const _TagMemberAvatar(this.member);

  final _TagMember member;

  @override
  Widget build(BuildContext context) => HeroAvatar(
    semanticLabel: member.name,
    initials: member.fallback,
    size: HeroSize.small,
    dimension: 16,
    borderRadius: BorderRadius.circular(8),
    fallbackPadding: EdgeInsets.zero,
    image: AssetImage('assets/native/avatar-${member.avatar}.jpg'),
  );
}

const _pressableVariants = <_UsageVariant>[
  (
    label: 'Background image card',
    content: _SampleColumn(children: [_PressableImageCard()]),
  ),
  (
    label: 'Card with image',
    content: _SampleColumn(children: [_PressableCommunityCards()]),
  ),
  (label: 'Button highlight', content: _PressableButtons()),
];

class _PressableCommunityCards extends StatelessWidget {
  const _PressableCommunityCards({this.themePreview = false});

  final bool themePreview;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 16,
    children: [
      Expanded(
        child: _PressableImageCard(
          title: _previewText(context, 'Indie Hackers'),
          description: _previewText(context, '148 members'),
          handle: '@indiehackers',
          image: 'demo1.jpg',
          tint: const Color(0xfffecdd3),
          dot: themePreview
              ? HeroTheme.of(context).warning
              : const Color(0xffff637e),
        ),
      ),
      Expanded(
        child: _PressableImageCard(
          title: _previewText(context, 'AI Builders'),
          description: _previewText(context, '362 members'),
          handle: '@aibuilders',
          image: 'demo2.jpg',
          tint: const Color(0xff67e8f9),
          opacity: themePreview ? .2 : .1,
          dot: themePreview
              ? HeroTheme.of(context).success
              : const Color(0xff00d492),
        ),
      ),
    ],
  );
}

class _PressableButtons extends StatelessWidget {
  const _PressableButtons();

  @override
  Widget build(BuildContext context) => _ButtonColumn(
    spacing: 24,
    children: [
      for (final (label, variant) in [
        ('Primary', HeroButtonVariant.primary),
        ('Secondary', HeroButtonVariant.secondary),
        ('Tertiary', HeroButtonVariant.tertiary),
      ])
        HeroButton(
          variant: variant,
          onPressed: _sampleAction,
          child: _PreviewButtonText(label),
        ),
    ],
  );
}

class _PressableImageCard extends StatelessWidget {
  const _PressableImageCard({
    this.title = 'Neo',
    this.description = 'Home robot',
    this.handle,
    this.image = 'neo2.jpeg',
    this.tint = Colors.white,
    this.opacity = .2,
    this.dot = Colors.transparent,
  });

  final String title, description, image;
  final String? handle;
  final Color tint, dot;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final square = handle == null;
    final radius = BorderRadius.circular(tokens.surfaceRadius);
    final shape = Theme.of(context).platform == TargetPlatform.iOS
        ? RoundedSuperellipseBorder(borderRadius: radius)
        : RoundedRectangleBorder(borderRadius: radius);
    final imageProvider = AssetImage('assets/native/$image');
    final textStyle = _previewPlatformLabelStyle(
      TextStyle(
        color: square ? Colors.white : tokens.foreground,
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
      ),
    );
    final medium = _previewPlatformLabelStyle(
      const TextStyle(fontWeight: FontWeight.w500),
    );
    final content = square
        ? Stack(
            fit: StackFit.expand,
            children: [
              Ink(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  image: DecorationImage(
                    image: imageProvider,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Ink(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x19000000), Color(0x66000000)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PreviewText(title.toUpperCase(), style: textStyle),
                    const SizedBox(height: 2),
                    _PreviewText(
                      description,
                      style: (textStyle ?? const TextStyle()).merge(medium),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _PreviewText('Available soon', style: textStyle),
                              _PreviewText(
                                'Get notified',
                                style: textStyle?.copyWith(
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
                          child: HeroButton(
                            size: HeroSize.small,
                            feedback: HeroFeedback.scale,
                            onPressed: _lightImpact,
                            child: const _PreviewButtonText('Notify me'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          )
        : Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 64,
                    child: Image(image: imageProvider, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 16),
                _PreviewText(
                  title,
                  style: (textStyle ?? const TextStyle())
                      .merge(medium)
                      .copyWith(fontSize: 18, height: 28 / 18),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                _PreviewText(
                  description,
                  style: textStyle?.copyWith(
                    color: tokens.muted,
                    fontSize: 14,
                    height: 20 / 14,
                  ),
                  maxLines: 1,
                ),
                const Spacer(),
                Row(
                  spacing: 8,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: dot,
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.square(dimension: 12),
                    ),
                    Expanded(
                      child: _PreviewText(
                        handle!,
                        style: (textStyle ?? const TextStyle())
                            .merge(medium)
                            .copyWith(fontSize: 14, height: 20 / 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
    final button = HeroPressableFeedback(
      onPressed: _sampleAction,
      feedback: HeroFeedback.ripple,
      foregroundFeedback: !square,
      scaleAnimation: const HeroPressScaleAnimation(value: .995),
      pressColor: tint.withValues(alpha: 1),
      rippleAnimation: HeroPressRippleAnimation(
        opacity: (start: 0, peak: square ? .3 : opacity, end: 0),
      ),
      style: ButtonStyle(
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(shape),
        elevation: WidgetStatePropertyAll(
          square || HeroTheme.brightnessOf(context) == Brightness.dark ? 0 : 1,
        ),
        shadowColor: const WidgetStatePropertyAll(Color(0x38000000)),
        backgroundColor: WidgetStatePropertyAll(tokens.surface),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: square ? 1.4 : 1.2,
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: shape),
          child: content,
        ),
      ),
    );
    return AspectRatio(
      aspectRatio: square ? 1 : 1 / 1.3,
      child: square
          ? ClipPath(
              clipper: ShapeBorderClipper(shape: shape),
              child: button,
            )
          : button,
    );
  }
}
