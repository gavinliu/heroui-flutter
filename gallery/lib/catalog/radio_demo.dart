import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

enum _Delivery { standard, express, pickup }

class HeroRadioDemo extends StatefulWidget {
  const HeroRadioDemo({super.key});

  @override
  State<HeroRadioDemo> createState() => _HeroRadioDemoState();
}

class _HeroRadioDemoState extends State<HeroRadioDemo> {
  var _delivery = _Delivery.standard;
  var _standaloneSelected = false;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeroRadioGroup<_Delivery>(
          value: _delivery,
          semanticLabel: 'Delivery speed',
          onChanged: (value) => setState(() => _delivery = value),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (value, title, subtitle) in const [
                (_Delivery.standard, 'Standard', '3–5 business days'),
                (_Delivery.express, 'Express', '1–2 business days'),
                (_Delivery.pickup, 'Store pickup', 'Currently unavailable'),
              ])
                HeroRadio<_Delivery>(
                  value: value,
                  enabled: value != _Delivery.pickup,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title),
                              Text(
                                subtitle,
                                style: TextStyle(color: tokens.muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        const HeroRadioIndicator(),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HeroRadio<Object>.standalone(
          selected: _standaloneSelected,
          onSelected: () => setState(() => _standaloneSelected = true),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 12),
              HeroRadioIndicator(),
              SizedBox(width: 12),
              Flexible(child: Text('Use the default address')),
              SizedBox(width: 12),
            ],
          ),
        ),
      ],
    );
  }
}
