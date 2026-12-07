// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'theme.dart';

class HeroFieldLabel extends StatelessWidget {
  const HeroFieldLabel({
    super.key,
    required this.label,
    required this.color,
    required this.requiredField,
  });

  final String label;
  final Color color;
  final bool requiredField;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text.rich(
      TextSpan(
        text: label,
        children: [
          if (requiredField)
            TextSpan(
              text: ' *',
              style: TextStyle(color: HeroTheme.of(context).danger),
            ),
        ],
      ),
      style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w500),
    ),
  );
}
