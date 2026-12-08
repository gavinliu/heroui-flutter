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
    this.onSubmitted,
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
    this.minLines,
    this.maxLines = 1,
    this.textAlignVertical,
    this.textInputAction,
    this.variant = HeroFieldVariant.primary,
    this.leading,
    this.trailing,
  }) : assert(controller == null || initialValue == null);

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final WidgetStatesController? statesController;
  final ValueChanged<String>? onChanged, onSubmitted;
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
  final int? minLines, maxLines;
  final TextAlignVertical? textAlignVertical;
  final TextInputAction? textInputAction;
  final HeroFieldVariant variant;

  /// Optional content within the editor's leading and trailing bounds.
  ///
  /// Use HeroInputGroup to compose decorative or actionable content that
  /// follows the editor's enabled state.
  final Widget? leading, trailing;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.controlRadius),
          borderSide: BorderSide(color: color, width: width),
        );
    final resting = outline(t.border);
    final readOnlyIcon = readOnly && enabled
        ? Tooltip(
            message: 'Read only',
            child: Icon(Icons.lock_outline, size: 16, color: t.muted),
          )
        : null;
    final input = _HeroFormEditor(
      semanticLabel: semanticLabel,
      description: description,
      requiredField: requiredField,
      controller: controller,
      initialValue: initialValue,
      focusNode: focusNode,
      statesController: statesController,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      onSaved: onSaved,
      validator: validator,
      forceErrorText: errorText,
      errorBuilder: (_, error) => HeroFieldError(error),
      enabled: enabled,
      readOnly: readOnly,
      obscureText: obscureText,
      keyboardType: keyboardType,
      minLines: minLines,
      maxLines: maxLines,
      textAlignVertical: textAlignVertical,
      textInputAction: textInputAction,
      style: TextStyle(
        color: enabled ? t.foreground : t.muted,
        fontSize: 16,
        height: 1.5,
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        prefixIcon: leading,
        suffixIcon: readOnlyIcon != null && trailing != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [readOnlyIcon, trailing!],
              )
            : trailing ?? readOnlyIcon,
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
      child: leading == null && trailing == null
          ? input
          : Directionality(
              textDirection: Directionality.of(context),
              child: input,
            ),
    );
  }
}

class _HeroFormEditor extends TextFormField {
  _HeroFormEditor({
    required this.semanticLabel,
    required this.description,
    required this.requiredField,
    super.controller,
    super.initialValue,
    super.focusNode,
    super.statesController,
    super.onChanged,
    super.onFieldSubmitted,
    super.onSaved,
    super.validator,
    super.forceErrorText,
    super.errorBuilder,
    super.enabled,
    super.readOnly,
    super.obscureText,
    super.keyboardType,
    super.minLines,
    super.maxLines,
    super.textAlignVertical,
    super.textInputAction,
    super.style,
    super.decoration,
  });

  final String? semanticLabel, description;
  final bool requiredField;

  // Read the same FormFieldState as Flutter's error decoration. This keeps the
  // focused editor's hint up to date even when one error changes into another,
  // without rerunning the validator or bypassing Flutter's form lifecycle.
  @override
  FormFieldBuilder<String> get builder => (field) {
    final hint = [?description, ?field.errorText].join('\n');
    return Semantics(
      label: semanticLabel,
      isRequired: requiredField ? true : null,
      hint: hint.isEmpty ? null : hint,
      child: super.builder(field),
    );
  };
}
