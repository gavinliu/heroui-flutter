import 'package:flutter/material.dart';

import 'theme.dart';

class HeroLabel extends StatelessWidget {
  const HeroLabel({
    super.key,
    required this.label,
    this.requiredField = false,
    this.invalid = false,
    this.enabled = true,
  });

  final String label;
  final bool requiredField, invalid, enabled;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    return Text.rich(
      TextSpan(
        text: label,
        children: [
          if (requiredField)
            TextSpan(
              text: ' *',
              style: TextStyle(color: enabled ? t.danger : t.muted),
            ),
        ],
      ),
      style: TextStyle(
        color: !enabled
            ? t.muted
            : invalid
            ? t.danger
            : t.foreground,
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class HeroDescription extends StatelessWidget {
  const HeroDescription(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(color: HeroTheme.of(context).muted, fontSize: 14),
  );
}

class HeroFieldError extends StatelessWidget {
  const HeroFieldError(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      style: TextStyle(color: HeroTheme.of(context).danger, fontSize: 14),
    ),
  );
}
