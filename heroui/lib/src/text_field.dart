// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'theme.dart';

enum HeroFieldVariant { primary, secondary }

class HeroTextField extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.controlRadius),
          borderSide: BorderSide(color: color, width: width),
        );
    return HeroControlScope(
      child: TextFormField(
        controller: controller,
        initialValue: initialValue,
        focusNode: focusNode,
        onChanged: onChanged,
        onSaved: onSaved,
        validator: validator,
        forceErrorText: errorText,
        enabled: enabled,
        readOnly: readOnly,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        style: TextStyle(color: enabled ? t.foreground : t.muted, fontSize: 15),
        decoration: InputDecoration(
          labelText: requiredField ? '$label *' : label,
          hintText: placeholder,
          helperText: description,
          errorMaxLines: 3,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          filled: true,
          fillColor: variant == HeroFieldVariant.primary
              ? t.background
              : t.surface,
          border: outline(t.border),
          enabledBorder: outline(t.border),
          disabledBorder: outline(t.border.withValues(alpha: .55)),
          focusedBorder: outline(t.accent, 2),
          errorBorder: outline(t.danger),
          focusedErrorBorder: outline(t.danger, 2),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}
