part of '../main.dart';

const _otpVariants = <_UsageVariant>[
  (label: 'Basic', content: _OtpSample()),
  (label: 'Four Digits', content: _OtpSample(example: _OtpExample.pin)),
  (
    label: 'With Placeholder',
    content: _OtpSample(example: _OtpExample.placeholder),
  ),
  (label: 'Disabled', content: _OtpSample(example: _OtpExample.disabled)),
  (
    label: 'With Validation',
    content: _OtpSample(example: _OtpExample.validation),
  ),
  (label: 'With Pattern', content: _OtpSample(example: _OtpExample.letters)),
  (label: 'Custom Styles', content: _OtpSample(example: _OtpExample.custom)),
  (label: 'With bottom sheet', content: _OtpSheet()),
];

enum _OtpExample {
  basic,
  pin,
  placeholder,
  disabled,
  validation,
  letters,
  custom,
}

final _otpLetters = RegExp(r'^[a-zA-Z]+$');

class _OtpClearTimers {
  _OtpClearTimers(this._clear);

  final VoidCallback _clear;
  final _pending = <Timer>{};

  void schedule(Duration delay) {
    late final Timer timer;
    timer = Timer(delay, () {
      _pending.remove(timer);
      _clear();
    });
    _pending.add(timer);
  }

  void dispose() {
    for (final timer in _pending) {
      timer.cancel();
    }
    _pending.clear();
  }
}

class _OtpSample extends StatefulWidget {
  const _OtpSample({this.example = _OtpExample.basic});

  final _OtpExample example;

  @override
  State<_OtpSample> createState() => _OtpSampleState();
}

class _OtpSampleState extends State<_OtpSample> {
  final _controller = TextEditingController();
  final _input = GlobalKey<HeroInputOtpState>();
  late final _clears = _OtpClearTimers(() => _input.currentState?.clear());
  bool _invalid = false;

  @override
  void dispose() {
    _clears.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _completed(String code) {
    if (widget.example == _OtpExample.validation) return;
    HeroToastHost.of(context).show(
      _previewText(context, 'Completed'),
      description: _previewText(
        context,
        'Code: {code}',
        values: {'code': code},
      ),
      variant: HeroToastVariant.success,
      showCloseButton: false,
    );
    _clears.schedule(
      Duration(milliseconds: widget.example == _OtpExample.custom ? 750 : 1000),
    );
  }

  void _submit() {
    final code = _controller.text;
    if (code.length < 6) {
      HeroToastHost.of(context).show(
        _previewText(context, 'Incomplete Code'),
        description: _previewText(
          context,
          'Please enter all 6 digits to complete your verification code.',
        ),
        variant: HeroToastVariant.warning,
      );
    } else if (code == '123456') {
      setState(() => _invalid = false);
      _input.currentState?.clear();
      HeroToastHost.of(context).show(
        _previewText(context, 'Verification Successful'),
        description: _previewText(
          context,
          'Your code has been verified successfully. You can proceed.',
        ),
        variant: HeroToastVariant.success,
      );
    } else {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final example = widget.example;
    final (title, description) = switch (example) {
      _OtpExample.basic => (
        'Verify account',
        "We've sent a code to a****@gmail.com",
      ),
      _OtpExample.pin => ('Enter your PIN', null),
      _OtpExample.placeholder ||
      _OtpExample.disabled => ('Enter verification code', null),
      _OtpExample.validation => ('Verify account', 'Hint: The code is 123456'),
      _OtpExample.letters => (
        'Enter code (letters only)',
        'Only alphabetic characters are allowed',
      ),
      _OtpExample.custom => (null, null),
    };
    final custom = example == _OtpExample.custom;
    final placeholder = example == _OtpExample.placeholder;
    final letters = example == _OtpExample.letters;
    final captionInset = letters ? 0.0 : 4.0;
    final length = example == _OtpExample.pin ? 4 : 6;
    final input = HeroInputOtp(
      key: _input,
      controller: _controller,
      semanticLabel: _previewText(context, title ?? 'Verification code'),
      enabled: example != _OtpExample.disabled,
      invalid: _invalid,
      length: length,
      separatorAfter: switch (example) {
        _OtpExample.basic ||
        _OtpExample.validation ||
        _OtpExample.disabled ||
        _OtpExample.letters ||
        _OtpExample.custom => 3,
        _ => null,
      },
      placeholder: placeholder || custom ? '——————' : '',
      characterSet: example == _OtpExample.letters
          ? HeroInputOtpCharacterSet.letters
          : null,
      pattern: example == _OtpExample.letters ? _otpLetters : null,
      style: custom
          ? const HeroInputOtpStyle(
              slotWidth: 32,
              slotSpacing: 0,
              groupSpacing: 32,
              showSeparator: false,
              fullWidth: true,
              padding: EdgeInsets.symmetric(vertical: 16),
            )
          : HeroInputOtpStyle(
              variant: placeholder
                  ? HeroFieldVariant.secondary
                  : HeroFieldVariant.primary,
            ),
      slotOptionsBuilder: custom
          ? (context, _) => HeroInputOtpSlotOptions(
              valueStyle: const TextStyle(fontSize: 24, height: 32 / 24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  HeroTheme.of(context).controlRadius,
                ),
              ),
            )
          : null,
      onComplete: _completed,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: captionInset),
              child: HeroLabel(
                label: _previewText(context, title),
                enabled: example != _OtpExample.disabled,
                invalid: _invalid,
              ),
            ),
          if (letters) const SizedBox(height: 4),
          if (description != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: captionInset),
              child: HeroDescription(_previewText(context, description)),
            ),
          if (title != null)
            SizedBox(
              height: description == null
                  ? 8
                  : letters
                  ? 12
                  : 10,
            ),
          if (custom)
            HeroSurface(padding: EdgeInsets.zero, child: input)
          else
            input,
          if (example == _OtpExample.basic) ...[
            const SizedBox(height: 10),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: HeroDescription(
                    _previewText(context, "Didn't receive a code?"),
                  ),
                ),
                HeroButton(
                  size: HeroSize.small,
                  variant: HeroButtonVariant.ghost,
                  onPressed: _sampleAction,
                  child: Text(_previewText(context, 'Resend code')),
                ),
              ],
            ),
          ],
          if (example == _OtpExample.validation) ...[
            Padding(
              padding: EdgeInsets.only(top: _invalid ? 10 : 0),
              child: HeroFieldError(
                _previewText(context, 'The code you entered is incorrect.'),
                visible: _invalid,
              ),
            ),
            const SizedBox(height: 20),
            HeroButton(
              variant: HeroButtonVariant.secondary,
              onPressed: _submit,
              child: Text(_previewText(context, 'Submit')),
            ),
          ],
        ],
      ),
    );
  }
}

class _OtpSheet extends StatefulWidget {
  const _OtpSheet();

  @override
  State<_OtpSheet> createState() => _OtpSheetState();
}

class _OtpSheetState extends State<_OtpSheet> {
  final _code = TextEditingController();
  final _verifying = ValueNotifier(false);
  final _resendIn = ValueNotifier(0);
  late final _clears = _OtpClearTimers(_code.clear);
  Timer? _resendTimer;
  bool _showingSheet = false;

  Future<void> _showSheet() async {
    if (_showingSheet) return;
    final sheet = HeroBottomSheet.route<void>(
      context,
      semanticLabel: _previewText(context, 'Phone Number Verification'),
      fitContent: true,
      builder: (context, _) => _buildSheet(context),
    );
    _showingSheet = true;
    await Navigator.of(context).push(sheet);
    await sheet.completed;
    if (!mounted) return;
    _showingSheet = false;
    _code.clear();
    _resendTimer?.cancel();
    _resendIn.value = 0;
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _clears.dispose();
    _code.dispose();
    _verifying.dispose();
    _resendIn.dispose();
    super.dispose();
  }

  void _notify(String title, String description) {
    HeroToastHost.of(context).show(
      _previewText(context, title),
      description: _previewText(context, description),
      variant: HeroToastVariant.success,
      showCloseButton: false,
    );
  }

  Future<void> _verify() async {
    if (_code.text.length != 6) return;
    _verifying.value = true;
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    _verifying.value = false;
    _notify(
      'Phone verified',
      'Your phone number has been successfully verified.',
    );
    _clears.schedule(const Duration(seconds: 2));
  }

  void _resend() {
    if (_resendIn.value > 0) return;
    _resendIn.value = 60;
    _code.clear();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _resendIn.value--;
      if (_resendIn.value == 0) timer.cancel();
    });
    _notify(
      'Code sent',
      'A new verification code has been sent to your phone.',
    );
  }

  @override
  Widget build(BuildContext context) => HeroButton(
    variant: HeroButtonVariant.secondary,
    onPressed: _showSheet,
    child: Text(_previewText(context, 'Bottom sheet with OTP input')),
  );

  Widget _buildSheet(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: _SampleColumn(
      alignment: CrossAxisAlignment.center,
      spacing: 24,
      children: [
        HeroAvatar(
          semanticLabel: _previewText(context, 'Verification icon'),
          size: HeroSize.large,
          color: HeroAvatarColor.accent,
          variant: HeroAvatarVariant.soft,
          fallback: Text(
            '✓',
            style: TextStyle(
              color: HeroTheme.of(context).foreground,
              fontSize: 24,
              height: 32 / 24,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: DefaultTextStyle.merge(
            textAlign: TextAlign.center,
            child: Column(
              spacing: 4,
              children: [
                HeroLabel(
                  label: _previewText(context, 'Verify your phone number'),
                ),
                HeroDescription(
                  _previewText(context, 'We sent a verification code to'),
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    '+1 234 567 8900',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        HeroInputOtp(
          controller: _code,
          separatorAfter: 3,
          placeholder: '',
          style: const HeroInputOtpStyle(variant: HeroFieldVariant.secondary),
          onComplete: (_) => _verify(),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListenableBuilder(
                listenable: Listenable.merge([_code, _verifying]),
                builder: (context, _) => HeroButton(
                  onPressed: _verifying.value || _code.text.length != 6
                      ? null
                      : _verify,
                  child: Text(
                    _previewText(
                      context,
                      _verifying.value ? 'Verifying...' : 'Verify Code',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  HeroDescription(
                    _previewText(context, "Didn't receive the code?"),
                  ),
                  ValueListenableBuilder(
                    valueListenable: _resendIn,
                    builder: (context, remaining, _) => HeroButton(
                      size: HeroSize.small,
                      variant: HeroButtonVariant.ghost,
                      onPressed: remaining > 0 ? null : _resend,
                      child: Text(
                        remaining > 0
                            ? _previewText(
                                context,
                                'Resend in {resendTimer}s',
                                values: {'resendTimer': '$remaining'},
                              )
                            : _previewText(context, 'Resend'),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 36, 8, 0),
                child: HeroTypography.paragraph(
                  _previewText(
                    context,
                    'By continuing, you agree to receive SMS messages for verification. Message and data rates may apply.',
                  ),
                  type: HeroTypographyType.bodyXs,
                  color: HeroTypographyColor.muted,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

double _sliderDefaultHitPadding(BuildContext context) =>
    const HeroSliderStyle().crossAxisHitPadding(Theme.of(context).platform);

final _sliderVariants = <_UsageVariant>[
  (
    label: 'Basic',
    content: const _SliderDemoColumn(
      children: [_SingleSliderSample('Volume', 30)],
    ),
  ),
  (
    label: 'Vertical',
    content: Builder(
      builder: (context) => SizedBox(
        height: 192,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 48 - 2 * _sliderDefaultHitPadding(context),
          children: const [
            _SingleSliderSample('Volume 1', 30, vertical: true),
            _SingleSliderSample('Volume 2', 50, vertical: true),
            _SingleSliderSample('Volume 3', 70, vertical: true),
          ],
        ),
      ),
    ),
  ),
  (
    label: 'Range',
    content: const _SliderDemoColumn(
      children: [
        _RangeSliderSample(
          'Discount',
          RangeValues(.2, .75),
          max: 1,
          step: .01,
          format: _SliderValueFormat.percent,
        ),
        _RangeSliderSample(
          'Price range',
          RangeValues(200, 800),
          max: 1000,
          step: 10,
          format: _SliderValueFormat.currency,
        ),
        _RangeSliderSample(
          'Comfort zone',
          RangeValues(18, 24),
          min: 10,
          max: 35,
          format: _SliderValueFormat.celsius,
        ),
        _RangeSliderSample('Age range', RangeValues(25, 45), min: 18, max: 65),
      ],
    ),
  ),
  (label: 'Custom styles', content: const _SliderCustomStyles()),
  (label: 'Inside bottom sheet', content: const _SliderSheet()),
];

class _SliderDemoColumn extends StatelessWidget {
  const _SliderDemoColumn({required this.children});

  final List<_SliderSample> children;

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    double hitPadding(_SliderSample sample) =>
        sample.style.crossAxisHitPadding(platform);
    return Padding(
      // Keep the painted tracks centered and use the gap for their touch area.
      padding: EdgeInsets.fromLTRB(32, hitPadding(children.last), 32, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0)
              SizedBox(height: 32 - hitPadding(children[index - 1])),
            children[index],
          ],
        ],
      ),
    );
  }
}

class _SliderCustomStyles extends StatelessWidget {
  const _SliderCustomStyles();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return _SliderDemoColumn(
      children: [
        _SingleSliderSample(
          'Battery',
          65,
          style: HeroSliderStyle(
            trackHeight: 12,
            thumbSize: const Size.square(24),
            labelGap: 12,
            pressedScale: .7,
            trackColor: tokens.success.withValues(alpha: .10),
            thumbColor: tokens.success,
            knobColor: tokens.successForeground,
            fillGradient: const LinearGradient(
              colors: [Color(0xfff87171), Color(0xfffacc15), Color(0xff4ade80)],
            ),
          ),
        ),
        _SingleSliderSample(
          'Volume',
          40,
          style: HeroSliderStyle(
            trackHeight: 4,
            thumbSize: const Size.square(20),
            radius: 4,
            trackRadius: 2,
            labelGap: 12,
            pressedScale: 1.5,
            trackColor: tokens.warning.withValues(alpha: .15),
            fillColor: tokens.warning,
            thumbColor: tokens.warning,
            knobColor: const Color(0xff7b3306),
            knobBorderColor: tokens.warning,
          ),
        ),
        _SingleSliderSample(
          'Mood',
          70,
          style: HeroSliderStyle(
            trackHeight: 28,
            thumbSize: const Size(20, 28),
            trackRadius: 16,
            labelGap: 12,
            pressedScale: 1.25,
            trackColor: tokens.neutral.withValues(alpha: .40),
            thumbColor: const Color(0xff99f6e4),
            knobColor: Colors.white,
            fillGradient: const LinearGradient(
              colors: [Color(0xffa78bfa), Color(0xff7dd3fc), Color(0xff6ee7b7)],
            ),
          ),
        ),
      ],
    );
  }
}

abstract interface class _SliderSample implements Widget {
  HeroSliderStyle get style;
}

class _SingleSliderSample extends StatelessWidget implements _SliderSample {
  const _SingleSliderSample(
    this.label,
    this.initialValue, {
    this.vertical = false,
    this.style = const HeroSliderStyle(),
  });

  final String label;
  final double initialValue;
  final bool vertical;
  @override
  final HeroSliderStyle style;

  @override
  Widget build(BuildContext context) => _withMaxFontSizeMultiplier(
    context,
    2,
    HeroSlider.uncontrolled(
      label: _previewOptionalText(context, vertical ? null : label),
      semanticLabel: _previewOptionalText(context, label),
      initialValue: initialValue,
      axis: vertical ? Axis.vertical : Axis.horizontal,
      style: style,
    ),
  );
}

enum _SliderValueFormat { number, percent, currency, celsius }

class _RangeSliderSample extends StatefulWidget implements _SliderSample {
  const _RangeSliderSample(
    this.label,
    this.initialValues, {
    this.min = 0,
    required this.max,
    this.step = 1,
    this.format = _SliderValueFormat.number,
  });

  final String label;
  final RangeValues initialValues;
  final double min, max, step;
  final _SliderValueFormat format;

  @override
  HeroSliderStyle get style => const HeroSliderStyle(
    labelGap: 12,
    maxLabelTextScale: 1.4,
    maxValueTextScale: 1.2,
  );

  @override
  State<_RangeSliderSample> createState() => _RangeSliderSampleState();
}

class _RangeSliderSampleState extends State<_RangeSliderSample>
    with WidgetsBindingObserver {
  static const _numberFormatter = MethodChannel(
    'dev.heroui.example/slider_number_format',
  );

  Locale? _formatLocale;
  List<String>? _valueLabels;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS) &&
        widget.format != _SliderValueFormat.number) {
      final binding = WidgetsBinding.instance;
      binding.addObserver(this);
      _loadValueLabels(binding.platformDispatcher.locale);
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (locales != null && locales.isNotEmpty) _loadValueLabels(locales.first);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadValueLabels(Locale locale) async {
    if (_formatLocale == locale) return;
    _formatLocale = locale;
    final count = ((widget.max - widget.min) / widget.step).round() + 1;
    // Preformat the discrete values so dragging only reads the in-memory labels.
    final values = List.generate(
      count,
      (index) => widget.min + index * widget.step,
    );
    try {
      final labels = await _numberFormatter.invokeListMethod<String>('format', {
        'format': widget.format.name,
        'locale': locale.toLanguageTag(),
        'values': values,
      });
      if (mounted && _formatLocale == locale && labels?.length == count) {
        setState(() => _valueLabels = labels);
      }
    } on MissingPluginException {
      // The fallback is also used by the non-native previews.
    } on PlatformException {
      // Keep the preview available if a device rejects a locale or format.
    }
  }

  String _format(double value) {
    final labels = _valueLabels;
    if (labels != null) {
      final index = ((value - widget.min) / widget.step).round();
      return labels[index];
    }
    final rounded = value.round();
    return switch (widget.format) {
      _SliderValueFormat.percent => '${(value * 100).round()}%',
      _SliderValueFormat.currency => _currency(rounded),
      _SliderValueFormat.celsius => '$rounded°C',
      _SliderValueFormat.number => '$rounded',
    };
  }

  String _currency(int value) {
    final locale = View.of(context).platformDispatcher.locale;
    final symbol = locale.countryCode == 'US' ? r'$' : r'US$';
    final amount = MaterialLocalizations.of(context).formatDecimal(value);
    return '$symbol$amount.00';
  }

  @override
  Widget build(BuildContext context) => HeroRangeSlider.uncontrolled(
    initialValues: widget.initialValues,
    label: _previewOptionalText(context, widget.label),
    min: widget.min,
    max: widget.max,
    step: widget.step,
    formatValue: _format,
    style: widget.style,
  );
}

class _SliderSheet extends StatelessWidget {
  const _SliderSheet();

  @override
  Widget build(BuildContext context) => HeroButton(
    variant: HeroButtonVariant.secondary,
    onPressed: () => HeroBottomSheet.show<void>(
      context,
      semanticLabel: _previewText(context, 'Audio settings'),
      detents: const [HeroSheetDetent.auto],
      header: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: IosTextLayout(
          child: _PreviewText(
            'Audio settings',
            style: _previewPlatformLabelStyle(
              const TextStyle(
                fontSize: 20,
                height: 28 / 20,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
              ),
            ),
          ),
        ),
      ),
      builder: (context, controller) {
        final hitPadding = _sliderDefaultHitPadding(context);
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 - hitPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 24 - hitPadding,
            children: const [
              _SingleSliderSample('Volume', 70),
              _SingleSliderSample('Bass', 50),
              _SingleSliderSample('Treble', 40),
            ],
          ),
        );
      },
    ),
    child: const _PreviewText('Open slider settings'),
  );
}
