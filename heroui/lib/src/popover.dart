// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'bottom_sheet.dart';
import 'controlled_dismissal.dart';
import 'popover_panel.dart';
import 'route_exit_barrier.dart';
import 'route_focus.dart';
import 'route_motion.dart';
import 'theme.dart';
import 'theme_background.dart';

export 'popover_panel.dart'
    show
        HeroPopoverAlignment,
        HeroPopoverPanel,
        HeroPopoverPlacement,
        HeroPopoverTransitionBuilder,
        HeroPopoverWidth;

/// A timed transition for one phase of the anchored panel or its overlay.
///
/// Apply any easing in [builder]. The progress passed to the builder runs from
/// zero to one, from hidden to shown on entry and shown to hidden on exit.
@immutable
class HeroPopoverTransition {
  const HeroPopoverTransition({required this.duration, required this.builder});

  final Duration duration;
  final HeroPopoverTransitionBuilder builder;
}

/// Controls motion for an anchored popover and its optional overlay.
@immutable
class HeroPopoverMotion {
  const HeroPopoverMotion({
    this.enabled = true,
    this.enter,
    this.exit,
    this.overlayEnter,
    this.overlayExit,
  });

  final bool enabled;
  final HeroPopoverTransition? enter, exit, overlayEnter, overlayExit;
}

/// Choose once when opening the popover. Resizing does not change its route.
enum HeroPopoverPresentation { anchored, sheet }

typedef HeroPopoverTriggerBuilder =
    Widget Function(
      BuildContext context,
      VoidCallback open,
      FocusNode focusNode,
    );

/// The controller is non-null in sheet presentation. Use it for a primary
/// vertical scroll view with fractional detents so dragging is coordinated
/// with the sheet. With an auto detent, return shrink-wrapping content.
/// In anchored presentation, size the content within the incoming constraints.
typedef HeroPopoverRouteBuilder =
    Widget Function(BuildContext context, ScrollController? sheetController);

typedef _PopoverLayout = ({
  HeroPopoverPlacement placement,
  HeroPopoverAlignment alignment,
  HeroPopoverWidth width,
  BoxConstraints constraints,
  String? semanticLabel,
  double offset,
  double alignOffset,
  bool showArrow,
  Color? outlineColor,
  Widget? background,
  bool flipOnCollision,
});

/// A trigger and its modal floating panel, or the same content in a bottom sheet.
class HeroPopover extends StatefulWidget {
  const HeroPopover({
    super.key,
    required this.triggerBuilder,
    required this.builder,
    this.isOpen,
    this.isDefaultOpen = false,
    this.onOpenChange,
    this.presentation = HeroPopoverPresentation.anchored,
    this.placement = HeroPopoverPlacement.bottom,
    this.alignment = HeroPopoverAlignment.center,
    this.width = HeroPopoverWidth.contentFit,
    this.constraints = const BoxConstraints(),
    this.isDismissible = true,
    this.focusNode,
    this.semanticLabel,
    this.detents = const [HeroSheetDetent.auto],
    this.initialDetent,
    this.offset = 9,
    this.alignOffset = 0,
    this.showArrow = false,
    this.outlineColor,
    this.background = defaultHeroThemeBackground,
    this.flipOnCollision = false,
    this.overlay,
    this.motion = const HeroPopoverMotion(),
  });

  /// Attach the supplied focus node and open callback to the trigger control.
  final HeroPopoverTriggerBuilder triggerBuilder;

  /// Builds the content, including updates from the owner while it is open.
  final HeroPopoverRouteBuilder builder;

  /// The open state when it is owned by the caller. When null, the popover
  /// manages its own state.
  final bool? isOpen;

  /// Whether an uncontrolled popover starts open.
  final bool isDefaultOpen;

  /// Reports changes requested by the trigger or by dismissal. Update [isOpen]
  /// in response when supplying it. A sheet reports user dismissal
  /// after its closing transition.
  final ValueChanged<bool>? onOpenChange;

  final HeroPopoverPresentation presentation;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;

  /// Sizing rule for anchored content. It can change while the panel is open.
  final HeroPopoverWidth width;
  final BoxConstraints constraints;
  final bool isDismissible;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final List<Object> detents;
  final double? initialDetent;

  /// The gap from the trigger to an anchored panel, in logical pixels.
  final double offset;

  /// A physical offset along the edge before applying the screen insets.
  final double alignOffset;
  final bool showArrow;
  final Color? outlineColor;

  /// Overrides the panel's theme background. Null suppresses the layer.
  final Widget? background;

  /// Allows the panel to change edges if there is more room opposite the trigger.
  final bool flipOnCollision;

  /// Optional decoration between an anchored panel and the underlying page.
  /// The route retains its standard dismissal and accessibility handling.
  final Widget? overlay;

  /// Entrance and exit transitions for anchored presentation.
  final HeroPopoverMotion motion;

  _PopoverLayout get _layout => (
    placement: placement,
    alignment: alignment,
    width: width,
    constraints: constraints,
    semanticLabel: semanticLabel,
    offset: offset,
    alignOffset: alignOffset,
    showArrow: showArrow,
    outlineColor: outlineColor,
    background: background,
    flipOnCollision: flipOnCollision,
  );

  /// Creates, but does not push, a route for the nearest Navigator.
  ///
  /// For anchored mode, [anchor] returns the current trigger rect in that
  /// Navigator's overlay coordinates. It is sampled after layout while open,
  /// so changes from scrolling, resizing, or repositioning do not replace the
  /// content or its focus. See [anchorRectOf] for measuring a widget. A missing
  /// rect temporarily centers the panel. Sheet mode ignores anchor geometry
  /// and uses [HeroBottomSheet.route].
  ///
  /// Keep this route to remove it without popping a newer route. Pop it with a
  /// typed result only when it is current. [returnFocus] is restored on normal
  /// dismissal if the originating route is current and the node still exists.
  /// [fadeOnlyOnExit] is sampled when an anchored popover starts dismissing.
  static PopupRoute<T> route<T>(
    BuildContext context, {
    required HeroPopoverRouteBuilder builder,
    required HeroPopoverPresentation presentation,
    Rect? Function()? anchor,
    HeroPopoverPlacement placement = HeroPopoverPlacement.bottom,
    HeroPopoverAlignment alignment = HeroPopoverAlignment.center,
    HeroPopoverWidth width = HeroPopoverWidth.contentFit,
    BoxConstraints constraints = const BoxConstraints(),
    bool isDismissible = true,
    FocusNode? returnFocus,
    String? semanticLabel,
    List<Object> detents = const [HeroSheetDetent.auto],
    double? initialDetent,
    double offset = 9,
    double alignOffset = 0,
    bool showArrow = false,
    Color? outlineColor,
    Widget? background = defaultHeroThemeBackground,
    bool decorateSurface = true,
    bool flipOnCollision = false,
    bool Function()? fadeOnlyOnExit,
    Widget? overlay,
    HeroPopoverMotion motion = const HeroPopoverMotion(),
  }) {
    if (presentation == HeroPopoverPresentation.sheet) {
      return HeroBottomSheet.route<T>(
        context,
        builder: builder,
        detents: detents,
        initialDetent: initialDetent,
        isDismissible: isDismissible,
        returnFocus: returnFocus,
        semanticLabel: semanticLabel,
        background: background,
      );
    }
    final navigation = Navigator.of(context);
    final themes = InheritedTheme.capture(
      from: context,
      to: navigation.context,
    );
    final tokens = HeroTheme.of(context);
    final brightness = HeroTheme.brightnessOf(context);
    final appearance = HeroTheme.appearanceOf(context);
    final direction = Directionality.of(context);
    final label =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        )?.modalBarrierDismissLabel ??
        'Dismiss';
    final (:reduceMotion, :scopedReduceMotion) = routeMotionSettingsOf(
      context,
      navigation,
    );
    final animate = motion.enabled && !reduceMotion;
    final anchoredMotion = animate
        ? motion
        : const HeroPopoverMotion(enabled: false);
    Widget wrap(Widget child) => preserveRouteReducedMotion(
      themes.wrap(Directionality(textDirection: direction, child: child)),
      reduceMotion: scopedReduceMotion,
    );
    return _HeroPopoverRoute<T>(
      dismissible: isDismissible,
      label: label,
      motion: anchoredMotion,
      overlay: overlay == null ? null : wrap(overlay),
      origin: ModalRoute.of(context),
      returnFocus: returnFocus,
      layout: (
        placement: placement,
        alignment: alignment,
        width: width,
        constraints: constraints,
        semanticLabel: semanticLabel,
        offset: offset,
        alignOffset: alignOffset,
        showArrow: showArrow,
        outlineColor: outlineColor,
        background: background,
        flipOnCollision: flipOnCollision,
      ),
      builder: (context, layout) => wrap(
        HeroTheme(
          mode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          light: tokens,
          dark: tokens,
          appearance: appearance,
          child: HeroControlScope(
            child: _AnchoredPanel(
              builder: builder,
              anchor: anchor,
              layout: layout,
              decorateSurface: decorateSurface,
              fadeOnlyOnExit: fadeOnlyOnExit,
              motion: anchoredMotion,
            ),
          ),
        ),
      ),
    );
  }

  /// Measures [context] relative to its nearest Navigator's overlay.
  ///
  /// Call after layout. Returns null if the anchor has not been laid out or
  /// has been removed.
  static Rect? anchorRectOf(BuildContext? context) {
    if (context == null || !context.mounted) return null;
    final box = context.findRenderObject();
    final overlay = Navigator.maybeOf(
      context,
    )?.overlay?.context.findRenderObject();
    if (box is! RenderBox ||
        !box.attached ||
        !box.hasSize ||
        overlay is! RenderBox ||
        !overlay.attached) {
      return null;
    }
    final start = box.localToGlobal(Offset.zero, ancestor: overlay);
    final end = box.localToGlobal(
      box.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );
    if (!start.isFinite || !end.isFinite) return null;
    return Rect.fromPoints(start, end);
  }

  @override
  State<HeroPopover> createState() => _HeroPopoverState();
}

class _HeroPopoverState extends State<HeroPopover> {
  final _triggerKey = GlobalKey();
  final _ownFocus = FocusNode(debugLabel: 'HeroPopover trigger');
  late final _contentBuilder = ValueNotifier(widget.builder);
  PopupRoute<void>? _route;
  late bool _localOpen;
  bool _closingByOwner = false;
  bool _dismissedWhileOpen = false;

  bool get _isOpen => widget.isOpen ?? _localOpen;

  @override
  void initState() {
    super.initState();
    _localOpen = widget.isDefaultOpen;
    if (_isOpen) _syncRouteAfterLayout();
  }

  void _requestOpen(bool open) {
    if (_isOpen == open) return;
    if (widget.isOpen == null) {
      setState(() {
        _localOpen = open;
        _dismissedWhileOpen = false;
      });
      if (_route == null && open) _present();
    }
    widget.onOpenChange?.call(open);
  }

  void _syncRouteAfterLayout() {
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = _route;
      if (_isOpen) {
        if (route == null && !_dismissedWhileOpen) {
          _present();
        } else if (route?.isActive == true) {
          _contentBuilder.value = widget.builder;
          if (route is _HeroPopoverRoute<void>) {
            route._layout.value = widget._layout;
          }
        }
      } else if (route != null) {
        _closingByOwner = true;
        if (route.isCurrent && !route.willHandlePopInternally) {
          route.navigator!.pop();
        } else if (route.isActive) {
          route.navigator?.removeRoute(route);
        }
      }
    });
    binding.ensureVisualUpdate();
  }

  void _present() {
    final origin = _triggerKey.currentContext ?? context;
    _contentBuilder.value = widget.builder;
    final route = HeroPopover.route<void>(
      origin,
      builder: (context, scrollController) {
        if (!mounted) return const SizedBox.shrink();
        return ValueListenableBuilder(
          valueListenable: _contentBuilder,
          builder: (context, builder, _) => builder(context, scrollController),
        );
      },
      presentation: widget.presentation,
      anchor: () => HeroPopover.anchorRectOf(_triggerKey.currentContext),
      placement: widget.placement,
      alignment: widget.alignment,
      width: widget.width,
      constraints: widget.constraints,
      isDismissible: widget.isDismissible,
      returnFocus: widget.focusNode ?? _ownFocus,
      semanticLabel: widget.semanticLabel,
      detents: widget.detents,
      initialDetent: widget.initialDetent,
      offset: widget.offset,
      alignOffset: widget.alignOffset,
      showArrow: widget.showArrow,
      outlineColor: widget.outlineColor,
      background: widget.background,
      flipOnCollision: widget.flipOnCollision,
      overlay: widget.overlay,
      motion: widget.motion,
    );
    if (route case final ControlledDismissal<void> dismissal) {
      dismissal.shouldRequestDismissal = () => mounted && widget.isOpen != null;
      dismissal.onDismissRequested = () => _requestOpen(false);
    }
    _route = route;
    Navigator.of(origin).push(route);
    final dismissal = route is _HeroPopoverRoute<void>
        ? route.popped
        : route.completed;
    dismissal.then((_) {
      if (!mounted ||
          !identical(_route, route) ||
          _closingByOwner ||
          !_isOpen) {
        return;
      }
      setState(() {
        _dismissedWhileOpen = widget.isOpen != null;
        if (widget.isOpen == null) _localOpen = false;
      });
      widget.onOpenChange?.call(false);
    });
    route.completed.then((_) {
      if (!mounted || !identical(_route, route)) return;
      _route = null;
      _closingByOwner = false;
      if (_isOpen && !_dismissedWhileOpen) _syncRouteAfterLayout();
    });
  }

  @override
  void didUpdateWidget(covariant HeroPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasOpen = oldWidget.isOpen ?? _localOpen;
    if (oldWidget.isOpen != null && widget.isOpen == null) {
      _localOpen = wasOpen && !_dismissedWhileOpen;
    }
    if (_isOpen != wasOpen) {
      _dismissedWhileOpen = false;
      _syncRouteAfterLayout();
    } else if (_isOpen &&
        (widget.builder != oldWidget.builder ||
            widget._layout != oldWidget._layout)) {
      _syncRouteAfterLayout();
    }
  }

  @override
  void dispose() {
    final route = _route;
    if (route != null) {
      // Disposal can happen while the Navigator is processing a route change.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
    _contentBuilder.dispose();
    _ownFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    key: _triggerKey,
    expanded: _isOpen && !_dismissedWhileOpen,
    child: widget.triggerBuilder(
      context,
      () => _requestOpen(true),
      widget.focusNode ?? _ownFocus,
    ),
  );
}

class _HeroPopoverRoute<T> extends PopupRoute<T> with ControlledDismissal<T> {
  _HeroPopoverRoute({
    required this.builder,
    required bool dismissible,
    required String label,
    required this.motion,
    required this.overlay,
    required this.origin,
    required _PopoverLayout layout,
    this.returnFocus,
  }) : barrierDismissible = dismissible,
       barrierLabel = label,
       _layout = ValueNotifier(layout),
       super(
         requestFocus: true,
         traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
       );

  final Widget Function(BuildContext, _PopoverLayout) builder;
  final ValueNotifier<_PopoverLayout> _layout;
  final ModalRoute<dynamic>? origin;
  final FocusNode? returnFocus;
  final HeroPopoverMotion motion;
  final Widget? overlay;

  @override
  final bool barrierDismissible;
  @override
  final String barrierLabel;
  @override
  Duration get transitionDuration => _totalDuration(
    motion.enter?.duration ?? heroPopoverEnterDuration,
    motion.overlayEnter?.duration ?? heroPopoverEnterDuration,
  );
  @override
  Color? get barrierColor => null;

  @override
  Duration get reverseTransitionDuration => _totalDuration(
    motion.exit?.duration ?? heroPopoverExitDuration,
    motion.overlayExit?.duration ?? heroPopoverExitDuration,
  );

  Duration _totalDuration(Duration panel, Duration backdrop) {
    if (!motion.enabled) return Duration.zero;
    assert(!panel.isNegative && !backdrop.isNegative);
    return overlay == null || panel >= backdrop ? panel : backdrop;
  }

  @override
  Widget buildModalBarrier() {
    final barrier = super.buildModalBarrier();
    final backdrop = overlay;
    if (backdrop == null) return barrier;
    final routeMotion = animation!;
    final visual = !motion.enabled
        ? backdrop
        : AnimatedBuilder(
            animation: routeMotion,
            child: backdrop,
            builder: (context, child) {
              final exiting =
                  routeMotion.status == AnimationStatus.reverse ||
                  routeMotion.status == AnimationStatus.dismissed;
              final entrance = exiting
                  ? 1.0
                  : _phaseProgress(
                      routeMotion.value,
                      transitionDuration,
                      motion.overlayEnter?.duration ?? heroPopoverEnterDuration,
                    );
              final exit = exiting
                  ? _phaseProgress(
                      1 - routeMotion.value,
                      reverseTransitionDuration,
                      motion.overlayExit?.duration ?? heroPopoverExitDuration,
                    )
                  : 0.0;
              return buildHeroPopoverOverlayFrame(
                context,
                child!,
                entrance: entrance,
                exit: exit,
                enterBuilder: motion.overlayEnter?.builder,
                exitBuilder: motion.overlayExit?.builder,
              );
            },
          );
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(child: IgnorePointer(child: visual)),
        barrier,
      ],
    );
  }

  @override
  Iterable<OverlayEntry> createOverlayEntries() sync* {
    yield* super.createOverlayEntries();
    yield createRouteExitBarrier(this);
  }

  @override
  bool didPop(T? result) {
    if (!willHandlePopInternally) {
      // The native portal starts a full exit even if its content is still
      // entering. The panel keeps its independent entrance progress.
      controller!.value = 1;
    }
    final popped = super.didPop(result);
    if (popped) {
      restoreOverlayTriggerFocus(completed, origin, returnFocus);
    }
    return popped;
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => ValueListenableBuilder(
    valueListenable: _layout,
    builder: (context, layout, _) => builder(context, layout),
  );

  @override
  void dispose() {
    _layout.dispose();
    super.dispose();
  }
}

double _phaseProgress(double progress, Duration total, Duration phase) =>
    phase == Duration.zero
    ? 1
    : (progress * total.inMicroseconds / phase.inMicroseconds).clamp(0.0, 1.0);

class _PopoverRemainingExit extends Animatable<double> {
  _PopoverRemainingExit(this.totalDuration, this.panelDuration);

  final Duration totalDuration, panelDuration;

  @override
  double transform(double t) =>
      1 - _phaseProgress(1 - t, totalDuration, panelDuration);
}

class _AnchoredPanel extends StatefulWidget {
  const _AnchoredPanel({
    required this.builder,
    required this.anchor,
    required this.layout,
    required this.decorateSurface,
    required this.fadeOnlyOnExit,
    required this.motion,
  });

  final HeroPopoverRouteBuilder builder;
  final Rect? Function()? anchor;
  final _PopoverLayout layout;
  final bool decorateSurface;
  final bool Function()? fadeOnlyOnExit;
  final HeroPopoverMotion motion;

  @override
  State<_AnchoredPanel> createState() => _AnchoredPanelState();
}

class _AnchoredPanelState extends State<_AnchoredPanel>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(vsync: this);
  Animation<double>? _routeMotion;
  Animation<double>? _exit;
  Rect? _anchor;
  late bool _sampled = widget.anchor == null;
  bool _entranceScheduled = false;
  bool _fadeOnlyOnExit = false;

  @override
  void initState() {
    super.initState();
    _sampleAnchor();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    final animation = route?.animation;
    if (identical(animation, _routeMotion)) return;
    _routeMotion?.removeStatusListener(_routeStatusChanged);
    _routeMotion = animation;
    _routeMotion?.addStatusListener(_routeStatusChanged);
    final motion = widget.motion;
    _entrance.duration = motion.enabled
        ? motion.enter?.duration ?? heroPopoverEnterDuration
        : Duration.zero;
    _exit = animation?.drive(
      _PopoverRemainingExit(
        route?.reverseTransitionDuration ?? Duration.zero,
        motion.exit?.duration ?? heroPopoverExitDuration,
      ),
    );
    if (_sampled) _startEntranceAfterLayout();
  }

  void _startEntranceAfterLayout() {
    if (_entranceScheduled) return;
    _entranceScheduled = true;
    if (_entrance.duration == Duration.zero) {
      _entrance.value = 1;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final status = _routeMotion?.status;
      if (mounted &&
          (status == AnimationStatus.forward ||
              status == AnimationStatus.completed)) {
        _entrance.forward();
      }
    });
  }

  void _routeStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.reverse) {
      _entrance.stop();
      setState(() => _fadeOnlyOnExit = widget.fadeOnlyOnExit?.call() ?? false);
    }
  }

  // This follows changes already drawing frames (including ancestor scroll)
  // without driving an idle ticker or requiring a specific Scrollable.
  void _sampleAnchor() {
    final read = widget.anchor;
    if (read == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _routeMotion?.status == AnimationStatus.reverse) return;
      final next = read();
      if (!_sampled || next != _anchor) {
        setState(() {
          _sampled = true;
          _anchor = next;
        });
        _startEntranceAfterLayout();
      }
      _sampleAnchor();
    });
  }

  @override
  void dispose() {
    _routeMotion?.removeStatusListener(_routeStatusChanged);
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_sampled) return const SizedBox.shrink();
    final status = _routeMotion?.status;
    final exiting =
        status == AnimationStatus.reverse ||
        status == AnimationStatus.dismissed;
    final layout = widget.layout;
    return HeroPopoverPanel(
      animation: _entrance,
      exitAnimation: exiting ? _exit : null,
      enterTransition: widget.motion.enabled
          ? widget.motion.enter?.builder
          : null,
      exitTransition: widget.motion.enabled
          ? widget.motion.exit?.builder
          : null,
      fadeOnlyOnExit: _fadeOnlyOnExit,
      anchor: _anchor,
      placement: layout.placement,
      alignment: layout.alignment,
      width: layout.width,
      constraints: layout.constraints,
      semanticLabel: layout.semanticLabel ?? 'Popover',
      modal: true,
      offset: layout.offset,
      alignOffset: layout.alignOffset,
      showArrow: layout.showArrow,
      outlineColor: layout.outlineColor,
      background: layout.background,
      decorateSurface: widget.decorateSurface,
      flipOnCollision: layout.flipOnCollision,
      child: Builder(builder: (context) => widget.builder(context, null)),
    );
  }
}
