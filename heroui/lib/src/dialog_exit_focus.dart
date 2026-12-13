import 'package:flutter/widgets.dart';

/// Keeps the last focused input's outline painted while a dialog fades out.
class DialogExitFocus extends InheritedWidget {
  const DialogExitFocus({super.key, required this.input, required super.child});

  final BuildContext? input;

  static bool wasFocused(BuildContext context) => identical(
    context.dependOnInheritedWidgetOfExactType<DialogExitFocus>()?.input,
    context,
  );

  @override
  bool updateShouldNotify(DialogExitFocus oldWidget) =>
      !identical(input, oldWidget.input);
}
