import 'package:flutter/material.dart';

import 'checkbox.dart' show HeroBooleanControl, heroBooleanFieldShadow;
import 'theme.dart';

/// A controlled on/off switch. A null [onChanged] disables the control.
class HeroSwitch extends StatelessWidget {
  const HeroSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.focusNode,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => HeroBooleanControl(
    value: value,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    toggle: true,
    child: HeroSwitchIndicator(value: value, enabled: onChanged != null),
  );
}

/// A non-interactive switch appearance for composing larger controls.
class HeroSwitchIndicator extends StatelessWidget {
  const HeroSwitchIndicator({
    super.key,
    required this.value,
    this.enabled = true,
  });

  final bool value, enabled;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : const Duration(milliseconds: 175);
    final radius = BorderRadius.circular(999);
    return ExcludeSemantics(
      child: Opacity(
        opacity: enabled ? 1 : .5,
        child: AnimatedContainer(
          duration: duration,
          width: 48,
          height: 24,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: value ? t.accent : t.neutral,
            borderRadius: radius,
          ),
          child: AnimatedAlign(
            duration: duration,
            curve: Curves.easeInOut,
            alignment: value
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: AnimatedContainer(
              duration: duration,
              width: 28,
              height: 20,
              decoration: BoxDecoration(
                color: value ? t.accentForeground : Colors.white,
                borderRadius: radius,
                boxShadow: heroBooleanFieldShadow(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
