import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show TextInputFormatter;

import 'input.dart';
import 'theme.dart';
import 'theme_background.dart';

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
    this.leadingConstraints,
    this.trailingConstraints,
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
    this.selectionColor,
    this.enabled = true,
    this.editable = true,
    this.requiredField = false,
    this.readOnly = false,
    this.obscureText = false,
    this.autocorrect = true,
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

  final Widget? leading, trailing;

  /// Override the slot layout, including the default directional padding.
  final BoxConstraints? leadingConstraints, trailingConstraints;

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
  final Color? selectionColor;
  final bool enabled, requiredField, readOnly, obscureText, autocorrect;
  final bool editable;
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

  Widget? _slot(
    BuildContext context,
    Widget? child, {
    required bool decorative,
    EdgeInsetsDirectional? padding,
  }) {
    if (child == null) return null;
    final fadeSlot =
        !enabled && Theme.of(context).platform != TargetPlatform.android;
    final icon = IconTheme.merge(
      data: IconThemeData(size: 16, color: HeroTheme.of(context).muted),
      child: !enabled || decorative
          ? ExcludeFocus(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: fadeSlot ? Opacity(opacity: .5, child: child) : child,
                ),
              ),
            )
          : TextFieldTapRegion(child: child),
    );
    return padding == null ? icon : Padding(padding: padding, child: icon);
  }

  @override
  Widget build(BuildContext context) => HeroInput(
    leading: _slot(
      context,
      leading,
      decorative: leadingDecorative,
      // InputDecorator adds the remaining 4dp between the slot and text.
      padding: leadingConstraints == null
          ? const EdgeInsetsDirectional.only(start: 12, end: 8)
          : null,
    ),
    trailing: _slot(
      context,
      trailing,
      decorative: trailingDecorative,
      padding: trailingConstraints == null
          ? const EdgeInsetsDirectional.only(start: 8, end: 12)
          : null,
    ),
    leadingConstraints: leadingConstraints ?? const BoxConstraints(),
    trailingConstraints: trailingConstraints ?? const BoxConstraints(),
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
    selectionColor: selectionColor,
    enabled: enabled,
    editable: editable,
    requiredField: requiredField,
    readOnly: readOnly,
    obscureText: obscureText,
    autocorrect: autocorrect,
    keyboardType: keyboardType,
    scrollPadding: scrollPadding,
    textInputAction: textInputAction,
    textCapitalization: textCapitalization,
    autofillHints: autofillHints,
    inputFormatters: inputFormatters,
    background: background,
    variant: _variant,
  );
}
