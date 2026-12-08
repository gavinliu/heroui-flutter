import 'package:flutter/material.dart';

import 'field_parts.dart';
import 'theme.dart';

enum HeroFieldVariant { primary, secondary }

/// A themed Flutter form input, usable without a label or layout wrapper.
class HeroInput extends StatelessWidget {
  const HeroInput({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.statesController,
    this.onChanged,
    this.onSaved,
    this.validator,
    this.errorText,
    this.description,
    this.placeholder,
    this.semanticLabel,
    this.enabled = true,
    this.requiredField = false,
    this.readOnly = false,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.variant = HeroFieldVariant.primary,
  }) : assert(controller == null || initialValue == null);

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final WidgetStatesController? statesController;
  final ValueChanged<String>? onChanged;
  final FormFieldSetter<String>? onSaved;
  final FormFieldValidator<String>? validator;
  final String? initialValue,
      errorText,
      description,
      placeholder,
      semanticLabel;
  final bool enabled, readOnly, obscureText;

  /// Marks this editor as required for assistive technology.
  /// Supply a [validator] to enforce the field requirement on submission.
  final bool requiredField;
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
    final resting = outline(t.border);
    final input = TextFormField(
      controller: controller,
      initialValue: initialValue,
      focusNode: focusNode,
      statesController: statesController,
      onChanged: onChanged,
      onSaved: onSaved,
      validator: validator,
      forceErrorText: errorText,
      errorBuilder: (_, error) => HeroFieldError(error),
      enabled: enabled,
      readOnly: readOnly,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      style: TextStyle(
        color: enabled ? t.foreground : t.muted,
        fontSize: 16,
        height: 1.5,
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        suffixIcon: readOnly && enabled
            ? Tooltip(
                message: 'Read only',
                child: Icon(Icons.lock_outline, size: 16, color: t.muted),
              )
            : null,
        hintStyle: TextStyle(color: t.muted),
        // The editor announces this as its hint; avoid a second reading stop.
        helper: description == null
            ? null
            : ExcludeSemantics(child: HeroDescription(description!)),
        filled: true,
        fillColor: variant == HeroFieldVariant.primary && enabled
            ? t.field
            : t.neutral,
        border: resting,
        enabledBorder: resting,
        disabledBorder: outline(Colors.transparent),
        focusedBorder: outline(t.accent, 2),
        errorBorder: outline(t.danger),
        focusedErrorBorder: outline(t.danger, 2),
        hoverColor: t.foreground.withValues(alpha: .04),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
    return HeroControlScope(
      child: Semantics(
        label: semanticLabel,
        isRequired: requiredField ? true : null,
        hint: description,
        child: input,
      ),
    );
  }
}
