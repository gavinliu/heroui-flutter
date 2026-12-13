import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'checkbox.dart';
import 'layout_transition.dart';
import 'field_parts.dart';
import 'press_gesture.dart';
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
    this.leading,
    this.indicator = HeroControlFieldIndicatorKind.switchControl,
    this.description,
    this.errorText,
    this.invalid = false,
    this.hideDescriptionOnInvalid = false,
    this.errorBelowControl = false,
    this.indicatorInvalid,
    this.requiredField = false,
    this.focusNode,
    this.checkboxVariant = HeroCheckboxVariant.primary,
    this.checkboxStyle = const HeroCheckboxStyle(),
    this.radioVariant = HeroRadioVariant.primary,
    this.switchStyle = const HeroSwitchStyle(),
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.minimumHeight = 48,
    this.indicatorAtStart = false,
    this.alignIndicatorAtTop = false,
    this.indicatorPadding = EdgeInsets.zero,
    this.spacing = 12,
    this.labelStyle,
    this.descriptionStyle,
    this.asteriskTextScaler,
  });

  final String label;
  final String? description;

  /// An optional decorative widget before the label and description.
  final Widget? leading;

  /// Shown and announced only while [invalid] is true.
  final String? errorText;
  final bool value, invalid, requiredField;

  /// Fades the description out while the field is invalid.
  final bool hideDescriptionOnInvalid;

  /// Places the error beneath the full row, including the indicator.
  final bool errorBelowControl;

  /// Overrides the indicator's invalid appearance while keeping field validity.
  final bool? indicatorInvalid;

  final ValueChanged<bool>? onChanged;
  final HeroControlFieldIndicatorKind indicator;
  final FocusNode? focusNode;
  final HeroCheckboxVariant checkboxVariant;
  final HeroCheckboxStyle checkboxStyle;
  final HeroRadioVariant radioVariant;
  final HeroSwitchStyle switchStyle;
  final EdgeInsetsGeometry padding;
  final double minimumHeight;
  final double spacing;
  final bool indicatorAtStart, alignIndicatorAtTop;
  final EdgeInsetsGeometry indicatorPadding;
  final TextStyle? labelStyle, descriptionStyle;

  /// Scales the required marker independently of the label.
  final TextScaler? asteriskTextScaler;

  @override
  State<HeroControlField> createState() => _HeroControlFieldState();
}

class _HeroControlFieldState extends State<HeroControlField> {
  final _localFocus = FocusNode(debugLabel: 'HeroControlField');
  final _pressHold = HeroPressFeedbackHold();
  FocusNode get _focus => widget.focusNode ?? _localFocus;
  bool _showFocus = false;
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  void _activate() => widget.onChanged?.call(!widget.value);

  void _beginPress(bool reentering) {
    _pressHold.start(reentering: reentering);
    if (!_pressed) setState(() => _pressed = true);
  }

  void _endPress() {
    _pressHold.release(() {
      if (_pressed) setState(() => _pressed = false);
    });
  }

  @override
  void didUpdateWidget(HeroControlField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onChanged == null ||
        widget.indicator == HeroControlFieldIndicatorKind.radio) {
      _pressHold.cancel();
      _pressed = false;
    }
  }

  @override
  void deactivate() {
    _pressHold.cancel();
    _pressed = false;
    super.deactivate();
  }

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
    final description = widget.hideDescriptionOnInvalid && widget.invalid
        ? null
        : widget.description;
    final hint = [description, error].whereType<String>().join('\n');
    final isSwitch =
        widget.indicator == HeroControlFieldIndicatorKind.switchControl;
    final isRadio = widget.indicator == HeroControlFieldIndicatorKind.radio;
    final animateCheckboxPress =
        !isSwitch && !isRadio && !MediaQuery.disableAnimationsOf(context);
    final indicatorInvalid = widget.indicatorInvalid ?? widget.invalid;
    final Widget indicator = switch (widget.indicator) {
      HeroControlFieldIndicatorKind.checkbox => HeroCheckboxIndicator(
        value: widget.value,
        enabled: enabled,
        invalid: indicatorInvalid,
        variant: widget.checkboxVariant,
        style: widget.checkboxStyle,
      ),
      HeroControlFieldIndicatorKind.radio => HeroRadioIndicator.standalone(
        selected: widget.value,
        enabled: enabled,
        invalid: indicatorInvalid,
        variant: widget.radioVariant,
      ),
      HeroControlFieldIndicatorKind.switchControl => HeroSwitchIndicator(
        value: widget.value,
        enabled: enabled,
        pressed: _pressed,
        style: widget.switchStyle,
      ),
    };
    final animatedIndicator = animateCheckboxPress
        ? AnimatedScale(
            scale: enabled && _pressed ? .96 : 1,
            duration: const Duration(milliseconds: 150),
            curve: heroBooleanTiming,
            child: indicator,
          )
        : indicator;
    final pressableIndicator = Padding(
      padding: widget.indicatorPadding,
      child: animatedIndicator,
    );
    final caption = widget.description == null
        ? null
        : HeroDescription(
            widget.description!,
            enabled: enabled,
            invalid: widget.invalid,
            hideOnInvalid: widget.hideDescriptionOnInvalid,
            style: widget.descriptionStyle,
          );
    final inlineError = !widget.errorBelowControl && widget.errorText != null
        ? HeroFieldError(widget.errorText!, visible: error != null)
        : null;
    final label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeroLabel(
          label: widget.label,
          requiredField: widget.requiredField,
          invalid: widget.invalid,
          enabled: enabled,
          style: widget.labelStyle,
          asteriskTextScaler: widget.asteriskTextScaler,
        ),
        if (widget.hideDescriptionOnInvalid && inlineError != null)
          Stack(
            alignment: AlignmentDirectional.topStart,
            clipBehavior: Clip.none,
            children: [?caption, inlineError],
          )
        else ...[
          ?caption,
          ?inlineError,
        ],
      ],
    );
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: widget.indicatorAtStart
          ? MainAxisAlignment.start
          : MainAxisAlignment.spaceBetween,
      crossAxisAlignment: widget.alignIndicatorAtTop
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      spacing: widget.spacing,
      children: [
        if (widget.indicatorAtStart) pressableIndicator,
        Flexible(
          child: widget.leading == null
              ? label
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    widget.leading!,
                    Flexible(child: label),
                  ],
                ),
        ),
        if (!widget.indicatorAtStart) pressableIndicator,
      ],
    );

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: widget.label,
      hint: hint.isNotEmpty ? hint : null,
      checked: isSwitch ? null : widget.value,
      toggled: isSwitch ? widget.value : null,
      inMutuallyExclusiveGroup: isRadio ? true : null,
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
        child: HeroPressGestureDetector(
          onPressStart: enabled && !isRadio ? _beginPress : null,
          onPressEnd: enabled && !isRadio ? _endPress : null,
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
            constraints: BoxConstraints(minHeight: widget.minimumHeight),
            padding: widget.padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              color: enabled && _hovered
                  ? tokens.foreground.withValues(alpha: .05)
                  : null,
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              border: Border.all(
                width: 2,
                color: enabled && _showFocus
                    ? tokens.accent
                    : Colors.transparent,
              ),
            ),
            child: widget.errorBelowControl && widget.errorText != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      row,
                      LayoutTransition(
                        animateOnMount: true,
                        exitDuration: const Duration(milliseconds: 100),
                        child: error == null
                            ? null
                            : Padding(
                                key: ValueKey(error),
                                padding: const EdgeInsets.only(top: 4),
                                child: HeroFieldError(error, animate: false),
                              ),
                      ),
                    ],
                  )
                : row,
          ),
        ),
      ),
    );
  }
}
