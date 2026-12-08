import 'package:flutter/material.dart';

import 'pressable_feedback.dart';
import 'theme.dart';

class HeroCloseButton extends StatelessWidget {
  const HeroCloseButton({
    super.key,
    this.onPressed,
    this.semanticLabel = 'Close',
    this.focusNode,
  });

  final VoidCallback? onPressed;
  final String semanticLabel;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: semanticLabel,
    excludeFromSemantics: true,
    child: HeroPressableFeedback(
      semanticLabel: semanticLabel,
      onPressed: onPressed,
      focusNode: focusNode,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.square(32)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          final t = HeroTheme.of(context);
          return states.contains(WidgetState.disabled) ? t.muted : t.foreground;
        }),
      ),
      child: const Icon(Icons.close, size: 16),
    ),
  );
}
