import 'package:flutter/widgets.dart';

/// Keeps the underlying route out of pointer hit testing during the exit.
/// Flutter disables hit testing on the modal barrier and panel on pop.
OverlayEntry createRouteExitBarrier(TransitionRoute<dynamic> route) =>
    OverlayEntry(
      builder: (_) {
        final animation = route.animation!;
        return AnimatedBuilder(
          animation: animation,
          child: const AbsorbPointer(child: SizedBox.expand()),
          builder: (_, child) => animation.status == AnimationStatus.reverse
              ? child!
              : const SizedBox.shrink(),
        );
      },
    );
