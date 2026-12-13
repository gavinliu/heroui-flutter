import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

/// The same detail panel in either an anchored route or the shared sheet.
class PopoverDemo extends StatelessWidget {
  const PopoverDemo({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Open the edge example, then resize the window or open the keyboard. '
        'It stays anchored and can flip to the opposite side.',
        style: TextStyle(color: HeroTheme.of(context).muted),
      ),
      const SizedBox(height: 12),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: HeroPopover(
          presentation: HeroPopoverPresentation.sheet,
          detents: const [.5, .9],
          semanticLabel: 'Workspace notes',
          triggerBuilder: (_, open, focus) => HeroButton(
            key: const ValueKey('catalog-popover-sheet-open'),
            focusNode: focus,
            onPressed: open,
            child: const Text('Open as sheet'),
          ),
          builder: _details,
        ),
      ),
      const SizedBox(height: 20),
      HeroSurface(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Viewport edge',
                style: TextStyle(color: HeroTheme.of(context).muted),
              ),
              const SizedBox(height: 124),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: HeroPopover(
                  semanticLabel: 'Workspace notes',
                  alignment: HeroPopoverAlignment.start,
                  flipOnCollision: true,
                  triggerBuilder: (_, open, focus) => HeroButton(
                    key: const ValueKey('catalog-popover-anchored-open'),
                    focusNode: focus,
                    onPressed: open,
                    child: const Text('Open near edge'),
                  ),
                  builder: _details,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  static Widget _details(BuildContext context, ScrollController? controller) =>
      SizedBox(
        width: 320,
        child: SingleChildScrollView(
          controller: controller,
          primary: false,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: const Text(
                        'Workspace notes',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  HeroCloseButton(
                    onPressed: () {
                      if (ModalRoute.of(context)?.isCurrent == true) {
                        Navigator.pop(context);
                      }
                    },
                  ),
                ],
              ),
              const HeroDescription('This draft stays put as the panel moves.'),
              const SizedBox(height: 12),
              const HeroInput(placeholder: 'Write a note'),
            ],
          ),
        ),
      );
}
