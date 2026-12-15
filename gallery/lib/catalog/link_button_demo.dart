import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class HeroLinkButtonDemo extends StatelessWidget {
  const HeroLinkButtonDemo({super.key});

  void _openGuide(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Getting started')),
          body: const Center(
            child: Text('The app opened this page from the LinkButton.'),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('New to HeroUI?', style: TextStyle(color: tokens.muted)),
            HeroLinkButton(
              onPressed: () => _openGuide(context),
              child: const Text('Open the guide'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const HeroLinkButton(
          size: HeroSize.small,
          child: Text('Release notes unavailable'),
        ),
        const SizedBox(height: 16),
        HeroTheme(
          mode: ThemeMode.dark,
          child: Builder(
            builder: (context) {
              final local = HeroTheme.of(context);
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: local.surface,
                  borderRadius: BorderRadius.circular(local.controlRadius),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Scoped dark theme',
                        style: TextStyle(color: local.muted),
                      ),
                      const SizedBox(height: 8),
                      HeroLinkButton(
                        size: HeroSize.large,
                        onPressed: () => _openGuide(context),
                        child: const Text('Read the guide'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
