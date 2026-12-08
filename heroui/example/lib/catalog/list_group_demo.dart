import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class ListGroupDemo extends StatefulWidget {
  const ListGroupDemo({super.key});

  @override
  State<ListGroupDemo> createState() => _ListGroupDemoState();
}

class _ListGroupDemoState extends State<ListGroupDemo> {
  String? _lastAction;

  void _activate(String action) => setState(() => _lastAction = action);

  @override
  Widget build(BuildContext context) {
    final colors = HeroTheme.of(context);
    const divider = Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: HeroSeparator(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Account'),
        const SizedBox(height: 8),
        HeroListGroup(
          children: [
            HeroListGroupItem(
              leading: const Icon(Icons.person_outline),
              title: const Text('Personal information'),
              description: const Text('Name, email and phone number'),
              trailing: const HeroListGroupChevron(),
              onPressed: () => _activate('Personal information'),
            ),
            divider,
            HeroListGroupItem(
              leading: const Icon(Icons.credit_card_outlined),
              title: const Text('Payment methods'),
              description: const Text('Visa ending in 4829'),
              trailing: const HeroListGroupChevron(),
              onPressed: () => _activate('Payment methods'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Preferences · Secondary surface'),
        const SizedBox(height: 8),
        HeroListGroup(
          variant: HeroSurfaceVariant.secondary,
          children: [
            HeroListGroupItem(
              leading: const Icon(Icons.notifications_outlined),
              title: const Text('Notifications'),
              description: const Text('Alerts, sounds and badges'),
              trailing: Text('7', style: TextStyle(color: colors.muted)),
              onPressed: () => _activate('Notifications'),
            ),
            divider,
            const HeroListGroupItem(
              leading: Icon(Icons.download_outlined),
              title: Text('Offline access'),
              description: Text('Unavailable on this plan'),
              trailing: HeroListGroupChevron(),
              isDisabled: true,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(
            _lastAction == null
                ? 'Choose an available row.'
                : 'Opened: $_lastAction',
            style: TextStyle(color: colors.muted),
          ),
        ),
      ],
    );
  }
}
