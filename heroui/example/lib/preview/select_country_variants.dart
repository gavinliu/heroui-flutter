part of '../main.dart';

typedef _Country = ({String flag, String code, String name});

const _countries = <_Country>[
  (flag: '🇺🇸', code: '+1', name: 'United States'),
  (flag: '🇬🇧', code: '+44', name: 'United Kingdom'),
  (flag: '🇨🇦', code: '+1', name: 'Canada'),
  (flag: '🇦🇺', code: '+61', name: 'Australia'),
  (flag: '🇩🇪', code: '+49', name: 'Germany'),
  (flag: '🇫🇷', code: '+33', name: 'France'),
  (flag: '🇯🇵', code: '+81', name: 'Japan'),
  (flag: '🇨🇳', code: '+86', name: 'China'),
  (flag: '🇮🇳', code: '+91', name: 'India'),
  (flag: '🇧🇷', code: '+55', name: 'Brazil'),
];

class _PreviewCountrySelect extends StatefulWidget {
  const _PreviewCountrySelect({this.sheet = false});

  final bool sheet;

  @override
  State<_PreviewCountrySelect> createState() => _PreviewCountrySelectState();
}

class _PreviewCountrySelectState extends State<_PreviewCountrySelect> {
  _Country? _selected;
  bool _sheetOpen = false;

  @override
  Widget build(BuildContext context) {
    final sheet = widget.sheet;
    final label = sheet ? 'Sheet' : 'Popover';
    return HeroSelect<_Country>(
      label: _previewText(context, label),
      placeholder: _previewText(context, label),
      showLabel: false,
      isOpen: sheet ? _sheetOpen : null,
      onOpenChange: sheet ? (open) => setState(() => _sheetOpen = open) : null,
      value: _selected,
      onChanged: (country) => setState(() => _selected = country),
      options: [
        for (final country in _countries)
          HeroSelectOption(
            country,
            country.name,
            content: _CountryRow(country, emphasizeCode: sheet),
          ),
      ],
      showOptionSeparators: sheet,
      optionHeight: sheet ? 72 : 56,
      optionHorizontalInset: sheet ? 12 : 8,
      presentation: sheet
          ? HeroSelectPresentation.bottomSheet
          : HeroSelectPresentation.popover,
      consumeOutsideTaps: !sheet,
      placement: HeroPopoverPlacement.top,
      alignment: HeroPopoverAlignment.start,
      popoverWidth: 300,
      popoverHeight: 250,
      popoverAlignOffset: -20,
      sheetOptions: const HeroSelectSheetOptions(
        detents: [.35, .5],
        initialDetentIndex: 0,
        showHeader: false,
        padding: EdgeInsets.all(16),
        showScrollShadow: true,
      ),
      triggerBuilder: (_, open, focus, _) => HeroButton(
        variant: HeroButtonVariant.secondary,
        fullWidth: true,
        onPressed: open,
        focusNode: focus,
        child: _CountryTriggerValue(
          placeholder: label,
          country: _selected,
          maxCodeScale: sheet ? 1 : 1.2,
        ),
      ),
    );
  }
}

class _CountryTriggerValue extends StatelessWidget {
  const _CountryTriggerValue({
    required this.placeholder,
    required this.country,
    this.maxCodeScale = 1,
  });

  final String placeholder;
  final _Country? country;
  final double maxCodeScale;

  @override
  Widget build(BuildContext context) {
    final tone = HeroTheme.of(context).accent;
    if (country case final selected?) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1,
            child: Text(selected.flag),
          ),
          Flexible(
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: maxCodeScale,
              child: Text(
                selected.code,
                maxLines: 1,
                style: _previewPlatformLabelStyle(
                  TextStyle(
                    color: tone,
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1,
      child: _PreviewText(
        placeholder,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _previewPlatformLabelStyle(
          TextStyle(color: tone, fontSize: 14, fontWeight: FontWeight.w400),
        ),
      ),
    );
  }
}

class _CountryRow extends StatelessWidget {
  const _CountryRow(this.country, {this.emphasizeCode = false});

  final _Country country;
  final bool emphasizeCode;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1,
      child: Row(
        spacing: 12,
        children: [
          IosTextLayout(
            child: Text(
              country.flag,
              style: const TextStyle(fontSize: 24, height: 32 / 24),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              country.code,
              style: _previewPlatformLabelStyle(
                TextStyle(
                  color: tokens.muted,
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: emphasizeCode ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              country.name,
              style: _previewPlatformLabelStyle(
                TextStyle(color: tokens.foreground, fontSize: 16, height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchableCountrySelect extends StatefulWidget {
  const _SearchableCountrySelect();

  @override
  State<_SearchableCountrySelect> createState() =>
      _SearchableCountrySelectState();
}

class _SearchableCountrySelectState extends State<_SearchableCountrySelect> {
  _Country? _selected;

  Future<void> _show() async {
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final country = await Navigator.of(context).push(
      HeroDialog.contentRoute<_Country>(
        context,
        useSafeArea: false,
        slideFromBelow: true,
        openDuration: const Duration(milliseconds: 250),
        closeDuration: const Duration(milliseconds: 200),
        backdropBuilder: (_, animation) =>
            _CountrySearchBackdrop(animation: animation, ios: ios, dark: dark),
        builder: (_) => _CountrySearchDialog(selected: _selected),
      ),
    );
    if (mounted && country != null) setState(() => _selected = country);
  }

  @override
  Widget build(BuildContext context) => HeroButton(
    variant: HeroButtonVariant.tertiary,
    fullWidth: true,
    onPressed: _show,
    child: _CountryTriggerValue(placeholder: 'Dialog', country: _selected),
  );
}

class _CountrySearchBackdrop extends StatelessWidget {
  const _CountrySearchBackdrop({
    required this.animation,
    required this.ios,
    required this.dark,
  });

  final Animation<double> animation;
  final bool ios, dark;

  @override
  Widget build(BuildContext context) {
    // The Native portal shows its backdrop at full strength with the entering
    // panel and removes it while the panel's exit animation runs.
    if (animation.isDismissed || animation.status == AnimationStatus.reverse) {
      return const SizedBox.expand();
    }
    final progress = animation is AlwaysStoppedAnimation<double>
        ? animation.value
        : 1.0;
    const key = ValueKey('country-search-backdrop');
    if (ios) {
      return HeroGlassView(
        key: key,
        intensity: progress * (dark ? 75 : 50),
        tint: dark ? HeroGlassTint.dark : HeroGlassTint.light,
      );
    }
    final tint = dark ? const Color(0x83191919) : const Color(0x63f9f9f9);
    return ColoredBox(
      key: key,
      color: tint.withValues(alpha: tint.a * progress),
    );
  }
}

class _CountrySearchDialog extends StatefulWidget {
  const _CountrySearchDialog({this.selected});
  final _Country? selected;

  @override
  State<_CountrySearchDialog> createState() => _CountrySearchDialogState();
}

class _CountrySearchDialogState extends State<_CountrySearchDialog> {
  final _scroll = _PreviewListScrollController();
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final platform = Theme.of(context).platform;
    final ios = platform == TargetPlatform.iOS;
    final android = !kIsWeb && platform == TargetPlatform.android;
    final surface = dark ? tokens.surface : tokens.overlay;
    final screen = MediaQuery.sizeOf(context);
    final top = MediaQuery.viewPaddingOf(context).top + 12;
    final results = _countries.where(
      (country) => country.name.toLowerCase().contains(_query),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    );
    final searchStyle = TextStyle(
      fontSize: 14,
      height: (ios ? 17 : 19.5) / 14,
      letterSpacing: 0,
    );
    final rows = <Widget>[
      if (results.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1,
            child: _PreviewText(
              'No countries found',
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.muted, fontSize: 14),
            ),
          ),
        ),
      for (final country in results)
        Semantics(
          key: ValueKey(country),
          selected: country == widget.selected,
          child: HeroPressableFeedback(
            feedback: HeroFeedback.none,
            style: const ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size.zero),
              padding: WidgetStatePropertyAll(EdgeInsets.zero),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.standard,
            ),
            onPressed: () {
              _search.clear();
              setState(() => _query = '');
              FocusManager.instance.primaryFocus?.unfocus();
              Navigator.of(context).pop(country);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(child: _CountryRow(country)),
                  if (country == widget.selected)
                    SizedBox.square(
                      dimension: 20,
                      child: Center(
                        child: HeroCheckMark(
                          color: tokens.accentSoftForeground,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
    ];
    final list = ListView(
      controller: _scroll,
      padding: EdgeInsets.zero,
      dragStartBehavior: ios || android
          ? DragStartBehavior.down
          : DragStartBehavior.start,
      physics: switch ((ios, android)) {
        (true, _) => const _PreviewListScrollPhysics(),
        (_, true) => _PreviewAndroidListScrollPhysics(
          touchSlop: MediaQuery.gestureSettingsOf(context).touchSlop ?? 8,
        ),
        _ => null,
      },
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
      children: rows,
    );
    final androidList = android
        ? ScrollConfiguration(
            behavior: const _PreviewListScrollBehavior().copyWith(
              scrollbars: false,
            ),
            child: AndroidScrollIndicator(
              controller: _scroll,
              thumbColor: dark
                  ? const Color(0x5dffffff)
                  : const Color(0x4f000000),
              child: list,
            ),
          )
        : list;
    final scrollingResults = HeroScrollShadow(
      color: surface,
      child: ios
          ? Builder(
              builder: (context) => MediaQuery(
                // The panel already accounts for the safe area.
                data: MediaQuery.of(context)
                    .removePadding(removeTop: true, removeBottom: true)
                    .copyWith(
                      gestureSettings: const DeviceGestureSettings(
                        touchSlop: _previewListTouchSlop,
                      ),
                    ),
                child: ScrollConfiguration(
                  behavior: const _PreviewListScrollBehavior(),
                  child: CupertinoScrollbar(controller: _scroll, child: list),
                ),
              ),
            )
          : androidList,
    );
    final controls = <Widget>[
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: Semantics(
              header: true,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1,
                child: _PreviewText(
                  'Country',
                  style: _previewPlatformLabelStyle(
                    TextStyle(
                      color: tokens.muted,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
          HeroCloseButton(
            ghost: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      const SizedBox(height: 16),
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1,
        child: TextField(
          controller: _search,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: ios ? TextInputAction.newline : TextInputAction.done,
          onChanged: (value) => setState(() => _query = value.toLowerCase()),
          style: _previewPlatformLabelStyle(
            searchStyle.copyWith(color: tokens.foreground),
          ),
          cursorColor: tokens.accent,
          decoration: InputDecoration(
            hintText: _previewText(context, 'Search country...'),
            hintStyle: _previewPlatformLabelStyle(
              searchStyle.copyWith(color: tokens.muted),
            ),
            hintFadeDuration: Duration.zero,
            contentPadding: const EdgeInsets.all(12),
            filled: true,
            fillColor: tokens.surfaceSecondary.withValues(alpha: .8),
            isDense: true,
            border: border,
            enabledBorder: border,
            focusedBorder: border,
          ),
        ),
      ),
      const SizedBox(height: 16),
    ];
    return HeroDialogSurface(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.fromLTRB(20, top + 20, 20, 0),
      maxWidth: screen.width,
      backgroundColor: surface,
      child: SizedBox(
        height: (screen.height - top) / 2,
        child: LayoutBuilder(
          builder: (context, constraints) {
            const padding = EdgeInsets.all(20);
            // Switch to scrolling the whole panel when the controls and one
            // country row cannot fit together. Keep the search field mounted.
            final compact = constraints.maxHeight < 200;
            return SingleChildScrollView(
              primary: false,
              padding: padding,
              physics: compact
                  ? const ClampingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: SizedBox(
                height: compact
                    ? null
                    : constraints.maxHeight - padding.vertical,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...controls,
                    if (compact)
                      HeroDialogScrollRegion(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: rows,
                        ),
                      )
                    else
                      Expanded(
                        child: HeroDialogScrollRegion(child: scrollingResults),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
