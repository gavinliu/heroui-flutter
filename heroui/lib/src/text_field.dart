// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter;

import 'field_parts.dart';
import 'input.dart';
import 'theme.dart';
import 'theme_background.dart';

export 'input.dart' show HeroFieldVariant;

class HeroTextField extends StatefulWidget {
  const HeroTextField({
    super.key,
    required this.label,
    this.description,
    this.placeholder,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.onChanged,
    this.onSaved,
    this.validator,
    this.errorText,
    this.selectionColor,
    this.labelAndCaptionTextScaler,
    this.asteriskTextScaler,
    this.errorTextScaler,
    this.enabled = true,
    this.editable = true,
    this.requiredField = false,
    this.readOnly = false,
    this.obscureText = false,
    this.focusOnLabelTap = false,
    this.animateCaption = true,
    this.animateDescriptionOnMount = false,
    this.keyboardType,
    this.scrollPadding = const EdgeInsets.all(20),
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.inputFormatters,
    this.background = defaultHeroThemeBackground,
    HeroFieldVariant? variant,
  }) : _variant = variant,
       assert(controller == null || initialValue == null);
  final String label;
  final String? description, placeholder, initialValue, errorText;
  final Color? selectionColor;

  /// Scales the label, description, and error message independently of the editor.
  final TextScaler? labelAndCaptionTextScaler;

  /// Overrides [labelAndCaptionTextScaler] for the required marker.
  final TextScaler? asteriskTextScaler;

  /// Overrides [labelAndCaptionTextScaler] for the validation message.
  final TextScaler? errorTextScaler;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final FormFieldSetter<String>? onSaved;
  final FormFieldValidator<String>? validator;
  final bool enabled, requiredField, readOnly, obscureText;

  /// Whether the editor can receive input while keeping its enabled styling.
  final bool editable;

  /// Whether tapping the visible label focuses the editor.
  final bool focusOnLabelTap;

  /// Whether the description and validation message animate when they change.
  final bool animateCaption;

  /// Fades in the description on mount when [animateCaption] is enabled.
  final bool animateDescriptionOnMount;
  final TextInputType? keyboardType;

  /// Space to leave around the caret when scrolling it into view.
  final EdgeInsets scrollPadding;

  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? background;
  final HeroFieldVariant? _variant;

  HeroFieldVariant get variant => _variant ?? HeroFieldVariant.primary;

  @override
  State<HeroTextField> createState() => _HeroTextFieldState();
}

class _HeroTextFieldState extends State<HeroTextField> {
  final _localFocusNode = FocusNode();
  final _states = WidgetStatesController();
  bool _hasValidationError = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_updateValidationState);
  }

  @override
  void didUpdateWidget(HeroTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.errorText != widget.errorText) _hasValidationError = false;
  }

  @override
  void dispose() {
    _states.dispose();
    _localFocusNode.dispose();
    super.dispose();
  }

  void _updateValidationState() {
    if (widget.errorText != null ||
        _states.value.contains(WidgetState.error) == _hasValidationError) {
      return;
    }
    // TextFormField can publish error state while building its decoration.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.errorText != null) return;
      final hasError = _states.value.contains(WidgetState.error);
      if (hasError == _hasValidationError) return;
      setState(() => _hasValidationError = hasError);
    });
  }

  @override
  Widget build(BuildContext context) {
    final focusNode = widget.focusNode ?? _localFocusNode;
    final hasError = widget.errorText != null || _hasValidationError;
    final scaler = widget.labelAndCaptionTextScaler;
    final label = HeroLabel(
      label: widget.label,
      invalid: hasError,
      enabled: widget.enabled,
      requiredField: widget.requiredField,
      asteriskTextScaler: widget.asteriskTextScaler,
    );
    return HeroControlScope(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: TextFieldTapRegion(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // Native labels handle taps even when they do not focus the
                  // field. This keeps the tap inside the form control.
                  onTap: widget.enabled
                      ? () {
                          if (widget.editable && widget.focusOnLabelTap) {
                            focusNode.requestFocus();
                          }
                        }
                      : null,
                  child: scaler == null
                      ? label
                      : MediaQuery(
                          data: MediaQuery.of(
                            context,
                          ).copyWith(textScaler: scaler),
                          child: label,
                        ),
                ),
              ),
            ),
          ),
          HeroInput(
            semanticLabel: widget.requiredField
                ? '${widget.label} *'
                : widget.label,
            requiredField: widget.requiredField,
            controller: widget.controller,
            initialValue: widget.initialValue,
            focusNode: focusNode,
            statesController: _states,
            onChanged: widget.onChanged,
            onSaved: widget.onSaved,
            validator: widget.validator,
            errorText: widget.errorText,
            description: widget.description,
            placeholder: widget.placeholder,
            enabled: widget.enabled,
            editable: widget.editable,
            readOnly: widget.readOnly,
            obscureText: widget.obscureText,
            keyboardType: widget.keyboardType,
            scrollPadding: widget.scrollPadding,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            autofillHints: widget.autofillHints,
            inputFormatters: widget.inputFormatters,
            animateCaption: widget.animateCaption,
            animateDescriptionOnMount: widget.animateDescriptionOnMount,
            selectionColor: widget.selectionColor,
            captionTextScaler: scaler,
            errorTextScaler: widget.errorTextScaler,
            variant: widget._variant,
            background: widget.background,
          ),
        ],
      ),
    );
  }
}
