import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'checkbox.dart';
import 'field_parts.dart';
import 'radio.dart';
import 'switch.dart';
import 'theme.dart';

/// The visual indicator and accessibility state of a [HeroControlField].
enum HeroControlFieldIndicatorKind { checkbox, switchControl, radio }

/// A controlled choice row with a single activation and accessibility target.
///
/// Both the copy and the indicator request a value change through [onChanged].
/// Pass null for [onChanged] to disable the whole row. A radio here follows
/// the standalone Native ControlField behavior: it toggles independently, not
/// as a member of a [HeroRadioGroup].
class HeroControlField extends StatefulWidget {
  const HeroControlField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.indicator = HeroControlFieldIndicatorKind.switchControl,
    this.description,
    this.errorText,
    this.invalid = false,
    this.requiredField = false,
    this.focusNode,
    this.checkboxVariant = HeroCheckboxVariant.primary,
    this.radioVariant = HeroRadioVariant.primary,
  });

  final String label;
  final String? description;

  /// Shown and announced only while [invalid] is true.
  final String? errorText;
  final bool value, invalid, requiredField;
  final ValueChanged<bool>? onChanged;
  final HeroControlFieldIndicatorKind indicator;
  final FocusNode? focusNode;
  final HeroCheckboxVariant checkboxVariant;
  final HeroRadioVariant radioVariant;

  @override
  State<HeroControlField> createState() => _HeroControlFieldState();
}

class _HeroControlFieldState extends State<HeroControlField> {
  final _localFocus = FocusNode(debugLabel: 'HeroControlField');
  FocusNode get _focus => widget.focusNode ?? _localFocus;
  bool _showFocus = false;
  bool _hovered = false;
  bool _focused = false;

  void _activate() => widget.onChanged?.call(!widget.value);

  @override
  void dispose() {
    _localFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final tokens = HeroTheme.of(context);
    final error = widget.invalid ? widget.errorText : null;
    final hint = [widget.description, error].whereType<String>().join('\n');
    final isSwitch =
        widget.indicator == HeroControlFieldIndicatorKind.switchControl;
    final Widget indicator = switch (widget.indicator) {
      HeroControlFieldIndicatorKind.checkbox => HeroCheckboxIndicator(
        value: widget.value,
        enabled: enabled,
        invalid: widget.invalid,
        variant: widget.checkboxVariant,
      ),
      HeroControlFieldIndicatorKind.radio => HeroRadioIndicator.standalone(
        selected: widget.value,
        enabled: enabled,
        invalid: widget.invalid,
        variant: widget.radioVariant,
      ),
      HeroControlFieldIndicatorKind.switchControl => HeroSwitchIndicator(
        value: widget.value,
        enabled: enabled,
      ),
    };

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: widget.label,
      hint: hint.isNotEmpty ? hint : null,
      checked: isSwitch ? null : widget.value,
      toggled: isSwitch ? widget.value : null,
      inMutuallyExclusiveGroup:
          widget.indicator == HeroControlFieldIndicatorKind.radio ? true : null,
      enabled: enabled,
      focusable: enabled ? true : null,
      focused: enabled ? _focused : null,
      isRequired: widget.requiredField ? true : null,
      validationResult: widget.invalid
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      onTap: enabled ? _activate : null,
      onFocus: enabled ? _focus.requestFocus : null,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: _focus,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onFocusChange: (focused) => setState(() => _focused = focused),
        onShowFocusHighlight: (visible) => setState(() => _showFocus = visible),
        onShowHoverHighlight: (hovered) => setState(() => _hovered = hovered),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.space, includeRepeats: false):
              ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.enter, includeRepeats: false):
              ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: enabled
              ? () {
                  if (FocusManager.instance.highlightMode ==
                      FocusHighlightMode.traditional) {
                    _focus.requestFocus();
                  }
                  _activate();
                }
              : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              border: Border.all(
                width: 2,
                color: enabled && _showFocus
                    ? tokens.accent
                    : Colors.transparent,
              ),
              color: enabled && _hovered
                  ? tokens.foreground.withValues(alpha: .05)
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HeroLabel(
                        label: widget.label,
                        requiredField: widget.requiredField,
                        invalid: widget.invalid,
                        enabled: enabled,
                      ),
                      if (widget.description case final description?)
                        HeroDescription(description),
                      if (error != null) HeroFieldError(error),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                indicator,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
