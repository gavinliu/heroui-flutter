import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class HeroControlFieldDemo extends StatefulWidget {
  const HeroControlFieldDemo({super.key});

  @override
  State<HeroControlFieldDemo> createState() => _HeroControlFieldDemoState();
}

class _HeroControlFieldDemoState extends State<HeroControlFieldDemo> {
  bool _notifications = true;
  bool _terms = false;
  bool _address = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HeroControlField(
        label: 'Account notifications',
        description: 'Get an alert when there is activity on your account.',
        value: _notifications,
        onChanged: (value) => setState(() => _notifications = value),
      ),
      HeroControlField(
        label: 'Accept the terms',
        description: 'Confirm that you have read the terms of service.',
        errorText: 'Acceptance is required to continue.',
        requiredField: true,
        invalid: !_terms,
        value: _terms,
        indicator: HeroControlFieldIndicatorKind.checkbox,
        onChanged: (value) => setState(() => _terms = value),
      ),
      HeroControlField(
        label: 'Use my saved address',
        description: 'Select the address already on your account.',
        value: _address,
        indicator: HeroControlFieldIndicatorKind.radio,
        onChanged: (value) => setState(() => _address = value),
      ),
      const HeroControlField(
        label: 'Security alerts',
        description: 'Always on for this account.',
        value: true,
        onChanged: null,
      ),
    ],
  );
}
