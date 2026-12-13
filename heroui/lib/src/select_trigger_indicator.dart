part of 'select.dart';

/// The trigger indicator's orientations and the spring between them.
@immutable
class HeroSelectIndicatorMotion {
  const HeroSelectIndicatorMotion({
    this.enabled = true,
    this.closedTurns = 0,
    this.openTurns = -.5,
    this.spring = heroChevronSpring,
  });

  /// When false, the indicator immediately takes its next orientation.
  final bool enabled;

  /// Resting angles in full turns.
  final double closedTurns, openTurns;
  final SpringDescription spring;
}

/// A rotating indicator for the default field or a custom Select trigger.
class HeroSelectTriggerIndicator extends StatelessWidget {
  const HeroSelectTriggerIndicator({
    super.key,
    this.expanded,
    this.size = 16,
    this.color,
    this.motion = const HeroSelectIndicatorMotion(),
    this.child,
  }) : assert(size >= 0 && size < double.infinity);

  /// Override the surrounding Select's open state, or supply it for a
  /// standalone indicator.
  final bool? expanded;
  final double size;
  final Color? color;
  final HeroSelectIndicatorMotion motion;

  /// Replaces the default down chevron while keeping its transition.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final trigger = context
        .dependOnInheritedWidgetOfExactType<_SelectTriggerState>();
    final tokens = HeroTheme.of(context);
    return _SelectIndicator(
      expanded: expanded ?? trigger?.expanded ?? false,
      animate:
          motion.enabled &&
          !(MediaQuery.maybeDisableAnimationsOf(context) ?? false),
      motion: motion,
      child:
          child ??
          CustomPaint(
            size: Size.square(size),
            painter: HeroChevronPainter(
              color ??
                  (trigger?.enabled == false
                      ? tokens.muted
                      : tokens.foreground),
            ),
          ),
    );
  }
}

class _SelectTriggerState extends InheritedWidget {
  const _SelectTriggerState({
    required this.expanded,
    required this.enabled,
    required super.child,
  });

  final bool expanded, enabled;

  @override
  bool updateShouldNotify(_SelectTriggerState oldWidget) =>
      oldWidget.expanded != expanded || oldWidget.enabled != enabled;
}

class _SelectIndicator extends StatefulWidget {
  const _SelectIndicator({
    required this.expanded,
    required this.animate,
    required this.motion,
    required this.child,
  });

  final bool expanded, animate;
  final HeroSelectIndicatorMotion motion;
  final Widget child;

  @override
  State<_SelectIndicator> createState() => _SelectIndicatorState();
}

class _SelectIndicatorState extends State<_SelectIndicator>
    with SingleTickerProviderStateMixin {
  late final _rotation = AnimationController.unbounded(
    vsync: this,
    value: widget.expanded ? 1 : 0,
  );

  @override
  void didUpdateWidget(_SelectIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = widget.expanded ? 1.0 : 0.0;
    if (!widget.animate) {
      _rotation.value = target;
    } else if (oldWidget.expanded != widget.expanded ||
        (oldWidget.motion.spring != widget.motion.spring &&
            _rotation.isAnimating)) {
      _rotation.animateWith(
        HeroNativeSpringSimulation(
          widget.motion.spring,
          _rotation.value,
          target,
          _rotation.velocity,
        ).withFrameStepLimit(),
      );
    }
  }

  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _rotation.drive(
      Tween<double>(
        begin: widget.motion.closedTurns,
        end: widget.motion.openTurns,
      ),
    ),
    child: widget.child,
  );
}
