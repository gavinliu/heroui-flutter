import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class ToastDemo extends StatelessWidget {
  const ToastDemo({super.key});

  @override
  Widget build(BuildContext context) {
    final toast = HeroToastHost.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            HeroButton(
              key: const ValueKey('catalog-toast-neutral'),
              variant: HeroButtonVariant.secondary,
              onPressed: () => toast.show('Changes saved'),
              child: const Text('Simple toast'),
            ),
            HeroButton(
              key: const ValueKey('catalog-toast-success'),
              variant: HeroButtonVariant.secondary,
              onPressed: () => toast.show(
                'Draft published',
                description: 'People with the link can now read it.',
                variant: HeroToastVariant.success,
              ),
              child: const Text('Success toast'),
            ),
            HeroButton(
              key: const ValueKey('catalog-toast-warning'),
              variant: HeroButtonVariant.secondary,
              onPressed: () => toast.show(
                'Connection interrupted',
                description: 'This message stays until you dismiss it.',
                variant: HeroToastVariant.warning,
                duration: null,
              ),
              child: const Text('Persistent toast'),
            ),
            HeroButton(
              key: const ValueKey('catalog-toast-action'),
              variant: HeroButtonVariant.secondary,
              onPressed: () => toast.show(
                'Draft moved to trash',
                variant: HeroToastVariant.danger,
                duration: null,
                actionLabel: 'Undo',
                onAction: () => toast.show(
                  'Draft restored',
                  variant: HeroToastVariant.success,
                ),
              ),
              child: const Text('Toast with Undo'),
            ),
            HeroButton(
              key: const ValueKey('catalog-toast-burst'),
              variant: HeroButtonVariant.secondary,
              onPressed: () {
                for (var i = 1; i <= 5; i++) {
                  toast.show(
                    'Upload $i of 5 complete',
                    variant: HeroToastVariant.accent,
                    duration: const Duration(seconds: 3),
                  );
                }
              },
              child: const Text('Queue 5 toasts'),
            ),
            HeroButton(
              key: const ValueKey('catalog-toast-clear'),
              variant: HeroButtonVariant.ghost,
              onPressed: toast.dismissAll,
              child: const Text('Clear all'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Up to three appear at once. On touch screens, swipe one sideways or '
          'tap its close button. A mouse hover pauses the timeout.',
        ),
      ],
    );
  }
}
