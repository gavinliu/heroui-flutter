part of '../main.dart';

const _tabVariants = <_UsageVariant>[
  (
    label: 'Primary variant',
    content: _SettingsTabs(variant: HeroTabsVariant.primary),
  ),
  (
    label: 'Secondary variant',
    content: _SettingsTabs(variant: HeroTabsVariant.secondary),
  ),
];

class _SettingsTabs extends StatefulWidget {
  const _SettingsTabs({required this.variant});

  final HeroTabsVariant variant;

  @override
  State<_SettingsTabs> createState() => _SettingsTabsState();
}

class _SettingsTabsState extends State<_SettingsTabs>
    with AutomaticKeepAliveClientMixin<_SettingsTabs> {
  int _active = 0;
  String _theme = 'Auto';
  String _fontSize = 'Medium';
  bool _sidebar = true;
  bool _statusBar = false;
  final _notifications = [true, true, false, false];
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _homepage = TextEditingController(text: 'heroui.com');
  String? _nameError, _usernameError;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _homepage.dispose();
    super.dispose();
  }

  void _validate() {
    final username = _username.text;
    setState(() {
      _nameError = _name.text.trim().isEmpty ? 'Name is required' : null;
      _usernameError = username.trim().isEmpty
          ? 'Username is required'
          : RegExp(r'^[a-zA-Z0-9_]{3,20}$').hasMatch(username)
          ? null
          : 'Username must be 3-20 characters (letters, numbers, underscore only)';
    });
  }

  Widget _frame(BuildContext context, Widget content) {
    final tokens = HeroTheme.of(context);
    final border = widget.variant == HeroTabsVariant.secondary;
    const corners = BorderRadius.all(Radius.circular(16));
    final side = BorderSide(color: tokens.foreground.withValues(alpha: .1));
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final borderInset = border ? side.width : 0.0;
    return DecoratedBox(
      decoration: border
          ? ShapeDecoration(
              shape: ios
                  ? RoundedSuperellipseBorder(borderRadius: corners, side: side)
                  : RoundedRectangleBorder(borderRadius: corners, side: side),
            )
          : const BoxDecoration(),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: border ? 20 + borderInset : 8,
          vertical: 24 + borderInset,
        ),
        child: SizedBox(width: double.infinity, child: content),
      ),
    );
  }

  Widget _panel(List<Widget> children, {double maxFontSizeMultiplier = 1.4}) =>
      _withMaxFontSizeMultiplier(
        context,
        maxFontSizeMultiplier,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 24,
          children: children,
        ),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final profileLabelScaler = _previewTextScaler(context, 1.4);
    final profileValidationScaler = _previewTextScaler(context, 2);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: HeroTabs<int>(
        variant: widget.variant,
        tabHeight: 36,
        panelGap: widget.variant == HeroTabsVariant.primary ? 6 : 0,
        listInset: widget.variant == HeroTabsVariant.secondary
            ? const EdgeInsets.symmetric(horizontal: 16)
            : EdgeInsets.zero,
        showDivider: false,
        panelBuilder: _frame,
        value: _active,
        onChanged: (value) => setState(() => _active = value),
        items: [
          HeroTab(
            value: 0,
            label: _previewText(context, 'General'),
            panel: _panel([
              _TabHomepage(controller: _homepage),
              HeroControlField(
                label: _previewText(context, 'Show sidebar'),
                description: _previewText(
                  context,
                  'Display the sidebar navigation panel',
                ),
                indicatorAtStart: true,
                padding: EdgeInsets.zero,
                minimumHeight: 0,
                indicator: HeroControlFieldIndicatorKind.checkbox,
                value: _sidebar,
                onChanged: (value) => setState(() => _sidebar = value),
              ),
              HeroControlField(
                label: _previewText(context, 'Show status bar'),
                description: _previewText(
                  context,
                  'Display the status bar at the bottom',
                ),
                indicatorAtStart: true,
                padding: EdgeInsets.zero,
                minimumHeight: 0,
                indicator: HeroControlFieldIndicatorKind.checkbox,
                value: _statusBar,
                onChanged: (value) => setState(() => _statusBar = value),
              ),
            ]),
          ),
          HeroTab(
            value: 1,
            label: _previewText(context, 'Appearance'),
            panel: _panel([
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: _TabRadioOptions(
                  title: 'Theme',
                  description: 'Select your preferred color theme',
                  options: const ['Auto', 'Light', 'Dark'],
                  value: _theme,
                  change: (value) => setState(() => _theme = value),
                ),
              ),
              _TabRadioOptions(
                title: 'Font Size',
                description: 'Adjust the text size throughout the app',
                options: const ['Small', 'Medium', 'Large'],
                value: _fontSize,
                change: (value) => setState(() => _fontSize = value),
              ),
            ]),
          ),
          HeroTab(
            value: 2,
            label: _previewText(context, 'Notifications'),
            panel: _panel([
              for (final (index, (title, description)) in const [
                (
                  'Account activity',
                  'Notifications about your account activity',
                ),
                ('Mentions', 'When someone mentions you in a comment'),
                ('Direct messages', 'Notifications for new direct messages'),
                (
                  'Marketing email',
                  'Receive emails about new features and updates',
                ),
              ].indexed)
                HeroControlField(
                  label: _previewText(context, title),
                  description: _previewOptionalText(context, description),
                  indicatorAtStart: true,
                  padding: EdgeInsets.zero,
                  minimumHeight: 0,
                  indicator: HeroControlFieldIndicatorKind.checkbox,
                  value: _notifications[index],
                  onChanged: (value) =>
                      setState(() => _notifications[index] = value),
                ),
            ]),
          ),
          HeroTab(
            value: 3,
            label: _previewText(context, 'Profile'),
            panel: _panel([
              HeroTextField(
                label: _previewText(context, 'Name'),
                controller: _name,
                requiredField: true,
                placeholder: _previewText(context, 'Enter your full name'),
                textCapitalization: TextCapitalization.sentences,
                labelAndCaptionTextScaler: profileLabelScaler,
                asteriskTextScaler: profileValidationScaler,
                errorTextScaler: profileValidationScaler,
                errorText: _previewOptionalText(context, _nameError),
                onChanged: (_) {
                  if (_nameError != null) setState(() => _nameError = null);
                },
              ),
              HeroTextField(
                label: _previewText(context, 'Username'),
                controller: _username,
                requiredField: true,
                placeholder: _previewText(context, 'Enter username'),
                labelAndCaptionTextScaler: profileLabelScaler,
                asteriskTextScaler: profileValidationScaler,
                errorTextScaler: profileValidationScaler,
                animateDescriptionOnMount: true,
                description: _usernameError == null
                    ? _previewText(
                        context,
                        '3-20 characters, letters, numbers only',
                      )
                    : null,
                errorText: _previewOptionalText(context, _usernameError),
                onChanged: (_) {
                  if (_usernameError != null) {
                    setState(() => _usernameError = null);
                  }
                },
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: HeroButton(
                  size: HeroSize.small,
                  variant: HeroButtonVariant.secondary,
                  onPressed: _validate,
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.4,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: _PreviewText(
                        'Update profile',
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ], maxFontSizeMultiplier: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _TabHomepage extends StatelessWidget {
  const _TabHomepage({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final fieldTokens = tokens.copyWith(
      fieldBorder: dark
          ? Colors.transparent
          : tokens.border.withValues(alpha: .65),
    );
    return HeroTheme(
      light: fieldTokens,
      dark: fieldTokens,
      child: HeroTextField(
        label: _previewText(context, 'Homepage'),
        controller: controller,
        onChanged: (_) {
          controller.value = const TextEditingValue(
            text: 'heroui.com',
            selection: TextSelection.collapsed(offset: 10),
          );
        },
      ),
    );
  }
}

class _TabRadioOptions extends StatelessWidget {
  const _TabRadioOptions({
    required this.title,
    required this.description,
    required this.options,
    required this.value,
    required this.change,
  });

  final String title, description, value;
  final List<String> options;
  final ValueChanged<String> change;

  @override
  Widget build(BuildContext context) => HeroRadioGroup(
    value: value,
    onChanged: change,
    semanticLabel: _previewOptionalText(context, title),
    child: Column(
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PreviewLabel(label: title),
              _PreviewDescription(description),
            ],
          ),
        ),
        for (final option in options)
          HeroRadio<String>(
            value: option,
            compact: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                const HeroRadioIndicator(),
                _PreviewLabel(label: option),
              ],
            ),
          ),
      ],
    ),
  );
}
