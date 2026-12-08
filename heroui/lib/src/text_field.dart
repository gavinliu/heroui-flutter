// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'field_parts.dart';
import 'input.dart';

export 'input.dart' show HeroFieldVariant;
import 'theme.dart';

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
    this.enabled = true,
    this.requiredField = false,
    this.readOnly = false,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.variant = HeroFieldVariant.primary,
  }) : assert(controller == null || initialValue == null);
  final String label;
  final String? description, placeholder, initialValue, errorText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final FormFieldSetter<String>? onSaved;
  final FormFieldValidator<String>? validator;
  final bool enabled, requiredField, readOnly, obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final HeroFieldVariant variant;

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
  void dispose() {
    _states.dispose();
    _localFocusNode.dispose();
    super.dispose();
  }

  void _updateValidationState() {
    if (_states.value.contains(WidgetState.error) == _hasValidationError) {
      return;
    }
    // TextFormField can publish error state while building its decoration.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final hasError = _states.value.contains(WidgetState.error);
      if (hasError == _hasValidationError) return;
      setState(() => _hasValidationError = hasError);
    });
  }

  @override
  Widget build(BuildContext context) {
    final focusNode = widget.focusNode ?? _localFocusNode;
    final hasError = widget.errorText != null || _hasValidationError;
    return HeroControlScope(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: TextFieldTapRegion(
              child: GestureDetector(
                onTap: widget.enabled ? focusNode.requestFocus : null,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: HeroLabel(
                    label: widget.label,
                    invalid: hasError,
                    enabled: widget.enabled,
                    requiredField: widget.requiredField,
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
            readOnly: widget.readOnly,
            obscureText: widget.obscureText,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            variant: widget.variant,
          ),
        ],
      ),
    );
  }
}
