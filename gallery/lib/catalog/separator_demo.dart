import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class SeparatorDemo extends StatelessWidget {
  const SeparatorDemo({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Thin · default', style: TextStyle(color: tokens.muted)),
              const SizedBox(height: 10),
              const HeroSeparator(),
              const SizedBox(height: 20),
              Text('Thick · 6 px', style: TextStyle(color: tokens.muted)),
              const SizedBox(height: 10),
              const HeroSeparator(variant: HeroSeparatorVariant.thick),
              const SizedBox(height: 20),
              Text('Vertical · 3 px', style: TextStyle(color: tokens.muted)),
              const SizedBox(height: 10),
              const SizedBox(
                height: 36,
                child: Row(
                  children: [
                    HeroSeparator(orientation: Axis.vertical, thickness: 3),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HeroSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Account',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Profile and contact information',
                style: TextStyle(color: tokens.muted),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: HeroSeparator(),
              ),
              const Text(
                'Notifications',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Email and device preferences',
                style: TextStyle(color: tokens.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
