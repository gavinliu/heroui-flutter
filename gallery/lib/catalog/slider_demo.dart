import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class SliderDemo extends StatefulWidget {
  const SliderDemo({super.key});

  @override
  State<SliderDemo> createState() => _SliderDemoState();
}

class _SliderDemoState extends State<SliderDemo> {
  double _volume = 45;
  RangeValues _temperature = const RangeValues(18.5, 23.5);

  static String _percent(double value) => '${value.toStringAsFixed(0)}%';
  static String _celsius(double value) => '${value.toStringAsFixed(1)} °C';

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HeroSlider(
            label: 'Volume',
            value: _volume,
            step: 5,
            formatValue: _percent,
            onChanged: (value) => setState(() => _volume = value),
          ),
          const SizedBox(height: 20),
          HeroRangeSlider(
            label: 'Comfort range',
            lowerSemanticLabel: 'Minimum comfort temperature',
            upperSemanticLabel: 'Maximum comfort temperature',
            values: _temperature,
            min: 16,
            max: 28,
            step: 0.5,
            formatValue: _celsius,
            onChanged: (values) => setState(() => _temperature = values),
          ),
          const SizedBox(height: 4),
          Text(
            'Drag either thumb, or focus it and use the arrow keys.',
            style: TextStyle(fontSize: 13, color: tokens.muted),
          ),
          const SizedBox(height: 20),
          const HeroSlider(
            label: 'Locked output',
            value: 70,
            formatValue: _percent,
            onChanged: null,
          ),
        ],
      ),
    );
  }
}
