part of '../main.dart';

const _previewSuccess = Color(0xff29c45e);
const _popoverRocket = IconData(0xf547, fontFamily: 'PreviewIonicons');
const _popoverCheck = IconData(0xf21e, fontFamily: 'PreviewIonicons');
const _popoverSparkles = IconData(0xf58c, fontFamily: 'PreviewIonicons');

const _alignmentStates = [
  HeroSelectOption('CA', 'California'),
  HeroSelectOption('NY', 'New York'),
  HeroSelectOption('TX', 'Texas'),
];

const _selectOptions = [..._alignmentStates, HeroSelectOption('FL', 'Florida')];

const _placementStates = [
  ..._selectOptions,
  HeroSelectOption('IL', 'Illinois'),
  HeroSelectOption('PA', 'Pennsylvania'),
  HeroSelectOption('OH', 'Ohio'),
  HeroSelectOption('GA', 'Georgia'),
  HeroSelectOption('NC', 'North Carolina'),
];

const _androidSelectVariants = <_UsageVariant>[
  (
    label: 'Single select',
    content: _SampleColumn(children: [_PreviewSelect('State', labeled: true)]),
  ),
  (
    label: 'Multiple select',
    content: _SampleColumn(
      children: [_PreviewSelect('States', labeled: true, multiple: true)],
    ),
  ),
  (
    label: 'Presentation variants',
    content: _SampleColumn(
      children: [
        Row(
          spacing: 16,
          children: [
            Expanded(child: _PreviewCountrySelect()),
            Expanded(child: _SearchableCountrySelect()),
            Expanded(child: _PreviewCountrySelect(sheet: true)),
          ],
        ),
      ],
    ),
  ),
  (label: 'Placement options', content: _PreviewPlacementGrid(select: true)),
  (
    label: 'Alignment options',
    content: _SampleColumn(
      children: [
        Row(
          spacing: 16,
          children: [
            Expanded(
              child: _PreviewSelect(
                'Start',
                alignment: HeroPopoverAlignment.start,
                width: 200,
                buttonTrigger: true,
              ),
            ),
            Expanded(
              child: _PreviewSelect('Center', width: 200, buttonTrigger: true),
            ),
            Expanded(
              child: _PreviewSelect(
                'End',
                alignment: HeroPopoverAlignment.end,
                width: 200,
                buttonTrigger: true,
              ),
            ),
          ],
        ),
      ],
    ),
  ),
];

List<_UsageVariant> _selectVariants(_PreviewFormSheetButton formSheet) => [
  ..._androidSelectVariants,
  (
    label: 'Native modal test',
    content: formSheet(
      'Select from Native Modal',
      'Select Native Modal',
      const _PreviewSelect('State', labeled: true, popoverOffset: 10),
    ),
  ),
];

class _PreviewSelect extends StatefulWidget {
  const _PreviewSelect(
    this.label, {
    this.labeled = false,
    this.multiple = false,
    this.placement = HeroPopoverPlacement.top,
    this.alignment = HeroPopoverAlignment.center,
    this.width,
    this.height,
    this.buttonTrigger = false,
    this.popoverOffset = 8,
    this.options = _alignmentStates,
  });

  final String label;
  final bool labeled, multiple;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;
  final double? width;
  final double? height;
  final bool buttonTrigger;
  final double popoverOffset;
  final List<HeroSelectOption<String>> options;

  @override
  State<_PreviewSelect> createState() => _PreviewSelectState();
}

class _PreviewSelectState extends State<_PreviewSelect> {
  String? _state;
  Set<String> _states = const {};

  @override
  Widget build(BuildContext context) {
    if (widget.multiple) {
      return HeroSelect<String>.multiple(
        label: _previewText(context, widget.label),
        requiredField: true,
        placeholder: _previewText(context, 'Select one'),
        listLabel: _previewText(context, 'Choose a state'),
        showOptionSeparators: true,
        options: _selectOptions,
        values: _states,
        onChangedMultiple: (values) => setState(() => _states = values),
        presentation: HeroSelectPresentation.popover,
        popoverWidthMode: HeroPopoverWidth.trigger,
        consumeOutsideTaps: true,
        placement: HeroPopoverPlacement.bottom,
      );
    }
    return HeroSelect<String>(
      label: _previewText(context, widget.label),
      showLabel: widget.labeled,
      requiredField: widget.labeled,
      placeholder: _previewText(
        context,
        widget.labeled ? 'Select one' : widget.label,
      ),
      listLabel: widget.labeled
          ? _previewText(context, 'Choose a state')
          : null,
      showOptionSeparators: widget.labeled,
      options: widget.labeled ? _selectOptions : widget.options,
      uncontrolled: widget.buttonTrigger,
      value: _state,
      onChanged: widget.buttonTrigger
          ? null
          : (value) => setState(() => _state = value),
      presentation: HeroSelectPresentation.popover,
      consumeOutsideTaps: true,
      placement: widget.labeled
          ? HeroPopoverPlacement.bottom
          : widget.placement,
      alignment: widget.alignment,
      popoverWidthMode: HeroPopoverWidth.trigger,
      popoverWidth: widget.width,
      popoverHeight: widget.height,
      centerSelectedOption: widget.height != null,
      firstPopoverCenterIndex: widget.height == null ? null : 1,
      showPopoverScrollShadow: widget.height != null,
      optionHeight: widget.height == null ? null : 44,
      popoverOffset: widget.popoverOffset,
      triggerBuilder: widget.buttonTrigger
          ? (context, open, focus, value) => HeroButton(
              variant: HeroButtonVariant.secondary,
              fullWidth: true,
              onPressed: open,
              focusNode: focus,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1,
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _previewPlatformLabelStyle(
                    TextStyle(
                      color: HeroTheme.of(context).accent,
                      fontSize: 16,
                      height: 1.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

const _androidPopoverVariants = <_UsageVariant>[
  (
    label: 'With title & description',
    content: _PreviewPopoverButton('Did you know?', _PopoverExample.fact),
  ),
  (label: 'Presentation variants', content: _PreviewPopoverPresentation()),
  (label: 'Placement options', content: _PreviewPlacementGrid()),
  (
    label: 'Alignment options',
    content: Wrap(
      spacing: 16,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        _PreviewPopoverButton(
          'Start',
          _PopoverExample.alignment,
          alignment: HeroPopoverAlignment.start,
        ),
        _PreviewPopoverButton('Center', _PopoverExample.alignment),
        _PreviewPopoverButton(
          'End',
          _PopoverExample.alignment,
          alignment: HeroPopoverAlignment.end,
        ),
      ],
    ),
  ),
];

List<_UsageVariant> _popoverVariants(_PreviewFormSheetButton formSheet) => [
  ..._androidPopoverVariants,
  (
    label: 'Native modal test',
    content: formSheet(
      'Popover from native modal',
      'Popover Native Modal',
      const _PreviewPopoverButton(
        'Did you know?',
        _PopoverExample.fact,
        placement: HeroPopoverPlacement.bottom,
        offset: 20,
      ),
    ),
  ),
];

class _PreviewPlacementGrid extends StatelessWidget {
  const _PreviewPlacementGrid({this.select = false});

  final bool select;

  Widget _button(HeroPopoverPlacement placement) {
    final label = switch (placement) {
      HeroPopoverPlacement.top => 'Top',
      HeroPopoverPlacement.bottom => 'Bottom',
      HeroPopoverPlacement.left => 'Left',
      HeroPopoverPlacement.right => 'Right',
    };
    return SizedBox(
      width: select ? 128 : 96,
      child: select
          ? _PreviewSelect(
              label,
              placement: placement,
              width: 200,
              height: 150,
              buttonTrigger: true,
              options: _placementStates,
            )
          : _PreviewPopoverButton(
              label,
              _PopoverExample.placement,
              placement: placement,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return _SampleColumn(
      spacing: 16,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _button(HeroPopoverPlacement.top),
            _button(
              rtl ? HeroPopoverPlacement.right : HeroPopoverPlacement.left,
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _button(
              rtl ? HeroPopoverPlacement.left : HeroPopoverPlacement.right,
            ),
            _button(HeroPopoverPlacement.bottom),
          ],
        ),
      ],
    );
  }
}

enum _PopoverExample { fact, payment, share, alignment, placement }

class _PreviewPopoverPresentation extends StatefulWidget {
  const _PreviewPopoverPresentation();

  @override
  State<_PreviewPopoverPresentation> createState() =>
      _PreviewPopoverPresentationState();
}

class _PreviewPopoverPresentationState
    extends State<_PreviewPopoverPresentation> {
  bool _paymentOpen = false;
  bool _shareOpen = false;

  @override
  Widget build(BuildContext context) => _SampleColumn(
    alignment: CrossAxisAlignment.center,
    spacing: 32,
    children: [
      _PreviewPopoverButton(
        'Quick Notification',
        _PopoverExample.payment,
        isOpen: _paymentOpen,
        onOpenChange: (open) => setState(() => _paymentOpen = open),
      ),
      _PreviewPopoverButton(
        'More Options',
        _PopoverExample.share,
        isOpen: _shareOpen,
        onOpenChange: (open) => setState(() => _shareOpen = open),
      ),
    ],
  );
}

class _PreviewPopoverButton extends StatelessWidget {
  const _PreviewPopoverButton(
    this.label,
    this.example, {
    this.placement = HeroPopoverPlacement.top,
    this.alignment = HeroPopoverAlignment.center,
    this.offset = 9,
    this.isOpen,
    this.onOpenChange,
  });

  final String label;
  final _PopoverExample example;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;
  final double offset;
  final bool? isOpen;
  final ValueChanged<bool>? onOpenChange;

  @override
  Widget build(BuildContext context) {
    final width = switch (example) {
      _PopoverExample.fact => 320.0,
      _PopoverExample.payment => 300.0,
      _PopoverExample.share => 360.0,
      _PopoverExample.alignment => 200.0,
      _PopoverExample.placement => 220.0,
    };
    return HeroPopover(
      isOpen: isOpen,
      onOpenChange: onOpenChange,
      semanticLabel: _previewText(context, label),
      placement: placement,
      alignment: alignment,
      offset: offset,
      showArrow: example == _PopoverExample.placement,
      outlineColor: example == _PopoverExample.placement
          ? HeroTheme.of(context).accent.withValues(alpha: .35)
          : null,
      constraints: BoxConstraints.tightFor(width: width),
      presentation: example == _PopoverExample.share
          ? HeroPopoverPresentation.sheet
          : HeroPopoverPresentation.anchored,
      triggerBuilder: (context, open, focus) {
        final limited =
            example == _PopoverExample.placement ||
            example == _PopoverExample.alignment;
        final button = HeroButton(
          variant: HeroButtonVariant.secondary,
          focusNode: focus,
          onPressed: open,
          child: _PreviewText(label, style: _previewPlatformLabelStyle()),
        );
        return limited
            ? SizedBox(
                width: 96,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1,
                  child: button,
                ),
              )
            : button;
      },
      builder: (context, _) => switch (example) {
        _PopoverExample.share => _shareBody(context),
        _ => SingleChildScrollView(
          primary: false,
          child: switch (example) {
            _PopoverExample.fact => _factBody(context),
            _PopoverExample.payment => _paymentBody(context),
            _ => _tipBody(context),
          },
        ),
      },
    );
  }

  TextStyle? _text(
    Color color,
    double size,
    double height, {
    FontWeight? weight,
  }) => _previewPlatformLabelStyle(
    TextStyle(
      color: color,
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      letterSpacing: 0,
    ),
  );

  void _dismiss(BuildContext context) {
    final onChange = onOpenChange;
    if (onChange == null) {
      Navigator.of(context).pop();
    } else {
      onChange(false);
    }
  }

  Widget _badge(
    Color tone,
    double size,
    Widget glyph, {
    double opacity = .15,
  }) => CircleAvatar(
    radius: size / 2,
    backgroundColor: tone.withValues(alpha: opacity),
    child: glyph,
  );

  Widget _tipBody(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final placementTip = example == _PopoverExample.placement;
    final title = placementTip ? 'Quick Tip' : 'Alignment';
    final detail = placementTip
        ? _previewText(
            context,
            'This popover appears on the {placement} side of the trigger button',
            values: {'placement': placement.name},
          )
        : _previewText(
            context,
            'Aligned to the {align} of the trigger',
            values: {'align': alignment.name},
          );
    final tone = placementTip ? tokens.accent : tokens.warning;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: placementTip ? 17 : 16,
        vertical: placementTip ? 13 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              _badge(
                tone,
                32,
                _PreviewTintedGlyph(
                  placementTip ? 'popover-map-pin' : 'popover-code-compare',
                  size: 16,
                  color: tone,
                ),
              ),
              Flexible(
                child: _PreviewText(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(
                    tokens.foreground,
                    14,
                    20,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Text(detail, style: _text(tokens.muted, 12, 16)),
        ],
      ),
    );
  }

  Widget _paymentBody(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              _badge(
                tokens.success,
                40,
                Icon(_popoverCheck, size: 24, color: tokens.success),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PreviewText(
                      'Payment Successful',
                      style: _text(
                        tokens.foreground,
                        18,
                        28,
                        weight: FontWeight.w500,
                      ),
                    ),
                    _PreviewText(
                      '2 minutes ago',
                      style: _text(tokens.muted, 12, 16),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _PreviewText(
            r'Your payment of $49.99 has been processed successfully. Receipt sent to your email.',
            style: _text(tokens.muted, 16, 22),
          ),
          const SizedBox(height: 12),
          HeroButton(
            variant: HeroButtonVariant.secondary,
            onPressed: () => _dismiss(context),
            child: _PreviewText('Dismiss', style: _previewPlatformLabelStyle()),
          ),
        ],
      ),
    );
  }

  Widget _shareBody(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final methods = [
      (
        'Share Link',
        'Send via messaging app',
        'popover-nodes-right',
        tokens.accent,
        18.0,
      ),
      ('Copy Link', 'Copy to clipboard', 'menu-copy', tokens.warning, 20.0),
      (
        'Save Offline',
        'Download for later',
        'popover-arrow-down-to-square',
        tokens.success,
        20.0,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PreviewText(
            'Share Options',
            textAlign: TextAlign.center,
            style: _text(tokens.foreground, 18, 28, weight: FontWeight.w500),
          ),
          _PreviewText(
            "Choose how you'd like to share this content",
            textAlign: TextAlign.center,
            style: _text(tokens.muted, 16, 22),
          ),
          const SizedBox(height: 24),
          Column(
            spacing: 8,
            children: [
              for (final (item, subtitle, icon, tone, size) in methods)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    spacing: 12,
                    children: [
                      _badge(
                        tone,
                        40,
                        _PreviewTintedGlyph(icon, size: size, color: tone),
                        opacity: .1,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _PreviewText(
                              item,
                              style: _text(
                                tokens.foreground,
                                16,
                                24,
                                weight: FontWeight.w500,
                              ),
                            ),
                            _PreviewText(
                              subtitle,
                              style: _text(tokens.muted, 12, 16),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          HeroButton(
            variant: HeroButtonVariant.secondary,
            size: HeroSize.large,
            onPressed: () => _dismiss(context),
            child: _PreviewText('Cancel', style: _previewPlatformLabelStyle()),
          ),
        ],
      ),
    );
  }

  Widget _factBody(BuildContext context) {
    final tokens = HeroTheme.of(context);
    const detail =
        'The first computer bug was an actual moth found trapped in a Harvard Mark II computer in 1947. Grace Hopper taped it to the log book with the note "First actual case of bug being found."';
    final tone = tokens.warning;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: 12,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: tone.withValues(alpha: .15),
                    child: Icon(_popoverRocket, color: tone, size: 26),
                  ),
                  Expanded(
                    child: _PreviewText(
                      'Fun Fact!',
                      style: TextStyle(
                        color: tokens.foreground,
                        fontSize: 18,
                        height: 28 / 18,
                        fontWeight:
                            Theme.of(context).platform == TargetPlatform.iOS
                            ? FontWeight.w500
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _withMaxFontSizeMultiplier(
                context,
                1.6,
                _PreviewText(
                  detail,
                  layoutInDevicePixels: true,
                  style: TextStyle(
                    color: tokens.muted,
                    fontSize: 14,
                    height: 20 / 14,
                    letterSpacing: 0,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Row(
                spacing: 8,
                children: [
                  Icon(_popoverSparkles, color: tokens.accent, size: 14),
                  Flexible(
                    child: _PreviewText(
                      'Tech History',
                      layoutInDevicePixels: true,
                      style: TextStyle(
                        color: tokens.muted,
                        fontSize: 12,
                        height: 16 / 12,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        PositionedDirectional(
          top: 12,
          end: 8,
          child: HeroCloseButton(
            ghost: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}
