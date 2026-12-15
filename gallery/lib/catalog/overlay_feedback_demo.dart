import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

/// Exercises the public editor and notification host inside both modal routes.
class OverlayFeedbackDemo extends StatefulWidget {
  const OverlayFeedbackDemo({super.key});

  @override
  State<OverlayFeedbackDemo> createState() => _OverlayFeedbackDemoState();
}

class _OverlayFeedbackDemoState extends State<OverlayFeedbackDemo> {
  final _sheetTrigger = FocusNode();

  @override
  void dispose() {
    _sheetTrigger.dispose();
    super.dispose();
  }

  void _verified(BuildContext context) {
    final notifications = HeroToastHost.of(context);
    notifications.show(
      'Verification code accepted',
      description: 'The editor remains active while this notice is shown.',
      variant: HeroToastVariant.success,
      duration: null,
      dismissLabel: 'Dismiss verification notification',
      actionLabel: 'Acknowledge',
      onAction: () => notifications.show(
        'Verification acknowledged',
        duration: null,
        dismissLabel: 'Dismiss acknowledgement',
      ),
    );
  }

  Widget _editor(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HeroDescription('Type or paste six digits. Try 123-456.'),
        const SizedBox(height: 12),
        HeroInputOtp(
          key: const ValueKey('verification-code-editor'),
          separatorAfter: 3,
          characterSet: HeroInputOtpCharacterSet.digits,
          onComplete: (_) => _verified(context),
        ),
      ],
    ),
  );

  Future<void> _sheet(BuildContext context) async {
    await HeroBottomSheet.show<void>(
      context,
      semanticLabel: 'Verify in sheet',
      returnFocus: _sheetTrigger,
      header: const Padding(
        padding: EdgeInsets.all(16),
        child: HeroLabel(label: 'Verify in sheet'),
      ),
      builder: (context, controller) => SingleChildScrollView(
        controller: controller,
        child: _editor(context),
      ),
      footer: Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: HeroButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close verification sheet'),
          ),
        ),
      ),
    );
  }

  Future<void> _dialog(BuildContext context) => HeroDialog.show<void>(
    context,
    title: const Text('Verify in dialog'),
    body: Builder(builder: _editor),
    closeLabel: 'Close verification dialog',
  );

  @override
  Widget build(BuildContext context) => HeroSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HeroLabel(label: 'Code entry in overlays'),
        const HeroDescription(
          'Keyboard: Alt+Shift+F8 runs the first visible notification action; '
          'Alt+Shift+F9 dismisses the first closable notification.',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            HeroButton(
              focusNode: _sheetTrigger,
              onPressed: () => _sheet(context),
              child: const Text('Open verification sheet'),
            ),
            HeroButton(
              variant: HeroButtonVariant.secondary,
              onPressed: () => _dialog(context),
              child: const Text('Open verification dialog'),
            ),
          ],
        ),
      ],
    ),
  );
}
