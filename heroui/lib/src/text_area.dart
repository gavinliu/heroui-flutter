import 'package:flutter/material.dart';

import 'input.dart';

/// A multiline [HeroInput] for longer text such as notes and messages.
///
/// It shows four lines by default and scrolls when the text exceeds that
/// space. Set [minLines] and [maxLines] to control its visible height.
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
    super.enabled,
    super.requiredField,
    super.readOnly,
    super.keyboardType = TextInputType.multiline,
    super.textInputAction = TextInputAction.newline,
    super.variant,
    super.minLines = 4,
    super.maxLines = 4,
  }) : super(textAlignVertical: TextAlignVertical.top);
}
