import 'package:flutter/widgets.dart';

import 'animation_curve.dart';

typedef LayoutTransitionBuilder =
    Widget Function(
      BuildContext context,
      Animation<double> progress,
      Widget child,
    );

class LayoutTransition extends StatefulWidget {
  const LayoutTransition({
    super.key,
    required this.child,
    required this.exitDuration,
    this.animate = true,
    this.animateOnMount = false,
    this.enterDelay = Duration.zero,
    this.enterDuration = const Duration(milliseconds: 150),
    this.enterCurve = Curves.easeOut,
    this.enterOffset = Offset.zero,
    this.enterScale,
    this.enterBuilder,
    this.exitDelay = Duration.zero,
    this.exitCurve = Curves.easeOut,
    this.exitOffset,
    this.exitScale,
    this.exitBuilder,
    this.alignment = AlignmentDirectional.topStart,
    this.alwaysIncludeSemantics = false,
    this.retainLayoutOnExit = false,
  });

  final Widget? child;
  final Duration exitDuration;
  final bool animate, animateOnMount;
  final Duration enterDelay, enterDuration, exitDelay;
  final Curve enterCurve, exitCurve;
  final Offset enterOffset;
  final AlignmentGeometry alignment;
  final LayoutTransitionBuilder? enterBuilder, exitBuilder;

  /// A starting or ending scale makes that phase a zoom instead of a fade.
  final double? enterScale, exitScale;

  /// When specified, the exit moves from zero to this offset. By default the
  /// outgoing child keeps the last position of its entrance.
  final Offset? exitOffset;
  final bool alwaysIncludeSemantics, retainLayoutOnExit;

  @override
  State<LayoutTransition> createState() => _LayoutTransitionState();
}

class _LayoutTransitionState extends State<LayoutTransition>
    with TickerProviderStateMixin {
  _LayoutEntry? _active;
  final _exiting = <_LayoutEntry>[];
  bool? _reduceMotion;

  bool get _animate => widget.animate && _reduceMotion != true;

  _LayoutExit get _exit => (
    delay: widget.exitDelay,
    duration: widget.exitDuration,
    curve: widget.exitCurve,
    offset: widget.exitOffset,
    scale: widget.exitScale,
    builder: widget.exitBuilder,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final initial = _reduceMotion == null;
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _updateChild(enter: !initial || widget.animateOnMount);
  }

  @override
  void didUpdateWidget(covariant LayoutTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateChild();
  }

  void _updateChild({bool enter = true}) {
    if (!_animate) _clearExits();
    final active = _active;
    final child = widget.child;
    if (active != null &&
        child != null &&
        Widget.canUpdate(active.child, child)) {
      active.child = child;
      active.exit = _exit;
      if (!_animate) active.progress.value = 1;
      return;
    }
    if (active != null) _beginExit(active);
    _active = child == null ? null : _createEntry(child, enter: enter);
  }

  _LayoutEntry _createEntry(Widget child, {required bool enter}) {
    final duration = widget.enterDelay + widget.enterDuration;
    final animated = _animate && enter && duration > Duration.zero;
    final progress = AnimationController(
      vsync: this,
      duration: duration,
      value: animated ? 0 : 1,
    );
    final curve = heroDelayedCurve(
      widget.enterCurve,
      widget.enterDelay,
      duration,
    );
    final value = progress.drive(CurveTween(curve: curve));
    if (animated) progress.forward();
    return _LayoutEntry(
      child: child,
      progress: progress,
      value: value,
      translation: widget.enterOffset == Offset.zero
          ? null
          : Tween(begin: widget.enterOffset, end: Offset.zero).animate(value),
      exit: _exit,
      enterScale: widget.enterScale,
      enterBuilder: widget.enterBuilder,
    );
  }

  void _beginExit(_LayoutEntry entry) {
    final exit = entry.exit;
    final duration = exit.delay + exit.duration;
    if (!_animate || duration <= Duration.zero) {
      entry.progress.dispose();
      return;
    }
    // Reanimated starts FadeOut and ZoomOut at 1, even during an entrance.
    final motion = entry.progress.drive(
      CurveTween(curve: heroDelayedCurve(exit.curve, exit.delay, duration)),
    );
    if (exit.offset case final offset?) {
      entry.translation = Tween(
        begin: Offset.zero,
        end: offset,
      ).animate(motion);
    } else if (entry.translation case final translation?) {
      entry.translation = AlwaysStoppedAnimation(translation.value);
    }
    entry.value = ReverseAnimation(motion);
    _exiting.add(entry);
    entry.progress.duration = duration;
    entry.progress.forward(from: 0).whenComplete(() {
      if (!mounted || !_exiting.contains(entry)) return;
      setState(() => _exiting.remove(entry));
      entry.progress.dispose();
    });
  }

  void _clearExits() {
    for (final entry in _exiting) {
      entry.progress.dispose();
    }
    _exiting.clear();
  }

  @override
  void dispose() {
    _active?.progress.dispose();
    _clearExits();
    super.dispose();
  }

  Widget _layer(_LayoutEntry entry, {bool outgoing = false}) {
    final translation = entry.translation;
    final scale = outgoing ? entry.exit.scale : entry.enterScale;
    final builder = outgoing ? entry.exit.builder : entry.enterBuilder;
    final translated = translation == null
        ? entry.child
        : AnimatedBuilder(
            animation: translation,
            builder: (_, child) =>
                Transform.translate(offset: translation.value, child: child),
            child: entry.child,
          );
    return Align(
      key: ObjectKey(entry),
      alignment: widget.alignment,
      widthFactor: 1,
      heightFactor: outgoing && !widget.retainLayoutOnExit ? 0 : 1,
      child: TickerMode(
        enabled: !outgoing,
        child: ExcludeSemantics(
          excluding: outgoing,
          child: IgnorePointer(
            ignoring: outgoing,
            child: builder != null
                ? builder(context, entry.value, translated)
                : scale == null
                ? FadeTransition(
                    opacity: entry.value,
                    alwaysIncludeSemantics: widget.alwaysIncludeSemantics,
                    child: translated,
                  )
                : ScaleTransition(
                    scale: Tween(begin: scale, end: 1.0).animate(entry.value),
                    child: translated,
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep the active child mounted when motion preferences change.
    return Stack(
      alignment: widget.alignment,
      clipBehavior: Clip.none,
      children: [
        for (final entry in _exiting) _layer(entry, outgoing: true),
        if (_active case final active?)
          _layer(active)
        else
          const SizedBox.shrink(),
      ],
    );
  }
}

typedef _LayoutExit = ({
  Duration delay,
  Duration duration,
  Curve curve,
  Offset? offset,
  double? scale,
  LayoutTransitionBuilder? builder,
});

class _LayoutEntry {
  _LayoutEntry({
    required this.child,
    required this.progress,
    required this.value,
    required this.translation,
    required this.exit,
    required this.enterScale,
    required this.enterBuilder,
  });

  Widget child;
  final AnimationController progress;
  Animation<double> value;
  Animation<Offset>? translation;
  _LayoutExit exit;
  final double? enterScale;
  final LayoutTransitionBuilder? enterBuilder;
}
