import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class AlertDemo extends StatelessWidget {
  const AlertDemo({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      HeroAlert(
        title: 'Update available',
        description: 'Refresh the gallery to see the latest components.',
      ),
      HeroAlert(
        status: HeroAlertStatus.success,
        title: 'Profile saved',
        description: 'Your changes are now available on all your devices.',
      ),
      HeroAlert(
        status: HeroAlertStatus.warning,
        title: 'Scheduled maintenance',
        description: 'Sync will be unavailable from 2 to 3 a.m.',
      ),
      HeroAlert(
        status: HeroAlertStatus.error,
        title: 'Unable to connect',
        description: 'Check your connection and try again.',
      ),
    ],
  );
}
