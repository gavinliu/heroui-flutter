part of '../main.dart';

final _textAreaVariants = <_UsageVariant>[
  (
    label: 'Basic TextArea',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroTextArea(
            semanticLabel: _previewText(context, 'Message'),
            placeholder: _previewText(context, 'Enter your message'),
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
          _LabeledPreviewField(
            label: 'Message',
            input: HeroTextArea(
              semanticLabel: _previewText(context, 'Message'),
              placeholder: _previewText(context, 'Enter your message here...'),
              description: _previewText(
                context,
                'Please provide as much detail as possible.',
              ),
            ),
          ),
        ],
      ),
    ),
  ),
  (
    label: 'Variants',
    content: Builder(
      builder: (context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.4,
        child: _InputSampleColumn(
          children: [
            _LabeledPreviewField(
              label: 'Primary Variant',
              input: HeroTextArea(
                semanticLabel: _previewText(context, 'Primary Variant'),
                placeholder: _previewText(context, 'Primary style text area'),
                description: _previewText(
                  context,
                  'Default variant with primary styling',
                ),
              ),
            ),
            _LabeledPreviewField(
              label: 'Secondary Variant',
              input: HeroTextArea(
                semanticLabel: _previewText(context, 'Secondary Variant'),
                placeholder: _previewText(context, 'Secondary style text area'),
                description: _previewText(
                  context,
                  'Secondary variant for surfaces',
                ),
                variant: HeroFieldVariant.secondary,
              ),
            ),
          ],
        ),
      ),
    ),
  ),
  (
    label: 'States',
    content: Builder(
      builder: (context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.4,
        child: _InputSampleColumn(
          children: [
            _LabeledPreviewField(
              label: 'Disabled State',
              enabled: false,
              input: HeroTextArea(
                semanticLabel: _previewText(context, 'Disabled State'),
                placeholder: _previewText(context, 'Cannot edit'),
                initialValue: _previewText(context, 'Read only value'),
                description: _previewText(
                  context,
                  'Text area is disabled and cannot be edited',
                ),
                enabled: false,
              ),
            ),
            _LabeledPreviewField(
              label: 'Invalid State',
              invalid: true,
              input: HeroTextArea(
                semanticLabel: _previewText(context, 'Invalid State'),
                placeholder: _previewText(context, 'Enter your message'),
                errorText: _previewText(
                  context,
                  'Please enter a valid message',
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
];

final _textFieldVariants = <_UsageVariant>[
  (
    label: 'Basic TextField',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroTextField(
            label: _previewText(context, 'Email'),
            focusOnLabelTap: false,
            requiredField: true,
            placeholder: _previewText(context, 'Enter your email'),
            description: _previewText(
              context,
              "We'll never share your email with anyone else.",
            ),
            keyboardType: TextInputType.emailAddress,
          ),
        ],
      ),
    ),
  ),
  (
    label: 'TextField with icons',
    content: _InputSampleColumn(children: [_PasswordPreview(labeled: true)]),
  ),
  (
    label: 'Disabled TextField',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroTextField(
            label: _previewText(context, 'Account ID'),
            focusOnLabelTap: false,
            placeholder: _previewText(context, 'Enter account ID'),
            initialValue: 'ACC-2024-12345',
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [TextInputFormatter.withFunction((old, _) => old)],
            description: _previewText(
              context,
              'Your unique account identifier',
            ),
          ),
          HeroTextField(
            label: _previewText(context, 'User Role'),
            placeholder: _previewText(context, 'Role assignment'),
            initialValue: 'Administrator',
            description: _previewText(
              context,
              'Contact support to change your role',
            ),
            enabled: false,
          ),
        ],
      ),
    ),
  ),
  (label: 'TextField with validation', content: _PromoPreview()),
  (label: 'TextField with custom styles', content: _GiftCardPreview()),
];

final _inputGroupVariants = <_UsageVariant>[
  (label: 'Basic', content: _InputSampleColumn(children: [_PasswordPreview()])),
  (
    label: 'With prefix only',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        spacing: 16,
        children: [
          HeroInputGroup(
            placeholder: _previewText(context, 'Username'),
            semanticLabel: _previewText(context, 'Username'),
            leading: _PreviewOutlineIcon(_PreviewOutlineGlyph.person),
            leadingDecorative: true,
            autocorrect: false,
          ),
          HeroInputGroup(
            placeholder: '4242 4242 4242 4242',
            semanticLabel: 'Card number',
            leading: _PreviewOutlineIcon(_PreviewOutlineGlyph.creditCard),
            leadingDecorative: true,
            keyboardType: TextInputType.number,
          ),
        ],
      ),
    ),
  ),
  (
    label: 'With suffix only',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        spacing: 16,
        children: [
          HeroInputGroup(
            placeholder: _previewText(context, 'Search products...'),
            semanticLabel: 'Search products',
            trailing: _PreviewOutlineIcon(_PreviewOutlineGlyph.magnifier),
            trailingDecorative: true,
          ),
          HeroInputGroup(
            placeholder: 'heroui.com',
            semanticLabel: 'Website',
            trailing: _PreviewOutlineIcon(_PreviewOutlineGlyph.globe),
            trailingDecorative: true,
          ),
        ],
      ),
    ),
  ),
  (label: 'With select prefix', content: _PhonePreview()),
];

class _LabeledPreviewField extends StatelessWidget {
  const _LabeledPreviewField({
    required this.label,
    required this.input,
    this.enabled = true,
    this.invalid = false,
    this.requiredField = false,
  });

  final String label;
  final Widget input;
  final bool enabled, invalid, requiredField;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          // Treat the caption as part of the field when the page handles
          // taps outside its editor to dismiss the keyboard.
          onTap: enabled ? _sampleAction : null,
          child: _PreviewLabel(
            label: label,
            enabled: enabled,
            invalid: invalid,
            requiredField: requiredField,
          ),
        ),
      ),
      input,
    ],
  );
}

class _PasswordPreview extends StatefulWidget {
  const _PasswordPreview({
    this.labeled = false,
    this.label = 'Password',
    this.description,
    this.errorText,
    this.onChanged,
    this.scrollPadding = const EdgeInsets.all(20),
  });

  final bool labeled;
  final String label;
  final String? description, errorText;
  final ValueChanged<String>? onChanged;
  final EdgeInsets scrollPadding;

  @override
  State<_PasswordPreview> createState() => _PasswordPreviewState();
}

class _PasswordPreviewState extends State<_PasswordPreview> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  late final _secureFormatter = TextInputFormatter.withFunction(_formatEdit);
  bool _hidden = true;
  bool _replaceOnEdit = false;

  bool get _usesSecureEditing =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_updateSecureEditing);
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _updateSecureEditing() {
    _replaceOnEdit =
        _usesSecureEditing &&
        _hidden &&
        _focus.hasFocus &&
        _controller.text.isNotEmpty;
  }

  void _toggleVisibility() {
    setState(() => _hidden = !_hidden);
    _updateSecureEditing();
  }

  TextEditingValue _formatEdit(
    TextEditingValue previous,
    TextEditingValue next,
  ) {
    if (!_replaceOnEdit || previous.text == next.text) return next;
    _replaceOnEdit = false;

    // UIKit keeps the existing characters masked until the next edit. Keep only
    // the text the input method inserted, including its composing range.
    final replaced =
        previous.isComposingRangeValid && !previous.composing.isCollapsed
        ? previous.composing
        : previous.selection;
    if (!replaced.isValid || replaced.end > previous.text.length) return next;
    if (replaced.isCollapsed && next.text.length < previous.text.length) {
      return const TextEditingValue(
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final prefix = previous.text.substring(0, replaced.start);
    final suffix = previous.text.substring(replaced.end);
    final insertedEnd = next.text.length - suffix.length;
    if (insertedEnd < prefix.length ||
        !next.text.startsWith(prefix) ||
        !next.text.endsWith(suffix)) {
      return next;
    }
    return next
        .replaced(TextRange(start: insertedEnd, end: next.text.length), '')
        .replaced(TextRange(start: 0, end: prefix.length), '');
  }

  @override
  Widget build(BuildContext context) {
    const lock = _PreviewOutlineIcon(_PreviewOutlineGlyph.lock);
    final input = HeroInputGroup(
      controller: _controller,
      focusNode: _focus,
      inputFormatters: _usesSecureEditing ? [_secureFormatter] : null,
      requiredField: widget.labeled,
      placeholder: _previewText(context, 'Enter your password'),
      semanticLabel: _previewText(context, widget.label),
      description: _previewOptionalText(context, widget.description),
      errorText: _previewOptionalText(context, widget.errorText),
      onChanged: widget.onChanged,
      scrollPadding: widget.scrollPadding,
      obscureText: _hidden,
      textCapitalization: TextCapitalization.sentences,
      leading: widget.labeled
          ? const Padding(
              padding: EdgeInsetsDirectional.only(start: 14, end: 6),
              child: lock,
            )
          : lock,
      leadingDecorative: true,
      leadingConstraints: widget.labeled ? const BoxConstraints() : null,
      trailingConstraints: const BoxConstraints(),
      trailing: SizedBox(
        width: 36,
        height: 48,
        child: HeroPressableFeedback(
          semanticLabel: _previewText(
            context,
            _hidden ? 'Show password' : 'Hide password',
          ),
          feedback: HeroFeedback.none,
          style: _compactFieldAction,
          onPressed: _toggleVisibility,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                end: widget.labeled ? 16 : 12,
              ),
              child: _PreviewOutlineIcon(
                _hidden
                    ? _PreviewOutlineGlyph.eye
                    : _PreviewOutlineGlyph.eyeSlash,
              ),
            ),
          ),
        ),
      ),
    );
    return widget.labeled
        ? _LabeledPreviewField(
            label: widget.label,
            requiredField: true,
            invalid: widget.errorText != null,
            input: input,
          )
        : input;
  }
}

const _compactFieldAction = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.zero),
  padding: WidgetStatePropertyAll(EdgeInsets.zero),
  overlayColor: WidgetStatePropertyAll(Colors.transparent),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  visualDensity: VisualDensity.standard,
);

class _PromoPreview extends StatefulWidget {
  const _PromoPreview();

  @override
  State<_PromoPreview> createState() => _PromoPreviewState();
}

class _PromoPreviewState extends State<_PromoPreview> {
  bool _invalid = false;

  @override
  Widget build(BuildContext context) => _PreviewStateToggle(
    label: 'Simulate Error',
    description: 'Toggle validation error state',
    value: _invalid,
    onChanged: (value) => setState(() => _invalid = value),
    child: _PreviewStateField(
      child: _InputKeyboardShift(
        child: HeroTextField(
          label: _previewText(context, 'Promo Code'),
          focusOnLabelTap: false,
          placeholder: _previewText(context, 'Enter promo code'),
          requiredField: true,
          textCapitalization: TextCapitalization.characters,
          description: _previewOptionalText(
            context,
            _invalid
                ? null
                : _previewText(
                    context,
                    'Enter a valid code to receive discount',
                  ),
          ),
          errorText: _previewOptionalText(
            context,
            _invalid
                ? _previewText(
                    context,
                    'This promo code is invalid or has expired',
                  )
                : null,
          ),
        ),
      ),
    ),
  );
}

class _GiftCardPreview extends StatelessWidget {
  const _GiftCardPreview();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final android = Theme.of(context).platform == TargetPlatform.android;
    final fieldTheme = tokens.copyWith(
      field: tokens.background,
      fieldBorder: android ? Colors.transparent : tokens.foreground,
      controlRadius: 0,
    );
    return _InputSampleColumn(
      children: [
        _LabeledPreviewField(
          label: 'Gift Card Number',
          input: HeroTheme(
            light: fieldTheme,
            dark: fieldTheme,
            child: HeroInput(
              semanticLabel: _previewText(context, 'Gift Card Number'),
              placeholder: _previewText(
                context,
                'Enter 16-digit gift card number',
              ),
              description: _previewText(
                context,
                'Redeem your gift card at checkout',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [LengthLimitingTextInputFormatter(16)],
            ),
          ),
        ),
      ],
    );
  }
}

class _PhonePreview extends StatefulWidget {
  const _PhonePreview();

  @override
  State<_PhonePreview> createState() => _PhonePreviewState();
}

class _PhonePreviewState extends State<_PhonePreview> {
  static const _countries = [
    ('United States', '🇺🇸', '+1'),
    ('United Kingdom', '🇬🇧', '+44'),
    ('Canada', '🇨🇦', '+1'),
    ('Australia', '🇦🇺', '+61'),
    ('Germany', '🇩🇪', '+49'),
    ('France', '🇫🇷', '+33'),
    ('Japan', '🇯🇵', '+81'),
    ('India', '🇮🇳', '+91'),
    ('Brazil', '🇧🇷', '+55'),
    ('Mexico', '🇲🇽', '+52'),
  ];

  int _country = 0;

  Future<void> _chooseCountry() async {
    final selected = await HeroBottomSheet.show<int>(
      context,
      semanticLabel: _previewText(context, 'Select country'),
      detents: const [HeroSheetDetent.auto],
      builder: (context, _) {
        final tokens = HeroTheme.of(context);
        final ios = Theme.of(context).platform == TargetPlatform.iOS;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, ios ? 26 : 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(8, 6, 8, ios ? 4 : 6),
                child: Semantics(
                  header: true,
                  child: _PreviewText(
                    'Select country',
                    style: TextStyle(
                      color: tokens.muted,
                      fontSize: 14,
                      fontWeight: ios ? FontWeight.w500 : FontWeight.w400,
                      height: 20 / 14,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
              for (var index = 0; index < _countries.length; index++) ...[
                _countryOption(context, index, ios: ios),
                if (index < _countries.length - 1) const HeroSeparator(),
              ],
            ],
          ),
        );
      },
    );
    if (mounted && selected != null) setState(() => _country = selected);
  }

  Widget _countryOption(BuildContext context, int index, {required bool ios}) {
    final tokens = HeroTheme.of(context);
    final (country, flag, code) = _countries[index];
    final selected = _country == index;
    final flagText = Text(
      flag,
      style: const TextStyle(fontSize: 20, height: 28 / 20),
    );
    return Semantics(
      selected: selected,
      child: HeroPressableFeedback(
        semanticLabel: '$country, $code',
        feedback: HeroFeedback.none,
        style: _compactFieldAction,
        onPressed: () => Navigator.of(context).pop(index),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Row(
              spacing: 8,
              children: [
                if (ios)
                  SizedBox(
                    // Keep a fractional line box for the iOS flag glyph.
                    height: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.2)
                        .scale(26.25),
                    child: Center(child: flagText),
                  )
                else
                  flagText,
                SizedBox(
                  width: 40,
                  child: Text(
                    code,
                    style: TextStyle(
                      color: tokens.muted,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    country,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                if (selected)
                  SizedBox.square(
                    dimension: 20,
                    child: Center(
                      child: _PreviewOutlineIcon(
                        _PreviewOutlineGlyph.check,
                        color: tokens.accentSoftForeground,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (country, flag, code) = _countries[_country];
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    return _InputSampleColumn(
      children: [
        _LabeledPreviewField(
          label: 'Phone number',
          requiredField: true,
          input: HeroInputGroup(
            semanticLabel: _previewText(context, 'Phone number'),
            requiredField: true,
            placeholder: '(555) 000-0000',
            description: _previewText(
              context,
              "We'll send a verification code to this number",
            ),
            keyboardType: TextInputType.phone,
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                HeroPressableFeedback(
                  semanticLabel:
                      '${_previewText(context, 'Select country')}, $country, $code',
                  feedback: HeroFeedback.none,
                  style: _compactFieldAction,
                  onPressed: _chooseCountry,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      Text(
                        flag,
                        style: const TextStyle(fontSize: 16, height: 24 / 16),
                      ),
                      Text(
                        code,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: ios ? FontWeight.w500 : FontWeight.w400,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 20,
                  child: HeroSeparator(orientation: Axis.vertical),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
