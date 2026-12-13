import 'package:flutter/widgets.dart';

({bool reduceMotion, bool scopedReduceMotion}) routeMotionSettingsOf(
  BuildContext origin,
  NavigatorState navigator,
) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(origin) ?? false;
  // The overlay already inherits live motion preferences above its Navigator.
  final navigatorMedia = navigator.context
      .getInheritedWidgetOfExactType<MediaQuery>();
  return (
    reduceMotion: reduceMotion,
    scopedReduceMotion:
        reduceMotion && navigatorMedia?.data.disableAnimations != true,
  );
}

/// Carries the trigger's reduced-motion preference into a Navigator overlay.
/// Keep the overlay's live window metrics, including keyboard and safe insets.
Widget preserveRouteReducedMotion(Widget child, {required bool reduceMotion}) {
  if (!reduceMotion) return child;
  return Builder(
    builder: (context) {
      final media = MediaQuery.maybeOf(context);
      if (media == null || media.disableAnimations) return child;
      return MediaQuery(
        data: media.copyWith(disableAnimations: true),
        child: child,
      );
    },
  );
}
