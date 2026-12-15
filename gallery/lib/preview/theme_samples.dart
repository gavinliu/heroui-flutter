part of '../main.dart';

class _PreviewThemeScrollbar extends RawScrollbar {
  const _PreviewThemeScrollbar({required super.child})
    : super(
        mainAxisMargin: 3,
        crossAxisMargin: 3,
        minThumbLength: 36,
        minOverscrollLength: 8,
        timeToFade: const Duration(milliseconds: 1200),
        fadeDuration: const Duration(milliseconds: 250),
        pressDuration: const Duration(milliseconds: 100),
      );

  @override
  RawScrollbarState<_PreviewThemeScrollbar> createState() =>
      _PreviewThemeScrollbarState();
}

class _PreviewThemeScrollbarState
    extends RawScrollbarState<_PreviewThemeScrollbar> {
  ScrollMetrics? _metrics;

  late final _grab = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 100),
  )..addListener(updateScrollbarPainter);

  @override
  void updateScrollbarPainter() {
    super.updateScrollbarPainter();
    final safe = MediaQuery.paddingOf(context);
    // The native Themes indicator leaves extra clearance below the track.
    final insets = safe.copyWith(
      bottom: safe.bottom == 0 ? 0 : safe.bottom + 28,
    );
    final metrics = _metrics;
    var minimumLength = widget.minThumbLength;
    if (metrics != null && metrics.maxScrollExtent > metrics.minScrollExtent) {
      final viewport = metrics.viewportDimension;
      final track = viewport - insets.vertical - 2 * widget.mainAxisMargin;
      final content =
          viewport + metrics.maxScrollExtent - metrics.minScrollExtent;
      // UIKit uses the full viewport, including the area under the toolbar.
      minimumLength = math.max(minimumLength, track * viewport / content);
    }
    final thick = 3 + 5 * _grab.value;
    scrollbarPainter
      ..color = HeroTheme.brightnessOf(context) == Brightness.dark
          ? const Color(0x7fffffff)
          : const Color(0x59000000)
      ..padding = insets
      ..minLength = minimumLength
      ..thickness = thick
      ..radius = Radius.circular(thick / 2);
  }

  @override
  void handleThumbPress() {
    if (getScrollbarDirection() == null) return;
    super.handleThumbPress();
    _grab.forward();
    unawaited(HapticFeedback.mediumImpact());
  }

  @override
  void handleThumbPressEnd(Offset localPosition, Velocity velocity) {
    _grab.reverse();
    super.handleThumbPressEnd(localPosition, velocity);
  }

  @override
  bool isPointerOverTrack(Offset position, PointerDeviceKind kind) => false;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerCancel: (_) => _grab.reverse(),
    child: NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.depth == 0) {
          _metrics = notification.metrics;
          updateScrollbarPainter();
        }
        return false;
      },
      child: super.build(context),
    ),
  );

  @override
  void dispose() {
    _grab.dispose();
    super.dispose();
  }
}

class _ThemeControls extends StatefulWidget {
  const _ThemeControls({this.checkbox = false});

  final bool checkbox;

  @override
  State<_ThemeControls> createState() => _ThemeControlsState();
}

class _ThemeControlsState extends State<_ThemeControls> {
  final _values = [true, false];

  @override
  Widget build(BuildContext context) {
    final samples = widget.checkbox
        ? const [
            ('Marketing & Promotions', 'Special offers and exclusive deals'),
            ('Product Updates', 'New features and improvements'),
          ]
        : const [
            (
              'Email Notifications',
              'Receive updates and newsletters via email',
            ),
            ('Push Notifications', 'Get instant alerts on your device'),
          ];
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        for (final (index, (title, description)) in samples.indexed) ...[
          if (index != 0 && !widget.checkbox) const HeroSeparator(),
          HeroControlField(
            label: _previewText(context, title),
            description: _previewText(context, description),
            value: _values[index],
            padding: EdgeInsets.zero,
            minimumHeight: 0,
            indicatorAtStart: widget.checkbox,
            indicator: widget.checkbox
                ? HeroControlFieldIndicatorKind.checkbox
                : HeroControlFieldIndicatorKind.switchControl,
            onChanged: (value) => setState(() => _values[index] = value),
          ),
        ],
      ],
    );
    return widget.checkbox
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: rows,
          )
        : HeroSurface(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: rows,
          );
  }
}

class _ThemeNotificationFrequency extends StatefulWidget {
  const _ThemeNotificationFrequency();

  @override
  State<_ThemeNotificationFrequency> createState() =>
      _ThemeNotificationFrequencyState();
}

class _ThemeNotificationFrequencyState
    extends State<_ThemeNotificationFrequency> {
  String _frequency = 'Daily';

  @override
  Widget build(BuildContext context) => HeroSurface(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    child: HeroRadioGroup<String>(
      value: _frequency,
      onChanged: (value) => setState(() => _frequency = value),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, (name, description)) in const [
            ('Instant', 'Get notifications immediately'),
            ('Daily', 'Once per day summary of all updates'),
            ('Weekly', 'Weekly digest every Monday morning'),
          ].indexed) ...[
            if (index != 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: HeroSeparator(),
              ),
            HeroRadio<String>(
              value: name,
              compact: true,
              child: Row(
                spacing: 12,
                children: [
                  const HeroRadioIndicator(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PreviewLabel(label: name),
                        _PreviewDescription(description),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _ThemeSettingsForm extends StatefulWidget {
  const _ThemeSettingsForm();

  @override
  State<_ThemeSettingsForm> createState() => _ThemeSettingsFormState();
}

class _ThemeSettingsFormState extends State<_ThemeSettingsForm> {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  // Flutter measures from the caret. Match the visible field clearance in
  // the Native Themes keyboard-aware scroll view.
  static const _scrollPadding = EdgeInsets.fromLTRB(20, 20, 20, 67);
  String _email = '', _password = '';
  bool _emailInvalid = false, _passwordInvalid = false;

  void _validate() => setState(() {
    _emailInvalid = !_emailPattern.hasMatch(_email);
    _passwordInvalid = _password.length < 6;
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      HeroTextField(
        label: _previewText(context, 'Email'),
        requiredField: true,
        keyboardType: TextInputType.emailAddress,
        scrollPadding: _scrollPadding,
        placeholder: _previewText(context, 'Enter your email'),
        description: _previewText(
          context,
          "We'll never share your email with anyone else.",
        ),
        errorText: _emailInvalid
            ? _previewText(context, 'Please enter a valid email address')
            : null,
        onChanged: (value) {
          _email = value;
          if (_emailInvalid) setState(() => _emailInvalid = false);
        },
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 32),
        child: _PasswordPreview(
          labeled: true,
          label: 'New password',
          scrollPadding: _scrollPadding,
          description: 'Password must be at least 6 characters',
          errorText: _passwordInvalid
              ? 'Password must be at least 6 characters long'
              : null,
          onChanged: (value) {
            _password = value;
            if (_passwordInvalid) setState(() => _passwordInvalid = false);
          },
        ),
      ),
      HeroButton(
        onPressed: _validate,
        child: const _PreviewButtonText('Update'),
      ),
      const _PreviewDialogButton(
        'Delete Account',
        _DialogExample.deleteAccount,
        variant: HeroButtonVariant.dangerSoft,
      ),
    ],
  );
}
