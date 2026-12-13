import 'dart:async';
import 'dart:ui' as ui;

// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart'
    show
        DeviceGestureSettings,
        DragGestureRecognizer,
        PanGestureRecognizer,
        PointerDownEvent,
        PointerEvent,
        VerticalDragGestureRecognizer;

import 'animation_curve.dart';
import 'close_button.dart';
import 'controlled_dismissal.dart';
import 'dialog_exit_focus.dart';
import 'glass_view.dart';
import 'input.dart' show HeroInput;
import 'overlay_shadow.dart';
import 'route_exit_barrier.dart';
import 'route_motion.dart';
import 'spring_curve.dart';
import 'theme.dart';
import 'theme_background.dart';

part 'dialog_swipe.dart';

typedef HeroDialogTriggerBuilder =
    Widget Function(BuildContext context, VoidCallback toggle);
typedef HeroDialogContentBuilder =
    Widget Function(BuildContext context, VoidCallback close);

/// Wraps the panel with visibility from zero to one on entry and one to zero
/// on exit. Each builder receives one during the opposite phase so the panel
/// can retain its state throughout both transitions.
typedef HeroDialogTransitionBuilder =
    Widget Function(
      BuildContext context,
      Animation<double> visibility,
      Widget child,
    );

/// A timed entrance or exit for the dialog panel.
@immutable
class HeroDialogTransition {
  const HeroDialogTransition({required this.duration, required this.builder});

  final Duration duration;
  final HeroDialogTransitionBuilder builder;
}

/// Configures panel transitions and the backdrop's independent timing.
@immutable
class HeroDialogMotion {
  const HeroDialogMotion({
    this.enabled = true,
    this.enter,
    this.exit,
    this.backdropEnterDuration,
    this.backdropExitDuration,
  });

  final bool enabled;
  final HeroDialogTransition? enter, exit;
  final Duration? backdropEnterDuration, backdropExitDuration;
}

/// Presents a modal from a trigger or a caller-owned open state.
///
/// Use [HeroDialogSurface] to lay out the panel in [builder]. The initiating
/// [HeroTheme] is captured when the dialog opens. Use [show] for an imperative
/// dialog that returns a typed result.
final class HeroDialog extends StatefulWidget {
  const HeroDialog({
    super.key,
    required this.triggerBuilder,
    required this.builder,
    this.isOpen,
    this.isDefaultOpen = false,
    this.onOpenChange,
    this.dismissible = true,
    this.blurBackdrop,
    this.useRootNavigator = false,
    this.useSafeArea = true,
    this.slideFromBelow = false,
    this.scaleFromSurface = true,
    this.openDuration = const Duration(milliseconds: 200),
    this.closeDuration = const Duration(milliseconds: 150),
    this.backdropBuilder,
    this.motion = const HeroDialogMotion(),
  });

  /// Builds the trigger with a callback to request the opposite open state.
  final HeroDialogTriggerBuilder triggerBuilder;

  /// Builds the panel with a close callback that respects [isOpen].
  final HeroDialogContentBuilder builder;

  /// The caller-owned open state. Leave null to manage visibility locally.
  final bool? isOpen;

  /// Whether an uncontrolled dialog starts open.
  final bool isDefaultOpen;

  /// Reports requests to open and close. Update [isOpen] when supplying it.
  final ValueChanged<bool>? onOpenChange;

  /// Enables outside taps, Escape and swipes to close the panel.
  final bool dismissible;
  final bool? blurBackdrop;
  final bool useRootNavigator, useSafeArea, slideFromBelow, scaleFromSurface;
  final Duration openDuration, closeDuration;
  final Widget Function(BuildContext, Animation<double>)? backdropBuilder;
  final HeroDialogMotion motion;

  @override
  State<HeroDialog> createState() => _HeroDialogState();

  /// Opens a modal and completes with the result passed to [Navigator.pop].
  ///
  /// [initialFocus] can name a focus node owned by a control in this dialog.
  /// If omitted or unattached, the close button receives initial focus.
  ///
  /// When [dismissible] is false, outside taps, Escape and swipes do not dismiss it.
  /// The close button, explicit actions and platform back remain available.
  static Future<T?> show<T>(
    BuildContext context, {
    required Widget title,
    required Widget body,
    Widget? footer,
    Widget? leading,
    FocusNode? initialFocus,
    bool dismissible = true,
    String closeLabel = 'Close',
    bool showCloseButton = true,
    bool? blurBackdrop,
    Widget? background = defaultHeroThemeBackground,
    bool swipeDismissible = true,
    HeroDialogMotion motion = const HeroDialogMotion(),
  }) => Navigator.of(context).push(
    route<T>(
      context,
      title: title,
      body: body,
      footer: footer,
      leading: leading,
      showCloseButton: showCloseButton,
      blurBackdrop: blurBackdrop,
      background: background,
      swipeDismissible: swipeDismissible,
      initialFocus: initialFocus,
      dismissible: dismissible,
      closeLabel: closeLabel,
      motion: motion,
    ),
  );

  /// Creates the same modal route as [show], without pushing it.
  ///
  /// Use this when the caller needs to track or remove its own route. Push
  /// it on the nearest [Navigator] for the supplied context, or the root
  /// navigator when [useRootNavigator] is true.
  static DialogRoute<T> route<T>(
    BuildContext context, {
    required Widget title,
    required Widget body,
    Widget? footer,
    Widget? leading,
    FocusNode? initialFocus,
    bool dismissible = true,
    String closeLabel = 'Close',
    bool showCloseButton = true,
    bool? blurBackdrop,
    Widget? background = defaultHeroThemeBackground,
    bool swipeDismissible = true,
    bool useRootNavigator = false,
    HeroDialogMotion motion = const HeroDialogMotion(),
  }) => contentRoute<T>(
    context,
    builder: (_) => _DialogPanel(
      title: title,
      body: body,
      footer: footer,
      leading: leading,
      showCloseButton: showCloseButton,
      initialFocus: initialFocus,
      closeLabel: closeLabel,
      swipeDismissible: swipeDismissible,
      background: background,
    ),
    dismissible: dismissible,
    blurBackdrop: blurBackdrop,
    useRootNavigator: useRootNavigator,
    useSafeArea: false,
    scaleFromSurface: true,
    motion: motion,
  );

  /// Creates a dialog route whose builder supplies its complete panel.
  ///
  /// The route retains modal dismissal, focus traversal and transitions.
  /// A [backdropBuilder] paints behind the barrier and receives its visibility.
  /// Set [useSafeArea] to false if the panel manages its own insets.
  /// Use [slideFromBelow] for a panel that also translates during entry and exit.
  /// Use [scaleFromSurface] with [HeroDialogSurface] to center the scale
  /// transition on the panel.
  static DialogRoute<T> contentRoute<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool dismissible = true,
    bool? blurBackdrop,
    bool useRootNavigator = false,
    bool useSafeArea = true,
    bool slideFromBelow = false,
    bool scaleFromSurface = false,
    Duration openDuration = const Duration(milliseconds: 200),
    Duration closeDuration = const Duration(milliseconds: 150),
    Widget Function(BuildContext, Animation<double>)? backdropBuilder,
    HeroDialogMotion motion = const HeroDialogMotion(),
  }) {
    final tokens = HeroTheme.of(context);
    final brightness = HeroTheme.brightnessOf(context);
    final appearance = HeroTheme.appearanceOf(context);
    final glassBackdrop =
        heroNativeGlassAvailable &&
        (blurBackdrop ?? (appearance == HeroThemeAppearance.glass));
    final direction = Directionality.of(context);
    final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
    final (:reduceMotion, :scopedReduceMotion) = routeMotionSettingsOf(
      context,
      navigator,
    );
    final localizations =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) ??
        const DefaultMaterialLocalizations();
    return _HeroDialogRoute<T>(
      context: context,
      reduceMotion: !motion.enabled || reduceMotion,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      requestFocus: true,
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
      barrierLabel: localizations.modalBarrierDismissLabel,
      barrierDismissible: dismissible,
      barrierColor:
          blurBackdrop == true || glassBackdrop || backdropBuilder != null
          ? Colors.transparent
          : const Color(0x33000000),
      blurBackdrop: blurBackdrop ?? false,
      backdropBuilder: backdropBuilder == null || !scopedReduceMotion
          ? backdropBuilder
          : (_, visibility) => preserveRouteReducedMotion(
              Builder(
                builder: (context) => backdropBuilder(context, visibility),
              ),
              reduceMotion: true,
            ),
      glassBackdrop: glassBackdrop ? brightness : null,
      slideFromBelow: slideFromBelow,
      scaleFromSurface: scaleFromSurface,
      openDuration: openDuration,
      closeDuration: closeDuration,
      motion: motion,
      useSafeArea: useSafeArea,
      builder: (_) => preserveRouteReducedMotion(
        HeroTheme(
          mode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          light: tokens,
          dark: tokens,
          appearance: appearance,
          child: Directionality(
            textDirection: direction,
            child: Builder(builder: builder),
          ),
        ),
        reduceMotion: scopedReduceMotion,
      ),
    );
  }
}

class _HeroDialogState extends State<HeroDialog> {
  late final _builder = ValueNotifier(widget.builder);
  late bool _localOpen;
  DialogRoute<void>? _route;
  bool _closingByOwner = false;
  bool _dismissedWhileOpen = false;

  bool get _open => widget.isOpen ?? _localOpen;

  @override
  void initState() {
    super.initState();
    _localOpen = widget.isDefaultOpen;
    if (_open) _syncAfterLayout();
  }

  @override
  void didUpdateWidget(HeroDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasOpen = oldWidget.isOpen ?? _localOpen;
    if (oldWidget.isOpen != null && widget.isOpen == null) {
      _localOpen = false;
    }
    if (wasOpen != _open) _dismissedWhileOpen = false;
    if (wasOpen != _open || _open && oldWidget.builder != widget.builder) {
      _syncAfterLayout();
    }
  }

  void _requestOpen(bool open) {
    if (_open == open) return;
    if (widget.isOpen == null) {
      setState(() => _localOpen = open);
      _syncAfterLayout();
    }
    widget.onOpenChange?.call(open);
  }

  void _toggle() {
    if (mounted) _requestOpen(!_open);
  }

  void _syncAfterLayout() {
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = _route;
      if (_open) {
        _builder.value = widget.builder;
        if (route == null && !_dismissedWhileOpen) _show();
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

  void _show() {
    late final DialogRoute<void> route;
    route = HeroDialog.contentRoute<void>(
      context,
      builder: (context) {
        if (!mounted) return const SizedBox.shrink();
        return ValueListenableBuilder(
          valueListenable: _builder,
          builder: (context, buildContent, _) => buildContent(context, () {
            if (mounted && identical(route, _route)) _requestOpen(false);
          }),
        );
      },
      dismissible: widget.dismissible,
      blurBackdrop: widget.blurBackdrop,
      useRootNavigator: widget.useRootNavigator,
      useSafeArea: widget.useSafeArea,
      slideFromBelow: widget.slideFromBelow,
      scaleFromSurface: widget.scaleFromSurface,
      openDuration: widget.openDuration,
      closeDuration: widget.closeDuration,
      motion: widget.motion,
      backdropBuilder: widget.backdropBuilder,
    );
    if (route case final ControlledDismissal<void> dismissal) {
      dismissal.shouldRequestDismissal = () => mounted && widget.isOpen == true;
      dismissal.onDismissRequested = () => _requestOpen(false);
    }
    _route = route;
    Navigator.of(context, rootNavigator: widget.useRootNavigator).push(route);
    route.popped.then((_) {
      if (!mounted || !identical(route, _route) || _closingByOwner || !_open) {
        return;
      }
      setState(() {
        _dismissedWhileOpen = widget.isOpen != null;
        if (widget.isOpen == null) _localOpen = false;
      });
      widget.onOpenChange?.call(false);
    });
    route.completed.then((_) {
      if (!mounted || !identical(route, _route)) return;
      _route = null;
      _closingByOwner = false;
      if (_open && !_dismissedWhileOpen) _syncAfterLayout();
    });
  }

  @override
  void dispose() {
    if (_route case final route?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
    _builder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    expanded: _open && !_dismissedWhileOpen,
    child: widget.triggerBuilder(context, _toggle),
  );
}

class _HeroDialogRoute<T> extends DialogRoute<T> with ControlledDismissal<T> {
  _HeroDialogRoute({
    required super.context,
    required super.builder,
    required super.themes,
    required super.requestFocus,
    required super.traversalEdgeBehavior,
    required super.barrierLabel,
    required super.barrierDismissible,
    required super.barrierColor,
    required super.useSafeArea,
    required this.reduceMotion,
    required this.blurBackdrop,
    required this.glassBackdrop,
    required this.slideFromBelow,
    required this.scaleFromSurface,
    required this.openDuration,
    required this.closeDuration,
    required this.motion,
    this.backdropBuilder,
  });

  static final _panelOpacity = CurveTween(curve: Curves.easeOut);
  static final _panelScale = Tween<double>(begin: .96, end: 1);

  final bool reduceMotion, blurBackdrop, slideFromBelow, scaleFromSurface;
  final Brightness? glassBackdrop;
  final Duration openDuration, closeDuration;
  final HeroDialogMotion motion;
  final Widget Function(BuildContext, Animation<double>)? backdropBuilder;
  final _dragProgress = ValueNotifier<double>(0);
  bool _exiting = false;
  BuildContext? _focusedInputAtExit;
  Duration get _panelEnterDuration => motion.enter?.duration ?? openDuration;
  Duration get _panelExitDuration => motion.exit?.duration ?? closeDuration;
  Duration get _backdropEnterDuration =>
      motion.backdropEnterDuration ?? openDuration;
  Duration get _backdropExitDuration =>
      motion.backdropExitDuration ?? closeDuration;
  HeroDialogTransitionBuilder? get _enterBuilder =>
      reduceMotion ? null : motion.enter?.builder;
  HeroDialogTransitionBuilder? get _exitBuilder =>
      reduceMotion ? null : motion.exit?.builder;
  late final _stockOpacity = _visibility(
    _panelEnterDuration,
    _panelExitDuration,
    enter: _enterBuilder == null,
    exit: _exitBuilder == null,
  ).drive(_panelOpacity);
  late final _entryVisibility = _visibility(
    _panelEnterDuration,
    _panelExitDuration,
    exit: false,
  );
  late final _exitVisibility = _visibility(
    _panelEnterDuration,
    _panelExitDuration,
    enter: false,
  );
  late final _backdropVisibility = _visibility(
    _backdropEnterDuration,
    _backdropExitDuration,
  );
  late final _surfaceScale = scaleFromSurface && !slideFromBelow
      ? _stockOpacity.drive(_panelScale)
      : null;

  @override
  void dispose() {
    _dragProgress.dispose();
    super.dispose();
  }

  @override
  Duration get transitionDuration => reduceMotion
      ? Duration.zero
      : _longest(_panelEnterDuration, _backdropEnterDuration);

  @override
  Duration get reverseTransitionDuration => reduceMotion
      ? Duration.zero
      : _longest(_panelExitDuration, _backdropExitDuration);

  Duration _longest(Duration panel, Duration backdrop) {
    assert(!panel.isNegative && !backdrop.isNegative);
    return panel >= backdrop ? panel : backdrop;
  }

  Animation<double> _visibility(
    Duration enterDuration,
    Duration exitDuration, {
    bool enter = true,
    bool exit = true,
  }) => animation!.drive(
    _DialogVisibility((value) {
      if (reduceMotion) return value;
      if (_exiting) {
        if (!exit) return 1;
        if (exitDuration == Duration.zero) return 0;
        final elapsed = (1 - value) * reverseTransitionDuration.inMicroseconds;
        return (1 - elapsed / exitDuration.inMicroseconds).clamp(0.0, 1.0);
      }
      if (!enter || enterDuration == Duration.zero) return 1;
      final elapsed = value * transitionDuration.inMicroseconds;
      return (elapsed / enterDuration.inMicroseconds).clamp(0.0, 1.0);
    }),
  );

  @override
  Iterable<OverlayEntry> createOverlayEntries() sync* {
    yield* super.createOverlayEntries();
    if (reverseTransitionDuration > Duration.zero) {
      yield createRouteExitBarrier(this);
    }
  }

  void _requestDismissal() {
    if (!isCurrent) return;
    if (needsDismissalRequest) {
      onDismissRequested?.call();
    } else {
      navigator?.pop();
    }
  }

  @override
  bool didPop(T? result) {
    final motion = controller!;
    if (!willHandlePopInternally) {
      _exiting = true;
      if (_panelExitDuration > Duration.zero && !reduceMotion) {
        final focusContext = FocusManager.instance.primaryFocus?.context;
        if (focusContext != null && focusContext.mounted) {
          focusContext.visitAncestorElements((element) {
            if (element.widget is! HeroInput) return true;
            _focusedInputAtExit = element;
            return false;
          });
        }
      }
      if (reverseTransitionDuration > Duration.zero &&
          motion.value > 0 &&
          motion.value < 1) {
        // Native exit keyframes start with the panel and backdrop fully shown.
        motion.value = 1;
      }
    }
    return super.didPop(result);
  }

  @override
  Curve get barrierCurve => heroNativeEaseInOutQuad;

  @override
  Widget buildModalBarrier() {
    final barrier = ValueListenableBuilder<double>(
      valueListenable: _dragProgress,
      child: _buildBarrierWithTiming(),
      builder: (_, progress, child) =>
          Opacity(opacity: 1 - progress.clamp(0.0, 1.0), child: child),
    );
    if (animation == null) return barrier;
    final motion = _backdropVisibility;
    if (backdropBuilder case final buildBackdrop?) {
      return Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: AnimatedBuilder(
              animation: Listenable.merge([motion, _dragProgress]),
              builder: (context, _) {
                final drag = _dragProgress.value;
                return buildBackdrop(
                  context,
                  drag == 0
                      ? motion
                      : AlwaysStoppedAnimation(motion.value * (1 - drag)),
                );
              },
            ),
          ),
          barrier,
        ],
      );
    }
    if (glassBackdrop case final brightness?) {
      final dark = brightness == Brightness.dark;
      return Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: AnimatedBuilder(
              animation: Listenable.merge([motion, _dragProgress]),
              builder: (_, _) => HeroIosBlurView(
                intensity:
                    (dark ? 75 : 50) *
                    barrierCurve.transform(motion.value) *
                    (1 - _dragProgress.value),
                tint: dark
                    ? HeroGlassTint.dark
                    : HeroGlassTint.systemUltraThinMaterialDark,
              ),
            ),
          ),
          barrier,
        ],
      );
    }
    if (!blurBackdrop) return barrier;
    return AnimatedBuilder(
      animation: Listenable.merge([motion, _dragProgress]),
      child: barrier,
      builder: (_, child) {
        final sigma =
            16 *
            Curves.easeOut.transform(motion.value) *
            (1 - _dragProgress.value);
        return BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: child,
        );
      },
    );
  }

  Widget _buildBarrierWithTiming() {
    final color = barrierColor;
    if (color == null ||
        color.a == 0 ||
        offstage ||
        reduceMotion ||
        (transitionDuration == _backdropEnterDuration &&
            reverseTransitionDuration == _backdropExitDuration)) {
      return super.buildModalBarrier();
    }
    return AnimatedModalBarrier(
      color: _backdropVisibility.drive(
        ColorTween(
          begin: color.withValues(alpha: 0),
          end: color,
        ).chain(CurveTween(curve: barrierCurve)),
      ),
      dismissible: barrierDismissible,
      semanticsLabel: barrierLabel,
      barrierSemanticsDismissible: semanticsDismissible,
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final opacity = _stockOpacity;
    final content = DialogExitFocus(input: _focusedInputAtExit, child: child);
    final entering =
        _enterBuilder?.call(context, _entryVisibility, content) ?? content;
    final panel =
        _exitBuilder?.call(context, _exitVisibility, entering) ?? entering;
    if (slideFromBelow) {
      return FadeTransition(
        opacity: opacity,
        child: AnimatedBuilder(
          animation: opacity,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, 25 * (1 - opacity.value)),
            child: child,
          ),
          child: panel,
        ),
      );
    }
    return FadeTransition(
      opacity: opacity,
      child: scaleFromSurface
          ? panel
          : ScaleTransition(scale: opacity.drive(_panelScale), child: panel),
    );
  }
}

class _DialogVisibility extends Animatable<double> {
  _DialogVisibility(this.resolve);

  final double Function(double) resolve;

  @override
  double transform(double t) => resolve(t);
}

/// The shaped surface for a custom [HeroDialog.contentRoute] panel.
///
/// A downward swipe can dismiss a dismissible Hero dialog. A scrollable child
/// keeps its own drag gestures while it can scroll.
class HeroDialogSurface extends StatelessWidget {
  const HeroDialogSurface({
    super.key,
    required this.child,
    this.alignment = Alignment.center,
    this.insetPadding = const EdgeInsets.all(20),
    this.maxWidth = 400,
    this.backgroundColor,
    this.background = defaultHeroThemeBackground,
    this.borderRadius,
    this.swipeDismissible = true,
  });

  final Widget child;
  final AlignmentGeometry alignment;
  final EdgeInsets insetPadding;
  final double maxWidth;
  final Color? backgroundColor;
  final Widget? background;
  final BorderRadius? borderRadius;
  final bool swipeDismissible;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final radius = borderRadius ?? BorderRadius.circular(tokens.surfaceRadius);
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final route = ModalRoute.of(context);
    final shape = ios
        ? RoundedSuperellipseBorder(borderRadius: radius)
        : RoundedRectangleBorder(borderRadius: radius);
    final layer = resolveHeroThemeBackground(
      context,
      background,
      fallbackColor: backgroundColor ?? tokens.overlay,
    );
    final surface = DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: dark ? null : heroOverlayShadows,
      ),
      child: Material(
        type: MaterialType.card,
        color: backgroundColor ?? tokens.overlay,
        shape: shape,
        clipBehavior: layer == null ? Clip.none : Clip.antiAlias,
        child: CustomPaint(
          foregroundPainter: dark ? HeroOverlayInsetShadowPainter(shape) : null,
          child: heroBackgroundBehind(layer, HeroControlScope(child: child)),
        ),
      ),
    );
    final panel =
        swipeDismissible &&
            route is _HeroDialogRoute &&
            route.barrierDismissible &&
            !route.reduceMotion
        ? _DialogSwipe(route: route, child: surface)
        : surface;
    final scale = route is _HeroDialogRoute ? route._surfaceScale : null;
    return Dialog(
      alignment: alignment,
      insetPadding: insetPadding,
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: SizedBox(
        width: maxWidth,
        child: scale == null
            ? panel
            : ScaleTransition(scale: scale, child: panel),
      ),
    );
  }
}

class _DialogPanel extends StatefulWidget {
  const _DialogPanel({
    required this.title,
    required this.body,
    required this.footer,
    required this.leading,
    required this.showCloseButton,
    required this.initialFocus,
    required this.closeLabel,
    required this.swipeDismissible,
    required this.background,
  });

  final Widget title;
  final Widget body;
  final Widget? footer, leading;
  final Widget? background;
  final bool showCloseButton, swipeDismissible;
  final FocusNode? initialFocus;
  final String closeLabel;

  @override
  State<_DialogPanel> createState() => _DialogPanelState();
}

class _DialogPanelState extends State<_DialogPanel> {
  final _closeFocus = FocusNode(debugLabel: 'HeroDialog close');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      final scope = FocusScope.of(context);
      final requested = widget.initialFocus;
      final attached =
          requested != null &&
          requested.context != null &&
          requested.ancestors.contains(scope) &&
          requested.canRequestFocus;
      if (attached) {
        requested.requestFocus();
      } else if (_closeFocus.context != null) {
        scope.autofocus(_closeFocus);
      }
    });
  }

  @override
  void dispose() {
    _closeFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final close = widget.showCloseButton
        ? HeroCloseButton(
            semanticLabel: widget.closeLabel,
            focusNode: _closeFocus,
            onPressed: () {
              if (ModalRoute.of(context) case final _HeroDialogRoute route) {
                route._requestDismissal();
              }
            },
          )
        : null;
    return HeroDialogSurface(
      swipeDismissible: widget.swipeDismissible,
      background: widget.background,
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.leading case final leading?) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: leading,
                    ),
                  ),
                  ?close,
                ],
              ),
              const SizedBox(height: 12),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Semantics(
                      container: true,
                      header: true,
                      namesRoute: true,
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          fontSize: 18,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          color: t.foreground,
                        ),
                        child: widget.title,
                      ),
                    ),
                  ),
                ),
                if (close != null && widget.leading == null) ...[
                  const SizedBox(width: 8),
                  close,
                ],
              ],
            ),
            const SizedBox(height: 8),
            DefaultTextStyle.merge(
              style: TextStyle(fontSize: 16, height: 1.5, color: t.muted),
              child: widget.body,
            ),
            if (widget.footer case final footer?) ...[
              const SizedBox(height: 16),
              footer,
            ],
          ],
        ),
      ),
    );
  }
}
