import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class AccordionDemo extends StatefulWidget {
  const AccordionDemo({super.key});

  @override
  State<AccordionDemo> createState() => _AccordionDemoState();
}

class _AccordionDemoState extends State<AccordionDemo> {
  Set<String> _single = {'sync'};
  Set<String> _multiple = {'sync', 'downloads'};

  static const _items = [
    HeroAccordionItem(
      value: 'sync',
      title: Text('Sync across devices'),
      content: Text('Pick up where you left off on another device.'),
    ),
    HeroAccordionItem(
      value: 'downloads',
      title: Text('Offline downloads'),
      content: Text('Saved lessons work without an internet connection.'),
    ),
    HeroAccordionItem(
      value: 'sharing',
      title: Text('Family sharing (unavailable)'),
      content: Text('Share your subscription with family members.'),
      disabled: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final labelStyle = TextStyle(color: t.muted, fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Single open · Default', style: labelStyle),
        const SizedBox(height: 8),
        HeroAccordion<String>(
          items: _items,
          expandedValues: _single,
          onChanged: (value) => setState(() => _single = value),
        ),
        const SizedBox(height: 24),
        Text('Multiple open · Surface', style: labelStyle),
        const SizedBox(height: 8),
        HeroAccordion<String>(
          items: _items,
          expandedValues: _multiple,
          onChanged: (value) => setState(() => _multiple = value),
          selectionMode: HeroAccordionSelectionMode.multiple,
          variant: HeroAccordionVariant.surface,
        ),
      ],
    );
  }
}
