part of '../main.dart';

const _listGroupVariants = <_UsageVariant>[
  (
    label: 'Basic',
    content: _SampleColumn(
      spacing: 24,
      children: [
        _PreviewListSection(
          'Account',
          items: [
            (
              'Personal Info',
              'Name, email, phone number',
              _PreviewOutlineGlyph.person,
            ),
            (
              'Payment Methods',
              'Visa ending in 4829',
              _PreviewOutlineGlyph.creditCard,
            ),
          ],
        ),
        _PreviewListSection(
          'Preferences',
          lastChevronSize: 18,
          items: [
            (
              'Appearance',
              'Theme, font size, display',
              _PreviewOutlineGlyph.palette,
            ),
            (
              'Notifications',
              'Alerts, sounds, badges',
              _PreviewOutlineGlyph.bell,
            ),
          ],
        ),
      ],
    ),
  ),
  (
    label: 'With pressable feedback',
    content: _SampleColumn(
      children: [
        _PreviewListSection(
          null,
          items: [
            ('Appearance', 'Theme, font size, display', null),
            ('Notifications', 'Alerts, sounds, badges', null),
            ('Privacy & Security', 'Two-factor auth, app lock', null),
          ],
        ),
      ],
    ),
  ),
  (label: 'Custom suffix', content: _PreviewListSuffixes()),
];

class _PreviewListSection extends StatelessWidget {
  const _PreviewListSection(
    this.label, {
    required this.items,
    this.lastChevronSize = 16,
  });

  final String? label;
  final List<(String, String, _PreviewOutlineGlyph?)> items;
  final double lastChevronSize;

  Widget _itemText(String text) {
    final child = _PreviewText(text);
    return label == null
        ? child
        : MediaQuery.withClampedTextScaling(maxScaleFactor: 1.4, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final foreground = HeroTheme.of(context).foreground;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (label case final title?)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: _PreviewDescription(title),
          ),
        HeroListGroup(
          children: [
            for (final (index, (title, description, icon))
                in items.indexed) ...[
              if (index > 0) _listDivider,
              HeroListGroupItem(
                title: _itemText(title),
                description: _itemText(description),
                leading: icon == null
                    ? null
                    : _PreviewOutlineIcon(icon, color: foreground, size: 20),
                trailing: HeroListGroupChevron(
                  size: index == items.length - 1 ? lastChevronSize : 16,
                ),
                onPressed: label == null ? () => debugPrint(title) : null,
                feedback: label == null
                    ? HeroFeedback.ripple
                    : HeroFeedback.none,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

const _listDivider = Padding(
  padding: EdgeInsets.symmetric(horizontal: 16),
  child: HeroSeparator(),
);

class _PreviewListSuffixes extends StatefulWidget {
  const _PreviewListSuffixes();

  @override
  State<_PreviewListSuffixes> createState() => _PreviewListSuffixesState();
}

class _PreviewListSuffixesState extends State<_PreviewListSuffixes> {
  bool _dark = false;

  @override
  Widget build(BuildContext context) {
    final foreground = HeroTheme.of(context).foreground;
    return _SampleColumn(
      children: [
        HeroListGroup(
          children: [
            HeroControlField(
              label: _previewText(context, 'Dark mode'),
              value: _dark,
              onChanged: (value) => setState(() => _dark = value),
              padding: const EdgeInsets.all(16),
              leading: _PreviewOutlineIcon(
                _PreviewOutlineGlyph.moon,
                color: foreground,
                size: 18,
              ),
            ),
            _listDivider,
            HeroListGroupItem(
              title: const _PreviewText('Language'),
              description: const _PreviewText('English'),
              leading: _PreviewOutlineIcon(
                _PreviewOutlineGlyph.globe,
                color: foreground,
                size: 18,
              ),
              trailing: const _PreviewDescription('Select'),
            ),
            _listDivider,
            HeroListGroupItem(
              title: const _PreviewText('Notifications'),
              leading: _PreviewOutlineIcon(
                _PreviewOutlineGlyph.bell,
                color: foreground,
                size: 18,
              ),
              trailing: HeroChip(
                label: '7',
                color: HeroChipColor.danger,
                labelStyle: TextStyle(
                  fontWeight:
                      Theme.of(context).platform == TargetPlatform.android
                      ? FontWeight.w400
                      : FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

const _scrollShadowVariants = <_UsageVariant>[
  (label: 'Vertical', content: _VerticalScrollSample()),
  (label: 'Horizontal', content: _HorizontalScrollSample()),
];

class _VerticalScrollSample extends StatefulWidget {
  const _VerticalScrollSample();

  @override
  State<_VerticalScrollSample> createState() => _VerticalScrollSampleState();
}

class _VerticalScrollSampleState extends State<_VerticalScrollSample> {
  static const _paragraphFontSize = 16.0;

  static const _sections = [
    (
      'Consectetur Adipiscing Elit',
      'Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.',
      24.0,
      FontWeight.w600,
    ),
    (
      'Sed Ut Perspiciatis',
      'Sed ut perspiciatis unde omnis iste natus error sit voluptatem accusantium doloremque laudantium, totam rem aperiam, eaque ipsa quae ab illo inventore veritatis et quasi architecto beatae vitae dicta sunt explicabo. Nemo enim ipsam voluptatem quia voluptas sit aspernatur aut odit aut fugit.',
      20.0,
      FontWeight.w600,
    ),
    (
      'At Vero Eos Et Accusamus',
      'At vero eos et accusamus et iusto odio dignissimos ducimus qui blanditiis praesentium voluptatum deleniti atque corrupti quos dolores et quas molestias excepturi sint occaecati cupiditate non provident, similique sunt in culpa qui officia deserunt mollitia animi, id est laborum et dolorum fuga.',
      18.0,
      FontWeight.w500,
    ),
    (
      'Nam Libero Tempore',
      'Nam libero tempore, cum soluta nobis est eligendi optio cumque nihil impedit quo minus id quod maxime placeat facere possimus, omnis voluptas assumenda est, omnis dolor repellendus. Temporibus autem quibusdam et aut officiis debitis aut rerum necessitatibus saepe eveniet ut et voluptates repudiandae sint et molestiae non recusandae.',
      20.0,
      FontWeight.w600,
    ),
    (
      'Itaque Earum Rerum',
      'Itaque earum rerum hic tenetur a sapiente delectus, ut aut reiciendis voluptatibus maiores alias consequatur aut perferendis doloribus asperiores repellat. Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.',
      18.0,
      FontWeight.w500,
    ),
    (
      'Ut Enim Ad Minima Veniam',
      'Ut enim ad minima veniam, quis nostrum exercitationem ullam corporis suscipit laboriosam, nisi ut aliquid ex ea commodi consequatur? Quis autem vel eum iure reprehenderit qui in ea voluptate velit esse quam nihil molestiae consequatur, vel illum qui dolorem eum fugiat quo voluptas nulla pariatur?',
      24.0,
      FontWeight.w600,
    ),
    (
      'Neque Porro Quisquam',
      'Neque porro quisquam est, qui dolorem ipsum quia dolor sit amet, consectetur, adipisci velit, sed quia non numquam eius modi tempora incidunt ut labore et dolore magnam aliquam quaerat voluptatem. Ut enim ad minima veniam, quis nostrum exercitationem ullam corporis suscipit laboriosam.',
      18.0,
      FontWeight.w500,
    ),
    (
      'De Finibus Bonorum et Malorum',
      'Sed ut perspiciatis unde omnis iste natus error sit voluptatem accusantium doloremque laudantium, totam rem aperiam, eaque ipsa quae ab illo inventore veritatis et quasi architecto beatae vitae dicta sunt explicabo. Nemo enim ipsam voluptatem quia voluptas sit aspernatur aut odit aut fugit, sed quia consequuntur magni dolores eos qui ratione voluptatem sequi nesciunt.',
      20.0,
      FontWeight.w600,
    ),
    (
      'Excepteur Sint Occaecat',
      'Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum. Et harum quidem rerum facilis est et expedita distinctio. Nam libero tempore, cum soluta nobis est eligendi optio cumque nihil impedit quo minus id quod maxime placeat facere possimus.',
      18.0,
      FontWeight.w500,
    ),
    (
      'Cicero\'s De Finibus',
      'But I must explain to you how all this mistaken idea of denouncing pleasure and praising pain was born and I will give you a complete account of the system, and expound the actual teachings of the great explorer of the truth, the master-builder of human happiness.',
      24.0,
      FontWeight.w600,
    ),
    (
      'The Standard Lorem Ipsum',
      'Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur.',
      18.0,
      FontWeight.w500,
    ),
    (
      'Final Section',
      'Sed ut perspiciatis unde omnis iste natus error sit voluptatem accusantium doloremque laudantium, totam rem aperiam, eaque ipsa quae ab illo inventore veritatis et quasi architecto beatae vitae dicta sunt explicabo.',
      20.0,
      FontWeight.w600,
    ),
  ];

  ({int width, int fontSize, String language})? _paragraphLayout;
  Future<List<String>?>? _wrappedParagraphs;

  @override
  Widget build(BuildContext context) {
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .6,
        child: android
            ? LayoutBuilder(
                builder: (context, constraints) {
                  if (!constraints.hasBoundedWidth ||
                      constraints.maxWidth <= 0) {
                    return _buildScrollable(context, null);
                  }
                  final density = MediaQuery.devicePixelRatioOf(context);
                  final fontSize = MediaQuery.textScalerOf(context)
                      .scale(_paragraphFontSize);
                  final layout = (
                    width: (constraints.maxWidth * density).ceil(),
                    fontSize: (fontSize * density).ceil(),
                    language: _PreviewLanguage.of(context),
                  );
                  if (layout != _paragraphLayout) {
                    _paragraphLayout = layout;
                    _wrappedParagraphs = _wrapAndroidPreviewParagraphs(
                      width: layout.width,
                      fontSize: layout.fontSize,
                      language: layout.language,
                      paragraphs: [
                        for (final (_, text, _, _) in _sections) text,
                      ],
                    );
                  }
                  return FutureBuilder<List<String>?>(
                    future: _wrappedParagraphs,
                    builder: (context, snapshot) => _buildScrollable(
                      context,
                      snapshot.connectionState == ConnectionState.done
                          ? snapshot.data
                          : null,
                    ),
                  );
                },
              )
            : _buildScrollable(context, null),
      ),
    );
  }

  Widget _buildScrollable(BuildContext context, List<String>? paragraphs) {
    final foreground = HeroTheme.of(context).foreground;
    final platform = Theme.of(context).platform;
    final android = platform == TargetPlatform.android;
    final iosScale = !kIsWeb && platform == TargetPlatform.iOS
        ? heroIosDynamicType(context)?.multiplier
        : null;
    final textScaler = iosScale == null ? null : TextScaler.linear(iosScale);
    Widget articleText(String text, TextStyle style, {String? wrappedText}) =>
        android && !kIsWeb
        ? _PreviewText(
            text,
            wrappedText: wrappedText,
            layoutInDevicePixels: true,
            style: style,
          )
        : Text(text, textScaler: textScaler, style: style);

    return _ScrollShadowExample(
      shadowSize: MediaQuery.sizeOf(context).height * .1,
      children: [
        articleText(
          'Lorem Ipsum Dolor Sit Amet',
          TextStyle(
            color: foreground,
            fontSize: 30,
            fontWeight: android ? FontWeight.w400 : FontWeight.w700,
            height: 36 / 30,
          ),
        ),
        const SizedBox(height: 24),
        for (final (index, (title, paragraph, size, weight))
            in _sections.indexed) ...[
          articleText(
            title,
            TextStyle(
              color: foreground,
              fontSize: size,
              fontWeight: android ? FontWeight.w400 : weight,
              height: (size == 24 ? 32 : 28) / size,
            ),
          ),
          SizedBox(height: index == 0 ? 16 : 12),
          articleText(
            paragraph,
            TextStyle(
              color: foreground,
              fontSize: _paragraphFontSize,
              height: 24 / _paragraphFontSize,
            ),
            wrappedText: paragraphs?[index],
          ),
          if (index < _sections.length - 1) const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _HorizontalScrollSample extends StatelessWidget {
  const _HorizontalScrollSample();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 160,
    child: _ScrollShadowExample(
      axis: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      children: [
        for (var index = 0; index < 10; index++) ...[
          if (index != 0) const SizedBox(width: 20),
          const SizedBox(
            width: 128,
            child: HeroSurface(
              variant: HeroSurfaceVariant.tertiary,
              child: SizedBox.expand(),
            ),
          ),
        ],
      ],
    ),
  );
}

class _ScrollShadowExample extends StatefulWidget {
  const _ScrollShadowExample({
    required this.children,
    this.axis = Axis.vertical,
    this.padding = EdgeInsets.zero,
    this.shadowSize = 50,
  });

  final List<Widget> children;
  final Axis axis;
  final EdgeInsets padding;
  final double shadowSize;

  @override
  State<_ScrollShadowExample> createState() => _ScrollShadowExampleState();
}

class _ScrollShadowExampleState extends State<_ScrollShadowExample> {
  final _activeTrackers = <int, AndroidScrollVelocityTracker>{};

  AndroidScrollVelocityTracker _trackTouch(PointerEvent event) =>
      _activeTrackers[event.pointer] = AndroidScrollVelocityTracker(event.kind);

  void _finishTouch(PointerUpEvent event) =>
      _activeTrackers.remove(event.pointer)?.addRelease(event.timeStamp);

  @override
  Widget build(BuildContext context) {
    final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final phone = ios || android;
    final reportRelease = android && widget.axis == Axis.horizontal;
    final media = MediaQuery.of(context);
    final physics = switch ((ios, android)) {
      (true, _) => const _PreviewListScrollPhysics(),
      (_, true) => _PreviewAndroidListScrollPhysics(
        touchSlop: media.gestureSettings.touchSlop ?? 8,
      ),
      _ => null,
    };
    final behavior = phone
        ? _PreviewListScrollBehavior(
            androidTouchTracker: reportRelease ? _trackTouch : null,
          )
        : ScrollConfiguration.of(context);
    final sample = HeroScrollShadow(
      size: widget.shadowSize,
      child: ScrollConfiguration(
        behavior: behavior.copyWith(scrollbars: false),
        child: ListView(
          primary: phone,
          scrollDirection: widget.axis,
          padding: widget.padding,
          physics: physics,
          dragStartBehavior: phone
              ? DragStartBehavior.down
              : DragStartBehavior.start,
          children: widget.children,
        ),
      ),
    );
    if (!phone) return sample;
    return _PreviewListScrollScope(
      child: ios
          ? MediaQuery(
              data: media.copyWith(
                gestureSettings: const DeviceGestureSettings(
                  touchSlop: _previewListTouchSlop,
                ),
              ),
              child: sample,
            )
          : reportRelease
          ? Listener(
              onPointerUp: _finishTouch,
              onPointerCancel: (event) => _activeTrackers.remove(event.pointer),
              child: sample,
            )
          : sample,
    );
  }
}
