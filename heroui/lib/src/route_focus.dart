import 'package:flutter/widgets.dart';

/// Restore focus after an overlay's reverse transition, not while another
/// route is still current. A live trigger may have been detached or disabled.
void restoreOverlayTriggerFocus(
  Future<dynamic> completed,
  ModalRoute<dynamic>? origin,
  FocusNode? trigger, {
  bool Function()? shouldRestore,
}) {
  if (trigger == null) return;
  completed.then((_) {
    if (origin?.isCurrent == true &&
        trigger.context?.mounted == true &&
        trigger.canRequestFocus &&
        (shouldRestore?.call() ?? true)) {
      trigger.requestFocus();
    }
  });
}
