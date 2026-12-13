import 'package:flutter/material.dart';

import 'input.dart';

/// A multiline [HeroInput] for longer text such as notes and messages.
///
/// The editor is 128 logical pixels high by default. It scrolls when its
/// content exceeds that height. Set [height] to size the editor explicitly
/// or specify a different [minLines] or [maxLines] for line-based sizing.
///
/// Use [semanticLabel] to give the editor an accessible name. As with
/// [HeroInput], [requiredField] marks the editor for assistive technology;
/// provide a [validator] to enforce the requirement.
class HeroTextArea extends HeroInput {
  const HeroTextArea({
    super.key,
    super.controller,
    super.initialValue,
    super.focusNode,
    super.statesController,
    super.onChanged,
    super.onSubmitted,
    super.onSaved,
    super.validator,
    super.errorText,
    super.description,
    super.placeholder,
    super.semanticLabel,
    super.selectionColor,
    super.enabled,
    super.editable,
    super.requiredField,
    super.readOnly,
    super.showReadOnlyIndicator,
    super.autocorrect,
    super.autofocus,
    super.keyboardType = TextInputType.multiline,
    super.textInputAction = TextInputAction.newline,
    super.textCapitalization = TextCapitalization.sentences,
    super.autofillHints,
    super.inputFormatters,
    super.scrollController,
    super.scrollPhysics,
    super.variant,
    super.background,
    super.minLines = 4,
    super.maxLines = 4,
    double? height,
  }) : super(
         height: height ?? (minLines == 4 && maxLines == 4 ? 128 : null),
         textAlignVertical: TextAlignVertical.top,
       );
}
