import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class CheckboxDemo extends StatefulWidget {
  const CheckboxDemo({super.key});

  @override
  State<CheckboxDemo> createState() => _CheckboxDemoState();
}

class _CheckboxDemoState extends State<CheckboxDemo> {
  bool _primary = false;
  bool _secondary = false;
  bool _consent = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _BooleanExample(
        label: 'Email a copy',
        state: _primary ? 'Primary · Checked' : 'Primary · Unchecked',
        control: HeroCheckbox(
          semanticLabel: 'Email a copy',
          value: _primary,
          onChanged: (value) => setState(() => _primary = value),
        ),
      ),
      _BooleanExample(
        label: 'Attach summary',
        state: _secondary ? 'Secondary · Checked' : 'Secondary · Unchecked',
        control: HeroCheckbox(
          semanticLabel: 'Attach summary',
          variant: HeroCheckboxVariant.secondary,
          value: _secondary,
          onChanged: (value) => setState(() => _secondary = value),
        ),
      ),
      _BooleanExample(
        label: 'Accept terms',
        state: _consent ? 'Accepted' : 'Required before continuing',
        invalid: !_consent,
        control: HeroCheckbox(
          semanticLabel: 'Accept terms',
          value: _consent,
          invalid: !_consent,
          onChanged: (value) => setState(() => _consent = value),
        ),
      ),
      const _BooleanExample(
        label: 'Organization policy',
        state: 'Disabled · Checked',
        control: HeroCheckbox(
          semanticLabel: 'Organization policy',
          value: true,
          onChanged: null,
        ),
      ),
    ],
  );
}

class SwitchDemo extends StatefulWidget {
  const SwitchDemo({super.key});

  @override
  State<SwitchDemo> createState() => _SwitchDemoState();
}

class _SwitchDemoState extends State<SwitchDemo> {
  bool _sync = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _BooleanExample(
        label: 'Sync drafts',
        state: _sync ? 'On' : 'Off',
        control: HeroSwitch(
          semanticLabel: 'Sync drafts',
          value: _sync,
          onChanged: (value) => setState(() => _sync = value),
        ),
      ),
      const _BooleanExample(
        label: 'Sync over cellular',
        state: 'Disabled · Off',
        control: HeroSwitch(
          semanticLabel: 'Sync over cellular',
          value: false,
          onChanged: null,
        ),
      ),
      const _BooleanExample(
        label: 'Require encrypted transport',
        state: 'Disabled · On',
        control: HeroSwitch(
          semanticLabel: 'Require encrypted transport',
          value: true,
          onChanged: null,
        ),
      ),
    ],
  );
}

class _BooleanExample extends StatelessWidget {
  const _BooleanExample({
    required this.label,
    required this.state,
    required this.control,
    this.invalid = false,
  });

  final String label, state;
  final Widget control;
  final bool invalid;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          control,
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    label,
                    style: TextStyle(color: tokens.foreground),
                  ),
                ),
                Text(
                  state,
                  style: TextStyle(
                    color: invalid ? tokens.danger : tokens.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
