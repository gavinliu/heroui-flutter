import 'package:flutter/material.dart';

import 'input.dart';
import 'theme.dart';

/// A [HeroInput] with measured leading and trailing slots inside its border.
///
/// Slots use the ambient text direction. Interactive slots stay separate from
/// the editor in focus and accessibility traversal.
class HeroInputGroup extends StatelessWidget {
  const HeroInputGroup({
    super.key,
    this.leading,
    this.trailing,
    this.leadingDecorative = false,
    this.trailingDecorative = false,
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
    this.textInputAction,
    this.variant = HeroFieldVariant.primary,
  }) : assert(controller == null || initialValue == null);

  final Widget? leading, trailing;

  /// Decorative slots are skipped by accessibility and keyboard traversal.
  /// Tapping one focuses the editor instead of activating the decoration.
  final bool leadingDecorative, trailingDecorative;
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
  final bool enabled, requiredField, readOnly, obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final HeroFieldVariant variant;

  Widget? _slot(BuildContext context, Widget? child, bool decorative) {
    if (child == null) return null;
    return IconTheme.merge(
      data: IconThemeData(size: 16, color: HeroTheme.of(context).muted),
      child: !enabled || decorative
          ? ExcludeFocus(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: enabled ? child : Opacity(opacity: .5, child: child),
                ),
              ),
            )
          : child,
    );
  }

  @override
  Widget build(BuildContext context) => HeroInput(
    leading: _slot(context, leading, leadingDecorative),
    trailing: _slot(context, trailing, trailingDecorative),
    controller: controller,
    initialValue: initialValue,
    focusNode: focusNode,
    statesController: statesController,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    onSaved: onSaved,
    validator: validator,
    errorText: errorText,
    description: description,
    placeholder: placeholder,
    semanticLabel: semanticLabel,
    enabled: enabled,
    requiredField: requiredField,
    readOnly: readOnly,
    obscureText: obscureText,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    variant: variant,
  );
}
