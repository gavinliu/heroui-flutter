import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show BoxParentData, PaintingContext, RenderProxyBox, RenderShiftedBox;

import 'animation_curve.dart';
import 'theme.dart';

/// Motion used to indicate that a placeholder is waiting for content.
enum HeroSkeletonVariant { shimmer, pulse, none }

/// Builds one phase of a placeholder or content transition.
typedef HeroSkeletonTransitionBuilder =
    Widget Function(
      BuildContext context,
      Animation<double> progress,
      Widget child,
    );

/// Timing and an optional replacement for a skeleton's default fade.
@immutable
class HeroSkeletonTransition {
  const HeroSkeletonTransition({
    this.curve = heroNativeEaseInOutQuad,
    this.delay = Duration.zero,
    this.builder,
  });

  final Curve curve;

  /// Time spent at the starting value before this phase begins.
  final Duration delay;

  /// Progress moves from zero to one on entrance and one to zero on exit.
  final HeroSkeletonTransitionBuilder? builder;
}

/// A loading shape that is replaced by [child] when [isLoading] is false.
///
/// Width, height, and border radius only apply to the placeholder. Use the
/// surrounding layout to size both states. Content mounts when loading first
/// finishes.
class HeroSkeleton extends StatelessWidget {
  const HeroSkeleton({
    super.key,
    this.isLoading = true,
    this.variant = HeroSkeletonVariant.shimmer,
    this.width = 120,
    this.height = 16,
    this.borderRadius,
    this.color,
    this.semanticLabel = 'Loading',
    this.duration,
    this.shimmerSpeed = 1,
    this.curve,
    this.fadeDuration,
    this.enterDuration,
    this.exitDuration,
    this.enterTransition,
    this.exitTransition,
    this.animate = true,
    this.animateLoading = true,
    this.highlightColor,
    this.pulseMinOpacity = .5,
    this.pulseMaxOpacity = 1,
    this.child,
  }) : assert(shimmerSpeed > 0 && shimmerSpeed < double.infinity),
       assert(pulseMinOpacity >= 0 && pulseMaxOpacity <= 1),
       assert(pulseMinOpacity <= pulseMaxOpacity);

  final bool isLoading;
  final HeroSkeletonVariant variant;
  final double width;
  final double height;
  final BorderRadiusGeometry? borderRadius;
  final Color? color, highlightColor;

  /// Base duration of one sweep or one leg of a pulse.
  final Duration? duration;

  /// Multiplier on the shimmer speed. It does not affect a pulse.
  final double shimmerSpeed;

  /// Easing for the selected shimmer or pulse.
  final Curve? curve;

  /// Default duration for both fades. Static bones skip the built-in fades.
  final Duration? fadeDuration;

  /// Overrides [fadeDuration] when a placeholder or its content appears.
  final Duration? enterDuration;

  /// Overrides [fadeDuration] when a placeholder or its content leaves.
  final Duration? exitDuration;

  /// Customizes either phase, including when the placeholder is static.
  final HeroSkeletonTransition? enterTransition, exitTransition;

  /// Whether to run the fade and the selected loading animation.
  final bool animate;

  /// Whether to show repeating shimmer or pulse motion while loading.
  /// Resuming motion keeps its phase. Entry and exit use [animate].
  final bool animateLoading;
  final double pulseMinOpacity, pulseMaxOpacity;

  /// The loading announcement, or null for a decorative placeholder.
  final String? semanticLabel;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final transitionsEnabled =
        animate && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final loadingMotionEnabled = transitionsEnabled && animateLoading;
    _SkeletonPhase phaseFor(
      Duration? duration,
      HeroSkeletonTransition? custom,
    ) {
      final transition = custom ?? const HeroSkeletonTransition();
      if (!transitionsEnabled) {
        return (
          transition: transition,
          delay: Duration.zero,
          total: Duration.zero,
        );
      }
      final length =
          duration ??
          fadeDuration ??
          (variant == HeroSkeletonVariant.none && custom == null
              ? Duration.zero
              : const Duration(milliseconds: 300));
      final delay = transition.delay > Duration.zero
          ? transition.delay
          : Duration.zero;
      return (transition: transition, delay: delay, total: delay + length);
    }

    final enter = phaseFor(enterDuration, enterTransition);
    final exit = phaseFor(exitDuration, exitTransition);
    final group = context
        .dependOnInheritedWidgetOfExactType<_SkeletonOnlyScope>();
    final swap = _SkeletonSwap(
      isLoading: isLoading,
      variant: variant,
      transitionsEnabled: transitionsEnabled,
      enter: enter,
      exit: exit,
      groupLeaving: group?.leaving ?? false,
      placeholder: (layout) => _loadingSemantics(
        semanticLabel,
        _SkeletonClock(
          variant: variant,
          duration: duration,
          shimmerSpeed: shimmerSpeed,
          curve: curve,
          animate: transitionsEnabled,
          builder: (progress) => _SkeletonShape(
            highlightColor: highlightColor,
            pulseMinOpacity: pulseMinOpacity,
            pulseMaxOpacity: pulseMaxOpacity,
            width: width,
            height: height,
            borderRadius: borderRadius,
            color: color,
            variant: variant,
            progress: animateLoading ? progress : null,
            staticShimmer: !loadingMotionEnabled,
            layout: layout,
          ),
        ),
      ),
      child: child ?? const SizedBox.shrink(),
    );
    if (group == null) return swap;
    return _SkeletonOnlyItem(
      groups: group.groups,
      duration: exit.total,
      child: swap,
    );
  }
}

/// Shares loading state, style, and animation settings across its items.
///
/// Use [HeroSkeletonGroupItem] inside [child]. Normal layout widgets and real
/// content can coexist in the group; only its items switch between states.
class HeroSkeletonGroup extends StatelessWidget {
  const HeroSkeletonGroup({
    super.key,
    this.isLoading = true,
    this.isSkeletonOnly = false,
    this.variant = HeroSkeletonVariant.shimmer,
    this.borderRadius,
    this.color,
    this.highlightColor,
    this.duration,
    this.shimmerSpeed = 1,
    this.curve,
    this.fadeDuration,
    this.enterDuration,
    this.exitDuration,
    this.enterTransition,
    this.exitTransition,
    this.animate = true,
    this.animateLoading = true,
    this.pulseMinOpacity = .5,
    this.pulseMaxOpacity = 1,
    this.semanticLabel = 'Loading',
    required this.child,
  }) : assert(shimmerSpeed > 0 && shimmerSpeed < double.infinity),
       assert(pulseMinOpacity >= 0 && pulseMaxOpacity <= 1),
       assert(pulseMinOpacity <= pulseMaxOpacity);

  final bool isLoading;

  /// Collapse the group's layout when loading finishes, allowing its
  /// placeholders to finish fading in place.
  final bool isSkeletonOnly;
  final HeroSkeletonVariant variant;
  final BorderRadiusGeometry? borderRadius;
  final Color? color, highlightColor;
  final Duration? duration, fadeDuration, enterDuration, exitDuration;
  final HeroSkeletonTransition? enterTransition, exitTransition;
  final double shimmerSpeed, pulseMinOpacity, pulseMaxOpacity;
  final Curve? curve;
  final bool animate;

  /// The default repeating-motion setting for the group's items.
  final bool animateLoading;

  /// A single status announcement for the group, or null to omit it.
  final String? semanticLabel;
  final Widget child;

  Object get _itemDefaults => (
    isLoading,
    variant,
    borderRadius,
    color,
    highlightColor,
    duration,
    shimmerSpeed,
    curve,
    fadeDuration,
    enterDuration,
    exitDuration,
    enterTransition,
    exitTransition,
    animate,
    animateLoading,
    pulseMinOpacity,
    pulseMaxOpacity,
  );

  @override
  Widget build(BuildContext context) {
    if (isSkeletonOnly) return _SkeletonOnlyGroup(group: this);
    return _loadingSemantics(
      isLoading ? semanticLabel : null,
      _SkeletonGroupScope(group: this, child: child),
    );
  }
}

class _SkeletonOnlyGroup extends StatefulWidget {
  const _SkeletonOnlyGroup({required this.group});

  final HeroSkeletonGroup group;

  @override
  State<_SkeletonOnlyGroup> createState() => _SkeletonOnlyGroupState();
}

class _SkeletonOnlyGroupState extends State<_SkeletonOnlyGroup> {
  _SkeletonOnlyEntry? _current;
  final _departing = <_SkeletonOnlyEntry>[];

  @override
  void initState() {
    super.initState();
    _updateGroup();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _clearDeparting();
    }
  }

  @override
  void didUpdateWidget(_SkeletonOnlyGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateGroup();
  }

  void _updateGroup() {
    final group = widget.group;
    if (group.isLoading) {
      final previous = _departing.isEmpty ? null : _departing.last;
      if (_current == null && previous != null && previous.hasGlobalKeys) {
        // A globally keyed widget can only belong to one mounted group.
        previous.removal?.cancel();
        _departing.removeLast();
        _current = previous;
      }
      (_current ??= _SkeletonOnlyEntry(group)).group = group;
      return;
    }

    final previous = _current;
    _current = null;
    if (previous == null) return;
    final duration = previous.fadeDuration;
    if (duration == Duration.zero) return;
    _departing.add(previous);
    previous.removal = Timer(duration, () {
      setState(() => _departing.remove(previous));
    });
  }

  @override
  void dispose() {
    _clearDeparting();
    super.dispose();
  }

  void _clearDeparting() {
    for (final entry in _departing) {
      entry.removal?.cancel();
    }
    _departing.clear();
  }

  @override
  Widget build(BuildContext context) {
    final ancestor = context
        .dependOnInheritedWidgetOfExactType<_SkeletonOnlyScope>();
    Widget layer(_SkeletonOnlyEntry entry, {bool leaving = false}) =>
        _SkeletonSwapLayer(
          outgoing: leaving,
          child: _SkeletonOnlyScope(
            key: ObjectKey(entry),
            groups: [...?ancestor?.groups, entry],
            leaving: leaving || (ancestor?.leaving ?? false),
            child: _loadingSemantics(
              leaving ? null : entry.group.semanticLabel,
              _SkeletonGroupScope(group: entry.group, child: entry.group.child),
            ),
          ),
        );

    return Stack(
      alignment: AlignmentDirectional.topStart,
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        for (final entry in _departing) layer(entry, leaving: true),
        if (_current case final entry?)
          layer(entry)
        else
          const SizedBox.shrink(),
      ],
    );
  }
}

class _SkeletonOnlyEntry {
  _SkeletonOnlyEntry(this.group);

  HeroSkeletonGroup group;
  final itemFades = <Object, Duration>{};
  Timer? removal;
  Element? scopeElement;

  Duration get fadeDuration => itemFades.values.fold(
    Duration.zero,
    (longest, duration) => duration > longest ? duration : longest,
  );

  bool get hasGlobalKeys => _skeletonHasGlobalKey(scopeElement);
}

bool _skeletonHasGlobalKey(Element? root) {
  var found = false;
  void findKey(Element element) {
    if (found) return;
    if (element.widget.key is GlobalKey) {
      found = true;
    } else {
      element.visitChildren(findKey);
    }
  }

  root?.visitChildren(findKey);
  return found;
}

class _SkeletonOnlyScope extends InheritedWidget {
  const _SkeletonOnlyScope({
    super.key,
    required this.groups,
    required this.leaving,
    required super.child,
  });

  final List<_SkeletonOnlyEntry> groups;
  final bool leaving;

  @override
  InheritedElement createElement() {
    final element = super.createElement();
    groups.last.scopeElement = element;
    return element;
  }

  @override
  bool updateShouldNotify(_SkeletonOnlyScope oldWidget) =>
      leaving != oldWidget.leaving || !listEquals(groups, oldWidget.groups);
}

class _SkeletonOnlyItem extends StatefulWidget {
  const _SkeletonOnlyItem({
    required this.groups,
    required this.duration,
    required this.child,
  });

  final List<_SkeletonOnlyEntry> groups;
  final Duration duration;
  final Widget child;

  @override
  State<_SkeletonOnlyItem> createState() => _SkeletonOnlyItemState();
}

class _SkeletonOnlyItemState extends State<_SkeletonOnlyItem> {
  void _register() {
    for (final group in widget.groups) {
      group.itemFades[this] = widget.duration;
    }
  }

  void _unregister(List<_SkeletonOnlyEntry> groups) {
    for (final group in groups) {
      group.itemFades.remove(this);
    }
  }

  @override
  void initState() {
    super.initState();
    _register();
  }

  @override
  void didUpdateWidget(_SkeletonOnlyItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    _unregister(oldWidget.groups);
    _register();
  }

  @override
  void dispose() {
    _unregister(widget.groups);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A placeholder that inherits defaults from the nearest [HeroSkeletonGroup].
class HeroSkeletonGroupItem extends StatelessWidget {
  const HeroSkeletonGroupItem({
    super.key,
    this.isLoading,
    this.variant,
    this.width = 120,
    this.height = 16,
    this.borderRadius,
    this.color,
    this.highlightColor,
    this.duration,
    this.shimmerSpeed,
    this.curve,
    this.fadeDuration,
    this.enterDuration,
    this.exitDuration,
    this.enterTransition,
    this.exitTransition,
    this.animate,
    this.animateLoading,
    this.pulseMinOpacity,
    this.pulseMaxOpacity,
    this.semanticLabel,
    this.child,
  });

  final bool? isLoading;
  final HeroSkeletonVariant? variant;
  final double width;
  final double height;
  final BorderRadiusGeometry? borderRadius;
  final Color? color, highlightColor;
  final Duration? duration, fadeDuration, enterDuration, exitDuration;
  final HeroSkeletonTransition? enterTransition, exitTransition;
  final double? shimmerSpeed, pulseMinOpacity, pulseMaxOpacity;
  final Curve? curve;
  final bool? animate;

  /// Overrides the group's repeating-motion setting for this placeholder.
  final bool? animateLoading;

  /// Optional item status. Usually the group announcement is sufficient.
  final String? semanticLabel;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_SkeletonGroupScope>();
    if (scope == null) {
      throw FlutterError('HeroSkeletonGroupItem needs a HeroSkeletonGroup.');
    }

    final group = scope.group;
    return HeroSkeleton(
      isLoading: isLoading ?? group.isLoading,
      variant: variant ?? group.variant,
      width: width,
      height: height,
      borderRadius: borderRadius ?? group.borderRadius,
      color: color ?? group.color,
      highlightColor: highlightColor ?? group.highlightColor,
      duration: duration ?? group.duration,
      shimmerSpeed: shimmerSpeed ?? group.shimmerSpeed,
      curve: curve ?? group.curve,
      fadeDuration: fadeDuration ?? group.fadeDuration,
      enterDuration: enterDuration ?? fadeDuration ?? group.enterDuration,
      exitDuration: exitDuration ?? fadeDuration ?? group.exitDuration,
      enterTransition: enterTransition ?? group.enterTransition,
      exitTransition: exitTransition ?? group.exitTransition,
      animate: animate ?? group.animate,
      animateLoading: animateLoading ?? group.animateLoading,
      pulseMinOpacity: pulseMinOpacity ?? group.pulseMinOpacity,
      pulseMaxOpacity: pulseMaxOpacity ?? group.pulseMaxOpacity,
      semanticLabel: semanticLabel,
      child: child,
    );
  }
}

typedef _SkeletonPhase = ({
  HeroSkeletonTransition transition,
  Duration delay,
  Duration total,
});

class _SkeletonSwap extends StatefulWidget {
  const _SkeletonSwap({
    required this.isLoading,
    required this.variant,
    required this.transitionsEnabled,
    required this.enter,
    required this.exit,
    required this.groupLeaving,
    required this.placeholder,
    required this.child,
  });

  final bool isLoading, transitionsEnabled, groupLeaving;
  final HeroSkeletonVariant variant;
  final _SkeletonPhase enter, exit;
  final Widget Function(_SkeletonLoadingLayout layout) placeholder;
  final Widget child;

  @override
  State<_SkeletonSwap> createState() => _SkeletonSwapState();
}

class _SkeletonSwapState extends State<_SkeletonSwap>
    with TickerProviderStateMixin {
  late _SkeletonFadeEntry _current;
  final _departing = <_SkeletonFadeEntry>[];
  final _loadingLayout = _SkeletonLoadingLayout();

  Widget get _currentChild =>
      widget.isLoading ? widget.placeholder(_loadingLayout) : widget.child;

  @override
  void initState() {
    super.initState();
    _current = _enter();
  }

  _SkeletonFadeEntry _enter() {
    final reusable = _departing.lastIndexWhere(
      (entry) =>
          entry.isLoading == widget.isLoading &&
          _skeletonHasGlobalKey(entry.element),
    );
    final child = _currentChild;
    final entry = reusable < 0
        ? _SkeletonFadeEntry(
            widget.isLoading,
            child,
            AnimationController(vsync: this),
          )
        : _departing.removeAt(reusable);
    entry.child = child;
    if (widget.groupLeaving) {
      entry.leave(widget.exit);
    } else {
      entry.enter(widget.enter);
    }
    return entry;
  }

  @override
  void didUpdateWidget(_SkeletonSwap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.transitionsEnabled) _disposeDeparting();
    // Native mounts the pulse in its own animated wrapper, so changing
    // between pulse and the other modes replaces the loading view.
    final changesPulseWrapper =
        widget.isLoading &&
        (widget.variant == HeroSkeletonVariant.pulse) !=
            (oldWidget.variant == HeroSkeletonVariant.pulse);
    if (widget.isLoading == oldWidget.isLoading && !changesPulseWrapper) {
      _current.child = _currentChild;
      if (!widget.transitionsEnabled) {
        _current.progress.value = widget.groupLeaving ? 0 : 1;
      } else if (widget.groupLeaving != oldWidget.groupLeaving) {
        if (widget.groupLeaving) {
          _current.leave(oldWidget.exit);
        } else {
          _current.enter(widget.enter);
        }
      }
      return;
    }

    final previous = _current;
    if (!widget.transitionsEnabled || oldWidget.exit.total == Duration.zero) {
      previous.progress.dispose();
    } else {
      _departing.add(previous);
      previous.leave(oldWidget.exit).whenComplete(() {
        if (!mounted ||
            !_departing.contains(previous) ||
            previous.progress.status != AnimationStatus.dismissed) {
          return;
        }
        setState(() => _departing.remove(previous));
        previous.progress.dispose();
      });
    }
    _current = _enter();
  }

  void _disposeDeparting() {
    for (final entry in _departing) {
      entry.progress.dispose();
    }
    _departing.clear();
  }

  @override
  void dispose() {
    _disposeDeparting();
    _current.progress.dispose();
    super.dispose();
  }

  Widget _layer(_SkeletonFadeEntry entry, {bool outgoing = false}) {
    final value = entry.value;
    final child =
        entry.builder?.call(context, value, entry.child) ??
        FadeTransition(
          opacity: value,
          alwaysIncludeSemantics: true,
          child: entry.child,
        );
    return _SkeletonSwapLayer(
      outgoing: outgoing,
      tickChild: !widget.groupLeaving && (!outgoing || !entry.isLoading),
      loadingLayout: entry.isLoading && !outgoing ? _loadingLayout : null,
      onMount: (element) => entry.element = element,
      child: KeyedSubtree(key: ObjectKey(entry), child: child),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: AlignmentDirectional.topStart,
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      for (final entry in _departing) _layer(entry, outgoing: true),
      _layer(_current),
    ],
  );
}

class _SkeletonFadeEntry {
  _SkeletonFadeEntry(this.isLoading, this.child, this.progress);

  final bool isLoading;
  Widget child;
  final AnimationController progress;
  HeroSkeletonTransitionBuilder? builder;
  late Animatable<double> _motion;
  late Animation<double> value;
  Element? element;

  void enter(_SkeletonPhase phase) {
    final curve = heroDelayedCurve(
      phase.transition.curve,
      phase.delay,
      phase.total,
    );
    _configure(phase, CurveTween(curve: curve));
    progress.forward(from: 0);
  }

  TickerFuture leave(_SkeletonPhase phase) {
    final enteringDuration = progress.duration;
    if (phase.delay > Duration.zero &&
        progress.status == AnimationStatus.forward &&
        progress.isAnimating &&
        enteringDuration != null &&
        enteringDuration > Duration.zero) {
      _configure(
        phase,
        HeroInterruptedExit(
          entrance: _motion,
          entranceProgress: progress.value,
          entranceDuration: enteringDuration,
          delay: phase.delay,
          duration: phase.total - phase.delay,
          curve: phase.transition.curve,
        ),
      );
    } else {
      final curve = phase.transition.curve;
      final timed = phase.delay > Duration.zero
          ? heroDelayedCurve(curve.flipped, phase.delay, phase.total).flipped
          : curve;
      _configure(phase, CurveTween(curve: timed));
    }
    return progress.reverse(from: 1);
  }

  void _configure(_SkeletonPhase phase, Animatable<double> motion) {
    builder = phase.transition.builder;
    progress.duration = phase.total;
    _motion = motion;
    value = progress.drive(motion);
  }
}

class _SkeletonSwapLayer extends StatelessWidget {
  _SkeletonSwapLayer({
    required this.child,
    this.outgoing = false,
    this.tickChild = true,
    this.loadingLayout,
    this.onMount,
  }) : super(key: child.key);

  final Widget child;
  final bool outgoing;
  final bool tickChild;
  final _SkeletonLoadingLayout? loadingLayout;
  final ValueChanged<Element>? onMount;

  @override
  StatelessElement createElement() {
    final element = super.createElement();
    onMount?.call(element);
    return element;
  }

  @override
  Widget build(BuildContext context) => Positioned(
    top: outgoing ? 0 : null,
    left: outgoing ? 0 : null,
    right: outgoing ? 0 : null,
    child: _SkeletonSwapBounds(
      outgoing: outgoing,
      loadingLayout: loadingLayout,
      child: TickerMode(
        enabled: tickChild,
        child: IgnorePointer(
          ignoring: outgoing,
          child: ExcludeSemantics(
            excluding: outgoing,
            child: ExcludeFocus(excluding: outgoing, child: child),
          ),
        ),
      ),
    ),
  );
}

class _SkeletonSwapBounds extends SingleChildRenderObjectWidget {
  const _SkeletonSwapBounds({
    required this.outgoing,
    required this.loadingLayout,
    required super.child,
  });

  final bool outgoing;
  final _SkeletonLoadingLayout? loadingLayout;

  @override
  _RenderSkeletonSwapBounds createRenderObject(BuildContext context) =>
      _RenderSkeletonSwapBounds(outgoing, loadingLayout);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSkeletonSwapBounds renderObject,
  ) => renderObject
    ..outgoing = outgoing
    ..loadingLayout = loadingLayout;
}

class _SkeletonLoadingLayout {
  // Native stores the first nonzero loading width and its parent-relative x
  // for the sweep origin. The highlighted view itself continues to resize.
  double? sweepStart;
}

class _RenderSkeletonSwapBounds extends RenderProxyBox {
  _RenderSkeletonSwapBounds(this._outgoing, this.loadingLayout);

  bool _outgoing;
  _SkeletonLoadingLayout? loadingLayout;
  ({BoxConstraints constraints, Size size})? _lastLayout;
  (RenderBox, Offset)? _lastOrigin;

  set outgoing(bool value) {
    if (value == _outgoing) return;
    _outgoing = value;
    markNeedsLayout();
  }

  // Skip the swap's stack and the paint/layout proxies between the skeleton
  // and the widget placing it among its siblings.
  RenderBox? get _layoutParent {
    var ancestor = parent?.parent;
    while (ancestor is RenderProxyBox || ancestor is RenderShiftedBox) {
      ancestor = ancestor?.parent;
    }
    return ancestor is RenderBox ? ancestor : null;
  }

  @override
  void performLayout() {
    final previous = _lastLayout;
    if (_outgoing && previous != null) {
      child?.layout(previous.constraints, parentUsesSize: true);
      size = constraints.constrain(previous.size);
      return;
    }
    super.performLayout();
    if (!_outgoing) _lastLayout = (constraints: constraints, size: size);
    if (_hasUnmeasuredPlaceholder) {
      // The parent sets its child's position after laying it out. Measure
      // after layout even when an entrance delay keeps the bone invisible.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) _measureLoadingLayout();
      });
    }
  }

  bool get _hasUnmeasuredPlaceholder =>
      loadingLayout != null &&
      loadingLayout!.sweepStart == null &&
      size.width > 0;

  void _measureLoadingLayout() {
    if (_hasUnmeasuredPlaceholder) {
      loadingLayout!.sweepStart = -(size.width + _skeletonLayoutOffset(parent));
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _measureLoadingLayout();
    final anchor = _layoutParent;
    if (!_outgoing) {
      _lastOrigin = anchor == null
          ? null
          : (anchor, localToGlobal(Offset.zero, ancestor: anchor));
    } else if (_lastOrigin case (
      final parent,
      final origin,
    ) when identical(parent, anchor)) {
      // A departing view keeps its last position in the same layout parent.
      offset += globalToLocal(origin, ancestor: parent);
    }
    super.paint(context, offset);
  }
}

Widget _loadingSemantics(String? label, Widget child) => Semantics(
  container: label != null,
  explicitChildNodes: label != null,
  liveRegion: label != null,
  label: label,
  child: child,
);

double _skeletonLayoutOffset(RenderObject? child) {
  var parent = child?.parent;
  while (parent is RenderProxyBox) {
    child = parent;
    parent = child.parent;
  }
  final data = child?.parentData;
  return data is BoxParentData ? data.offset.dx : 0;
}

class _SkeletonGroupScope extends InheritedWidget {
  const _SkeletonGroupScope({required this.group, required super.child});

  final HeroSkeletonGroup group;

  @override
  bool updateShouldNotify(_SkeletonGroupScope oldWidget) =>
      oldWidget.group._itemDefaults != group._itemDefaults;
}

class _SkeletonClock extends StatefulWidget {
  const _SkeletonClock({
    required this.variant,
    required this.builder,
    required this.shimmerSpeed,
    required this.curve,
    required this.animate,
    this.duration,
  });

  final HeroSkeletonVariant variant;
  final Duration? duration;
  final double shimmerSpeed;
  final Curve? curve;
  final bool animate;
  final Widget Function(Animation<double>? progress) builder;

  @override
  State<_SkeletonClock> createState() => _SkeletonClockState();
}

class _SkeletonClockState extends State<_SkeletonClock>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController.unbounded(vsync: this);
  Duration? _period;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateClock();
  }

  @override
  void didUpdateWidget(_SkeletonClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.variant != widget.variant ||
        oldWidget.duration != widget.duration ||
        oldWidget.shimmerSpeed != widget.shimmerSpeed ||
        oldWidget.curve != widget.curve ||
        oldWidget.animate != widget.animate) {
      _progress.stop();
      _updateClock();
    }
  }

  void _updateClock() {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.variant == HeroSkeletonVariant.none ||
        reduced ||
        !widget.animate) {
      if (_progress.isAnimating) _progress.stop();
      return;
    }

    final pulse = widget.variant == HeroSkeletonVariant.pulse;
    final base = widget.duration ?? Duration(milliseconds: pulse ? 1000 : 1500);
    final duration = pulse
        ? base
        : Duration(
            microseconds: (base.inMicroseconds / widget.shimmerSpeed).round(),
          );
    if (duration <= Duration.zero) return;
    if (!_progress.isAnimating || _period != duration) {
      _period = duration;
      _progress.animateWith(
        HeroNativeRepeatSimulation(
          duration: duration,
          curve:
              widget.curve ??
              (pulse ? const _SkeletonPulseCurve() : Curves.linear),
          reverse: pulse,
        ),
      );
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(_progress.isAnimating ? _progress : null);
}

class _SkeletonPulseCurve extends Curve {
  const _SkeletonPulseCurve();

  @override
  double transformInternal(double t) => t <= .5
      ? Curves.easeIn.transform(t * 2) / 2
      : 1 - Curves.easeIn.transform((1 - t) * 2) / 2;
}

class _SkeletonShape extends StatelessWidget {
  const _SkeletonShape({
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.color,
    required this.variant,
    required this.progress,
    required this.staticShimmer,
    required this.layout,
    this.highlightColor,
    this.pulseMinOpacity = .5,
    this.pulseMaxOpacity = 1,
  });

  final double width;
  final double height;
  final BorderRadiusGeometry? borderRadius;
  final Color? color, highlightColor;
  final double pulseMinOpacity, pulseMaxOpacity;
  final HeroSkeletonVariant variant;
  final Animation<double>? progress;
  final bool staticShimmer;
  final _SkeletonLoadingLayout layout;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final radius = borderRadius ?? BorderRadius.circular(tokens.controlRadius);
    final platform = Theme.of(context).platform;
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final background = HSVColor.fromColor(tokens.background);
    final shimmer =
        highlightColor ??
        background
            .withValue((background.value + (dark ? .1 : -.1)).clamp(0, 1))
            .toColor()
            .withValues(alpha: dark ? .1 : .75);
    return IgnorePointer(
      child: SizedBox(
        width: width,
        height: height,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _SkeletonPainter(
              radius.resolve(Directionality.maybeOf(context)),
              color ?? tokens.muted.withValues(alpha: .30),
              shimmer,
              // Android SVG gradients interpolate premultiplied color stops.
              !kIsWeb && platform == TargetPlatform.android
                  ? shimmer.withValues(alpha: 0)
                  : const Color(0x00ffffff),
              variant,
              progress,
              staticShimmer,
              MediaQuery.maybeSizeOf(context)?.width,
              layout,
              Directionality.maybeOf(context) == TextDirection.rtl,
              platform == TargetPlatform.iOS,
              pulseMinOpacity,
              pulseMaxOpacity,
            ),
          ),
        ),
      ),
    );
  }
}

class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter(
    this.radius,
    this.color,
    this.highlight,
    this.clearHighlight,
    this.variant,
    this.progress,
    this.staticShimmer,
    this.screenWidth,
    this.layout,
    this.rtl,
    this.continuous,
    this.pulseMinOpacity,
    this.pulseMaxOpacity,
  ) : super(repaint: progress);

  final BorderRadius radius;
  final Color color;
  final Color highlight, clearHighlight;
  final HeroSkeletonVariant variant;
  final Animation<double>? progress;
  final bool staticShimmer;
  final double? screenWidth;
  final _SkeletonLoadingLayout layout;
  final bool rtl;
  final bool continuous;
  final double pulseMinOpacity, pulseMaxOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final outline = radius.toRRect(rect);
    final path = continuous
        ? RoundedSuperellipseBorder(borderRadius: radius).getOuterPath(rect)
        : null;
    final phase = progress?.value;
    final fill = variant == HeroSkeletonVariant.pulse && phase != null
        ? color.withValues(
            alpha:
                color.a *
                (pulseMinOpacity +
                    (pulseMaxOpacity - pulseMinOpacity) *
                        phase.clamp(0.0, 1.0)),
          )
        : color;
    void paintShape(Paint paint) {
      if (path == null) {
        canvas.drawRRect(outline, paint);
      } else {
        canvas.drawPath(path, paint);
      }
    }

    paintShape(Paint()..color = fill);
    if (variant == HeroSkeletonVariant.shimmer &&
        (phase != null || staticShimmer)) {
      final start = layout.sweepStart ?? -size.width;
      final end = screenWidth ?? size.width;
      final direction = rtl ? 1 - (phase ?? 0) : phase ?? 0;
      final left = staticShimmer ? 0.0 : start + (end - start) * direction;
      final shader = LinearGradient(
        colors: [clearHighlight, highlight, clearHighlight],
      ).createShader(Rect.fromLTWH(left, 0, size.width, size.height));
      paintShape(Paint()..shader = shader);
    }
  }

  @override
  bool shouldRepaint(_SkeletonPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.color != color ||
      oldDelegate.highlight != highlight ||
      oldDelegate.clearHighlight != clearHighlight ||
      oldDelegate.variant != variant ||
      oldDelegate.progress != progress ||
      oldDelegate.staticShimmer != staticShimmer ||
      oldDelegate.screenWidth != screenWidth ||
      oldDelegate.rtl != rtl ||
      oldDelegate.continuous != continuous ||
      oldDelegate.pulseMinOpacity != pulseMinOpacity ||
      oldDelegate.pulseMaxOpacity != pulseMaxOpacity;
}
