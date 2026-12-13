part of '../main.dart';

final _searchVariants = <_UsageVariant>[
  (label: 'Basic search field', content: _BasicSearchField()),
  (
    label: 'Without search icon',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroSearchField(
            placeholder: _previewText(context, 'Search...'),
            searchIcon: null,
          ),
        ],
      ),
    ),
  ),
  (
    label: 'With label & description',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroSearchField(
            label: _previewText(context, 'Find products'),
            semanticLabel: _previewText(context, 'Find products'),
            description: _previewText(
              context,
              'Search by name, category, or SKU',
            ),
            placeholder: _previewText(context, 'Search...'),
          ),
        ],
      ),
    ),
  ),
  (label: 'With validation', content: _SearchValidation()),
  (
    label: 'Custom search icon',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroSearchField(
            label: _previewText(context, 'Search'),
            description: _previewText(
              context,
              'Uses a custom search emoji icon',
            ),
            placeholder: _previewText(context, 'Search...'),
            searchIcon: Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: Text('🔍', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    ),
  ),
  (
    label: 'Disabled',
    content: Builder(
      builder: (context) => _InputSampleColumn(
        children: [
          HeroSearchField(
            label: _previewText(context, 'Active search'),
            semanticLabel: _previewText(context, 'Active search'),
            placeholder: _previewText(context, 'Search...'),
            description: _previewText(context, 'Type to search'),
          ),
          HeroSearchField(
            label: _previewText(context, 'Disabled search'),
            semanticLabel: _previewText(context, 'Disabled search'),
            placeholder: _previewText(context, 'Search...'),
            initialValue: _previewText(context, 'Previous query'),
            showClearButton: false,
            description: _previewText(
              context,
              'Search is temporarily unavailable',
            ),
            enabled: false,
          ),
        ],
      ),
    ),
  ),
];

class _BasicSearchField extends StatefulWidget {
  const _BasicSearchField();

  @override
  State<_BasicSearchField> createState() => _BasicSearchFieldState();
}

class _BasicSearchFieldState extends State<_BasicSearchField> {
  String _query = '';

  @override
  Widget build(BuildContext context) => _InputSampleColumn(
    children: [
      HeroSearchField(
        value: _query,
        onChanged: (value) => setState(() => _query = value),
        placeholder: _previewText(context, 'Search...'),
      ),
    ],
  );
}

class _SearchValidation extends StatefulWidget {
  const _SearchValidation();

  @override
  State<_SearchValidation> createState() => _SearchValidationState();
}

class _SearchValidationState extends State<_SearchValidation> {
  bool _invalid = false;
  String _query = '';

  @override
  Widget build(BuildContext context) => _PreviewStateToggle(
    label: 'Simulate Error',
    description: 'Toggle validation error state',
    value: _invalid,
    onChanged: (value) => setState(() => _invalid = value),
    child: _PreviewStateField(
      child: _InputKeyboardShift(
        child: HeroSearchField(
          value: _query,
          onChanged: (value) => setState(() => _query = value),
          label: _previewText(context, 'Search users'),
          semanticLabel: _previewText(context, 'Search users'),
          placeholder: _previewText(context, 'Search...'),
          requiredField: true,
          description: _previewOptionalText(
            context,
            _invalid
                ? null
                : _previewText(
                    context,
                    'Enter at least 3 characters to search',
                  ),
          ),
          errorText: _previewOptionalText(
            context,
            _invalid
                ? _previewText(
                    context,
                    'No results found. Please try a different search term.',
                  )
                : null,
          ),
        ),
      ),
    ),
  );
}

const _linkVariants = <_UsageVariant>[
  (label: 'Terms & Privacy', content: _TermsAndPrivacy()),
  (
    label: 'Disabled state',
    content: _SampleRow(
      children: [
        HeroLinkButton(enabled: true, child: _PreviewButtonText('Enabled')),
        HeroLinkButton(enabled: false, child: _PreviewButtonText('Disabled')),
      ],
    ),
  ),
];

const _systemAlertChannel = OptionalMethodChannel(
  'dev.heroui.example/system_alert',
);

Future<bool> _showNativeSystemAlert(String title, {String? message}) async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return false;
  }
  return await _systemAlertChannel.invokeMethod<bool>('show', {
        'title': title,
        'message': ?message,
      }) ??
      false;
}

class _TermsAndPrivacy extends StatefulWidget {
  const _TermsAndPrivacy();

  @override
  State<_TermsAndPrivacy> createState() => _TermsAndPrivacyState();
}

class _TermsAndPrivacyState extends State<_TermsAndPrivacy> {
  bool _agreed = false;

  void _toggle() => setState(() => _agreed = !_agreed);

  Future<void> _showMessage(String title, String message) async {
    final heading = _previewText(context, title);
    final body = _previewText(context, message);
    if (await _showNativeSystemAlert(heading, message: body)) return;
    if (!mounted) return;
    await showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: Text(heading),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final copy = TextStyle(
      color: tokens.muted,
      fontSize: 14,
      height: 20 / 14,
      letterSpacing: 0,
    );
    final link = _previewPlatformLabelStyle(
      copy.copyWith(
        color: tokens.accentSoftForeground,
        fontWeight: FontWeight.w500,
      ),
    );
    final consent = _previewText(context, 'I agree to the ');
    final terms = _previewText(context, 'Terms of Service');
    final conjunction = _previewText(context, ' and ');
    final privacy = _previewText(context, 'Privacy Policy');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 24,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: _toggle,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: HeroCheckbox(
                      semanticLabel: '$consent$terms$conjunction$privacy',
                      value: _agreed,
                      compact: true,
                      onChanged: (_) => _toggle(),
                    ),
                  ),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ExcludeSemantics(child: Text(consent, style: copy)),
                        HeroLinkButton(
                          size: HeroSize.small,
                          onPressed: () =>
                              _showMessage('Terms', 'Navigate to Terms'),
                          child: Text(terms, style: link),
                        ),
                        ExcludeSemantics(child: Text(conjunction, style: copy)),
                        HeroLinkButton(
                          size: HeroSize.small,
                          onPressed: () => _showMessage(
                            'Privacy',
                            'Navigate to Privacy Policy',
                          ),
                          child: Text(privacy, style: link),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            HeroButton(
              onPressed: _agreed ? _sampleAction : null,
              child: const _PreviewButtonText('Sign up'),
            ),
          ],
        ),
      ),
    );
  }
}
