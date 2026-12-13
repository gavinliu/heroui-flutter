part of '../main.dart';

const _controlSun = IconData(0xf5ad, fontFamily: 'PreviewIonicons');
const _controlMoon = IconData(0xf460, fontFamily: 'PreviewIonicons');
const _controlClose = IconData(0xf24a, fontFamily: 'PreviewIonicons');
const _checkboxCheck = IconData(0xf00c, fontFamily: 'PreviewClassicGlyphs');
const _checkboxClose = IconData(0xf00d, fontFamily: 'PreviewClassicGlyphs');
const _switchCheck = IconData(0xf00c, fontFamily: 'PreviewSolidGlyphs');

const _checkboxFields = [
  (
    'Subscribe to newsletter',
    'Get weekly updates about new features and tips',
    true,
    true,
  ),
  (
    'Marketing communications',
    'Receive promotional emails and special offers',
    false,
    true,
  ),
  (
    'Accept terms and conditions',
    'Agree to our Terms of Service and Privacy Policy',
    false,
    true,
  ),
];

const _checkboxPreviewRows = _BooleanRows(
  checkbox: true,
  fields: _checkboxFields,
);

const _checkboxVariants = <_UsageVariant>[
  (label: 'Basic usage', content: _checkboxPreviewRows),
  (label: 'States', content: _CheckboxStates()),
  (label: 'Custom styles', content: _CustomCheckboxes()),
];

const _switchFields = [
  (
    'Enable notifications',
    'Receive push notifications about your account activity',
    false,
    true,
  ),
  ('Dark mode', 'Switch between light and dark theme', false, true),
  ('Auto-update', 'Automatically download and install updates', true, true),
];

const _switchPreviewRows = _BooleanRows(fields: _switchFields);

const _switchVariants = <_UsageVariant>[
  (label: 'Default', content: _switchPreviewRows),
  (
    label: 'States',
    content: _BooleanRows(
      fields: [
        ('Email notifications', 'Receive notifications via email', true, true),
        (
          'Push notifications',
          'This feature is currently unavailable',
          false,
          false,
        ),
      ],
    ),
  ),
  (label: 'Custom styles', content: _CustomSwitches()),
];

class _BooleanRows extends StatefulWidget {
  const _BooleanRows({
    required this.fields,
    this.checkbox = false,
    this.controlFieldExample = false,
  });

  final List<(String, String, bool, bool)> fields;
  final bool checkbox;
  final bool controlFieldExample;

  @override
  State<_BooleanRows> createState() => _BooleanRowsState();
}

class _BooleanRowsState extends State<_BooleanRows> {
  late final _values = widget.fields.map((field) => field.$3).toList();

  @override
  Widget build(BuildContext context) {
    final rows = _SampleColumn(
      children: [
        HeroSurface(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, (label, description, _, enabled))
                  in widget.fields.indexed) ...[
                if (index > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: HeroSeparator(),
                  ),
                HeroControlField(
                  value: _values[index],
                  label: _previewText(context, label),
                  description: _previewText(context, description),
                  padding: EdgeInsets.zero,
                  minimumHeight: 0,
                  indicatorAtStart: widget.checkbox,
                  alignIndicatorAtTop: widget.checkbox,
                  indicatorPadding: widget.checkbox
                      ? const EdgeInsets.only(top: 2)
                      : EdgeInsets.zero,
                  checkboxVariant: HeroCheckboxVariant.secondary,
                  checkboxStyle: widget.controlFieldExample
                      ? const HeroCheckboxStyle(
                          dimension: 20,
                          borderRadius: BorderRadius.all(Radius.circular(6)),
                          markSize: 16,
                        )
                      : const HeroCheckboxStyle(),
                  labelStyle:
                      Theme.of(context).platform == TargetPlatform.android
                      ? const TextStyle(fontWeight: FontWeight.w400)
                      : null,
                  descriptionStyle:
                      widget.checkbox && !widget.controlFieldExample
                      ? const TextStyle(fontSize: 16, height: 1.5)
                      : null,
                  indicator: widget.checkbox
                      ? HeroControlFieldIndicatorKind.checkbox
                      : HeroControlFieldIndicatorKind.switchControl,
                  onChanged: enabled
                      ? (value) => setState(() => _values[index] = value)
                      : null,
                ),
              ],
            ],
          ),
        ),
      ],
    );
    return _withMaxFontSizeMultiplier(
      context,
      widget.checkbox || widget.controlFieldExample ? 1.2 : 1.4,
      rows,
    );
  }
}

Widget _withMaxFontSizeMultiplier(
  BuildContext context,
  double maximum,
  Widget child,
) {
  if (maximum == double.infinity) return child;
  final media = MediaQuery.of(context);
  return MediaQuery(
    data: media.copyWith(textScaler: _previewTextScaler(context, maximum)),
    child: child,
  );
}

TextScaler _previewTextScaler(BuildContext context, double maximum) {
  final media = MediaQuery.of(context);
  if (kIsWeb || Theme.of(context).platform != TargetPlatform.android) {
    return media.textScaler.clamp(maxScaleFactor: maximum);
  }
  return AndroidTextScaler(
    media.textScaler,
    media.devicePixelRatio,
    maxFontSizeMultiplier: maximum,
  );
}

class _CheckboxStates extends StatefulWidget {
  const _CheckboxStates();

  @override
  State<_CheckboxStates> createState() => _CheckboxStatesState();
}

class _CheckboxStatesState extends State<_CheckboxStates> {
  final _values = [true, true, true];

  @override
  Widget build(BuildContext context) {
    const touchMargin = 6.0;
    final caption = TextStyle(
      fontSize: 12,
      height: 16 / 12,
      letterSpacing: 0,
      color: HeroTheme.of(context).muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20 - touchMargin),
      child: _SampleRow(
        // The columns include the touch margin on both sides.
        spacing: 32 - 2 * touchMargin,
        children: [
          for (final (index, label) in const [
            'Default',
            'Invalid',
            'Disabled',
          ].indexed)
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 24 + 2 * touchMargin),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: touchMargin),
                  HeroCheckbox(
                    compact: true,
                    semanticLabel: label,
                    value: _values[index],
                    invalid: index == 1,
                    onChanged: index == 2
                        ? null
                        : (value) => setState(() => _values[index] = value),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: touchMargin,
                    ),
                    child: _measuredSampleText(
                      context,
                      _previewText(context, label),
                      caption,
                    ),
                  ),
                  const SizedBox(height: touchMargin),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CustomCheckboxes extends StatefulWidget {
  const _CustomCheckboxes();

  @override
  State<_CustomCheckboxes> createState() => _CustomCheckboxesState();
}

class _CustomCheckboxesState extends State<_CustomCheckboxes> {
  final _values = [true, true, true];
  bool _squarePressed = false;

  @override
  Widget build(BuildContext context) {
    const light = Color(0xffe2e8f0);
    const dark = Color(0xff1d293d);
    final sunny = _values[2];
    // Center the painted shapes while keeping the larger interactive bounds.
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HeroCheckbox(
            semanticLabel: 'Custom check mark',
            value: _values[0],
            onChanged: (value) => setState(() => _values[0] = value),
            indicator: _YellowCheckboxMark(_values[0]),
          ),
          const SizedBox(height: 28),
          HeroCheckbox(
            semanticLabel: 'Custom square checkbox',
            value: _values[1],
            onChanged: (value) => setState(() => _values[1] = value),
            animatePress: false,
            onPressIn: () => setState(() => _squarePressed = true),
            onPressOut: () => setState(() => _squarePressed = false),
            indicator: _SquareCheckboxMark(
              checked: _values[1],
              pressed: _squarePressed,
            ),
          ),
          const SizedBox(height: 38),
          HeroCheckbox(
            semanticLabel: 'Day or night',
            value: sunny,
            onChanged: (value) => setState(() => _values[2] = value),
            indicator: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: light,
                boxShadow: heroBooleanFieldShadow(context),
              ),
              child: SizedBox.square(
                dimension: 48,
                child: ClipOval(
                  child: _ControlEntrance(
                    key: ValueKey(sunny),
                    spring: _gentleControlSpring,
                    slideFrom: Offset(sunny ? -25 : 25, 0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: sunny ? light : dark,
                      ),
                      child: Center(
                        child: _ControlEntrance(
                          spring: _gentleControlSpring,
                          scaleFrom: 0,
                          child: sunny
                              ? const Icon(_controlSun, size: 24, color: dark)
                              : const Icon(
                                  _controlMoon,
                                  size: 20,
                                  color: light,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _YellowCheckboxMark extends StatelessWidget {
  const _YellowCheckboxMark(this.checked);

  final bool checked;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xfffdc700),
      boxShadow: heroBooleanFieldShadow(context),
    ),
    child: SizedBox.square(
      dimension: 24,
      child: HeroCheckboxIndicatorTransition(
        value: checked,
        animation: const HeroCheckboxIndicatorAnimation(
          translateX: HeroCheckboxIndicatorMotion(-3, 3),
        ),
        child: OverflowBox(
          minWidth: 32,
          maxWidth: 32,
          minHeight: 32,
          maxHeight: 32,
          child: HeroCheckboxMark(
            value: checked,
            size: 32,
            strokeWidth: 1.5,
            color: const Color(0xff0000ff),
            enterDuration: const Duration(milliseconds: 350),
            exitDuration: const Duration(milliseconds: 200),
          ),
        ),
      ),
    ),
  );
}

class _SquareCheckboxMark extends StatelessWidget {
  const _SquareCheckboxMark({required this.checked, required this.pressed});

  final bool checked, pressed;

  @override
  Widget build(BuildContext context) {
    final offset = pressed ? 0.0 : 3.0;
    final corners = BorderRadius.circular(4);
    return SizedBox.square(
      dimension: 32,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xff372aac),
              borderRadius: corners,
              boxShadow: heroBooleanFieldShadow(context),
            ),
          ),
          AnimatedPositionedDirectional(
            top: offset,
            start: offset,
            width: 32,
            height: 32,
            duration: _previewDuration(context, 100),
            curve: _controlTiming,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xfffb64b6),
                borderRadius: corners,
              ),
              child: Center(
                child: _ControlEntrance(
                  key: ValueKey(checked),
                  scaleFrom: .5,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: checked ? 1 : 2),
                    child: Icon(
                      checked ? _checkboxCheck : _checkboxClose,
                      size: checked ? 14 : 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomSwitches extends StatefulWidget {
  const _CustomSwitches();

  @override
  State<_CustomSwitches> createState() => _CustomSwitchesState();
}

class _CustomSwitchesState extends State<_CustomSwitches> {
  final _values = [true, true, true];

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final (withCheck, withSun, withOn) = (_values[0], _values[1], _values[2]);
    final slideFrom = rtl == withOn ? -25.0 : 25.0;
    final onOff = TextStyle(
      color: Colors.white,
      fontSize: 12,
      height: 16 / 12,
      fontWeight:
          !kIsWeb && Theme.of(context).platform == TargetPlatform.android
          ? FontWeight.w400
          : FontWeight.w700,
    );
    final label = _ControlEntrance(
      key: ValueKey(withOn),
      spring: _shortControlSpring,
      slideFrom: Offset(slideFrom, 0),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1,
        child: _PreviewText(withOn ? 'ON' : 'OFF', style: onOff),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HeroSwitch(
            semanticLabel: 'Switch with thumb icon',
            value: withCheck,
            onChanged: (value) => setState(() => _values[0] = value),
            thumbContent: _ControlEntrance(
              key: ValueKey(withCheck),
              scaleFrom: 0,
              child: withCheck
                  ? Icon(_switchCheck, size: 12, color: tokens.accent)
                  : Icon(_controlClose, size: 14, color: tokens.muted),
            ),
          ),
          const SizedBox(height: 44),
          HeroSwitch(
            semanticLabel: 'Day or night',
            value: withSun,
            onChanged: (value) => setState(() => _values[1] = value),
            style: const HeroSwitchStyle(
              size: Size(56, 32),
              thumbSize: Size.square(22),
              thumbInset: 4,
              startInset: 8,
              endInset: 8,
              trackOff: Color(0xff172554),
              trackOn: Color(0xffeab308),
              spring: SpringDescription(mass: 1, stiffness: 300, damping: 30),
            ),
            startContent: withSun
                ? const _ControlEntrance(
                    spring: _gentleControlSpring,
                    scaleFrom: 0,
                    child: Icon(
                      _controlSun,
                      size: 16,
                      color: Color(0xff854d0e),
                    ),
                  )
                : null,
            endContent: withSun
                ? null
                : const _ControlEntrance(
                    spring: _gentleControlSpring,
                    scaleFrom: 0,
                    child: Icon(
                      _controlMoon,
                      size: 16,
                      color: Color(0xffdbeafe),
                    ),
                  ),
          ),
          const SizedBox(height: 48),
          HeroSwitch(
            semanticLabel: 'Switch with on and off labels',
            value: withOn,
            onChanged: (value) => setState(() => _values[2] = value),
            style: const HeroSwitchStyle(
              size: Size(60, 32),
              thumbSize: Size.square(22),
              thumbInset: 4,
              startInset: 12,
              endInset: 8,
              trackOff: Color(0xff71717a),
              trackOn: Color(0xff16a34a),
              thumbOn: Colors.white,
              spring: SpringDescription(mass: 1, stiffness: 400, damping: 36),
            ),
            startContent: withOn ? label : null,
            endContent: withOn ? null : label,
          ),
        ],
      ),
    );
  }
}

Duration _previewDuration(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

class _ControlEntrance extends StatefulWidget {
  const _ControlEntrance({
    super.key,
    required this.child,
    this.spring,
    this.duration = 300,
    this.scaleFrom = 1,
    this.slideFrom = Offset.zero,
  });

  final Widget child;
  final SpringDescription? spring;
  final int duration;
  final double scaleFrom;
  final Offset slideFrom;

  @override
  State<_ControlEntrance> createState() => _ControlEntranceState();
}

class _ControlEntranceState extends State<_ControlEntrance>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = 1;
    } else if (!_progress.isAnimating && _progress.value < 1) {
      if (widget.spring case final spring?) {
        _progress.animateWith(
          HeroNativeSpringSimulation(
            spring,
            _progress.value,
            1,
            0,
          ).withFrameStepLimit(),
        );
      } else {
        _progress.animateTo(
          1,
          duration: Duration(milliseconds: widget.duration),
          curve: heroNativeEaseInOutQuad,
        );
      }
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    builder: (_, child) {
      final progress = _progress.value;
      if (widget.slideFrom != Offset.zero) {
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: widget.slideFrom * (1 - progress),
            child: child,
          ),
        );
      }
      return Transform.scale(
        scale: widget.scaleFrom + (1 - widget.scaleFrom) * progress,
        child: child,
      );
    },
    child: widget.child,
  );
}

const _controlTiming = _ControlTiming();

class _ControlTiming extends Curve {
  const _ControlTiming();

  @override
  double transformInternal(double t) {
    final remaining = 1 - t;
    return t < .5 ? 2 * t * t : 1 - 2 * remaining * remaining;
  }
}

const _gentleControlSpring = SpringDescription(
  mass: 4,
  stiffness: 900,
  damping: 120,
);

// The stiffness solver reaches its upper bound for this 100 ms preset.
final _shortControlSpring = SpringDescription.withDampingRatio(
  mass: 4,
  stiffness: 8000,
  ratio: 1,
);
