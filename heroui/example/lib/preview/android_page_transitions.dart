part of '../main.dart';

class _PreviewAndroidStackRoute extends MaterialPageRoute<void> {
  _PreviewAndroidStackRoute({required super.builder});

  bool _interruptedPush = false;

  @override
  Simulation? createSimulation({required bool forward}) {
    if (forward || animation!.status != AnimationStatus.forward) return null;
    // ScreenStack removes the unfinished destination and starts a full
    // return on the screen beneath it.
    _interruptedPush = true;
    return _PreviewLinearExitSimulation(1, reverseTransitionDuration);
  }
}

class _PreviewAndroidPageTransitions extends PageTransitionsBuilder {
  const _PreviewAndroidPageTransitions({
    required this.modern,
    required this.bottomSlideDuration,
    required this.palette,
  });

  final bool modern;
  final Duration bottomSlideDuration;
  final ValueListenable<int> palette;
  static const _legacyCurve = _PreviewAndroidAccelerateDecelerate();

  @override
  Duration get transitionDuration => Duration(milliseconds: modern ? 450 : 200);

  @override
  Widget buildTransitions<T>(
    PageRoute<T>? route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (context != null && MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    if (!modern) {
      return _buildLegacyTransitions(animation, secondaryAnimation, child);
    }
    final dark =
        context != null && HeroTheme.brightnessOf(context) == Brightness.dark;
    return ValueListenableBuilder<int>(
      valueListenable: palette,
      child: child,
      builder: (_, index, child) {
        final (light, night, _) = _previewPalettes[index];
        final background = dark ? night.background : light.background;
        final interrupted = switch (route) {
          _PreviewAndroidStackRoute(_interruptedPush: true) => true,
          _ => false,
        };
        return ClipRect(
          child: DualTransitionBuilder(
            animation: animation,
            forwardBuilder: (_, motion, child) => FadeTransition(
              opacity: interrupted
                  ? kAlwaysDismissedAnimation
                  : motion.drive(
                      CurveTween(curve: const Interval(50 / 450, 133 / 450)),
                    ),
              child: _slide(motion, .1, 0, background, child!),
            ),
            reverseBuilder: (_, motion, child) => FadeTransition(
              opacity: interrupted
                  ? kAlwaysDismissedAnimation
                  : motion.drive(
                      Tween(begin: 1.0, end: 0.0).chain(
                        CurveTween(curve: const Interval(35 / 450, 118 / 450)),
                      ),
                    ),
              child: _slide(motion, 0, .1, background, child!),
            ),
            child: AnimatedBuilder(
              animation: secondaryAnimation,
              child: child,
              builder: (_, child) {
                final returning =
                    secondaryAnimation.status == AnimationStatus.reverse;
                final progress = secondaryAnimation.value;
                final eased = Curves.easeInOutCubicEmphasized.transform(
                  returning ? 1 - progress : progress,
                );
                final offset = -.1 * (returning ? 1 - eased : eased);
                return _translated(offset, background, child!);
              },
            ),
          ),
        );
      },
    );
  }

  static Widget _slide(
    Animation<double> motion,
    double begin,
    double end,
    Color background,
    Widget child,
  ) {
    final position = motion.drive(
      Tween(
        begin: Offset(begin, 0),
        end: Offset(end, 0),
      ).chain(CurveTween(curve: Curves.easeInOutCubicEmphasized)),
    );
    return AnimatedBuilder(
      animation: position,
      child: child,
      builder: (_, child) => _translated(position.value.dx, background, child!),
    );
  }

  static Widget _translated(double offset, Color background, Widget child) =>
      // Fill the exposed edge while Android translates the route.
      ColoredBox(
        color: offset == 0 ? Colors.transparent : background,
        child: FractionalTranslation(
          translation: Offset(offset, 0),
          child: child,
        ),
      );

  static Widget _buildLegacyTransitions(
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => ClipRect(
    child: DualTransitionBuilder(
      animation: animation,
      forwardBuilder: (_, motion, child) => _scale(
        motion,
        begin: .85,
        end: 1,
        opacity: motion.drive(
          CurveTween(curve: const Interval(.5, 1, curve: _legacyCurve)),
        ),
        child: child!,
      ),
      reverseBuilder: (_, motion, child) => _scale(
        motion,
        begin: 1,
        end: .85,
        opacity: motion.drive(
          Tween(begin: 1.0, end: 0.0).chain(
            CurveTween(curve: const Interval(.25, .75, curve: _legacyCurve)),
          ),
        ),
        child: child!,
      ),
      child: DualTransitionBuilder(
        animation: ReverseAnimation(secondaryAnimation),
        forwardBuilder: (_, motion, child) => _scale(
          motion,
          begin: 1.15,
          end: 1,
          opacity: motion.drive(
            CurveTween(curve: const Interval(.25, .75, curve: _legacyCurve)),
          ),
          child: child!,
        ),
        reverseBuilder: (_, motion, child) => _scale(
          motion,
          begin: 1,
          end: 1.15,
          opacity: motion.drive(
            Tween(begin: 1.0, end: .4).chain(
              CurveTween(curve: const Interval(.5, 1, curve: _legacyCurve)),
            ),
          ),
          child: child!,
        ),
        child: child,
      ),
    ),
  );

  static Widget _scale(
    Animation<double> motion, {
    required double begin,
    required double end,
    required Animation<double> opacity,
    required Widget child,
  }) => FadeTransition(
    opacity: opacity,
    child: ScaleTransition(
      scale: motion.drive(
        Tween(begin: begin, end: end).chain(CurveTween(curve: _legacyCurve)),
      ),
      child: child,
    ),
  );
}

class _PreviewAndroidAccelerateDecelerate extends Curve {
  const _PreviewAndroidAccelerateDecelerate();

  @override
  double transformInternal(double t) => (1 - math.cos(math.pi * t)) / 2;
}
