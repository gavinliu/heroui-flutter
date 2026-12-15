part of '../main.dart';

const _updateTitle = 'Update available';
const _updateDescription =
    'A new version of the application is available. Please refresh to get the latest features and bug fixes.';
const _connectionTitle = 'Unable to connect to server';
const _connectionDescription =
    'Unable to connect to the server. Check your internet connection and try again.';

final _alertVariants = <_UsageVariant>[
  (
    label: 'Default & Accent',
    content: Builder(
      builder: (context) => _SampleColumn(
        spacing: 16,
        children: [
          HeroAlert(
            titleStyle: _previewPlatformLabelStyle(),
            descriptionStyle: _previewPlatformLabelStyle(),
            textScaler: _previewTextScaler(context, 1.4),
            status: HeroAlertStatus.neutral,
            title: _previewText(context, 'New features available'),
            description: _previewText(
              context,
              'Check out our latest updates including dark mode support and improved accessibility features.',
            ),
          ),
          HeroAlert(
            titleStyle: _previewPlatformLabelStyle(),
            descriptionStyle: _previewPlatformLabelStyle(),
            textScaler: _previewTextScaler(context, 1.4),
            title: _previewText(context, _updateTitle),
            description: _previewText(context, _updateDescription),
          ),
        ],
      ),
    ),
  ),
  (
    label: 'Success, Warning, Danger',
    content: Builder(
      builder: (context) => _SampleColumn(
        spacing: 16,
        children: [
          HeroAlert(
            titleStyle: _previewPlatformLabelStyle(),
            descriptionStyle: _previewPlatformLabelStyle(),
            textScaler: _previewTextScaler(context, 1),
            status: HeroAlertStatus.success,
            title: _previewText(context, 'Success'),
            description: _previewText(
              context,
              'Your profile information has been updated. Review the changes in your account settings.',
            ),
          ),
          HeroAlert(
            titleStyle: _previewPlatformLabelStyle(),
            descriptionStyle: _previewPlatformLabelStyle(),
            textScaler: _previewTextScaler(context, 1),
            status: HeroAlertStatus.warning,
            title: _previewText(context, 'Scheduled maintenance'),
            description: _previewText(
              context,
              'Our services will be unavailable on Sunday, March 15th from 2:00 AM to 6:00 AM UTC for scheduled maintenance.',
            ),
          ),
          HeroAlert(
            titleStyle: _previewPlatformLabelStyle(),
            descriptionStyle: _previewPlatformLabelStyle(),
            textScaler: _previewTextScaler(context, 1),
            status: HeroAlertStatus.error,
            title: _previewText(context, _connectionTitle),
            description: _previewText(context, _connectionDescription),
          ),
        ],
      ),
    ),
  ),
  (label: 'With buttons', content: _AlertActions()),
  (
    label: 'With custom indicator',
    content: Builder(
      builder: (context) => _SampleColumn(
        children: [
          HeroAlert(
            titleStyle: _previewPlatformLabelStyle(),
            descriptionStyle: _previewPlatformLabelStyle(),
            textScaler: _previewTextScaler(context, 2),
            title: _previewText(context, 'Processing your request'),
            description: _previewText(
              context,
              'Please wait while we sync your data. This may take a few moments.',
            ),
            indicatorTopPadding: 1,
            indicator: const HeroSpinner(dimension: 20, semanticLabel: null),
          ),
        ],
      ),
    ),
  ),
];

class _AlertActions extends StatelessWidget {
  const _AlertActions();

  @override
  Widget build(BuildContext context) => _SampleColumn(
    spacing: 16,
    children: [
      HeroAlert(
        titleStyle: _previewPlatformLabelStyle(),
        descriptionStyle: _previewPlatformLabelStyle(),
        textScaler: _previewTextScaler(context, 1),
        title: _previewText(context, _updateTitle),
        description: _previewText(context, _updateDescription),
        trailing: _withMaxFontSizeMultiplier(
          context,
          2,
          HeroButton(
            size: HeroSize.small,
            onPressed: _sampleAction,
            child: _PreviewButtonText('Refresh'),
          ),
        ),
      ),
      HeroAlert(
        titleStyle: _previewPlatformLabelStyle(),
        descriptionStyle: _previewPlatformLabelStyle(),
        textScaler: _previewTextScaler(context, 1),
        status: HeroAlertStatus.error,
        title: _previewText(context, _connectionTitle),
        description: _previewOptionalText(context, _connectionDescription),
        trailing: _withMaxFontSizeMultiplier(
          context,
          2,
          HeroButton(
            variant: HeroButtonVariant.danger,
            size: HeroSize.small,
            onPressed: _sampleAction,
            child: _PreviewButtonText('Retry'),
          ),
        ),
      ),
      HeroAlert(
        titleStyle: _previewPlatformLabelStyle(),
        descriptionStyle: _previewPlatformLabelStyle(),
        textScaler: _previewTextScaler(context, 1),
        status: HeroAlertStatus.success,
        title: _previewText(context, 'Profile updated successfully'),
        centered: true,
        trailing: HeroCloseButton(onPressed: _sampleAction),
      ),
    ],
  );
}
