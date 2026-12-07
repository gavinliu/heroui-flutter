// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'theme.dart';

enum HeroFieldVariant { primary, secondary }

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
    final t = HeroTheme.of(context);
    final focusNode = widget.focusNode ?? _localFocusNode;
    final hasError = widget.errorText != null || _hasValidationError;
    final labelColor = !widget.enabled
        ? t.muted
        : hasError
        ? t.danger
        : t.foreground;
    final primary = widget.variant == HeroFieldVariant.primary;
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.controlRadius),
          borderSide: BorderSide(color: color, width: width),
        );
    final restingBorder = outline(Colors.transparent);
    return HeroControlScope(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: TextFieldTapRegion(
              child: GestureDetector(
                onTap: widget.enabled ? focusNode.requestFocus : null,
                child: Text.rich(
                  TextSpan(
                    text: widget.label,
                    children: [
                      if (widget.requiredField)
                        TextSpan(
                          text: ' *',
                          style: TextStyle(color: t.danger),
                        ),
                    ],
                  ),
                  style: TextStyle(
                    color: labelColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            label: widget.requiredField ? '${widget.label} *' : widget.label,
            child: TextFormField(
              controller: widget.controller,
              initialValue: widget.initialValue,
              focusNode: focusNode,
              statesController: _states,
              onChanged: widget.onChanged,
              onSaved: widget.onSaved,
              validator: widget.validator,
              forceErrorText: widget.errorText,
              enabled: widget.enabled,
              readOnly: widget.readOnly,
              obscureText: widget.obscureText,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              style: TextStyle(
                color: widget.enabled ? t.foreground : t.muted,
                fontSize: 15,
                height: 20 / 15,
              ),
              decoration: InputDecoration(
                hintText: widget.placeholder,
                hintStyle: TextStyle(color: t.muted),
                helperText: widget.description,
                helperStyle: TextStyle(color: t.muted, fontSize: 13),
                errorStyle: TextStyle(color: t.danger, fontSize: 13),
                errorMaxLines: 3,
                filled: true,
                fillColor: primary && widget.enabled ? t.surface : t.neutral,
                border: restingBorder,
                enabledBorder: restingBorder,
                disabledBorder: restingBorder,
                focusedBorder: outline(t.accent, 2),
                errorBorder: outline(t.danger),
                focusedErrorBorder: outline(t.danger, 2),
                hoverColor: t.foreground.withValues(alpha: .04),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
