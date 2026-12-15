part of '../main.dart';

final _controlFieldVariants = <_UsageVariant>[
  (
    label: 'Switch ControlField set',
    content: _BooleanRows(fields: _switchFields, controlFieldExample: true),
  ),
  (
    label: 'Checkbox ControlField set',
    content: _BooleanRows(
      fields: _checkboxFields,
      checkbox: true,
      controlFieldExample: true,
    ),
  ),
  (label: 'Inline compact layout', content: _CompactControlFields()),
  (label: 'Disabled state', content: _DisabledControlFields()),
  (
    label: 'Validation & error states',
    content: PreferredSize(
      preferredSize: Size.fromHeight(350),
      child: _ValidationControlFields(),
    ),
  ),
];

class _CompactControlFields extends StatefulWidget {
  const _CompactControlFields();

  @override
  State<_CompactControlFields> createState() => _CompactControlFieldsState();
}

class _CompactControlFieldsState extends State<_CompactControlFields> {
  final _selected = <String>{'Free Shipping', 'On Sale', 'Best Seller'};

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 16,
      children: [
        for (final label in const [
          'Free Shipping',
          'In Stock',
          'On Sale',
          'New Arrivals',
          'Featured',
          'Top Rated',
          'Clearance',
          'Best Seller',
        ])
          HeroControlField(
            label: _previewText(context, label),
            value: _selected.contains(label),
            indicator: HeroControlFieldIndicatorKind.checkbox,
            indicatorAtStart: true,
            padding: EdgeInsets.zero,
            minimumHeight: 0,
            spacing: 8,
            checkboxStyle: const HeroCheckboxStyle(
              dimension: 20,
              borderRadius: BorderRadius.all(Radius.circular(6)),
            ),
            onChanged: (checked) => setState(() {
              if (checked) {
                _selected.add(label);
              } else {
                _selected.remove(label);
              }
            }),
          ),
      ],
    ),
  );
}

class _DisabledControlFields extends StatefulWidget {
  const _DisabledControlFields();

  @override
  State<_DisabledControlFields> createState() => _DisabledControlFieldsState();
}

class _DisabledControlFieldsState extends State<_DisabledControlFields> {
  bool _twoFactor = true;

  @override
  Widget build(BuildContext context) => _SampleColumn(
    spacing: 32,
    children: [
      HeroControlField(
        label: _previewText(context, 'Two-factor authentication'),
        description: _previewText(
          context,
          'Add an extra layer of security to your account',
        ),
        padding: EdgeInsets.zero,
        minimumHeight: 0,
        value: _twoFactor,
        onChanged: (value) => setState(() => _twoFactor = value),
      ),
      HeroControlField(
        label: _previewText(context, 'Biometric authentication'),
        description: _previewText(
          context,
          'Requires device with fingerprint or face recognition support',
        ),
        padding: EdgeInsets.zero,
        minimumHeight: 0,
        value: true,
        onChanged: null,
      ),
    ],
  );
}

class _ValidationControlFields extends StatefulWidget {
  const _ValidationControlFields();

  @override
  State<_ValidationControlFields> createState() =>
      _ValidationControlFieldsState();
}

class _ValidationControlFieldsState extends State<_ValidationControlFields>
    with TickerProviderStateMixin {
  bool _terms = false, _privacy = false, _sharing = false;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final rows = [
      HeroControlField(
        label: _previewText(context, 'I agree to the terms and conditions'),
        description: _previewText(
          context,
          'By checking this box, you agree to our Terms of Service and Privacy Policy',
        ),
        descriptionStyle: TextStyle(color: tokens.muted),
        requiredField: true,
        asteriskTextScaler: _previewTextScaler(context, 2),
        invalid: !_terms,
        padding: EdgeInsets.zero,
        minimumHeight: 0,
        indicator: HeroControlFieldIndicatorKind.checkbox,
        value: _terms,
        onChanged: (value) => setState(() => _terms = value),
      ),
      HeroControlField(
        label: _previewText(context, 'Accept Privacy Policy'),
        description: _previewText(
          context,
          'The privacy policy has been accepted',
        ),
        errorText: _previewText(
          context,
          'Please accept the privacy policy to continue',
        ),
        hideDescriptionOnInvalid: true,
        indicatorInvalid: false,
        labelStyle: TextStyle(color: tokens.foreground),
        padding: EdgeInsets.zero,
        minimumHeight: 0,
        invalid: !_privacy,
        indicator: HeroControlFieldIndicatorKind.checkbox,
        value: _privacy,
        onChanged: (value) => setState(() => _privacy = value),
      ),
      HeroControlField(
        label: _previewText(context, 'Share usage data'),
        description: _previewText(
          context,
          'Help improve our product by sharing anonymous usage data and improving our products.',
        ),
        errorText: _previewText(
          context,
          'Warning: This will share your usage patterns',
        ),
        labelStyle: TextStyle(color: tokens.foreground),
        descriptionStyle: TextStyle(color: tokens.muted),
        errorBelowControl: true,
        spacing: 8,
        padding: EdgeInsets.zero,
        minimumHeight: 0,
        invalid: _sharing,
        value: _sharing,
        onChanged: (value) => setState(() => _sharing = value),
      ),
    ];
    return _SampleColumn(
      children: [
        _withMaxFontSizeMultiplier(
          context,
          1.2,
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 32,
            children: [
              for (final row in rows)
                _PreviewFormLayout(vsync: this, child: row),
            ],
          ),
        ),
      ],
    );
  }
}

final _fieldErrorVariants = <_UsageVariant>[
  (label: 'Basic FieldError', content: _FieldErrorControls()),
  (label: 'Multiple errors', content: _FieldErrorControls(password: true)),
  (label: 'Inline error messages', content: _InlineFieldErrors()),
  (label: 'Custom styling', content: _StyledFieldErrors()),
  (label: 'Custom text with icons', content: _FieldErrorsWithIcons()),
];

class _InlineFieldErrors extends StatelessWidget {
  const _InlineFieldErrors();

  @override
  Widget build(BuildContext context) {
    final danger = HeroTheme.of(context).danger;
    const caption = TextStyle(fontSize: 12, height: 16 / 12);
    return _SampleColumn(
      spacing: 16,
      children: [
        _FieldErrorSampleField(
          label: 'Email Address',
          initialValue: 'user@example',
          placeholder: 'user@example',
          inlineError: HeroFieldError(
            _previewText(context, 'Invalid email'),
            style: caption,
          ),
        ),
        _FieldErrorSampleField(
          label: 'Phone Number',
          placeholder: '+1 (555) 000-0000',
          inlineError: HeroFieldError.custom(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                _PreviewTintedGlyph(
                  'button-circle-info-fill',
                  size: 14,
                  color: danger,
                ),
                Text(
                  _previewText(context, 'Required'),
                  style: caption.copyWith(color: danger),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StyledFieldErrors extends StatelessWidget {
  const _StyledFieldErrors();

  @override
  Widget build(BuildContext context) {
    final danger = HeroTheme.of(context).danger;
    final platform = Theme.of(context).platform;
    return _SampleColumn(
      alignment: CrossAxisAlignment.center,
      children: [
        IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              HeroFieldError.custom(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: danger.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: danger.withValues(alpha: .2)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Text(
                      _previewText(
                        context,
                        'Server connection failed. Please try again.',
                      ),
                      style: TextStyle(
                        color: danger,
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: platform == TargetPlatform.android
                            ? FontWeight.w400
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              HeroFieldError.custom(
                child: SizedBox(
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x1afe9a00),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        _previewText(
                          context,
                          'Session will expire in 5 minutes',
                        ),
                        style: TextStyle(
                          color: const Color(0xffe17100),
                          fontSize: 12,
                          height: 16 / 12,
                          fontStyle: platform == TargetPlatform.iOS
                              ? FontStyle.normal
                              : FontStyle.italic,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              HeroFieldError.custom(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      start: BorderSide(color: danger, width: 4),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 12),
                    child: Text(
                      _previewText(context, 'Invalid credentials provided'),
                      style: TextStyle(
                        color: danger,
                        fontSize: 14,
                        height: 20 / 14,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FieldErrorsWithIcons extends StatelessWidget {
  const _FieldErrorsWithIcons();

  @override
  Widget build(BuildContext context) {
    final theme = HeroTheme.of(context);
    return _SampleColumn(
      spacing: 16,
      alignment: CrossAxisAlignment.start,
      children: [
        for (final (text, glyph, color) in [
          ('Payment method declined', 'field-error-x-mark-fill', theme.danger),
          (
            'Account verification pending',
            'field-error-diamond-exclamation-fill',
            theme.warning,
          ),
          (
            'Profile completion required',
            'button-circle-info-fill',
            theme.foreground,
          ),
        ])
          HeroFieldError(
            _previewText(context, text),
            style: TextStyle(color: color),
            leading: _PreviewTintedGlyph(glyph, size: 16, color: color),
          ),
      ],
    );
  }
}

class _FieldErrorSampleField extends StatelessWidget {
  const _FieldErrorSampleField({
    required this.label,
    required this.placeholder,
    this.initialValue,
    this.requiredField = false,
    this.password = false,
    this.inlineError,
  });

  final String label, placeholder;
  final String? initialValue;
  final bool requiredField, password;
  final Widget? inlineError;

  @override
  Widget build(BuildContext context) {
    final localizedLabel = _previewText(context, label);
    final input = HeroInput(
      semanticLabel: localizedLabel,
      requiredField: requiredField,
      placeholder: _previewText(context, placeholder),
      initialValue: initialValue,
      editable: false,
      obscureText: password,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        HeroLabel(label: localizedLabel, requiredField: requiredField),
        if (inlineError case final error?)
          Row(
            spacing: 8,
            children: [
              Expanded(child: input),
              error,
            ],
          )
        else
          input,
      ],
    );
  }
}

class _FieldErrorControls extends StatefulWidget {
  const _FieldErrorControls({this.password = false});

  final bool password;

  @override
  State<_FieldErrorControls> createState() => _FieldErrorControlsState();
}

class _FieldErrorControlsState extends State<_FieldErrorControls> {
  bool _showError = false;

  static const _passwordErrors = [
    '• At least 8 characters long',
    '• At least one uppercase letter',
    '• At least one number',
    r'• At least one special character (!@#$%^&*)',
  ];

  @override
  Widget build(BuildContext context) {
    final password = widget.password;
    return _PreviewStateToggle(
      label: password ? 'Validate Password' : 'Show Error',
      description: password
          ? 'Show password validation errors'
          : 'Toggle error state for the username field',
      value: _showError,
      onChanged: (value) => setState(() => _showError = value),
      child: _PreviewStateField(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FieldErrorSampleField(
              label: password ? 'Create Password' : 'Username',
              placeholder: password ? 'Enter your password' : 'Enter username',
              requiredField: !password,
              password: password,
            ),
            if (password)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 4),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _passwordErrors.length; i++)
                        HeroFieldError(
                          _previewText(context, _passwordErrors[i]),
                          visible: _showError,
                          padding: const EdgeInsets.only(top: 8),
                          retainLayoutOnExit: true,
                          enterTransition: i == 0
                              ? null
                              : HeroFieldCaptionTransition(
                                  delay: Duration(milliseconds: i * 100),
                                  duration: const Duration(milliseconds: 300),
                                  offset: const Offset(0, 25),
                                  curve: heroNativeEaseInOutQuad,
                                ),
                        ),
                    ],
                  ),
                ),
              )
            else ...[
              const SizedBox(height: 6),
              HeroFieldError(
                _previewText(context, 'Username is already taken'),
                visible: _showError,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

const _radioVariants = <_UsageVariant>[
  (label: 'Basic RadioGroup', content: _PreviewRadios()),
  (
    label: 'Start indicator alignment',
    content: _PreviewRadios(example: _RadioExample.shippingPrices),
  ),
  (
    label: 'Inline Radio Options',
    content: _PreviewRadios(example: _RadioExample.sizes),
  ),
  (
    label: 'RadioGroup States',
    content: _PreviewRadios(example: _RadioExample.plans),
  ),
  (
    label: 'Custom Indicator Background',
    content: _PreviewRadios(example: _RadioExample.priority),
  ),
  (
    label: 'Custom Indicator Thumb',
    content: _PreviewRadios(example: _RadioExample.notifications),
  ),
];

enum _RadioExample {
  shipping,
  shippingPrices,
  sizes,
  plans,
  priority,
  notifications,
}

class _PreviewRadios extends StatefulWidget {
  const _PreviewRadios({this.example = _RadioExample.shipping});

  final _RadioExample example;

  @override
  State<_PreviewRadios> createState() => _PreviewRadiosState();
}

class _PreviewRadiosState extends State<_PreviewRadios>
    with TickerProviderStateMixin {
  late int _selected = switch (widget.example) {
    _RadioExample.priority => 1,
    _RadioExample.sizes => 2,
    _ => 0,
  };
  bool _shippingSelectionChanged = false;

  static const _priorityStyles = [
    HeroRadioIndicatorStyle(
      diameter: 32,
      thumbDiameter: 14,
      selectedColor: Color(0xfffb2c36),
      selectedBorderColor: Color(0xffff6467),
      thumbColor: Color(0xffffe2e2),
    ),
    HeroRadioIndicatorStyle(
      diameter: 32,
      thumbDiameter: 14,
      selectedColor: Color(0xfffe9a00),
      selectedBorderColor: Color(0xffffb900),
      thumbColor: Color(0xfffef3c6),
    ),
    HeroRadioIndicatorStyle(
      diameter: 32,
      thumbDiameter: 14,
      selectedColor: Color(0xff00bc7d),
      selectedBorderColor: Color(0xff00d492),
      thumbColor: Color(0xffd0fae5),
    ),
  ];

  Widget _notificationThumb(int index, Color color) => switch (index) {
    0 => _ControlEntrance(
      duration: 200,
      scaleFrom: 0,
      child: _PreviewTintedGlyph('chip-bell-fill', size: 14, color: color),
    ),
    1 => _ControlEntrance(
      duration: 200,
      slideFrom: const Offset(0, -25),
      child: _PreviewTintedGlyph(
        'radio-thunderbolt-fill',
        size: 12,
        color: color,
      ),
    ),
    _ => _ControlEntrance(
      spring: _gentleControlSpring,
      scaleFrom: 0,
      child: SizedBox.square(
        dimension: 10,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final example = widget.example;
    final (title, subtitle, options) = switch (example) {
      _RadioExample.shipping => (
        null,
        null,
        const [
          ('Standard Shipping', 'Delivered in 5-7 business days'),
          ('Express Shipping', 'Delivered in 2-3 business days'),
          ('Overnight Shipping', 'Delivered next business day'),
        ],
      ),
      _RadioExample.shippingPrices => (
        null,
        null,
        const [
          ('Standard Shipping', '5-7 business days'),
          ('Express Shipping', '2-3 business days'),
          ('Overnight Shipping', 'Next business day'),
        ],
      ),
      _RadioExample.sizes => (
        'Select Size',
        'Classic Cotton T-Shirt',
        const [('XS', ''), ('S', ''), ('M', ''), ('L', '')],
      ),
      _RadioExample.plans => (
        'Choose Your Plan',
        'Select a subscription plan to continue',
        const [
          ('Basic Plan', r'Perfect for individuals - $9/month'),
          ('Pro Plan', 'Coming soon - Advanced features'),
          ('Enterprise Plan', 'Not available in your region'),
        ],
      ),
      _RadioExample.priority => (
        'Priority Level',
        'Set the priority for this task',
        const [
          ('High Priority', 'Urgent - requires immediate attention'),
          ('Medium Priority', 'Important - complete within this week'),
          ('Low Priority', 'Standard - complete when possible'),
        ],
      ),
      _RadioExample.notifications => (
        'Notification Preferences',
        "Choose how you'd like to receive updates",
        const [
          ('Email Notifications', 'Get updates via email'),
          ('Push Notifications', 'Get instant push alerts'),
          ('No Notifications', 'Only check updates manually'),
        ],
      ),
    };
    final tokens = HeroTheme.of(context);
    final priority = example == _RadioExample.priority;
    final notifications = example == _RadioExample.notifications;
    final basic = example == _RadioExample.shipping;
    final inline = example == _RadioExample.sizes;
    final price = example == _RadioExample.shippingPrices;
    final plans = example == _RadioExample.plans;
    final android = defaultTargetPlatform == TargetPlatform.android;
    // Android paints the selected shipping background square after selection changes.
    final shippingRadius = android && _shippingSelectionChanged ? 0.0 : 16.0;
    Widget option(int index, String label, String detail) {
      final selected = index == _selected;
      final enabled = !plans || index != 1;
      final enterprise = plans && index == 2;
      final invalid = enterprise && selected;
      final startIndicator = inline || price || notifications;
      final indicator = HeroRadioIndicator(
        style: priority
            ? _priorityStyles[index]
            : HeroRadioIndicatorStyle(
                unselectedBorderColor: price
                    ? tokens.muted.withValues(alpha: .1)
                    : null,
              ),
        thumb: notifications
            ? _notificationThumb(index, tokens.accentForeground)
            : null,
      );
      final caption = HeroDescription(
        _previewText(context, detail),
        enabled: enabled,
      );
      final labels = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          HeroLabel(
            label: _previewText(context, label),
            enabled: enabled,
            invalid: invalid,
          ),
          if (enterprise)
            Stack(
              alignment: AlignmentDirectional.topStart,
              clipBehavior: Clip.none,
              children: [
                LayoutTransition(
                  exitDuration: const Duration(milliseconds: 150),
                  child: invalid ? null : caption,
                ),
                HeroFieldError(
                  _previewText(
                    context,
                    'Enterprise plan is not available in your region!',
                  ),
                  visible: invalid,
                ),
              ],
            )
          else if (!inline)
            caption,
        ],
      );
      final content = Row(
        spacing: inline ? 6 : 12,
        children: [
          if (startIndicator) indicator,
          Expanded(
            child: inline
                ? labels
                : _withMaxFontSizeMultiplier(context, 1.4, labels),
          ),
          if (!startIndicator) indicator,
          if (price)
            _PreviewText(
              const ['Free', r'$9.99', r'$24.99'][index],
              style: TextStyle(
                color: selected ? tokens.accent : tokens.foreground,
                fontSize: 14,
                fontWeight: android ? FontWeight.w400 : FontWeight.w600,
              ),
            ),
        ],
      );
      return HeroRadio<int>(
        value: index,
        enabled: enabled,
        invalid: enterprise ? null : false,
        compact: inline,
        child: price
            ? HeroSurface(
                variant: selected
                    ? HeroSurfaceVariant.defaultSurface
                    : HeroSurfaceVariant.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(shippingRadius),
                ),
                padding: const EdgeInsets.all(12),
                background: null,
                child: content,
              )
            : content,
      );
    }

    final items = [
      for (final (index, (label, detail)) in options.indexed)
        option(index, label, detail),
    ];
    final rows = inline
        ? Row(
            spacing: 12,
            children: [for (final item in items) Expanded(child: item)],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: basic || price ? 16 : 12,
            children: [
              for (final (index, item) in items.indexed) ...[
                if (index != 0 && !price) const HeroSeparator(),
                item,
              ],
            ],
          );
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        if (title != null)
          _withMaxFontSizeMultiplier(
            context,
            inline ? double.infinity : 1.4,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PreviewText(
                  title,
                  style: TextStyle(
                    fontSize: plans ? 18 : 16,
                    height: plans ? 28 / 18 : 1.5,
                    fontWeight: android
                        ? FontWeight.w400
                        : plans
                        ? FontWeight.w500
                        : FontWeight.w600,
                  ),
                ),
                _PreviewDescription(subtitle!),
              ],
            ),
          ),
        rows,
        if (inline)
          _PreviewText(
            '* Size guide available in product details',
            style: TextStyle(
              color: tokens.muted,
              fontSize: 12,
              height: 16 / 12,
            ),
          ),
      ],
    );
    final card = HeroSurface(
      clipBehavior: plans ? Clip.antiAlias : Clip.none,
      child: form,
    );
    return HeroRadioGroup<int>(
      semanticLabel: _previewOptionalText(context, title ?? 'Shipping'),
      value: _selected,
      invalid: plans && _selected == 2,
      onChanged: (value) => setState(() {
        _selected = value;
        if (price) _shippingSelectionChanged = true;
      }),
      variant: HeroRadioVariant.secondary,
      child: _SampleColumn(
        children: [
          if (price)
            rows
          else if (plans)
            // Animate the centered card's position as its content changes size.
            _PreviewFormLayout(vsync: this, child: card)
          else
            card,
        ],
      ),
    );
  }
}

class _PreviewFormLayout extends SingleChildRenderObjectWidget {
  const _PreviewFormLayout({required this.vsync, required super.child});

  final TickerProvider vsync;

  @override
  _RenderPreviewFormLayout createRenderObject(BuildContext context) =>
      _RenderPreviewFormLayout(vsync, !MediaQuery.disableAnimationsOf(context));

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPreviewFormLayout renderObject,
  ) => renderObject.animate = !MediaQuery.disableAnimationsOf(context);
}

class _RenderPreviewFormLayout extends RenderProxyBox {
  _RenderPreviewFormLayout(TickerProvider vsync, this._animate)
    : _progress = AnimationController(
        vsync: vsync,
        duration: const Duration(milliseconds: 300),
        value: 1,
      ) {
    _progress.addListener(markNeedsLayout);
  }

  final AnimationController _progress;
  Size? _target;
  Size _start = Size.zero;
  bool _animate;

  set animate(bool value) {
    if (_animate == value) return;
    _animate = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final previous = hasSize ? size : null;
    super.performLayout();
    final target = size;
    if (!_animate || previous == null || _target == null) {
      _target = target;
      _progress.stop();
      return;
    }
    if (target != _target) {
      // Retarget from the last layout even when the child changed last frame.
      _target = target;
      _start = previous;
      if (_start == target) {
        _progress.stop();
      } else {
        // Restarting notifies synchronously while this layout is still active.
        _progress.removeListener(markNeedsLayout);
        _progress.forward(from: 0);
        _progress.addListener(markNeedsLayout);
      }
    }
    if (_progress.isAnimating) {
      size = constraints.constrain(
        Size.lerp(
          _start,
          target,
          heroNativeEaseInOutQuad.transform(_progress.value),
        )!,
      );
    }
  }

  @override
  void detach() {
    if (_progress.isAnimating) markNeedsLayout();
    _progress.stop();
    _target = null;
    super.detach();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }
}
