import 'package:flutter/widgets.dart';

/// Reports user dismissal requests to the owner of a controlled route.
mixin ControlledDismissal<T> on ModalRoute<T> {
  bool Function()? shouldRequestDismissal;
  VoidCallback? onDismissRequested;

  bool get needsDismissalRequest =>
      !willHandlePopInternally && shouldRequestDismissal?.call() == true;

  @override
  RoutePopDisposition get popDisposition {
    final disposition = super.popDisposition;
    return disposition == RoutePopDisposition.pop && needsDismissalRequest
        ? RoutePopDisposition.doNotPop
        : disposition;
  }

  @override
  void onPopInvokedWithResult(bool didPop, T? result) {
    super.onPopInvokedWithResult(didPop, result);
    if (!didPop &&
        needsDismissalRequest &&
        super.popDisposition == RoutePopDisposition.pop) {
      onDismissRequested?.call();
    }
  }
}
