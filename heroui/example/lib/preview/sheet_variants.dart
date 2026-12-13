part of '../main.dart';

const _animatedSheetPulse = IconData(0xf4f6, fontFamily: 'PreviewIonicons');
const _animatedSheetArrow = IconData(0xf133, fontFamily: 'PreviewIonicons');
const _sheetShield = IconData(0xf578, fontFamily: 'PreviewIonicons');
const _travelFlash = IconData(0xf31a, fontFamily: 'PreviewIonicons');
const _travelStar = IconData(0xf599, fontFamily: 'PreviewIonicons');
const _travelLeaf = IconData(0xf3b3, fontFamily: 'PreviewIonicons');
const _travelSportCar = IconData(0xf1e5, fontFamily: 'PreviewIonicons');
const _travelCar = IconData(0xf1e2, fontFamily: 'PreviewIonicons');
const _travelChevron = IconData(
  0xf23b,
  fontFamily: 'PreviewIonicons',
  matchTextDirection: true,
);

const _androidBottomSheetVariants = <_UsageVariant>[
  (
    label: 'Basic bottom sheet',
    content: _PreviewSheetButton('Basic bottom sheet', _SheetExample.basic),
  ),
  (
    label: 'With blur overlay',
    content: _PreviewSheetButton(
      'Bottom sheet with blur overlay',
      _SheetExample.blur,
    ),
  ),
  (
    label: 'Stacked bottom sheets',
    content: _PreviewSheetButton(
      'Stacked bottom sheets',
      _SheetExample.stacked,
    ),
  ),
  (label: 'Controlled by name', content: _ControlledSheetButton()),
  (
    label: 'Dialog and toast above the sheet',
    content: _PreviewSheetButton(
      'Sheet with dialog and toast',
      _SheetExample.overlay,
    ),
  ),
  (
    label: 'Scrollable with detents',
    content: _PreviewSheetButton(
      'Scrollable with detents',
      _SheetExample.travel,
    ),
  ),
  (
    label: 'Sticky header and footer',
    content: _PreviewSheetButton(
      'Sticky header and footer',
      _SheetExample.terms,
    ),
  ),
  (
    label: 'Animated with the sheet',
    content: _ControlledSheetButton(animated: true),
  ),
  (label: 'List', content: _PreviewSheetButton('List', _SheetExample.people)),
  (
    label: 'Bottom sheet with autofocus input',
    content: _PreviewSheetButton(
      'Bottom sheet with autofocus input',
      _SheetExample.input,
    ),
  ),
  (label: 'Bottom sheet with OTP input', content: _OtpSheet()),
];

List<_UsageVariant> _bottomSheetVariants(
  VoidCallback openNavigator, {
  _PreviewFormSheetButton? formSheet,
}) => [
  ..._androidBottomSheetVariants,
  (
    label: 'Sheets as navigation screens',
    content: _OpenSheetNavigator(onPressed: openNavigator),
  ),
  if (formSheet != null)
    (
      label: 'Bottom sheet from native modal',
      content: formSheet(
        'Bottom sheet from native modal',
        'BottomSheet Native Modal',
        const _SheetFromModal(),
        top: null,
      ),
    ),
];

enum _SheetExample {
  basic,
  blur,
  stacked,
  overlay,
  travel,
  terms,
  people,
  input,
}

class _PreviewSheetButton extends StatelessWidget {
  const _PreviewSheetButton(this.label, this.example);

  final String label;
  final _SheetExample example;

  @override
  Widget build(BuildContext context) => HeroButton(
    variant: HeroButtonVariant.secondary,
    onPressed: () {
      switch (example) {
        case _SheetExample.basic:
        case _SheetExample.blur:
          _showMessage(context);
        case _SheetExample.stacked:
          _showStack(context, 0);
        case _SheetExample.overlay:
          _showOverlay(context);
        case _SheetExample.travel:
        case _SheetExample.terms:
        case _SheetExample.people:
          _showScrollable(context);
        case _SheetExample.input:
          _showInput(context);
      }
    },
    child: Text(_previewText(context, label)),
  );

  void _showMessage(BuildContext context) {
    final blur = example == _SheetExample.blur;
    final title = blur ? 'Delete account?' : 'Keep yourself safe';
    HeroBottomSheet.show<void>(
      context,
      detents: const [HeroSheetDetent.auto],
      dimBlur: blur
          ? (HeroTheme.brightnessOf(context) == Brightness.dark
                ? HeroGlassTint.dark
                : HeroGlassTint.systemUltraThinMaterialDark)
          : null,
      dimOpacity: blur ? .4 : null,
      semanticLabel: _previewText(context, title),
      builder: (context, _) => _SampleColumn(
        spacing: 0,
        children: [
          if (blur)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Semantics(
                    container: true,
                    header: true,
                    child: HeroLabel(
                      label: _previewText(context, title),
                      style: TextStyle(
                        fontSize: 24,
                        height: 32 / 24,
                        fontWeight:
                            Theme.of(context).platform == TargetPlatform.android
                            ? FontWeight.w400
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                  for (final paragraph in const [
                    "If you delete your account, you won't be able to restore it or receive support.",
                    'Our app will no longer be able to provide support for any of your trips, such as providing a refund or locking for lost items.',
                    'For other deletion options, see our Privacy Policy.',
                  ])
                    HeroDescription(
                      _previewText(context, paragraph),
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                ],
              ),
            )
          else
            Column(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: Color(0x1a00c950),
                  child: Icon(_sheetShield, color: Color(0xff00c950), size: 40),
                ),
                const SizedBox(height: 20),
                DefaultTextStyle.merge(
                  textAlign: TextAlign.center,
                  child: _SheetHeading(title),
                ),
                const SizedBox(height: 8),
                Text(
                  _previewText(
                    context,
                    'Update your software to the latest version for better security and performance.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: HeroTheme.of(context).muted,
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          SizedBox(height: blur ? 40 : 32),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              _SheetDismissButton(
                blur ? 'Delete forever' : 'Update Now',
                variant: blur
                    ? HeroButtonVariant.danger
                    : HeroButtonVariant.primary,
              ),
              _SheetDismissButton(blur ? 'Cancel' : 'Later'),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _showStack(BuildContext context, int index) {
    const titles = [
      'First sheet',
      'Second sheet',
      'Third sheet',
      'Fourth sheet',
      'Fifth sheet',
    ];
    final title = titles[index];
    HeroBottomSheet.show<void>(
      context,
      semanticLabel: title,
      detents: switch (index) {
        0 => const [HeroSheetDetent.auto],
        1 => const [.78],
        2 => const [.66],
        3 => const [.54],
        _ => const [.42],
      },
      builder: (context, controller) {
        final content = _SampleColumn(
          spacing: 0,
          children: [
            _SheetHeading(
              title,
              index == 0
                  ? 'This sheet stays presented while another opens on top of it.'
                  : _previewText(
                      context,
                      'Sheet {0} of {SHEET_COUNT}. Closing this one brings the sheet underneath back.',
                      values: {
                        '0': '${index + 1}',
                        'SHEET_COUNT': '${titles.length}',
                      },
                    ),
              18,
              8,
            ),
            const SizedBox(height: 32),
            if (index + 1 < titles.length) ...[
              HeroButton(
                onPressed: () => _showStack(context, index + 1),
                child: Text(_previewText(context, 'Open the next sheet')),
              ),
              const SizedBox(height: 12),
            ],
            HeroButton(
              variant: HeroButtonVariant.tertiary,
              onPressed: () => HeroBottomSheet.dismiss(context),
              child: Text(
                _previewText(context, index == 0 ? 'Close all' : 'Back'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        );
        return index == 0
            ? content
            : SingleChildScrollView(controller: controller, child: content);
      },
    );
  }

  void _showOverlay(BuildContext context) {
    HeroBottomSheet.show<void>(
      context,
      semanticLabel: 'Presented sheet',
      fitContent: true,
      builder: (context, _) => _SampleColumn(
        spacing: 16,
        children: [
          const _SheetHeading(
            'Presented sheet',
            'Dialog and toast stay above this sheet.',
          ),
          HeroButton(
            onPressed: () => HeroDialog.show<void>(
              context,
              title: const Text('Above the sheet'),
              body: const Text('This dialog stays above the presented sheet.'),
              footer: const _SheetDismissButton('Close'),
            ),
            child: const Text('Open dialog'),
          ),
          HeroButton(
            variant: HeroButtonVariant.secondary,
            onPressed: () => HeroToastHost.of(context).show(
              'Above the sheet',
              description: 'This toast is rendered above the presented sheet.',
            ),
            child: const _PreviewText('Show toast'),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  void _showScrollable(BuildContext context) {
    final terms = example == _SheetExample.terms;
    final travel = example == _SheetExample.travel;
    final title = terms
        ? 'Terms of Service'
        : travel
        ? 'Select a way to travel'
        : 'People';
    HeroBottomSheet.show<void>(
      context,
      semanticLabel: title,
      detents: travel
          ? const [.4, .8]
          : terms
          ? const [.6, 1.0]
          : const [.5, 1.0],
      header: _SheetScrollHeader(
        title,
        description: terms ? 'Please review before you continue.' : null,
        showSeparator: travel || terms,
        inset: travel ? 28 : 20,
        travel: travel,
      ),
      footer: terms || travel ? _SheetScrollableFooter(terms: terms) : null,
      builder: (context, controller) => switch (example) {
        _SheetExample.terms => _SheetTerms(controller: controller),
        _SheetExample.travel => _SheetTaxiOptions(controller: controller),
        _ => _SheetPeople(controller: controller),
      },
    );
  }

  void _showInput(BuildContext context) {
    HeroBottomSheet.show<void>(
      context,
      semanticLabel: _previewText(context, 'Your email'),
      fitContent: true,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: _SampleColumn(
          spacing: 24,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                const Expanded(
                  child: _SheetHeading(
                    'Your email',
                    "The keyboard opens with the sheet. We'll send a verification code to this address.",
                    18,
                    8,
                  ),
                ),
                SizedBox.square(
                  dimension: 32,
                  child: HeroCloseButton(
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
            const _SheetEmailInput(),
            const _SheetDismissButton(
              'Send code',
              variant: HeroButtonVariant.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetEmailInput extends StatefulWidget {
  const _SheetEmailInput();

  @override
  State<_SheetEmailInput> createState() => _SheetEmailInputState();
}

class _SheetEmailInputState extends State<_SheetEmailInput> {
  final _focus = FocusNode();
  bool _requestedFocus = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requestedFocus || defaultTargetPlatform != TargetPlatform.iOS) return;
    // Start presenting the sheet before handing focus to the iOS keyboard.
    if (HeroBottomSheet.motionOf(context).progress < .45) return;
    final route = ModalRoute.of(context);
    _requestedFocus = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && route?.isCurrent == true) {
        _focus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    return HeroInput(
      placeholder: 'name@example.com',
      semanticLabel: _previewText(context, 'Your email'),
      keyboardType: TextInputType.emailAddress,
      textInputAction: ios ? TextInputAction.newline : null,
      focusNode: _focus,
      autofocus: !ios,
    );
  }
}

class _OpenSheetNavigator extends StatelessWidget {
  const _OpenSheetNavigator({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => HeroButton(
    variant: HeroButtonVariant.secondary,
    onPressed: onPressed,
    child: Text(_previewText(context, 'Sheets as navigation screens')),
  );
}

class _SheetNavigationPage extends StatelessWidget {
  const _SheetNavigationPage();

  void _openDetails(BuildContext context) {
    HeroBottomSheet.show<void>(
      context,
      settings: const RouteSettings(name: 'sheet-navigator/details'),
      semanticLabel: _previewText(context, 'Details'),
      detents: const [HeroSheetDetent.auto],
      backgroundColor: HeroTheme.of(context).overlay,
      builder: (context, _) => Padding(
        padding: _sheetNavigatorPadding(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 24,
          children: [
            const _SheetHeading(
              'Details',
              'This sheet is a route. Going back or dragging it down dismisses it and updates navigation.',
              18,
              8,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                HeroButton(
                  onPressed: () => _openFilters(context),
                  child: Text(_previewText(context, 'Open filters on top')),
                ),
                const _SheetDismissButton('Close'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openFilters(BuildContext context) {
    HeroBottomSheet.show<void>(
      context,
      settings: const RouteSettings(name: 'sheet-navigator/filters'),
      semanticLabel: _previewText(context, 'Filters'),
      detents: const [.5, 1.0],
      backgroundColor: HeroTheme.of(context).overlay,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: _sheetNavigatorPadding(context),
        children: const [_SheetNavigationFilters()],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Center(
    child: _SampleColumn(
      alignment: CrossAxisAlignment.center,
      spacing: 16,
      children: [
        Text(
          _previewText(
            context,
            'Each button pushes a route that the TrueSheet navigator presents as a sheet.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(color: HeroTheme.of(context).muted),
        ),
        HeroButton(
          variant: HeroButtonVariant.secondary,
          onPressed: () => _openDetails(context),
          child: Text(_previewText(context, 'Open details sheet')),
        ),
        HeroButton(
          variant: HeroButtonVariant.secondary,
          onPressed: () => _openFilters(context),
          child: Text(_previewText(context, 'Open filters sheet')),
        ),
      ],
    ),
  );
}

EdgeInsets _sheetNavigatorPadding(BuildContext context) => EdgeInsets.fromLTRB(
  20,
  // The navigator content starts 32 points below the grabber's container top.
  Theme.of(context).platform == TargetPlatform.iOS ? 12 : 0,
  20,
  20,
);

class _SheetNavigationFilters extends StatefulWidget {
  const _SheetNavigationFilters();

  @override
  State<_SheetNavigationFilters> createState() =>
      _SheetNavigationFiltersState();
}

class _SheetNavigationFiltersState extends State<_SheetNavigationFilters> {
  double _value = 40;

  @override
  Widget build(BuildContext context) {
    final trackGap = 24 - _sliderDefaultHitPadding(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SheetHeading(
          'Filters',
          'A sheet route with two detents. The slider checks gestures inside a sheet screen.',
          18,
          8,
        ),
        SizedBox(height: trackGap),
        HeroSlider(
          value: _value,
          semanticLabel: _previewText(context, 'Filters'),
          onChanged: (value) => setState(() => _value = value),
          showValue: false,
        ),
        SizedBox(height: trackGap),
        HeroButton(
          variant: HeroButtonVariant.secondary,
          onPressed: () => HeroBottomSheet.resize(context, 1),
          child: Text(_previewText(context, 'Expand')),
        ),
        const SizedBox(height: 12),
        const _SheetDismissButton('Close'),
      ],
    );
  }
}

class _SheetFromModal extends StatelessWidget {
  const _SheetFromModal();

  @override
  Widget build(BuildContext context) => HeroButton(
    variant: HeroButtonVariant.secondary,
    onPressed: () {
      final sheet = HeroBottomSheet.route<void>(
        context,
        semanticLabel: _previewText(context, 'Presented over a native modal'),
        detents: const [HeroSheetDetent.auto],
        dimOpacity: 0,
        builder: (_, _) => const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetHeading(
                'Presented over a native modal',
                'The sheet is presented above this modal without an extra overlay.',
                18,
                8,
              ),
              SizedBox(height: 32),
              _SheetDismissButton('Close', variant: HeroButtonVariant.primary),
            ],
          ),
        ),
      );
      final modal = ModalRoute.of(context);
      if (modal is _PreviewFormSheetRoute) {
        modal.showInnerSheet(sheet);
      } else {
        Navigator.of(context).push(sheet);
      }
    },
    child: Text(_previewText(context, 'Open sheet')),
  );
}

class _SheetHeading extends StatelessWidget {
  const _SheetHeading(
    this.title, [
    this.description,
    this.titleSize = 18,
    this.gap = 6,
  ]);

  final String title;
  final String? description;
  final double titleSize;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: gap,
    children: [
      Semantics(
        container: true,
        header: true,
        child: IosTextLayout(
          child: HeroLabel(
            label: _previewText(context, title),
            style: TextStyle(
              fontSize: titleSize,
              height: titleSize == 18 ? 28 / 18 : 1.5,
              fontWeight: defaultTargetPlatform == TargetPlatform.android
                  ? FontWeight.w400
                  : null,
            ),
          ),
        ),
      ),
      if (description case final detail?)
        IosTextLayout(
          child: HeroDescription(
            _previewText(context, detail),
            style: const TextStyle(fontSize: 16, height: 1.5),
          ),
        ),
    ],
  );
}

class _SheetDismissButton extends StatelessWidget {
  const _SheetDismissButton(
    this.label, {
    this.variant = HeroButtonVariant.tertiary,
  });

  final String label;
  final HeroButtonVariant variant;

  @override
  Widget build(BuildContext context) => HeroButton(
    variant: variant,
    onPressed: () => Navigator.of(context).pop(),
    child: Text(_previewText(context, label)),
  );
}

class _SheetScrollHeader extends StatelessWidget {
  const _SheetScrollHeader(
    this.title, {
    this.description,
    required this.showSeparator,
    required this.inset,
    required this.travel,
  });

  final String title;
  final String? description;
  final bool showSeparator;
  final double inset;
  final bool travel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          inset,
          0,
          20,
          description == null ? 12 : 16,
        ),
        child: Row(
          spacing: 16,
          crossAxisAlignment: description == null
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Expanded(
              child: description == null
                  ? Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        _previewText(context, title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: travel
                            ? MediaQuery.textScalerOf(context)
                                  .clamp(maxScaleFactor: 1.2)
                            : null,
                        style: TextStyle(
                          color: HeroTheme.of(context).foreground,
                          fontSize: 20,
                          height: 28 / 20,
                          fontWeight:
                              Theme.of(context).platform ==
                                  TargetPlatform.android
                              ? FontWeight.w400
                              : FontWeight.w700,
                        ),
                      ),
                    )
                  : _SheetHeading(title, description, 18, 4),
            ),
            SizedBox.square(
              dimension: 32,
              child: HeroCloseButton(
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
      if (showSeparator) const HeroSeparator(),
    ],
  );
}

class _SheetTerms extends StatelessWidget {
  const _SheetTerms({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) => _SheetBodyScrollbar(
    controller: controller,
    child: ListView(
      controller: controller,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      children: const [
        _SheetHeading(
          '1. Using the service',
          'You may use the service only in compliance with these terms and all applicable laws. You are responsible for any activity that happens under your account.',
          16,
        ),
        SizedBox(height: 20),
        _SheetHeading(
          '2. Your content',
          'You keep ownership of the content you upload. You grant us a license to host and display it so the service can work as intended.',
          16,
        ),
        SizedBox(height: 20),
        _SheetHeading(
          '3. Privacy',
          'We collect the information needed to run the service and improve it. Read the Privacy Policy to learn what we collect and how we use it.',
          16,
        ),
        SizedBox(height: 20),
        _SheetHeading(
          '4. Payments',
          'Paid plans renew automatically until you cancel. Fees are charged at the start of each billing period and are not refundable except where required by law.',
          16,
        ),
        SizedBox(height: 20),
        _SheetHeading(
          '5. Termination',
          'You can stop using the service at any time. We may suspend or end access if these terms are broken or if required to protect other users.',
          16,
        ),
        SizedBox(height: 20),
        _SheetHeading(
          '6. Changes',
          'We may update these terms from time to time. When we do, we will let you know in the app before the changes take effect.',
          16,
        ),
      ],
    ),
  );
}

class _SheetTaxiOptions extends StatelessWidget {
  const _SheetTaxiOptions({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final labelWeight = Theme.of(context).platform == TargetPlatform.android
        ? FontWeight.w400
        : FontWeight.w600;
    final optionText = TextStyle(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: labelWeight,
    );
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      children: [
        for (final (label, icon, time, capacity, price, premium) in const [
          ('Taxi Priority', _travelFlash, '1 min', '4', 'c. €12-19', false),
          ('Taxi Comfort', _travelStar, '6 min', '4', 'c. €11-18', false),
          ('Green Taxi', _travelLeaf, '6 min', '4', 'c. €11-17', false),
          ('Premium', _travelSportCar, '10 min', '4', '€30.89', true),
          ('Taxi XL', _travelCar, '2 min', '5-8', 'c. €12-19', false),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: premium
                    ? (dark ? const Color(0x6614532d) : const Color(0xfff0fdf4))
                    : null,
                borderRadius: BorderRadius.circular(tokens.surfaceRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 12),
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: icon == _travelLeaf
                            ? const Color(0xff00c950)
                            : Colors.black,
                        child: Icon(icon, color: Colors.white, size: 24),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_previewText(context, label), style: optionText),
                          HeroDescription(
                            _previewText(
                              context,
                              'in {time} • {capacity}',
                              values: {'time': time, 'capacity': capacity},
                            ),
                          ),
                          if (premium)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                _previewText(
                                  context,
                                  'High end cars, top drivers',
                                ),
                                style: const TextStyle(
                                  color: _previewSuccess,
                                  fontSize: 12,
                                  height: 16 / 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        _PreviewText(price, style: optionText),
                        if (premium)
                          Icon(_travelChevron, size: 20, color: tokens.muted),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                container: true,
                header: true,
                child: HeroLabel(
                  label: _previewText(context, 'Trip Details'),
                  style: TextStyle(
                    fontSize: 18,
                    height: 28 / 18,
                    fontWeight: labelWeight,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (final detail in const [
                'Estimated arrival time: 10 minutes',
                'Distance: 4.2 km',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: HeroDescription(_previewText(context, detail)),
                ),
              const _PreviewDescription(
                'Your driver will arrive at the pickup location shortly. Please be ready when they arrive.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SheetPeople extends StatefulWidget {
  const _SheetPeople({required this.controller});

  final ScrollController controller;

  @override
  State<_SheetPeople> createState() => _SheetPeopleState();
}

class _SheetPeopleState extends State<_SheetPeople> {
  static const _personCount = 30;
  late final _androidRows = _PeopleRowDelegate(_buildPerson, _personCount);

  @override
  Widget build(BuildContext context) {
    final list = Theme.of(context).platform == TargetPlatform.android
        ? ListView.custom(
            controller: widget.controller,
            padding: EdgeInsets.zero,
            childrenDelegate: _androidRows,
          )
        : ListView.builder(
            controller: widget.controller,
            padding: EdgeInsets.zero,
            itemCount: _personCount,
            itemBuilder: _buildPerson,
          );
    return _SheetBodyScrollbar(controller: widget.controller, child: list);
  }

  Widget _buildPerson(BuildContext context, int index) {
    final number = index + 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          HeroAvatar(size: HeroSize.small, semanticLabel: 'Person $number'),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IosTextLayout(
                  child: _PreviewText(
                    'Person $number',
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      fontWeight:
                          defaultTargetPlatform == TargetPlatform.android
                          ? FontWeight.w400
                          : FontWeight.w600,
                    ),
                  ),
                ),
                Semantics(
                  container: true,
                  child: IosTextLayout(
                    child: _PreviewDescription('person$number@example.com'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeopleRowDelegate extends SliverChildBuilderDelegate {
  factory _PeopleRowDelegate(IndexedWidgetBuilder row, int count) {
    // LegendList uses 56 dp until a row has been laid out.
    final heights = List.filled(count, 56.0);
    return _PeopleRowDelegate._((context, index) {
      return _MeasuredPeopleRow(
        onHeight: (height) => heights[index] = height,
        child: row(context, index),
      );
    }, heights);
  }

  _PeopleRowDelegate._(super.builder, this._heights)
    : super(childCount: _heights.length);

  final List<double> _heights;

  @override
  double estimateMaxScrollOffset(
    int firstIndex,
    int lastIndex,
    double leadingScrollOffset,
    double trailingScrollOffset,
  ) {
    var extent = trailingScrollOffset;
    for (var index = lastIndex + 1; index < _heights.length; index++) {
      extent += _heights[index];
    }
    return extent;
  }
}

class _MeasuredPeopleRow extends SingleChildRenderObjectWidget {
  const _MeasuredPeopleRow({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  _RenderMeasuredPeopleRow createRenderObject(BuildContext context) =>
      _RenderMeasuredPeopleRow(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeasuredPeopleRow renderObject,
  ) {
    renderObject.onHeight = onHeight;
  }
}

class _RenderMeasuredPeopleRow extends RenderProxyBox {
  _RenderMeasuredPeopleRow(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}

class _SheetBodyScrollbar extends StatelessWidget {
  const _SheetBodyScrollbar({required this.controller, required this.child});

  final ScrollController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => switch (Theme.of(context).platform) {
    TargetPlatform.android => AndroidScrollIndicator(
      controller: controller,
      thumbColor: HeroTheme.brightnessOf(context) == Brightness.dark
          ? const Color(0x5dffffff)
          : const Color(0x4f000000),
      child: child,
    ),
    TargetPlatform.iOS => CupertinoScrollbar(
      controller: controller,
      child: child,
    ),
    _ => child,
  };
}

class _SheetScrollableFooter extends StatelessWidget {
  const _SheetScrollableFooter({required this.terms});

  final bool terms;
  @override
  Widget build(BuildContext context) {
    if (terms) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          HeroSeparator(),
          Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                _SheetDismissButton(
                  'Accept',
                  variant: HeroButtonVariant.primary,
                ),
                _SheetDismissButton('Decline'),
              ],
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          HeroSeparator(),
          _SheetDismissButton(
            'Order Premium now',
            variant: HeroButtonVariant.danger,
          ),
        ],
      ),
    );
  }
}

class _ControlledSheetButton extends StatelessWidget {
  const _ControlledSheetButton({this.animated = false});

  static const routeName = 'controlled-by-name-example';
  final bool animated;

  void _openAnimated(BuildContext context) {
    HeroBottomSheet.show<void>(
      context,
      semanticLabel: _previewText(context, 'Live sheet values'),
      settings: const RouteSettings(name: 'animated-with-sheet'),
      detents: const [.5, .7, .9],
      scrollable: false,
      builder: (_, _) => const Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetHeading(
              'Live sheet values',
              'Drag the sheet between its three sizes.',
              18,
              8,
            ),
            SizedBox(height: 24),
            _AnimatedSheetValues(),
          ],
        ),
      ),
    );
  }

  PopupRoute<void> _controlledRoute(
    BuildContext context,
    RouteSettings settings,
  ) {
    final detent = ValueNotifier(0);
    final route = HeroBottomSheet.route<void>(
      context,
      settings: settings,
      semanticLabel: _previewText(context, 'Controlled by name'),
      detents: const [HeroSheetDetent.auto, .75],
      scrollable: false,
      onDetentChange: (index) => detent.value = index,
      builder: (_, _) => ValueListenableBuilder(
        valueListenable: detent,
        builder: (_, index, _) =>
            _ControlledSheetContents(expanded: index == 1),
      ),
    );
    unawaited(route.completed.whenComplete(detent.dispose));
    return route;
  }

  @override
  Widget build(BuildContext context) {
    if (animated) {
      return HeroButton(
        variant: HeroButtonVariant.secondary,
        onPressed: () => _openAnimated(context),
        child: Text(_previewText(context, 'Animated with the sheet')),
      );
    }
    return HeroNamedSheetHost(
      routes: {routeName: _controlledRoute},
      child: Builder(
        builder: (context) => HeroButton(
          variant: HeroButtonVariant.secondary,
          onPressed: () => HeroBottomSheet.presentNamed(context, routeName),
          child: Text(_previewText(context, 'Open sheet by name')),
        ),
      ),
    );
  }
}

class _ControlledSheetContents extends StatelessWidget {
  const _ControlledSheetContents({required this.expanded});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SheetHeading(
            'Controlled by name',
            "These buttons call resize and dismiss with the sheet's name instead of a ref.",
            18,
            8,
          ),
          const SizedBox(height: 8),
          IosTextLayout(
            child: HeroDescription(
              _previewText(
                context,
                'Current detent: {index} of 2',
                values: {'index': expanded ? '2' : '1'},
              ),
            ),
          ),
          const SizedBox(height: 24),
          HeroButton(
            onPressed: () => HeroBottomSheet.resizeNamed(
              context,
              _ControlledSheetButton.routeName,
              expanded ? 0 : 1,
            ),
            child: Text(
              _previewText(context, expanded ? 'Collapse' : 'Expand'),
            ),
          ),
          const SizedBox(height: 12),
          HeroButton(
            variant: HeroButtonVariant.tertiary,
            onPressed: () => HeroBottomSheet.dismissNamed(
              context,
              _ControlledSheetButton.routeName,
            ),
            child: Text(_previewText(context, 'Close')),
          ),
        ],
      ),
    );
  }
}

class _AnimatedSheetValues extends StatelessWidget {
  const _AnimatedSheetValues();

  @override
  Widget build(BuildContext context) {
    final state = HeroBottomSheet.motionOf(context);
    final tokens = HeroTheme.of(context);
    return Column(
      spacing: 24,
      children: [
        Opacity(
          opacity: state.progress,
          child: Transform.scale(
            scale: .4 + state.progress * .6,
            child: CircleAvatar(
              radius: 32,
              foregroundColor: tokens.accent,
              backgroundColor: tokens.accent.withValues(alpha: .1),
              child: const Icon(_animatedSheetPulse, size: 32),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            HeroDescription(
              _previewText(context, 'Sheet height'),
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
            SizedBox(
              height: 8,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: ColoredBox(
                  color: tokens.neutral,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: state.detent,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: tokens.accent,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Row(
          spacing: 12,
          children: [
            Transform.rotate(
              angle: state.index.clamp(0.0, 2.0) * math.pi / 2,
              child: const Icon(_animatedSheetArrow, size: 24),
            ),
            Expanded(
              child: HeroDescription(
                _previewText(
                  context,
                  'Points right at the first detent and turns as you drag up.',
                ),
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
