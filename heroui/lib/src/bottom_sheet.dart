import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart'
    show
        DeviceGestureSettings,
        DragStartBehavior,
        GestureBinding,
        GestureVelocityTrackerBuilder,
        MultitouchDragStrategy,
        PointerDownEvent,
        PointerEvent,
        PointerUpEvent,
        VerticalDragGestureRecognizer;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart' show Simulation, SpringSimulation;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show TickerCanceled, timeDilation;
import 'package:flutter/services.dart';

import 'glass_view.dart';
import 'ios_version.dart';
import 'route_focus.dart';
import 'route_motion.dart';
import 'sheet_body_pull.dart';
import 'spring_curve.dart';
import 'theme.dart';
import 'theme_background.dart';

/// Builds sheet content. Use the supplied controller for the primary vertical
/// scroll view so a touch drag first expands the sheet, then scrolls the content.
typedef HeroBottomSheetBuilder =
    Widget Function(BuildContext context, ScrollController controller);

/// A bottom sheet detent measured from the rendered content.
enum HeroSheetDetent {
  /// Fits the header and body, plus any footer that reserves space.
  auto,

  /// Reveals the header and footer, leaving the main body collapsed.
  peek,
}

/// The placement of a bottom sheet's footer.
enum HeroSheetFooterPosition {
  /// Reserves layout space below the body.
  relative,

  /// Floats above the body at the bottom of the sheet.
  absolute,
}

/// Which bottom obstructions the sheet reserves space for in its scroll body.
enum HeroSheetContentInsetAdjustment {
  /// Reserves the safe area and the absolute footer overlap.
  automatic(safeArea: true, footer: true),

  /// Reserves the safe area and allows content to scroll under the footer.
  safeArea(safeArea: true, footer: false),

  /// Reserves only the area covered by an absolute footer.
  footer(safeArea: false, footer: true),

  /// Allows content to scroll under the safe area and absolute footer.
  never(safeArea: false, footer: false);

  const HeroSheetContentInsetAdjustment({
    required bool safeArea,
    required bool footer,
  }) : _safeArea = safeArea,
       _footer = footer;

  final bool _safeArea;
  final bool _footer;
}

/// The sheet's live position while presenting, resizing, and dismissing.
typedef HeroSheetMotion = ({double progress, double detent, double index});

/// Builds a named route using [HeroBottomSheet.route].
typedef HeroNamedSheetRouteBuilder =
    PopupRoute<void> Function(BuildContext context, RouteSettings settings);

/// Registers sheet routes that descendants can present and control by name.
class HeroNamedSheetHost extends StatefulWidget {
  const HeroNamedSheetHost({
    super.key,
    required this.routes,
    required this.child,
  });

  final Map<String, HeroNamedSheetRouteBuilder> routes;
  final Widget child;

  @override
  State<HeroNamedSheetHost> createState() => _HeroNamedSheetHostState();
}

class _HeroNamedSheetHostState extends State<HeroNamedSheetHost> {
  final _presented = <String, _HeroSheetRoute<void>>{};

  Future<void> present(BuildContext context, String name) async {
    final existing = _presented[name];
    if (existing != null) {
      if (existing.isActive) await _waitForPresentation(existing);
      return;
    }
    final factory = widget.routes[name];
    if (factory == null) {
      throw StateError('No bottom sheet named "$name" is registered.');
    }

    final route = factory(context, RouteSettings(name: name));
    if (route is! _HeroSheetRoute<void>) {
      throw ArgumentError.value(
        route,
        'route',
        'Use HeroBottomSheet.route for named sheets.',
      );
    }
    Navigator.of(context).push(route);
    _presented[name] = route;
    unawaited(
      route.completed.then((_) {
        if (identical(_presented[name], route)) _presented.remove(name);
      }),
    );
    return _waitForPresentation(route);
  }

  Future<void> _waitForPresentation(_HeroSheetRoute<void> route) async {
    final animation = route.animation;
    if (animation == null || animation.status == AnimationStatus.completed) {
      return;
    }
    final ready = Completer<void>();
    void complete(AnimationStatus status) {
      if (!ready.isCompleted &&
          (status == AnimationStatus.completed ||
              status == AnimationStatus.dismissed)) {
        ready.complete();
      }
    }

    animation.addStatusListener(complete);
    try {
      await Future.any<void>([ready.future, route.popped]);
    } finally {
      animation.removeStatusListener(complete);
    }
  }

  _HeroSheetRoute<void> active(String name) {
    final route = _presented[name];
    if (route != null && route.isActive) return route;
    throw StateError('The bottom sheet "$name" is not presented.');
  }

  Future<void> dismiss(
    String name, {
    required bool includingSheet,
    required bool animated,
  }) async {
    final route = _presented[name];
    if (route != null) {
      await route.dismiss(includingSheet: includingSheet, animated: animated);
    } else if (!widget.routes.containsKey(name)) {
      throw StateError('No bottom sheet named "$name" is registered.');
    }
  }

  @override
  Widget build(BuildContext context) =>
      _NamedSheetScope(host: this, child: widget.child);
}

class _NamedSheetScope extends InheritedTheme {
  const _NamedSheetScope({required this.host, required super.child});

  final _HeroNamedSheetHostState host;

  static _HeroNamedSheetHostState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_NamedSheetScope>()?.host ??
      (throw FlutterError('No HeroNamedSheetHost above this context.'));

  @override
  bool updateShouldNotify(_NamedSheetScope oldWidget) => host != oldWidget.host;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      _NamedSheetScope(host: host, child: child);
}

/// A modal sheet sized by its resting detents or content. Android and iOS
/// evaluate fractional stops against the window. The sheet stays within the
/// viewport above the keyboard and inside the top and horizontal safe areas.
abstract final class HeroBottomSheet {
  /// Opens the sheet in the nearest navigator and completes with its result.
  ///
  /// [header] and [footer] stay visible as the body scrolls. They are optional.
  /// The lowest stop is used unless [initialDetent] or [initialDetentIndex] is
  /// supplied. Use [resize] to move to a stop from inside the sheet and
  /// [dismiss] to close it with its stack.
  /// With [fitContent], supply a shrink-wrapping body. A relative footer
  /// scrolls with it if it exceeds the viewport.
  /// With [HeroSheetFooterPosition.absolute], the footer overlays the body.
  /// [contentInsetAdjustment] controls which bottom obstructions the body
  /// clears. Include the body's [MediaQueryData.padding] when providing
  /// explicit padding for a scroll view built by [builder].
  /// Set [scrollingExpandsSheet] to false to scroll the body at its current
  /// detent on iOS and Android. Drag the header or handle to expand the sheet.
  /// When [scrollable] is false, return plain content from [builder]. A drag
  /// on the body moves the sheet directly, as it does on the handle.
  /// Set [draggable] to false to hide the handle and disable direct dragging.
  /// [resize] and [detentController] can still move the sheet. The body remains
  /// scrollable. On iOS, pulling down from the list's top can still collapse a
  /// higher detent.
  /// [background] paints behind the header, body and footer.
  /// [dimBlur] selects the backdrop material, with [dimOpacity] as its
  /// intensity. It takes precedence over [blurBackdrop].
  /// Set [dimmed] to false to keep the background interactive. With dimming
  /// enabled, [dimmedDetentIndex] is the first fully dimmed detent. The scrim
  /// fades in as the sheet moves up from the preceding detent.
  /// [dimColor] sets the scrim color when [dimBlur] is unset.
  /// [onDetentChange] reports a change to the selected detent by index.
  /// Use [motionOf] for continuous movement during a drag or an animation.
  static Future<T?> show<T>(
    BuildContext context, {
    required HeroBottomSheetBuilder builder,
    Widget? header,
    Widget? footer,
    HeroSheetFooterPosition footerPosition = HeroSheetFooterPosition.relative,
    HeroSheetContentInsetAdjustment contentInsetAdjustment =
        HeroSheetContentInsetAdjustment.automatic,
    bool scrollingExpandsSheet = true,
    bool scrollable = true,
    bool draggable = true,
    List<Object> detents = const [0.5, 0.9],
    double? initialDetent,
    int? initialDetentIndex,
    bool isDismissible = true,
    bool showDragHandle = true,
    bool fitContent = false,
    bool useBottomSafeArea = true,
    bool dimmed = true,
    int dimmedDetentIndex = 0,
    Color? dimColor,
    bool blurBackdrop = false,
    HeroGlassTint? dimBlur,
    double? dimOpacity,
    DraggableScrollableController? detentController,
    ValueChanged<int>? onDetentChange,
    RouteSettings? settings,
    Color? backgroundColor,
    Widget? background,
    BorderRadius? borderRadius,
    FocusNode? returnFocus,
    String? semanticLabel,
  }) => Navigator.of(context).push(
    route<T>(
      context,
      builder: builder,
      header: header,
      footer: footer,
      footerPosition: footerPosition,
      contentInsetAdjustment: contentInsetAdjustment,
      scrollingExpandsSheet: scrollingExpandsSheet,
      scrollable: scrollable,
      draggable: draggable,
      detents: detents,
      initialDetent: initialDetent,
      initialDetentIndex: initialDetentIndex,
      isDismissible: isDismissible,
      showDragHandle: showDragHandle,
      fitContent: fitContent,
      useBottomSafeArea: useBottomSafeArea,
      dimmed: dimmed,
      dimmedDetentIndex: dimmedDetentIndex,
      dimColor: dimColor,
      blurBackdrop: blurBackdrop,
      dimBlur: dimBlur,
      dimOpacity: dimOpacity,
      detentController: detentController,
      onDetentChange: onDetentChange,
      settings: settings,
      backgroundColor: backgroundColor,
      background: background,
      borderRadius: borderRadius,
      returnFocus: returnFocus,
      semanticLabel: semanticLabel,
    ),
  );

  /// Creates an unpushed route for callers that own its lifecycle. Keep the
  /// returned route and use `route.navigator?.removeRoute(route)` to remove it
  /// without popping a newer route. A button inside the route may instead pop
  /// it with a typed result.
  ///
  /// [detents] accepts fractions in (0, 1] and [HeroSheetDetent]s, in ascending
  /// order. When using [HeroSheetDetent.auto] with other stops, provide a
  /// shrink-wrapping body. The sheet supplies the scroll view for that body.
  /// Use [initialDetentIndex] to open at a content-measured stop.
  /// The handle can drag between detents and dismiss from the lowest one.
  /// Set [useBottomSafeArea] to false when the body handles the bottom safe
  /// inset itself, for example by adding it to the scroll content's padding.
  /// [isDismissible] controls this and barrier/Escape dismissal; platform back
  /// continues to follow Navigator conventions.
  /// [onDetentChange] reports a change to the selected detent by index.
  /// See [show] for the scrolling, dragging, and dimming options.
  static PopupRoute<T> route<T>(
    BuildContext context, {
    required HeroBottomSheetBuilder builder,
    Widget? header,
    Widget? footer,
    HeroSheetFooterPosition footerPosition = HeroSheetFooterPosition.relative,
    HeroSheetContentInsetAdjustment contentInsetAdjustment =
        HeroSheetContentInsetAdjustment.automatic,
    bool scrollingExpandsSheet = true,
    bool scrollable = true,
    bool draggable = true,
    List<Object> detents = const [0.5, 0.9],
    double? initialDetent,
    int? initialDetentIndex,
    bool isDismissible = true,
    bool showDragHandle = true,
    bool fitContent = false,
    bool useBottomSafeArea = true,
    bool dimmed = true,
    int dimmedDetentIndex = 0,
    Color? dimColor,
    bool blurBackdrop = false,
    HeroGlassTint? dimBlur,
    double? dimOpacity,
    DraggableScrollableController? detentController,
    ValueChanged<int>? onDetentChange,
    RouteSettings? settings,
    Color? backgroundColor,
    Widget? background,
    BorderRadius? borderRadius,
    FocusNode? returnFocus,
    String? semanticLabel,
  }) {
    final fractions = detents.whereType<num>().toList();
    if (detents.isEmpty ||
        detents.any((stop) => stop is! num && stop is! HeroSheetDetent) ||
        fractions.any((stop) => !stop.isFinite || stop <= 0 || stop > 1) ||
        Iterable<int>.generate(
          fractions.isNotEmpty ? fractions.length - 1 : 0,
        ).any((i) => fractions[i] >= fractions[i + 1]) ||
        detents.toSet().length != detents.length) {
      throw ArgumentError.value(
        detents,
        'detents',
        'Expected ascending fractions and unique measured detents.',
      );
    }
    if (initialDetent != null && !detents.contains(initialDetent)) {
      throw ArgumentError.value(
        initialDetent,
        'initialDetent',
        'Not a detent.',
      );
    }
    if (initialDetentIndex != null &&
        (initialDetentIndex < 0 ||
            initialDetentIndex >= detents.length ||
            initialDetent != null)) {
      throw ArgumentError.value(initialDetentIndex, 'initialDetentIndex');
    }
    if (dimOpacity != null &&
        (!dimOpacity.isFinite || dimOpacity < 0 || dimOpacity > 1)) {
      throw ArgumentError.value(
        dimOpacity,
        'dimOpacity',
        'Expected a value between 0 and 1.',
      );
    }
    final sizes = List<Object>.unmodifiable(detents);
    final sizesToContent =
        fitContent ||
        (sizes.length == 1 && sizes.first == HeroSheetDetent.auto);
    if (dimmed &&
        (dimmedDetentIndex < 0 ||
            dimmedDetentIndex >= (sizesToContent ? 1 : sizes.length))) {
      throw ArgumentError.value(dimmedDetentIndex, 'dimmedDetentIndex');
    }
    final initialIndex =
        initialDetentIndex ??
        (initialDetent == null ? 0 : sizes.indexOf(initialDetent));
    final brightness = HeroTheme.brightnessOf(context);
    final direction = Directionality.of(context);
    final tokens = HeroTheme.of(context);
    final appearance = HeroTheme.appearanceOf(context);
    final platform = Theme.of(context).platform;
    final stackPlatform =
        !kIsWeb &&
            (platform == TargetPlatform.iOS ||
                platform == TargetPlatform.android)
        ? platform
        : null;
    final duration = stackPlatform == TargetPlatform.iOS
        ? _iosSheetRouteDuration
        : _defaultSheetRouteDuration;
    final navigator = Navigator.of(context);
    final (:reduceMotion, :scopedReduceMotion) = routeMotionSettingsOf(
      context,
      navigator,
    );
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    return _HeroSheetRoute<T>(
      builder: (_, close) => preserveRouteReducedMotion(
        themes.wrap(
          HeroTheme(
            mode: brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            light: tokens,
            dark: tokens,
            appearance: appearance,
            child: Directionality(
              textDirection: direction,
              child: HeroControlScope(
                child: _Sheet(
                  builder: builder,
                  header: header,
                  footer: footer,
                  footerPosition: footerPosition,
                  contentInsetAdjustment: contentInsetAdjustment,
                  scrollingExpandsSheet: scrollingExpandsSheet,
                  scrollable: scrollable,
                  draggable: draggable,
                  detents: sizes,
                  initialIndex: initialIndex,
                  showDragHandle: showDragHandle,
                  fitContent: sizesToContent,
                  useBottomSafeArea: useBottomSafeArea,
                  detentController: detentController,
                  onDetentChange: onDetentChange,
                  backgroundColor: backgroundColor,
                  background: background,
                  borderRadius: borderRadius,
                  semanticLabel: semanticLabel,
                  onDismiss: isDismissible ? close : null,
                ),
              ),
            ),
          ),
        ),
        reduceMotion: scopedReduceMotion,
      ),
      dismissible: isDismissible,
      dimmed: dimmed,
      dimmedDetentIndex: dimmedDetentIndex,
      initialDetentIndex: sizesToContent ? 0 : initialIndex,
      blurBackdrop: dimmed && dimBlur == null && blurBackdrop,
      dimBlur: dimmed ? dimBlur : null,
      dimTint: switch (dimBlur) {
        null => dimColor ?? Colors.black,
        _
            when stackPlatform == TargetPlatform.iOS &&
                heroNativeGlassAvailable =>
          Colors.transparent,
        _ => _dimMaterialTint(
          dimBlur,
          MediaQuery.platformBrightnessOf(context),
        ),
      },
      dimOpacity:
          dimOpacity ??
          (dimBlur != null
              ? .5
              : blurBackdrop
              ? .4
              : platform == TargetPlatform.iOS && dimColor == null
              ? .2
              : .5),
      stackPlatform: stackPlatform,
      barrierCurve: platform == TargetPlatform.android
          ? _sheetPresentationCurve
          : Curves.ease,
      label:
          Localizations.of<MaterialLocalizations>(
            context,
            MaterialLocalizations,
          )?.modalBarrierDismissLabel ??
          'Dismiss',
      duration: reduceMotion ? Duration.zero : duration,
      reverseDuration: reduceMotion
          ? Duration.zero
          : platform == TargetPlatform.android
          ? const Duration(milliseconds: 200)
          : duration,
      origin: ModalRoute.of(context),
      returnFocus: returnFocus,
      settings: settings,
    );
  }

  /// Subscribes to the nearest sheet's live presentation progress, current
  /// detent fraction, and interpolated detent index.
  static HeroSheetMotion motionOf(BuildContext context) =>
      _SheetMotionScope.of(context).motion;

  /// Animates the nearest sheet to a detent by its index in [route].
  static Future<void> resize(BuildContext context, int index) =>
      _SheetMotionScope.of(context).resize(index);

  /// Dismisses the enclosing sheet and the sheets presented above it.
  static Future<void> dismiss(BuildContext context, {bool animated = true}) =>
      _routeOf(context).dismiss(includingSheet: true, animated: animated);

  /// Dismisses the sheets presented above the enclosing sheet.
  static Future<void> dismissStack(
    BuildContext context, {
    bool animated = true,
  }) => _routeOf(context).dismiss(includingSheet: false, animated: animated);

  static _HeroSheetRoute<dynamic> _routeOf(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route is _HeroSheetRoute<dynamic>) return route;
    throw FlutterError('No HeroBottomSheet enclosing this context.');
  }

  /// Presents the route registered in the nearest [HeroNamedSheetHost].
  /// Completes after the presentation transition. A request for the same
  /// sheet during its dismissal leaves the dismissal in progress.
  static Future<void> presentNamed(BuildContext context, String name) =>
      _NamedSheetScope.of(context).present(context, name);

  /// Moves an already presented sheet to the given detent by its name.
  static Future<void> resizeNamed(
    BuildContext context,
    String name,
    int index,
  ) {
    final resize = _NamedSheetScope.of(context).active(name).resizeSheet;
    if (resize == null) {
      throw StateError('The bottom sheet "$name" has not finished mounting.');
    }
    return resize(index);
  }

  /// Dismisses the named sheet and the sheets presented above it.
  /// Other routes remain in the navigator.
  static Future<void> dismissNamed(
    BuildContext context,
    String name, {
    bool animated = true,
  }) => _NamedSheetScope.of(
    context,
  ).dismiss(name, includingSheet: true, animated: animated);

  /// Dismisses the sheets presented above the named sheet.
  static Future<void> dismissNamedStack(
    BuildContext context,
    String name, {
    bool animated = true,
  }) => _NamedSheetScope.of(
    context,
  ).dismiss(name, includingSheet: false, animated: animated);
}

typedef _SheetDimExtent = ({double height, double below, double threshold});

class _HeroSheetRoute<T> extends PopupRoute<T> {
  _HeroSheetRoute({
    required this.builder,
    required this.blurBackdrop,
    required this.dimBlur,
    required this.dimTint,
    required this.dimOpacity,
    required this.dimmed,
    required this.dimmedDetentIndex,
    required int initialDetentIndex,
    required this.stackPlatform,
    required this.barrierCurve,
    required bool dismissible,
    required String label,
    required Duration duration,
    required Duration reverseDuration,
    required this.origin,
    this.returnFocus,
    super.settings,
  }) : _initiallyDimmed = dimmed && initialDetentIndex >= dimmedDetentIndex,
       _androidDetentIndex = ValueNotifier(initialDetentIndex),
       barrierDismissible = dismissible,
       barrierLabel = label,
       transitionDuration = duration,
       reverseTransitionDuration = reverseDuration,
       super(
         requestFocus: dimmed && initialDetentIndex >= dimmedDetentIndex,
         traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
       );

  final Widget Function(BuildContext, VoidCallback) builder;
  final bool blurBackdrop;
  final HeroGlassTint? dimBlur;
  final Color dimTint;
  final double dimOpacity;
  final bool dimmed;
  final int dimmedDetentIndex;
  final bool _initiallyDimmed;
  final TargetPlatform? stackPlatform;
  final ModalRoute<dynamic>? origin;
  final FocusNode? returnFocus;
  final _bodyVisibility = ValueNotifier<double>(1);
  final _dimExtent = ValueNotifier<_SheetDimExtent?>(null);
  final _hasAccessibleFooter = ValueNotifier(false);
  final ValueNotifier<int> _androidDetentIndex;
  _SheetDimExtent? _pendingDimExtent;
  int? _pendingAndroidDetentIndex;
  _SheetStack? _presentationStack;
  _SheetStack? get _stack => stackPlatform == null ? null : _presentationStack;
  ({double height, double minimum, bool expanded})? _stackExtent;
  double? _popStart;
  bool _bodyDismissal = false;
  Future<void> Function(int)? resizeSheet;

  @override
  final bool barrierDismissible;
  @override
  final String barrierLabel;
  @override
  final Duration transitionDuration;
  @override
  final Duration reverseTransitionDuration;
  @override
  Color get barrierColor => dimTint.withValues(
    alpha: dimmed
        ? dimOpacity *
              (_observesWindowBlur && !_androidSheetBlur.value ? 1 : dimTint.a)
        : 0,
  );
  @override
  final Curve barrierCurve;

  bool get _observesWindowBlur =>
      dimBlur != null && stackPlatform == TargetPlatform.android;

  bool get _usesNativeDimBlur =>
      dimBlur != null &&
      stackPlatform == TargetPlatform.iOS &&
      heroNativeGlassAvailable;

  bool get _blocksBackgroundSemantics => switch (stackPlatform) {
    TargetPlatform.android =>
      dimmed && isActive && _androidDetentIndex.value >= dimmedDetentIndex,
    TargetPlatform.iOS =>
      dimmed && _stack?._activeSheet == this && !_hasAccessibleFooter.value,
    _ => false,
  };

  void reportAccessibleFooter(bool accessible) {
    if (navigator != null) _hasAccessibleFooter.value = accessible;
  }

  void reportAndroidDetent(int index) {
    if (_pendingAndroidDetentIndex != null) {
      _pendingAndroidDetentIndex = index;
      return;
    }
    if (_androidDetentIndex.value == index) return;
    _pendingAndroidDetentIndex = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final next = _pendingAndroidDetentIndex!;
      _pendingAndroidDetentIndex = null;
      if (navigator != null) _androidDetentIndex.value = next;
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _setPullDismissDuration(Duration duration) {
    controller?.reverseDuration = duration;
  }

  double get _dimProgress {
    if (offstage || !dimmed) return 0;
    final value = animation!.value;
    final progress = _bodyDismissal
        ? 1.0
        : stackPlatform == TargetPlatform.iOS
        ? _surfaceProgress(value)
        : barrierCurve.transform(value);
    final presentation = progress * _bodyVisibility.value;
    if (dimmedDetentIndex == 0) return presentation;
    final extent = _dimExtent.value;
    if (extent == null) return _initiallyDimmed ? presentation : 0;
    final ios = stackPlatform == TargetPlatform.iOS;
    final height = extent.height * (ios ? 1 : presentation);
    // The scroll controller and detent layout can round the same height
    // differently. A sheet at the lower stop must still pass taps through.
    final dim = height >= extent.threshold - precisionErrorTolerance
        ? 1.0
        : height <= extent.below + precisionErrorTolerance
        ? 0.0
        : (height - extent.below) / (extent.threshold - extent.below);
    return ios ? dim * presentation : dim;
  }

  void reportDimExtent(_SheetDimExtent extent) {
    if (_pendingDimExtent != null) {
      _pendingDimExtent = extent;
      return;
    }
    if (_dimExtent.value == extent) return;
    _pendingDimExtent = extent;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final next = _pendingDimExtent;
      _pendingDimExtent = null;
      if (navigator != null) _dimExtent.value = next;
    });
  }

  double _surfaceProgress(double progress) {
    if (stackPlatform != TargetPlatform.iOS) {
      return _sheetPresentationCurve.transform(progress);
    }
    if (transitionDuration == Duration.zero) return progress;
    final popStart = _popStart;
    if (popStart == null) return _iosSheetSpring(progress);
    if (popStart == 0) return 0;

    // UIKit starts a fresh spring from the sheet's current position on pop.
    return _iosSheetSpring(popStart) *
        (1 - _iosSheetSpring(1 - progress / popStart));
  }

  double get _stackTranslationProgress {
    final progress = animation!.value;
    if (stackPlatform != TargetPlatform.android) {
      return _surfaceProgress(progress);
    }
    final popStart = _popStart;
    if (popStart != null && popStart > 0) {
      return _androidStackEnter(popStart) *
          _androidStackCurve(progress / popStart);
    }
    return _androidStackEnter(progress);
  }

  double _androidStackEnter(double progress) =>
      transitionDuration == Duration.zero
      ? progress
      : _androidStackCurve(progress * transitionDuration.inMilliseconds / 200);

  double _androidStackCurve(double progress) =>
      (1 - math.cos(math.pi * progress.clamp(0.0, 1.0))) / 2;

  void reportStackExtent(
    ({double height, double minimum, bool expanded}) extent,
  ) {
    if (_stackExtent == extent) return;
    _stackExtent = extent;
    _stack?.extentChanged();
  }

  @override
  void didChangePrevious(Route<dynamic>? previousRoute) {
    super.didChangePrevious(previousRoute);
    if (_presentationStack != null) return;
    _presentationStack =
        (previousRoute is _HeroSheetRoute<dynamic>
            ? previousRoute._presentationStack
            : null) ??
        _SheetStack();
    _presentationStack!.add(this);
  }

  @override
  Widget buildModalBarrier() {
    if (!dimmed || offstage) return const SizedBox.expand();
    return AnimatedBuilder(
      animation:
          _stack ?? Listenable.merge([animation, _bodyVisibility, _dimExtent]),
      builder: (_, _) {
        final progress = _dimProgress.clamp(0.0, 1.0);
        if (dimmedDetentIndex > 0 && progress == 0) {
          const space = SizedBox.expand();
          return _blocksBackgroundSemantics
              ? const BlockSemantics(child: space)
              : space;
        }
        final collapsible =
            !barrierDismissible &&
            dimmedDetentIndex > 0 &&
            (stackPlatform == TargetPlatform.android || kIsWeb) &&
            (_stack?._sheets.firstOrNull ?? this) == this;
        Widget barrier = ModalBarrier(
          color:
              _stack?.barrierTint(this) ??
              barrierColor.withValues(alpha: barrierColor.a * progress),
          dismissible: barrierDismissible || collapsible,
          onDismiss: collapsible
              ? () {
                  if (isCurrent &&
                      _dimProgress >= 1 - precisionErrorTolerance) {
                    unawaited(resizeSheet?.call(dimmedDetentIndex - 1));
                  }
                }
              : _dismissFromBarrier,
          semanticsLabel: collapsible ? null : barrierLabel,
          barrierSemanticsDismissible: semanticsDismissible,
        );
        if (stackPlatform != null) {
          // Native backdrops intercept touches independently of accessibility.
          // Android uses the settled detent, and iOS considers the footer.
          barrier = BlockSemantics(
            blocking: _blocksBackgroundSemantics,
            child: ExcludeSemantics(child: barrier),
          );
        }
        final tint = dimBlur;
        if (tint == null || dimOpacity == 0) return barrier;
        if (_usesNativeDimBlur) {
          return Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: Opacity(
                  opacity: progress == 0 ? 0 : 1,
                  child: HeroIosBlurView(
                    tint: tint,
                    intensity: 100 * dimOpacity * progress,
                  ),
                ),
              ),
              barrier,
            ],
          );
        }
        if (_observesWindowBlur && !_androidSheetBlur.value) return barrier;
        // Match Android's window blur spread with Flutter's sampled filter.
        final radius = 50 * dimOpacity * progress;
        final sigma = _observesWindowBlur ? radius * .72 : radius;
        return BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: barrier,
        );
      },
    );
  }

  void _dismissFromBarrier() {
    final owner = navigator;
    if (owner == null) return;
    if (isCurrent) {
      unawaited(owner.maybePop());
      return;
    }

    // A transparent child lets the tap reach the scrim on the sheet below.
    final sheets = _stack?._sheets;
    final index = sheets?.indexOf(this) ?? -1;
    if (sheets == null || index < 0) return;
    final covered = sheets.skip(index).toSet();
    if (!covered.last.isCurrent ||
        covered.any(
          (sheet) =>
              !sheet.barrierDismissible ||
              sheet.popDisposition != RoutePopDisposition.pop,
        )) {
      return;
    }
    owner.popUntil((route) => !covered.contains(route));
  }

  Future<void> dismiss({
    required bool includingSheet,
    required bool animated,
  }) async {
    if (!isActive) {
      if (includingSheet) await completed;
      return;
    }
    final owner = navigator!;
    final sheets = _presentationStack!._sheets;
    final index = sheets.indexOf(this);
    final closing = sheets.skip(includingSheet ? index : index + 1).toList();
    for (final sheet in closing.reversed) {
      if (!sheet.isActive) continue;
      if (sheet.isCurrent && !sheet.willHandlePopInternally) {
        if (!animated) sheet.controller?.reverseDuration = Duration.zero;
        owner.pop();
      } else {
        owner.removeRoute(sheet);
      }
    }
    await Future.wait(closing.map((sheet) => sheet.completed));
  }

  Widget dimCoveredSheet(Widget child) {
    final stack = _stack;
    if (stack == null) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: stack,
              builder: (_, _) => ColoredBox(color: stack.coverTint(this)),
            ),
          ),
        ),
      ],
    );
  }

  Widget positionCoveredSheet(
    Widget child, {
    required double surfaceScale,
    double Function()? floatingInset,
  }) {
    final stack = _stack;
    if (stack == null) return child;
    return AnimatedBuilder(
      animation: stack,
      child: child,
      builder: (_, child) {
        final offset = stack.coverTranslation(this) / surfaceScale;
        Widget translated = Transform.translate(
          offset: Offset(0, offset),
          child: child,
        );
        if (stackPlatform == TargetPlatform.iOS) {
          translated = ExcludeSemantics(
            excluding: stack._activeSheet != this,
            child: translated,
          );
        }
        if (floatingInset == null) return translated;
        // A covered floating sheet slides out of view at the floating edge.
        return ClipRect(
          clipBehavior: offset > 0 ? Clip.hardEdge : Clip.none,
          clipper: _CoveredSheetClipper(floatingInset()),
          child: translated,
        );
      },
    );
  }

  @override
  bool didPop(T? result) {
    final progress = animation?.value;
    final popped = super.didPop(result);
    if (popped) {
      _popStart = progress;
      restoreOverlayTriggerFocus(completed, origin, returnFocus);
    }
    return popped;
  }

  @override
  void dispose() {
    resizeSheet = null;
    _presentationStack?.remove(this);
    _presentationStack = null;
    _bodyVisibility.dispose();
    _dimExtent.dispose();
    _hasAccessibleFooter.dispose();
    _androidDetentIndex.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context, () {
    if (isCurrent) navigator?.pop();
  });

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!blurBackdrop) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: Listenable.merge([animation, _bodyVisibility, _dimExtent]),
          builder: (_, _) {
            final progress = _bodyDismissal
                ? 1.0
                : stackPlatform == TargetPlatform.iOS
                ? _surfaceProgress(animation.value)
                : animation.value;
            final amount = dimmedDetentIndex == 0
                ? progress * _bodyVisibility.value
                : _dimProgress;
            final sigma = 50 * dimOpacity * amount;
            return IgnorePointer(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
        child,
      ],
    );
  }
}

class _SheetSlide extends Animatable<Offset> {
  _SheetSlide(this.route, this.surfaceScale);

  final _HeroSheetRoute<dynamic>? route;
  final double Function() surfaceScale;

  @override
  Offset transform(double t) {
    final progress =
        route?._surfaceProgress(t) ?? _sheetPresentationCurve.transform(t);
    // UIKit floats the surface without scaling its presentation travel.
    return Offset(0, (1 - progress) / surfaceScale());
  }
}

class _CoveredSheetClipper extends CustomClipper<Rect> {
  const _CoveredSheetClipper(this.inset);

  final double inset;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, -inset, size.width, size.height - inset);

  @override
  bool shouldReclip(_CoveredSheetClipper oldClipper) =>
      inset != oldClipper.inset;
}

/// A native sheet stack dims the page once. Each additional sheet shades the
/// surface immediately below it and blends its tint into the page's dimming.
// TrueSheet's Android tint values for the corresponding UIKit materials.
Color _dimMaterialTint(HeroGlassTint tint, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (tint) {
    HeroGlassTint.light => const Color(0x4efcfcfc),
    HeroGlassTint.extraLight => const Color(0xccf6f6f6),
    HeroGlassTint.dark => const Color(0xbb1b1b1b),
    HeroGlassTint.regular =>
      dark ? const Color(0xbb1b1b1b) : const Color(0x4efcfcfc),
    HeroGlassTint.prominent =>
      dark ? const Color(0xbb1b1b1b) : const Color(0xccf6f6f6),
    HeroGlassTint.systemUltraThinMaterial =>
      dark ? const Color(0x6e484848) : const Color(0x62e5e5e5),
    HeroGlassTint.systemThinMaterial =>
      dark ? const Color(0xa1313131) : const Color(0x97eeeeee),
    HeroGlassTint.systemMaterial =>
      dark ? const Color(0xcb272727) : const Color(0xcff3f3f3),
    HeroGlassTint.systemThickMaterial =>
      dark ? const Color(0xf9202020) : const Color(0xf3f3f3f3),
    HeroGlassTint.systemChromeMaterial =>
      dark ? const Color(0xbb1a1a1a) : const Color(0xbaf4f4f4),
    HeroGlassTint.systemUltraThinMaterialLight => const Color(0x62e5e5e5),
    HeroGlassTint.systemThinMaterialLight => const Color(0x97eeeeee),
    HeroGlassTint.systemMaterialLight => const Color(0xcff3f3f3),
    HeroGlassTint.systemThickMaterialLight => const Color(0xf3f3f3f3),
    HeroGlassTint.systemChromeMaterialLight => const Color(0xbaf4f4f4),
    HeroGlassTint.systemUltraThinMaterialDark => const Color(0x6e484848),
    HeroGlassTint.systemThinMaterialDark => const Color(0xa1313131),
    HeroGlassTint.systemMaterialDark => const Color(0xcb272727),
    HeroGlassTint.systemThickMaterialDark => const Color(0xf9202020),
    HeroGlassTint.systemChromeMaterialDark => const Color(0xbb1a1a1a),
  };
}

final _androidSheetBlur = _AndroidSheetBlur();

class _AndroidSheetBlur extends ValueNotifier<bool> {
  _AndroidSheetBlur() : super(false);

  static const _channel = EventChannel('dev.heroui/sheet_backdrop');
  StreamSubscription<Object?>? _listener;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _listener ??= _channel.receiveBroadcastStream().listen((enabled) {
      value = enabled == true;
    });
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (hasListeners) return;
    _listener?.cancel();
    _listener = null;
    value = false;
  }
}

class _SheetStack extends ChangeNotifier {
  final _sheets = <_HeroSheetRoute<dynamic>>[];

  _HeroSheetRoute<dynamic>? get _activeSheet => _sheets.reversed
      .where((sheet) => sheet.isActive && !sheet.offstage)
      .firstOrNull;

  void add(_HeroSheetRoute<dynamic> sheet) {
    _sheets.add(sheet);
    if (sheet.stackPlatform == null) return;
    sheet.animation!.addListener(notifyListeners);
    sheet._bodyVisibility.addListener(notifyListeners);
    sheet._dimExtent.addListener(notifyListeners);
    sheet._hasAccessibleFooter.addListener(notifyListeners);
    sheet._androidDetentIndex.addListener(notifyListeners);
    if (sheet._observesWindowBlur) {
      _androidSheetBlur.addListener(notifyListeners);
    }
    notifyListeners();
  }

  void remove(_HeroSheetRoute<dynamic> sheet) {
    _sheets.remove(sheet);
    if (sheet.stackPlatform != null) {
      sheet.animation!.removeListener(notifyListeners);
      sheet._bodyVisibility.removeListener(notifyListeners);
      sheet._dimExtent.removeListener(notifyListeners);
      sheet._hasAccessibleFooter.removeListener(notifyListeners);
      sheet._androidDetentIndex.removeListener(notifyListeners);
      if (sheet._observesWindowBlur) {
        _androidSheetBlur.removeListener(notifyListeners);
      }
    }
    if (_sheets.isEmpty) {
      dispose();
    } else {
      notifyListeners();
    }
  }

  void extentChanged() => notifyListeners();

  double coverTranslation(_HeroSheetRoute<dynamic> sheet) {
    final index = _sheets.indexOf(sheet);
    if (index < 0) return 0;
    var offset = 0.0;
    for (var i = index; i + 1 < _sheets.length; i++) {
      final extent = _sheets[i]._stackExtent;
      final above = _sheets[i + 1];
      final minimum = above._stackExtent?.minimum;
      if (extent == null || minimum == null || extent.expanded) break;

      // Align shorter detents with the new sheet, including the sheets already
      // resting behind the current pair.
      offset +=
          math.max(0.0, extent.height - minimum) *
          above._stackTranslationProgress;
    }
    return offset;
  }

  int get _pageDimmer => _sheets.indexWhere(
    (sheet) => sheet.barrierColor.a > 0 && sheet._dimProgress > 0,
  );

  Color barrierTint(_HeroSheetRoute<dynamic> sheet) {
    final dimmer = _pageDimmer;
    return dimmer >= 0 && _sheets[dimmer] == sheet
        ? _tintAt(dimmer)
        : Colors.transparent;
  }

  Color coverTint(_HeroSheetRoute<dynamic> sheet) {
    final child = _sheets.indexOf(sheet) + 1;
    return child != 0 && child < _sheets.length && child != _pageDimmer
        ? _tintAt(child)
        : Colors.transparent;
  }

  Color _tintAt(int index) {
    final sheet = _sheets[index];
    var color = sheet.barrierColor;
    if (color.a == 0) return color;
    for (var i = _sheets.length - 1; i > index; i--) {
      final above = _sheets[i];
      final tint = above.barrierColor;
      if (tint.a > 0) {
        final progress = above._dimProgress.clamp(0.0, 1.0);
        final aboveWeight = tint.a * progress;
        final opacity = color.a * (1 - progress) + aboveWeight;
        color = Color.lerp(
          color,
          tint,
          aboveWeight / opacity,
        )!.withValues(alpha: opacity);
      }
    }
    return color.withValues(
      alpha: color.a * sheet._dimProgress.clamp(0.0, 1.0),
    );
  }
}

class _Sheet extends StatefulWidget {
  const _Sheet({
    required this.builder,
    required this.header,
    required this.footer,
    required this.footerPosition,
    required this.contentInsetAdjustment,
    required this.scrollingExpandsSheet,
    required this.scrollable,
    required this.draggable,
    required this.detents,
    required this.initialIndex,
    required this.showDragHandle,
    required this.fitContent,
    required this.useBottomSafeArea,
    required this.detentController,
    required this.onDetentChange,
    required this.backgroundColor,
    required this.background,
    required this.borderRadius,
    required this.semanticLabel,
    required this.onDismiss,
  });

  final HeroBottomSheetBuilder builder;
  final Widget? header, footer;
  final HeroSheetFooterPosition footerPosition;
  final HeroSheetContentInsetAdjustment contentInsetAdjustment;
  final bool scrollingExpandsSheet;
  final bool scrollable;
  final bool draggable;
  final List<Object> detents;
  final int initialIndex;
  final bool showDragHandle;
  final bool fitContent;
  final bool useBottomSafeArea;
  final DraggableScrollableController? detentController;
  final ValueChanged<int>? onDetentChange;
  final Color? backgroundColor;
  final Widget? background;
  final BorderRadius? borderRadius;
  final String? semanticLabel;
  final VoidCallback? onDismiss;

  @override
  State<_Sheet> createState() => _SheetState();
}

final _sheetKeyboardInsets = _listenForSheetKeyboardInsets();

({ValueNotifier<double?> androidOpening, ValueNotifier<double?> iosDocked})
_listenForSheetKeyboardInsets() {
  final androidOpening = ValueNotifier<double?>(null);
  final iosDocked = ValueNotifier<double?>(null);
  const MethodChannel('dev.heroui/sheet_keyboard').setMethodCallHandler((
    call,
  ) async {
    switch (call.method) {
      case 'openingInset':
        androidOpening.value = (call.arguments as num?)?.toDouble();
      case 'dockedInset':
        iosDocked.value = (call.arguments as num?)?.toDouble();
    }
  });
  return (androidOpening: androidOpening, iosDocked: iosDocked);
}

class _SheetState extends State<_Sheet> with TickerProviderStateMixin {
  final _internalController = DraggableScrollableController();
  DraggableScrollableController get _controller =>
      widget.detentController ?? _internalController;
  AnimationController? _unattachedDetentMotion;
  AnimationController get _unattachedDetent =>
      _unattachedDetentMotion ??= AnimationController(vsync: this);
  double _unattachedStart = 0;
  int? _unattachedTarget;
  AnimationController? _detentMotion;
  double? _animatedDetentExtent;
  ({double stop, Future<void> animation})? _iosResize;
  final _iosDetentNotifications = <Timer>{};
  late int _reportedDetent = widget.initialIndex;
  bool _bodyScrollDragging = false;
  double _viewportHeight = 0;
  final _contentController = ScrollController();
  _SheetListController? _sheetList;
  final _androidFlingState = AndroidSheetFlingState();
  ({double viewport, double lower, double upper})? _androidDetentLayout;
  int? _androidScrollContentExtent;
  int? _androidBodyPointer;
  ({double extent, bool movingUp})? _androidBodyDrag;
  late final _offsetController = AnimationController.unbounded(vsync: this)
    ..addListener(_updateBodyVisibility);
  AnimationController? _keyboardLead;
  bool _listensForKeyboard = false;
  double get _dragOffset => _offsetController.value;
  _HeroSheetRoute<dynamic>? _route;
  double _bodyRevealDistance = 0;
  double _dragSize = 0;
  double _surfaceDragStartY = 0;
  double _surfaceDragStartHeight = 0;
  double? _iosSurfaceDragScale;
  bool _observingIosPan = false;
  _IosSheetPanStart? _nativePanStart;
  int? _nativePanContact;
  int? _pendingIosRelease;
  DragUpdateDetails? _lastIosSurfaceSample;
  bool _surfaceDragging = false;
  bool _androidHandleAwaitingCapture = false;
  bool _directBodyPull = false;
  bool _showHandleFocus = false;
  final _measuredHeights = <_SheetPart, double>{};
  final _deferredHeights = <_SheetPart, double>{};
  bool _waitingForMeasurements = false;
  List<double> _resolvedDetents = const [];
  bool _resolvedMeasurements = false;
  bool get _floating => _iosFloatingSheet && widget.borderRadius == null;
  bool get _showsGrabber => widget.draggable && widget.showDragHandle;
  // The mobile content inset remains when the configured grabber is hidden
  // by the dragging switch.
  bool get _reservesGrabberInset =>
      widget.showDragHandle &&
      (widget.draggable || _route?.stackPlatform != null);
  bool get _scrollingExpandsSheet =>
      widget.draggable && widget.scrollingExpandsSheet;
  bool get _absoluteFooter =>
      widget.footer != null &&
      widget.footerPosition == HeroSheetFooterPosition.absolute;
  bool get _insetsFooter =>
      _absoluteFooter && widget.contentInsetAdjustment._footer;
  bool get _scrollSafeArea => widget.contentInsetAdjustment._safeArea;
  bool get _surfaceBottomSafeArea =>
      widget.useBottomSafeArea &&
      (_scrollSafeArea || (widget.footer != null && !_absoluteFooter));
  bool get _footerUsesBottomSafeArea =>
      _absoluteFooter && widget.useBottomSafeArea && !_surfaceBottomSafeArea;
  Widget? get _footer {
    final route = _route;
    final footer = widget.footer;
    if (footer == null ||
        route == null ||
        route.stackPlatform != TargetPlatform.iOS ||
        !route.dimmed) {
      return footer;
    }
    return _SheetFooterSemantics(
      onChanged: route.reportAccessibleFooter,
      child: footer,
    );
  }

  double get _footerHeight => _measuredHeights[_SheetPart.footer] ?? 0;
  double get _fitBodyHeight =>
      (_measuredHeights[_SheetPart.body] ?? 0) +
      (_insetsFooter ? _footerHeight : 0);

  bool get _measuredDetents =>
      !widget.fitContent &&
      widget.detents.any((stop) => stop is HeroSheetDetent);
  bool get _measuresBody =>
      _measuredDetents && widget.detents.contains(HeroSheetDetent.auto);
  bool get _hasMeasurements =>
      (widget.header == null ||
          _measuredHeights.containsKey(_SheetPart.header)) &&
      (widget.footer == null ||
          _measuredHeights.containsKey(_SheetPart.footer)) &&
      (!_measuresBody || _measuredHeights.containsKey(_SheetPart.body));

  bool get _fixedHeight =>
      widget.detents.length == 1 && widget.detentController == null;

  bool get _usesIosDirectPan =>
      _route?.stackPlatform == TargetPlatform.iOS &&
      !widget.fitContent &&
      widget.detents.length > 1;

  bool _canFloat(MediaQueryData media) =>
      _floating &&
      media.size.width > 2 * _floatingMargin &&
      media.size.width <= 640;

  double _insetScale(double width) => (width - 2 * _floatingMargin) / width;

  double? _fullDetentScale(MediaQueryData media) {
    if (!_floating || widget.fitContent) return null;
    final largest = widget.detents.last;
    final available = media.size.height - media.viewPadding.vertical;
    if (largest is! num || largest * media.size.height < available) {
      return null;
    }
    // Keep the surface mounted when the keyboard temporarily removes its inset.
    return _canFloat(media) && media.viewInsets.bottom == 0
        ? _insetScale(media.size.width)
        : 1;
  }

  double _floatingScale(MediaQueryData media) {
    if (!_canFloat(media)) return 1;
    final available = media.size.height - media.viewPadding.vertical;
    final height = widget.fitContent
        ? _fitBodyHeight
        : switch (widget.detents) {
            [..., num fraction] => fraction * media.size.height,
            _ => available,
          };
    // UIKit lays out the sheet at the window width and insets the rendered
    // sheet by scaling both axes from the bottom center.
    return height < available ? _insetScale(media.size.width) : 1;
  }

  ({double progress, double bottomInset})? _iosKeyboardFit(
    MediaQueryData media,
    double keyboard,
  ) {
    final dockedInset = _sheetKeyboardInsets.iosDocked.value;
    if (keyboard == 0) return null;
    final target = math.max(keyboard, dockedInset ?? 0);
    final available = media.size.height - media.padding.top - target;
    final body = _fitBodyHeight;
    final safeBottom = media.viewPadding.bottom;
    if (body +
            (_surfaceBottomSafeArea ||
                    (_insetsFooter && _footerUsesBottomSafeArea)
                ? safeBottom
                : 0) <
        available) {
      return null;
    }
    // UIKit interpolates from the inset detent to an edge-attached sheet
    // when the content will fill the space above the docked keyboard.
    final progress = keyboard / target;
    return (
      progress: progress,
      bottomInset: ui.lerpDouble(
        safeBottom,
        math.max(0, available - body),
        progress,
      )!,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context) case _HeroSheetRoute<dynamic> route) {
      _route = route;
      route.resizeSheet = _resize;
      if (route.stackPlatform == TargetPlatform.android &&
          !_listensForKeyboard) {
        _sheetKeyboardInsets.androidOpening.addListener(_updateKeyboardLead);
        _listensForKeyboard = true;
      }
    }
    final observe = _usesIosDirectPan && widget.draggable && _route!.isCurrent;
    if (observe != _observingIosPan) {
      _observingIosPan = observe;
      if (observe) {
        _iosSheetPan.addSheet();
      } else {
        _iosSheetPan.removeSheet();
      }
    }
  }

  @override
  void dispose() {
    if (_listensForKeyboard) {
      _sheetKeyboardInsets.androidOpening.removeListener(_updateKeyboardLead);
    }
    if (_observingIosPan) _iosSheetPan.removeSheet();
    _keyboardLead?.dispose();
    _offsetController.dispose();
    _unattachedDetentMotion?.dispose();
    _detentMotion?.dispose();
    for (final notification in _iosDetentNotifications) {
      notification.cancel();
    }
    _internalController.dispose();
    _contentController.dispose();
    _sheetList?.dispose();
    super.dispose();
  }

  void _updateKeyboardLead() {
    final target = _sheetKeyboardInsets.androidOpening.value;
    if (target == null) {
      if (_keyboardLead == null) return;
      // Give the engine's final IME inset a frame to reach MediaQuery.
      final binding = WidgetsBinding.instance;
      binding.addPostFrameCallback((_) {
        if (mounted && _sheetKeyboardInsets.androidOpening.value == null) {
          _keyboardLead?.value = 0;
        }
      });
      binding.ensureVisualUpdate();
      return;
    }
    final focus = FocusManager.instance.primaryFocus;
    if (_route?.isCurrent != true ||
        focus == null ||
        focus is FocusScopeNode ||
        !focus.ancestors.contains(
          FocusScope.of(context, createDependency: false),
        )) {
      return;
    }
    final media = MediaQuery.of(context);
    final current = math.max(
      media.viewInsets.bottom,
      _keyboardLead?.value ?? 0,
    );
    if (media.disableAnimations || target <= current) return;
    final lead = _keyboardLead ??= AnimationController.unbounded(vsync: this)
      ..addListener(_rebuildForKeyboard);
    lead.value = current;
    unawaited(
      lead.animateTo(
        target,
        duration: _androidSheetSettleDuration(target - current, 0, media.size),
        curve: const _AndroidSheetSettleCurve(),
      ),
    );
  }

  void _rebuildForKeyboard() => setState(() {});

  bool get _deferDetentMeasurements =>
      _route?.stackPlatform == TargetPlatform.android &&
      _measuredDetents &&
      _resolvedMeasurements &&
      (_surfaceDragging ||
          (_androidBodyPointer != null && _bodyScrollDragging) ||
          _detentMotion?.isAnimating == true ||
          _unattachedDetentMotion?.isAnimating == true ||
          _offsetController.isAnimating);

  void _measure(_SheetPart part, double height) {
    if (!mounted ||
        (_deferredHeights[part] ?? _measuredHeights[part]) == height) {
      return;
    }
    if (_deferDetentMeasurements || _deferredHeights.isNotEmpty) {
      _deferredHeights[part] = height;
      _applyMeasurementsAfterMotion();
    } else {
      setState(() => _measuredHeights[part] = height);
    }
  }

  void _applyMeasurementsAfterMotion() {
    if (_waitingForMeasurements) return;
    _waitingForMeasurements = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waitingForMeasurements = false;
      if (!mounted || _deferredHeights.isEmpty) return;
      if (_deferDetentMeasurements) {
        // Replacing the detents can interrupt a drag or cancel the current
        // snap. Wait for the next gesture or animation frame without ticking.
        _applyMeasurementsAfterMotion();
        return;
      }
      setState(() {
        _measuredHeights.addAll(_deferredHeights);
        _deferredHeights.clear();
      });
    });
  }

  void _resumeMeasurementsAfterRelease() {
    // A release exactly at a stop can finish without another animation frame.
    if (_deferredHeights.isNotEmpty) {
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }

  List<double> _resolve(
    double viewportHeight,
    double bottomInset, {
    required double grabberHeight,
    double? windowHeight,
    required double detentInset,
    required double footerSafeArea,
  }) {
    final height = viewportHeight > 0 ? viewportHeight : 1.0;
    final ready = _hasMeasurements;
    final headerHeight = _measuredHeights[_SheetPart.header] ?? 0;
    final chrome = headerHeight + _footerHeight;
    final handleHeight = _reservesGrabberInset ? grabberHeight : 0.0;
    final peek =
        (chrome == 0 ? 150 : chrome + handleHeight) +
        bottomInset +
        footerSafeArea;
    final natural =
        (_absoluteFooter && !_insetsFooter ? headerHeight : chrome) +
        handleHeight +
        bottomInset +
        (_insetsFooter ? footerSafeArea : 0) +
        (_measuredHeights[_SheetPart.body] ?? 0);
    final stops = [
      for (final stop in widget.detents)
        switch (stop) {
          num fraction =>
            windowHeight == null
                ? fraction.toDouble()
                : ((fraction * windowHeight + detentInset) / height).clamp(
                    0.0,
                    1.0,
                  ),
          HeroSheetDetent.auto =>
            ready ? (natural / height).clamp(.001, 1.0) : .5,
          _ => (peek / height).clamp(.001, 1.0),
        },
    ];
    // Keep an oversized content detent inside its neighboring fixed stops.
    for (var index = 0; index < stops.length; index++) {
      if (widget.detents[index] is num) continue;
      final nextIndex = widget.detents.indexWhere(
        (stop) => stop is num,
        index + 1,
      );
      final previous = index == 0 ? 0.0 : stops[index - 1];
      stops[index] = stops[index].clamp(
        previous,
        nextIndex < 0 ? 1.0 : stops[nextIndex],
      );
    }
    if (_measuredDetents &&
        _resolvedMeasurements &&
        _controller.isAttached &&
        _resolvedDetents.length == stops.length) {
      final size = _controller.size;
      final index = _resolvedDetents.indexWhere(
        (stop) => (stop - size).abs() < .001,
      );
      if (index >= 0 && stops[index] != _resolvedDetents[index]) {
        final target = stops[index];
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              identical(_resolvedDetents, stops) &&
              _controller.isAttached) {
            _controller.jumpTo(target);
          }
        });
      }
    }
    _resolvedDetents = stops;
    _resolvedMeasurements = ready;
    return stops;
  }

  double _unattachedExtent(List<double> detents) {
    final target = _unattachedTarget;
    if (target == null) return detents[widget.initialIndex];
    return ui
        .lerpDouble(_unattachedStart, detents[target], _unattachedDetent.value)!
        .clamp(detents.first, detents.last);
  }

  Future<void> _moveTo(
    double size, {
    double androidReleaseSpeed = 0,
    double? iosReleaseVelocity,
    int? requestedIndex,
  }) async {
    final attached = _controller.isAttached;
    if (!attached && (widget.draggable || widget.fitContent || _fixedHeight)) {
      return;
    }
    if (_pendingIosRelease != null) {
      _pendingIosRelease = null;
      _surfaceDragging = false;
    }
    final platform = _route?.stackPlatform;
    final android = platform == TargetPlatform.android;
    final iosResize = _iosResize;
    final iosDragRelease = iosReleaseVelocity != null;
    if (!iosDragRelease &&
        iosResize != null &&
        iosResize.stop == size &&
        (_detentMotion?.isAnimating == true ||
            _unattachedDetentMotion?.isAnimating == true)) {
      return iosResize.animation;
    }
    _detentMotion?.stop();
    if (android) {
      _androidFlingState.selectDetent();
    }
    final current = attached
        ? _controller.size
        : _unattachedExtent(_resolvedDetents);
    final index = requestedIndex ?? _resolvedDetents.indexOf(size);
    final media = MediaQuery.of(context);
    if (platform == TargetPlatform.iOS && index >= 0) {
      if (iosDragRelease) {
        _notifyDetentChange(index);
      } else if (current != size || requestedIndex != null) {
        _scheduleIosDetentChange(
          index,
          animated: current != size && !media.disableAnimations,
        );
      }
    }
    if (current == size) return;
    if (!attached) {
      _unattachedStart = current;
      _unattachedTarget = index;
      _unattachedDetent.value = 0;
    }
    double pixelsFor(double fraction) => attached
        ? _controller.sizeToPixels(fraction)
        : fraction * _viewportHeight;
    Future<void> animate(Duration duration, Curve curve) => attached
        ? _controller.animateTo(size, duration: duration, curve: curve)
        : _unattachedDetent.animateTo(1, duration: duration, curve: curve);

    if (media.disableAnimations) {
      if (attached) {
        _controller.jumpTo(size);
      } else {
        _unattachedDetent.value = 1;
      }
      return;
    }
    if (android) {
      final remaining = (pixelsFor(size) - pixelsFor(current)).abs();
      final duration = _androidSheetSettleDuration(
        remaining,
        androidReleaseSpeed,
        media.size,
        dragRange: widget.onDismiss == null
            ? media.size.height - pixelsFor(_resolvedDetents.first)
            : null,
      );
      if (attached && widget.draggable) {
        await _animateDetent(
          current,
          _AndroidSheetSettleSimulation(
            start: current,
            end: size,
            duration: duration,
            clock: GestureBinding.instance.samplingClock.stopwatch()..start(),
          ),
        );
      } else {
        await animate(duration, const _AndroidSheetSettleCurve());
      }
      return;
    }
    if (platform == TargetPlatform.iOS) {
      final transition = _animateIosDetent(
        current,
        size,
        attached: attached,
        releaseVelocity: iosReleaseVelocity,
      );
      if (!iosDragRelease) _iosResize = (stop: size, animation: transition);
      try {
        await transition;
      } finally {
        if (_iosResize?.animation == transition) _iosResize = null;
      }
      return;
    }
    await animate(const Duration(milliseconds: 180), Curves.easeOut);
  }

  Future<void> _animateIosDetent(
    double start,
    double end, {
    required bool attached,
    double? releaseVelocity,
  }) async {
    final dragRelease = releaseVelocity != null;
    const spring = _iosDetentSpring;
    final duration = dragRelease
        ? _iosDetentSpringDuration
        : _iosResizeSpringDuration;
    if (!attached) {
      try {
        await _unattachedDetent
            .animateTo(
              1,
              duration: duration,
              curve: HeroSpringCurve(spring, duration),
            )
            .orCancel;
      } on TickerCanceled {
        // The route or a newer resize has taken over.
      }
      return;
    }
    final direction = (end - start).sign;
    final speed = (releaseVelocity ?? 0) * direction;
    // Keep the critically damped snap from overshooting the selected stop.
    final speedLimit =
        math.sqrt(spring.stiffness / spring.mass) * (end - start).abs();
    await _animateDetent(
      start,
      _SheetReleaseSimulation(
        spring,
        start: start,
        end: end,
        velocity: speed.clamp(0.0, speedLimit) * direction,
        duration: duration,
        clock: GestureBinding.instance.samplingClock.stopwatch()..start(),
      ),
    );
  }

  Future<void> _animateDetent(double start, Simulation simulation) async {
    final motion = _detentMotion ??= AnimationController.unbounded(vsync: this)
      ..addListener(_applyDetentMotion);
    _animatedDetentExtent = start;
    try {
      await motion.animateWith(simulation).orCancel;
    } on TickerCanceled {
      // The next gesture, resize call or route owns the surface now.
    }
  }

  void _applyDetentMotion() {
    final motion = _detentMotion!;
    if (!_controller.isAttached || _controller.size != _animatedDetentExtent) {
      motion.stop();
      return;
    }
    _controller.jumpTo(motion.value);
    _animatedDetentExtent = _controller.size;
  }

  Future<void> _resize(int index) {
    if (index < 0 || index >= _resolvedDetents.length) {
      throw RangeError.index(index, _resolvedDetents, 'index');
    }
    return _moveTo(_resolvedDetents[index], requestedIndex: index);
  }

  void _step(bool increase) {
    if (!_controller.isAttached) return;
    final size = _controller.size;
    final detents = _resolvedDetents;
    final stop = increase
        ? detents.firstWhere(
            (e) => e > size + 0.001,
            orElse: () => detents.last,
          )
        : detents.lastWhere(
            (e) => e < size - 0.001,
            orElse: () => detents.first,
          );
    unawaited(_moveTo(stop));
  }

  void _settle(double velocity, double height, {bool allowDismiss = true}) {
    final detents = _resolvedDetents;
    if (!_controller.isAttached) return;
    if (allowDismiss &&
        widget.onDismiss != null &&
        (_dragSize < detents.first - 40 / height ||
            (_dragSize < detents.first && velocity > 700))) {
      _dismissByDrag();
      return;
    }
    if (_dragOffset > 0) _returnToDetent();
    if (velocity.abs() > 500) {
      _step(velocity < 0);
    } else {
      _moveTo(
        detents.reduce(
          (a, b) => (a - _dragSize).abs() <= (b - _dragSize).abs() ? a : b,
        ),
      );
    }
  }

  void _settleIosSurface(
    double windowVelocity,
    double viewport,
    double scale,
    _FullHeightSheetGeometry? geometry,
  ) {
    if (!_controller.isAttached) return;
    double paintedHeight(double stop) =>
        geometry?.visualHeight(stop * viewport) ?? stop * viewport * scale;
    final current = _controller.size;
    final painted = paintedHeight(current);
    // Project fast releases in window points so the inset and full-height
    // stops are compared at their visible positions.
    final projected = windowVelocity.abs() >= _iosDetentProjectionSpeed
        ? painted - windowVelocity * _iosDetentProjectionTime
        : painted;
    final target = _resolvedDetents.reduce(
      (a, b) =>
          (paintedHeight(a) - projected).abs() <=
              (paintedHeight(b) - projected).abs()
          ? a
          : b,
    );
    final travel = paintedHeight(target) - painted;
    final velocity = travel == 0
        ? 0.0
        : -windowVelocity * (target - current) / travel;
    unawaited(_moveTo(target, iosReleaseVelocity: velocity));
  }

  void _settleAndroidDirectDrag(double velocity) {
    if (!_controller.isAttached || _resolvedDetents.length < 2) return;
    final stops = _resolvedDetents;
    final size = _controller.size;
    final lower = stops.first;
    final half = stops[1];
    final highest = stops.last;
    final height = MediaQuery.sizeOf(context).height;
    final fitsWindow =
        stops.length == 2 && _controller.sizeToPixels(highest) >= height;
    final skipHalfOnFling =
        !fitsWindow &&
        velocity > _androidSheetFlingSpeed &&
        size <= half &&
        size > (lower + half) / 2;

    final double target;
    if (velocity < 0) {
      target = stops.firstWhere((stop) => stop > size, orElse: () => highest);
    } else if (velocity > 0) {
      // Material chooses between the collapsed and half-expanded stops. True
      // Sheet overrides a downward fling that would return to the half stop.
      target = fitsWindow || skipHalfOnFling || size <= (lower + half) / 2
          ? lower
          : half;
    } else if (stops.length == 3 && size > half) {
      // TrueSheet truncates detent heights to physical pixels, and Material
      // chooses the resting state from integer view positions.
      final density = MediaQuery.devicePixelRatioOf(context);
      final windowPixels = (height * density).round();
      int physicalTop(double extent) =>
          windowPixels - (extent * density + precisionErrorTolerance).floor();
      final panelTop = physicalTop(_controller.pixels);
      final collapsedTop = physicalTop(_controller.sizeToPixels(lower));
      target = panelTop < collapsedTop - panelTop ? highest : half;
    } else {
      target = stops.reduce(
        (a, b) => (a - size).abs() <= (b - size).abs() ? a : b,
      );
    }
    unawaited(
      _moveTo(
        target,
        androidReleaseSpeed: skipHalfOnFling ? 0 : velocity.abs(),
      ),
    );
  }

  bool get _atLowestDetent =>
      widget.fitContent ||
      _fixedHeight ||
      (_controller.isAttached &&
          _controller.size <= _resolvedDetents.first + .001);

  void _trackBodyScroll(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification.metrics.axisDirection != AxisDirection.down) {
      return;
    }
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _detentMotion?.stop();
      _bodyScrollDragging = true;
      _sheetList?.beginDrag();
      if (_androidBodyPointer != null &&
          _controller.isAttached &&
          _sheetList?.managesDrag != true) {
        _androidBodyDrag = (extent: _controller.size, movingUp: false);
      }
    } else if (notification is ScrollEndNotification) {
      _bodyScrollDragging = false;
      _sheetList?.endDrag();
      scheduleMicrotask(_reportRestingDetent);
    }
  }

  void _recordAndroidBodyDrag(PointerEvent event) {
    final drag = _androidBodyDrag;
    if (event.pointer == _androidBodyPointer &&
        drag != null &&
        _controller.isAttached &&
        _controller.size != drag.extent) {
      final extent = _controller.size;
      _androidBodyDrag = (extent: extent, movingUp: extent > drag.extent);
    }
  }

  void _endAndroidBodyDrag(PointerEvent event) {
    if (event.pointer != _androidBodyPointer) return;
    _recordAndroidBodyDrag(event);
    final drag = _androidBodyDrag;
    _androidBodyPointer = null;
    _androidBodyDrag = null;
    _resumeMeasurementsAfterRelease();
    // A release at a stop can finish without another extent notification.
    scheduleMicrotask(_reportRestingDetent);
    if (event is! PointerUpEvent ||
        drag == null ||
        !drag.movingUp ||
        drag.extent >= _resolvedDetents.last) {
      return;
    }
    // A scrollable with its own ScrollBehavior still handles its drag.
    scheduleMicrotask(() {
      if (_androidBodyPointer == null) _settleAndroidBodyDrag(true, 0);
    });
  }

  void _notifyDetentChange(int index) {
    final callback = widget.onDetentChange;
    if (callback == null ||
        _reportedDetent == index ||
        _route?.isActive != true) {
      return;
    }
    _reportedDetent = index;
    callback(index);
  }

  void _scheduleIosDetentChange(int index, {required bool animated}) {
    if (widget.onDetentChange == null ||
        (_reportedDetent == index && _iosDetentNotifications.isEmpty)) {
      return;
    }
    // UIKit reports programmatic selection at 200 ms. Flutter paints a
    // callback's changes on the next frame, so allow half a refresh interval.
    const delay = Duration(milliseconds: 200);
    final refreshRate = View.of(context).display.refreshRate;
    final frameLead = animated && refreshRate.isFinite && refreshRate > 0
        ? math
              .min(
                delay.inMicroseconds,
                Duration.microsecondsPerSecond / (2 * refreshRate),
              )
              .round()
        : 0;
    late final Timer notification;
    notification = Timer(delay - Duration(microseconds: frameLead), () {
      _iosDetentNotifications.remove(notification);
      _notifyDetentChange(index);
    });
    _iosDetentNotifications.add(notification);
  }

  void _reportRestingDetent() {
    final route = _route;
    final android = route?.stackPlatform == TargetPlatform.android;
    if (!mounted ||
        (!android && widget.onDetentChange == null) ||
        widget.fitContent ||
        _fixedHeight ||
        _surfaceDragging ||
        _androidBodyPointer != null ||
        (_measuredDetents && !_resolvedMeasurements)) {
      return;
    }
    final attached = _controller.isAttached;
    if (!attached && (widget.draggable || _unattachedDetent.isAnimating)) {
      return;
    }
    final size = attached
        ? _controller.size
        : _unattachedExtent(_resolvedDetents);
    final index = _resolvedDetents.indexWhere(
      (stop) => (stop - size).abs() <= precisionErrorTolerance,
    );
    if (index < 0) return;
    if (android) route!.reportAndroidDetent(index);
    if (widget.onDetentChange != null &&
        index != _reportedDetent &&
        !_bodyScrollDragging &&
        _detentMotion?.isAnimating != true &&
        _iosDetentNotifications.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _notifyDetentChange(index);
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
  }

  void _settleAndroidBodyDrag(bool movingUp, double? velocity) {
    if (!mounted || _route?.isCurrent != true || !_controller.isAttached) {
      return;
    }
    final size = _controller.size;
    final stops = _resolvedDetents;
    if (size <= stops.first || size >= stops.last) return;

    final double target;
    if (velocity == null) {
      target = stops.reduce(
        (a, b) => (a - size).abs() <= (b - size).abs() ? a : b,
      );
    } else if (movingUp) {
      target = stops.firstWhere((stop) => stop > size);
    } else {
      // Material chooses between its half-expanded and collapsed states for
      // a downward nested scroll. A fling from between them skips the midpoint.
      final lower = stops.first;
      final half = stops[1];
      final flungDown = size <= half && velocity > _androidSheetFlingSpeed;
      target = flungDown || size <= (lower + half) / 2 ? lower : half;
    }
    unawaited(_moveTo(target));
  }

  AndroidSheetDirectDrag? get _androidDirectDrag =>
      widget.draggable &&
          _route?.stackPlatform == TargetPlatform.android &&
          !widget.fitContent &&
          _resolvedDetents.length >= 2 &&
          _resolvedDetents.length <= 3
      ? (
          catchSettle: _catchAndroidSettle,
          update: _updateAndroidDirectBodyDrag,
          release: _releaseAndroidDirectBodyDrag,
        )
      : null;

  bool _catchAndroidSettle() {
    if (_route?.isCurrent != true || !_controller.isAttached) return false;
    final detent = _detentMotion;
    final movingBetweenStops = detent?.isAnimating == true;
    final rebounding = _offsetController.isAnimating && _dragOffset > 0;
    // ViewDragHelper captures the settling surface again on touch-down.
    if (movingBetweenStops || rebounding) _surfaceDragging = true;
    if (movingBetweenStops) detent!.stop();
    if (rebounding) _offsetController.stop();
    return movingBetweenStops || rebounding;
  }

  void _updateAndroidDirectBodyDrag(double dy) {
    if (!_controller.isAttached) return;
    _surfaceDragging = true;
    final height = _controller.pixels - _dragOffset - dy;
    final minimum = _controller.sizeToPixels(_resolvedDetents.first);
    if (widget.onDismiss != null) {
      final pull = (minimum - height).clamp(0.0, minimum);
      if (pull != _dragOffset) _setPullOffset(pull, minimum, 1, 0);
    }
    _controller.jumpTo(
      _controller
          .pixelsToSize(height)
          .clamp(_resolvedDetents.first, _resolvedDetents.last),
    );
  }

  void _releaseAndroidDirectBodyDrag(double? velocity) {
    _surfaceDragging = false;
    _resumeMeasurementsAfterRelease();
    if (!_controller.isAttached) return;
    if (_dragOffset > 0) {
      _releaseAndroidPull(
        velocity,
        _controller.sizeToPixels(_resolvedDetents.first),
        _controller.sizeToPixels(_resolvedDetents.last),
        0,
        fromScroll: false,
      );
    } else {
      _settleAndroidDirectDrag(velocity ?? 0);
    }
  }

  Widget _observeAndroidBodyDrag(Widget child) {
    if (!widget.draggable ||
        _route?.stackPlatform != TargetPlatform.android ||
        widget.fitContent ||
        widget.detents.length < 2) {
      return child;
    }
    return Listener(
      onPointerDown: (event) => _androidBodyPointer ??= event.pointer,
      onPointerMove: _recordAndroidBodyDrag,
      onPointerUp: _endAndroidBodyDrag,
      onPointerCancel: _endAndroidBodyDrag,
      child: child,
    );
  }

  bool _dismissFromBody(
    ScrollNotification notification,
    double detentHeight,
    double surfaceScale,
    double bottomMargin,
  ) {
    if (!widget.draggable) return false;
    _trackBodyScroll(notification);
    if (_directBodyPull ||
        widget.onDismiss == null ||
        notification.depth != 0 ||
        notification.metrics.axisDirection != AxisDirection.down) {
      return false;
    }
    final pull = switch (notification) {
      OverscrollNotification(:final dragDetails, :final overscroll)
          when dragDetails != null && overscroll < 0 =>
        _dragOffset - overscroll,
      ScrollUpdateNotification(:final dragDetails, :final metrics)
          when dragDetails != null &&
              metrics.pixels < metrics.minScrollExtent =>
        metrics.minScrollExtent - metrics.pixels,
      _ => 0.0,
    };
    if (_atLowestDetent && pull > 0) {
      if (_route?.stackPlatform == null) {
        _setDragOffset(pull);
      } else {
        _setPullOffset(pull, detentHeight, surfaceScale, bottomMargin);
      }
    } else if (_dragOffset > 0 &&
        notification is ScrollUpdateNotification &&
        notification.dragDetails != null &&
        notification.metrics.pixels >= notification.metrics.minScrollExtent) {
      _setDragOffset(0);
    } else if (notification is ScrollEndNotification && _dragOffset > 0) {
      if (_releaseNativePull(
        notification.dragDetails?.primaryVelocity ?? 0,
        detentHeight,
        surfaceScale: surfaceScale,
        fromScroll: true,
      )) {
        return false;
      }
      if (_dragOffset >= 64) {
        _dismissByDrag();
      } else {
        _returnToDetent();
      }
    }
    return false;
  }

  void _setDragOffset(double offset) {
    _bodyRevealDistance = 0;
    _offsetController.value = offset;
  }

  void _setPullOffset(
    double offset,
    double height,
    double scale,
    double bottomMargin,
  ) {
    _bodyRevealDistance = MediaQuery.viewInsetsOf(context).bottom > 0
        ? 0
        : height + bottomMargin / scale;
    _offsetController.value = offset;
  }

  void _updateBodyVisibility() {
    _route?._bodyVisibility.value = _bodyRevealDistance > 0
        ? (1 - _dragOffset / _bodyRevealDistance).clamp(0.0, 1.0)
        : 1.0;
  }

  void _updateDirectBodyPull(
    double distance,
    double detentHeight,
    double surfaceScale,
    double bottomMargin,
  ) {
    if (!mounted) return;
    _directBodyPull = distance > 0;
    _setPullOffset(
      distance / surfaceScale,
      detentHeight,
      surfaceScale,
      bottomMargin,
    );
  }

  void _releaseDirectBodyPull(
    double? velocity,
    double detentHeight,
    double surfaceScale,
  ) {
    if (!mounted || !_directBodyPull) return;
    _directBodyPull = false;
    _releaseIosPull(velocity, detentHeight, surfaceScale);
  }

  bool _releaseNativePull(
    double? velocity,
    double detentHeight, {
    required double surfaceScale,
    double? expandedHeight,
    double horizontalSpeed = 0,
    bool fromScroll = false,
  }) {
    switch (_route?.stackPlatform) {
      case TargetPlatform.iOS:
        _releaseIosPull(velocity, detentHeight, surfaceScale);
        return true;
      case TargetPlatform.android:
        _releaseAndroidPull(
          velocity,
          detentHeight,
          expandedHeight ?? detentHeight,
          horizontalSpeed,
          fromScroll: fromScroll,
        );
        return true;
      default:
        return false;
    }
  }

  void _releaseIosPull(
    double? velocity,
    double detentHeight,
    double surfaceScale,
  ) {
    final clock = GestureBinding.instance.samplingClock.stopwatch()..start();
    // The floating surface translation compensates for the inset scale. Undo
    // that compensation when comparing the finger travel with the detent.
    final distance = _dragOffset * surfaceScale * surfaceScale;
    final speed = (velocity ?? 0) * surfaceScale;
    final releaseSpeed = (speed - _sheetBodyReleaseDeadZone).clamp(
      0.0,
      double.infinity,
    );
    final projectedPull = distance + releaseSpeed * _sheetBodyProjectionSeconds;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final midpointInPixels = (detentHeight * surfaceScale * pixelRatio / 2)
        .round();
    if (velocity != null && projectedPull * pixelRatio >= midpointInPixels) {
      _dismissIosPull(speed, detentHeight, surfaceScale, clock);
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _offsetController.value = 0;
    } else {
      final initialSpeed = speed.abs() < _sheetBodyReturnVelocityThreshold
          ? 0.0
          : speed / surfaceScale;
      unawaited(
        _offsetController.animateWith(
          _SheetReleaseSimulation(
            _sheetBodyReleaseSpring,
            start: _dragOffset,
            end: 0,
            velocity: initialSpeed,
            duration: _sheetBodyReturnDuration,
            clock: clock,
          ),
        ),
      );
    }
  }

  void _releaseAndroidPull(
    double? velocity,
    double detentHeight,
    double expandedHeight,
    double horizontalSpeed, {
    required bool fromScroll,
  }) {
    final clock = GestureBinding.instance.samplingClock.stopwatch()..start();
    final speed = velocity ?? 0;
    final media = MediaQuery.of(context);
    // Material projects the release by 300ms. A direct drag must also be
    // released low or moving primarily down at over 500 physical px/s.
    final projected = _dragOffset + .3 * speed;
    final releasedLow = _dragOffset > detentHeight - expandedHeight / 2;
    final significantFling =
        speed > horizontalSpeed.abs() && speed * media.devicePixelRatio > 500;
    final dismiss =
        velocity != null &&
        speed >= 0 &&
        projected > detentHeight / 2 &&
        (fromScroll || releasedLow || significantFling);
    final target = dismiss ? detentHeight : 0.0;
    if (media.disableAnimations) {
      if (dismiss) {
        _dismissByDrag();
      } else {
        _offsetController.value = 0;
      }
      return;
    }
    final duration = _androidSheetSettleDuration(
      (target - _dragOffset).abs(),
      fromScroll ? 0 : speed.abs(),
      media.size,
    );
    if (dismiss) {
      final route = _route;
      if (route == null ||
          !route.isCurrent ||
          route.animation?.isCompleted != true ||
          media.viewInsets.bottom > 0) {
        _dismissByDrag();
        return;
      }
      route._setPullDismissDuration(duration);
      _dismissByDrag();
      if (!mounted || route.animation?.status != AnimationStatus.reverse) {
        route._setPullDismissDuration(route.reverseTransitionDuration);
        if (mounted) _returnToDetent();
        return;
      }
      setState(() => route._bodyDismissal = true);
    }
    unawaited(
      _offsetController.animateWith(
        _AndroidSheetSettleSimulation(
          start: _dragOffset,
          end: target,
          duration: duration,
          clock: clock,
        ),
      ),
    );
  }

  void _dismissIosPull(
    double speed,
    double detentHeight,
    double surfaceScale,
    Stopwatch clock,
  ) {
    final route = _route;
    final presented = route?.animation?.isCompleted ?? false;
    _dismissByDrag();
    if (!mounted ||
        !presented ||
        route == null ||
        route.animation?.status != AnimationStatus.reverse) {
      return;
    }

    setState(() => route._bodyDismissal = true);
    final end = math.max(detentHeight / surfaceScale, _bodyRevealDistance);
    if (_dragOffset >= end) return;

    // UIKit's fastest dismissals use a lighter spring.
    final flick = ((speed - 650) / 800).clamp(0.0, 1.0);
    final spring = SpringDescription(
      mass: _sheetBodyReleaseSpring.mass,
      stiffness: _sheetBodyReleaseSpring.stiffness,
      damping: _sheetBodyReleaseSpring.damping - 7 * flick,
    );
    final initialSpeed = (speed - 200).clamp(0.0, double.infinity);
    unawaited(
      _offsetController.animateWith(
        _SheetReleaseSimulation(
          spring,
          start: _dragOffset,
          end: end,
          velocity: initialSpeed / surfaceScale,
          duration: route.stackPlatform == TargetPlatform.iOS
              ? _defaultSheetRouteDuration
              : route.reverseTransitionDuration,
          clock: clock,
        ),
      ),
    );
  }

  void _returnToDetent() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _offsetController.value = 0;
      return;
    }
    unawaited(
      _offsetController.animateTo(
        0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _dismissByDrag() {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      FocusScope.of(context).unfocus();
      _returnToDetent();
    } else {
      widget.onDismiss?.call();
    }
  }

  ({
    void Function(DragStartDetails) start,
    void Function(_IosSheetPanStart) nativeStart,
    void Function(DragUpdateDetails) update,
    void Function(DragEndDetails) end,
    VoidCallback cancel,
  })
  _surfaceDrag(
    double viewport,
    double maxHeight, {
    required double lowestHeight,
    required double surfaceScale,
    _FullHeightSheetGeometry? geometry,
  }) {
    final adjustable = !widget.fitContent && widget.detents.length > 1;
    final fixedExtent = widget.fitContent || _fixedHeight;
    final nativePull = _route?.stackPlatform != null;
    final floating = geometry?.floatingAmount(lowestHeight) ?? 1.0;
    final scale = geometry?.scale(floating) ?? surfaceScale;
    final bottomMargin =
        _floating && MediaQuery.viewInsetsOf(context).bottom == 0
        ? _floatingMargin * floating
        : 0.0;
    void updatePull(double offset) {
      if (nativePull) {
        _setPullOffset(offset, lowestHeight, scale, bottomMargin);
      } else {
        _setDragOffset(offset);
      }
    }

    bool releasePull(double? speed, [double horizontalSpeed = 0]) =>
        _dragOffset > 0 &&
        _releaseNativePull(
          speed,
          lowestHeight,
          surfaceScale: scale,
          expandedHeight: fixedExtent
              ? lowestHeight
              : _resolvedDetents.last * viewport,
          horizontalSpeed: horizontalSpeed,
        );

    final android = _route?.stackPlatform == TargetPlatform.android;

    void startDrag(DragStartDetails details) {
      _detentMotion?.stop();
      _surfaceDragging = true;
      _androidHandleAwaitingCapture = android && adjustable;
      if (_controller.isAttached) _dragSize = _controller.size;
      final startHeight = _dragSize * viewport;
      final iosTouch =
          _usesIosDirectPan && details.kind == ui.PointerDeviceKind.touch;
      _iosSurfaceDragScale = iosTouch
          ? (geometry?.scale(geometry.floatingAmount(startHeight)) ??
                surfaceScale)
          : null;
      _nativePanStart = null;
      _nativePanContact = null;
      _pendingIosRelease = null;
      _lastIosSurfaceSample = iosTouch
          ? DragUpdateDetails(
              globalPosition: details.globalPosition,
              sourceTimeStamp: details.sourceTimeStamp,
            )
          : null;
      if (iosTouch || geometry != null) {
        _surfaceDragStartY = details.globalPosition.dy;
        _surfaceDragStartHeight =
            geometry?.visualHeight(startHeight) ?? startHeight * surfaceScale;
      }
      _setDragOffset(0);
    }

    void updateDrag(DragUpdateDetails details) {
      if (_androidHandleAwaitingCapture) {
        // ViewDragHelper captures on the first move delivered after interception.
        _androidHandleAwaitingCapture = false;
        return;
      }
      if (fixedExtent && widget.onDismiss != null) {
        updatePull(
          (_dragOffset + details.delta.dy).clamp(
            0.0,
            nativePull ? lowestHeight + bottomMargin / scale : maxHeight * 4,
          ),
        );
        return;
      }
      if (!_controller.isAttached || viewport <= 0) return;
      if (_iosSurfaceDragScale case final iosScale?) {
        _lastIosSurfaceSample = details;
        if (_nativePanStart case final start?
            when (details.sourceTimeStamp?.inMicroseconds ?? 0) >=
                start.sampleTime) {
          _surfaceDragStartY = start.originY;
          _nativePanStart = null;
        }
        final y = details.globalPosition.dy;
        // UIKit moves the sheet in its layout space before painting the inset.
        final height =
            _surfaceDragStartHeight - (y - _surfaceDragStartY) * iosScale;
        _dragSize =
            (geometry?.layoutHeight(height) ?? height / iosScale) / viewport;
      } else if (geometry?.hasInsets == true) {
        final distance = details.globalPosition.dy - _surfaceDragStartY;
        _dragSize =
            geometry!.layoutHeight(_surfaceDragStartHeight - distance) /
            viewport;
      } else {
        _dragSize -= details.delta.dy / viewport;
      }
      if (widget.onDismiss != null) {
        final pull = ((_resolvedDetents.first - _dragSize) * viewport).clamp(
          0.0,
          viewport,
        );
        if (pull != _dragOffset) updatePull(pull);
      }
      _controller.jumpTo(
        _dragSize.clamp(_resolvedDetents.first, _resolvedDetents.last),
      );
    }

    void adoptNativeStart(_IosSheetPanStart start) {
      final sample = _lastIosSurfaceSample;
      if (!_surfaceDragging || sample == null) return;
      _nativePanStart = start;
      _nativePanContact = start.contactTime;
      // The platform message can arrive ahead of its pointer sample, or just
      // after Flutter consumed it. Both paths use the same surface position.
      if ((sample.sourceTimeStamp?.inMicroseconds ?? 0) >= start.sampleTime) {
        updateDrag(sample);
      }
    }

    void finishDrag(DragEndDetails details, {double? iosVelocity}) {
      _surfaceDragging = false;
      _resumeMeasurementsAfterRelease();
      if (_androidHandleAwaitingCapture) {
        _androidHandleAwaitingCapture = false;
        return;
      }
      if (releasePull(
        details.primaryVelocity ?? 0,
        details.velocity.pixelsPerSecond.dx,
      )) {
        return;
      }
      if (fixedExtent) {
        if (_dragOffset > 64 ||
            (_dragOffset > 12 && (details.primaryVelocity ?? 0) > 700)) {
          _dismissByDrag();
        } else {
          _returnToDetent();
        }
        return;
      }
      if (viewport > 0) {
        if (android && _resolvedDetents.length <= 3) {
          _settleAndroidDirectDrag(details.primaryVelocity ?? 0);
        } else if (_iosSurfaceDragScale case final scale?) {
          _settleIosSurface(
            iosVelocity ?? (details.primaryVelocity ?? 0) * scale,
            viewport,
            scale,
            geometry,
          );
        } else {
          _settle(details.primaryVelocity ?? 0, viewport);
        }
      }
    }

    void endDrag(DragEndDetails details) {
      final contact = _nativePanContact;
      if (contact == null || _dragOffset > 0 || viewport <= 0) {
        finishDrag(details);
        return;
      }
      _pendingIosRelease = contact;
      unawaited(
        _iosSheetPan.releaseVelocity(contact).then((velocity) {
          if (!mounted || _pendingIosRelease != contact) return;
          _pendingIosRelease = null;
          finishDrag(details, iosVelocity: velocity);
        }),
      );
    }

    void cancelDrag() {
      if (!_surfaceDragging) return;
      _surfaceDragging = false;
      _resumeMeasurementsAfterRelease();
      _pendingIosRelease = null;
      if (_androidHandleAwaitingCapture) {
        _androidHandleAwaitingCapture = false;
        return;
      }
      if (releasePull(null)) return;
      if (fixedExtent) {
        _returnToDetent();
      } else if (viewport > 0) {
        if (android && _resolvedDetents.length <= 3) {
          _settleAndroidDirectDrag(0);
        } else if (_iosSurfaceDragScale case final scale?) {
          _settleIosSurface(0, viewport, scale, geometry);
        } else {
          _settle(0, viewport, allowDismiss: false);
        }
      }
    }

    return (
      start: startDrag,
      nativeStart: adoptNativeStart,
      update: updateDrag,
      end: endDrag,
      cancel: cancelDrag,
    );
  }

  Widget _handle(
    BuildContext context,
    double viewport,
    double maxHeight, {
    required double lowestHeight,
    required double surfaceScale,
    _FullHeightSheetGeometry? geometry,
  }) {
    final adjustable = !widget.fitContent && widget.detents.length > 1;
    final drag = _surfaceDrag(
      viewport,
      maxHeight,
      lowestHeight: lowestHeight,
      surfaceScale: surfaceScale,
      geometry: geometry,
    );
    final tokens = HeroTheme.of(context);
    final platform = Theme.of(context).platform;
    final handleTop = switch (platform) {
      TargetPlatform.android => 16.0,
      TargetPlatform.iOS => 6.0,
      _ => (maxHeight - 4) / 2,
    };
    final color = platform == TargetPlatform.android
        ? tokens.foreground.withValues(alpha: .4)
        : _floating
        ? tokens.foreground.withValues(alpha: .24)
        : tokens.muted;
    final android = _route?.stackPlatform == TargetPlatform.android;
    final iosDirectPan = _usesIosDirectPan;
    final viewSettings = MediaQuery.gestureSettingsOf(context);
    // The adjustable sheet gives gestures in its content a three-slop grace
    // distance before the coordinator intercepts the drag.
    final settings = android
        ? DeviceGestureSettings(
            touchSlop: (viewSettings.touchSlop ?? 8) * (adjustable ? 3 : 2),
          )
        : iosDirectPan
        ? const DeviceGestureSettings(touchSlop: iosSheetTouchSlop)
        : viewSettings;

    void tapGrabber() {
      if (!adjustable) {
        widget.onDismiss?.call();
        return;
      }
      if (!_controller.isAttached) return;
      final size = _controller.size;
      final stops = _resolvedDetents;
      final next = stops.firstWhere(
        (stop) => stop > size + .001,
        orElse: () => stops.first,
      );
      unawaited(_moveTo(next));
    }

    void configureDrag(VerticalDragGestureRecognizer recognizer) {
      if (recognizer is _IosSheetSurfaceDragRecognizer) {
        recognizer
          ..onSheetStart = drag.start
          ..onNativeStart = drag.nativeStart;
      } else {
        recognizer.dragStartBehavior = geometry?.hasInsets == true
            ? DragStartBehavior.down
            : DragStartBehavior.start;
        recognizer.onStart = drag.start;
      }
      recognizer
        ..gestureSettings = settings
        ..onlyAcceptDragOnThreshold = android || iosDirectPan
        ..minFlingDistance = android ? 0 : null
        ..onUpdate = drag.update
        ..onEnd = drag.end
        ..onCancel = drag.cancel;
    }

    final pill = Padding(
      padding: EdgeInsets.only(top: handleTop.clamp(0.0, maxHeight)),
      child: Align(
        alignment: Alignment.topCenter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _showHandleFocus ? tokens.accent : color,
            borderRadius: BorderRadius.circular(2),
            boxShadow: _showHandleFocus
                ? [BoxShadow(color: tokens.accent, spreadRadius: 2)]
                : null,
          ),
          child: SizedBox(
            width: _floating
                ? 58
                : platform == TargetPlatform.android
                ? 32
                : 36,
            height: 4,
          ),
        ),
      ),
    );

    final handle = CallbackShortcuts(
      bindings: {
        if (adjustable) ...{
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => _step(true),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
              _step(false),
        },
      },
      child: FocusableActionDetector(
        enabled: adjustable,
        mouseCursor: adjustable || widget.onDismiss != null
            ? SystemMouseCursors.resizeUpDown
            : MouseCursor.defer,
        onShowFocusHighlight: (value) {
          setState(() => _showHandleFocus = value);
        },
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            if (iosDirectPan)
              _IosSheetSurfaceDragRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    _IosSheetSurfaceDragRecognizer
                  >(_IosSheetSurfaceDragRecognizer.new, configureDrag)
            else
              VerticalDragGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    VerticalDragGestureRecognizer
                  >(VerticalDragGestureRecognizer.new, configureDrag),
          },
          child: SizedBox(
            height: maxHeight,
            child: android && (adjustable || widget.onDismiss != null)
                ? Align(
                    alignment: Alignment.topCenter,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTap: tapGrabber,
                      child: SizedBox(
                        width: 64,
                        height: maxHeight,
                        child: pill,
                      ),
                    ),
                  )
                : pill,
          ),
        ),
      ),
    );
    if (android) {
      final detentCount = widget.fitContent ? 1 : widget.detents.length;
      final androidDrag = _androidDirectDrag;
      String stateAt(int index) => index == detentCount - 1
          ? 'Expanded'
          : index == 0
          ? 'Collapsed'
          : 'Detent ${index + 1} of $detentCount';
      return ValueListenableBuilder(
        valueListenable: _route!._androidDetentIndex,
        child: androidDrag == null
            ? handle
            : AndroidSheetDragRegion(
                drag: androidDrag,
                onlyCatchSettling: true,
                child: handle,
              ),
        builder: (_, index, child) => Semantics(
          label: 'Drag handle',
          value: stateAt(index),
          increasedValue: stateAt(math.min(index + 1, detentCount - 1)),
          decreasedValue: index == 0 && widget.onDismiss != null
              ? _route!.barrierLabel
              : stateAt(math.max(index - 1, 0)),
          slider: true,
          onIncrease: () {
            if (index < detentCount - 1) unawaited(_resize(index + 1));
          },
          onDecrease: () {
            if (index > 0) {
              unawaited(_resize(index - 1));
            } else {
              widget.onDismiss?.call();
            }
          },
          child: child,
        ),
      );
    }
    return Semantics(
      label: adjustable ? 'Resize sheet' : null,
      slider: adjustable,
      onIncrease: adjustable ? () => _step(true) : null,
      onDecrease: adjustable ? () => _step(false) : null,
      child: handle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final android = _route?.stackPlatform == TargetPlatform.android;
    final ios = _route?.stackPlatform == TargetPlatform.iOS;
    final keyboard =
        android && _route?.isCurrent == true && !media.disableAnimations
        ? math.max(media.viewInsets.bottom, _keyboardLead?.value ?? 0)
        : media.viewInsets.bottom;
    final platform = Theme.of(context).platform;
    final usesWindowDetents =
        platform == TargetPlatform.android || platform == TargetPlatform.iOS;
    final grabberHeight = _grabberHeight(context);
    final fullDetentScale = _fullDetentScale(media);
    final restingScale = fullDetentScale == null ? _floatingScale(media) : 1.0;
    final keyboardFit =
        ios &&
            widget.fitContent &&
            restingScale < 1 &&
            _route?.isCurrent == true
        ? _iosKeyboardFit(media, keyboard)
        : null;
    final scale = ui.lerpDouble(restingScale, 1, keyboardFit?.progress ?? 0)!;
    final margin = _floating && fullDetentScale == null ? _floatingMargin : 0.0;
    final bottomMargin = keyboardFit != null
        ? margin * (1 - keyboardFit.progress)
        : keyboard > 0
        ? 0.0
        : margin;
    final insetSheetAboveKeyboard =
        ios && scale < 1 && keyboard > 0 && keyboardFit == null;
    final bottomPadding = insetSheetAboveKeyboard
        ? math.max(margin, keyboard - _iosSheetKeyboardOverlap)
        : keyboard + bottomMargin;
    final keyboardOverhang = insetSheetAboveKeyboard || keyboardFit != null
        ? bottomPadding / scale
        : keyboard - media.viewInsets.bottom;
    // Keep the platform safe inset above its keyboard on inset sheets.
    final safeBottom =
        keyboardFit?.bottomInset ??
        ((android && keyboard > 0) || insetSheetAboveKeyboard
            ? media.viewPadding.bottom
            : media.padding.bottom);
    final bottomInset = scale == 1
        ? (safeBottom - bottomMargin).clamp(0.0, double.infinity)
        : safeBottom;
    final contentInset = _surfaceBottomSafeArea ? bottomInset : 0.0;
    final footerSafeArea = _footerUsesBottomSafeArea ? bottomInset : 0.0;
    final detentInset =
        _floating && fullDetentScale == null && keyboard == 0 && scale == 1
        ? 6.0
        : bottomInset;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final content = MediaQuery(
      data: media
          .removeViewInsets(removeBottom: true)
          .copyWith(padding: media.padding.copyWith(bottom: bottomInset)),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, viewport) {
            final height = _viewportHeight = viewport.maxHeight;
            final detents = _resolve(
              height,
              contentInset,
              grabberHeight: grabberHeight,
              windowHeight: usesWindowDetents ? media.size.height : null,
              detentInset: detentInset,
              footerSafeArea: footerSafeArea,
            );
            if (android && detents.length == 2 && keyboard == 0) {
              final layout = (
                viewport: height,
                lower: detents.first * height,
                upper: detents.last * height,
              );
              if (_androidDetentLayout != layout) {
                _androidFlingState.selectDetent();
                _androidDetentLayout = layout;
              }
              _androidFlingState.topDetentIsHalfExpanded =
                  layout.upper < media.size.height - precisionErrorTolerance;
            } else {
              _androidDetentLayout = null;
              _androidFlingState.topDetentIsHalfExpanded = false;
            }
            final geometry = fullDetentScale == null
                ? null
                : _FullHeightSheetGeometry(
                    insetScale: fullDetentScale,
                    fullHeight: detents.last * height,
                    floatingHeight: detents.length > 1
                        ? detents[detents.length - 2] * height
                        : detents.last * height,
                  );
            if (widget.fitContent) {
              final fitHeight =
                  _fitBodyHeight +
                  contentInset +
                  (_insetsFooter ? footerSafeArea : 0);
              final footerLimit = math.max(0.0, height - contentInset);
              Widget body = SingleChildScrollView(
                primary: false,
                physics: widget.scrollable
                    ? const AlwaysScrollableScrollPhysics(
                        parent: ClampingScrollPhysics(),
                      )
                    : const NeverScrollableScrollPhysics(),
                padding: _insetsFooter
                    ? EdgeInsets.only(
                        bottom: math.min(
                          _footerHeight + footerSafeArea,
                          footerLimit,
                        ),
                      )
                    : null,
                child: _SheetSize(
                  onHeight: (height) => _measure(_SheetPart.body, height),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_showsGrabber)
                        _handle(
                          context,
                          height,
                          grabberHeight,
                          lowestHeight: fitHeight.clamp(0.0, height),
                          surfaceScale: scale,
                        )
                      else if (_reservesGrabberInset)
                        SizedBox(height: grabberHeight),
                      ?widget.header,
                      _buildBody(_contentController),
                      if (!_absoluteFooter) ?_footer,
                    ],
                  ),
                ),
              );
              if (!widget.scrollable && widget.draggable) {
                body = _dragSurface(
                  body,
                  height,
                  footerLimit,
                  lowestHeight: fitHeight.clamp(0.0, height),
                  surfaceScale: scale,
                );
              }
              return ConstrainedBox(
                constraints: BoxConstraints(maxHeight: height),
                child: _surface(
                  context,
                  viewportHeight: height,
                  extent: height > 0 ? (fitHeight / height).clamp(0, 1) : 0,
                  detentInset: detentInset,
                  keyboardOverhang: keyboardOverhang,
                  surfaceScale: scale,
                  geometry: geometry,
                  child: _overlayFooter(
                    context,
                    body,
                    footerLimit,
                    footerSafeArea,
                  ),
                ),
              );
            }
            if (_fixedHeight) {
              return FractionallySizedBox(
                heightFactor: detents.single,
                alignment: Alignment.bottomCenter,
                child: _fractionalPanel(
                  context,
                  height,
                  detentInset,
                  _contentController,
                  keyboardOverhang: keyboardOverhang,
                  surfaceScale: scale,
                  geometry: geometry,
                ),
              );
            }
            final stops = detents.toSet().toList(growable: false);
            Widget sheet(double initialSize) => DraggableScrollableSheet(
              controller: _controller,
              minChildSize: stops.first,
              maxChildSize: stops.last,
              initialChildSize: initialSize,
              snap: stops.length > 1,
              snapSizes: stops.length > 2
                  ? stops.sublist(1, stops.length - 1)
                  : null,
              shouldCloseOnMinExtent: false,
              builder: (context, controller) => _fractionalPanel(
                context,
                height,
                detentInset,
                controller,
                initialExtent: initialSize,
                keyboardOverhang: keyboardOverhang,
                surfaceScale: scale,
                geometry: geometry,
              ),
            );
            return widget.draggable
                ? sheet(detents[widget.initialIndex])
                : AnimatedBuilder(
                    animation: _unattachedDetent,
                    builder: (_, _) => sheet(_unattachedExtent(detents)),
                  );
          },
        ),
      ),
    );
    return AnimatedPadding(
      // Both mobile embedders deliver the changing keyboard inset each frame.
      duration: reduceMotion || android || ios
          ? Duration.zero
          : const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding: EdgeInsets.fromLTRB(
        scale == 1 && keyboardFit == null ? margin : 0,
        0,
        scale == 1 && keyboardFit == null ? margin : 0,
        bottomPadding,
      ),
      child: _floating
          ? Transform.scale(
              scale: scale,
              alignment: Alignment.bottomCenter,
              child: content,
            )
          : content,
    );
  }

  Widget _fractionalPanel(
    BuildContext context,
    double viewportHeight,
    double detentInset,
    ScrollController controller, {
    double? initialExtent,
    required double keyboardOverhang,
    required double surfaceScale,
    required _FullHeightSheetGeometry? geometry,
  }) {
    final platform = _route?.stackPlatform;
    final scrollController =
        widget.scrollable &&
            ((!widget.draggable && !_fixedHeight) ||
                (platform != null && widget.detents.length > 1))
        ? _sheetList ??= _SheetListController(
            controller,
            platform ?? Theme.of(context).platform,
            scrollingExpandsSheet: _scrollingExpandsSheet,
          )
        : controller;
    return _surface(
      context,
      viewportHeight: viewportHeight,
      extent: initialExtent ?? _resolvedDetents[widget.initialIndex],
      detentInset: detentInset,
      keyboardOverhang: keyboardOverhang,
      surfaceScale: surfaceScale,
      geometry: geometry,
      child: LayoutBuilder(
        builder: (context, space) {
          final contentHeight = space.maxHeight;
          final handleHeight = _reservesGrabberInset
              ? _grabberHeight(context).clamp(0.0, contentHeight)
              : 0.0;
          final headerHeight = _measuredHeights[_SheetPart.header] ?? 0;
          final footerHeight = _footerHeight;
          final chrome = headerHeight + footerHeight;
          final available = (contentHeight - handleHeight).clamp(0.0, chrome);
          final headerLimit =
              _measuredDetents && _resolvedMeasurements && chrome > 0
              ? available * headerHeight / chrome
              : contentHeight * .35;
          final footerLimit =
              _measuredDetents && _resolvedMeasurements && chrome > 0
              ? available * footerHeight / chrome
              : contentHeight * .35;
          final footerSafeArea = _footerUsesBottomSafeArea
              ? MediaQuery.paddingOf(context).bottom
              : 0.0;
          final footerInset = _insetsFooter
              ? math.min(footerHeight + footerSafeArea, contentHeight)
              : 0.0;
          Widget body = _measuresBody || !widget.scrollable
              ? SingleChildScrollView(
                  controller: scrollController,
                  primary: false,
                  padding: _insetsFooter
                      ? EdgeInsets.only(bottom: footerInset)
                      : null,
                  physics: widget.scrollable
                      ? const AlwaysScrollableScrollPhysics(
                          parent: ClampingScrollPhysics(),
                        )
                      : const NeverScrollableScrollPhysics(),
                  child: _measuresBody
                      ? _SheetSize(
                          onHeight: (height) =>
                              _measure(_SheetPart.body, height),
                          child: _buildBody(_contentController),
                        )
                      : _buildBody(_contentController),
                )
              : _buildBody(
                  scrollController,
                  footerInset: _absoluteFooter ? footerInset : null,
                );
          if (!widget.scrollable && widget.draggable) {
            body = _dragSurface(
              body,
              viewportHeight,
              contentHeight,
              lowestHeight: _resolvedDetents.first * viewportHeight,
              surfaceScale: surfaceScale,
              geometry: geometry,
              waitForChildGesture: true,
            );
          } else if (scrollController is _SheetListController) {
            final android = scrollController.platform == TargetPlatform.android;
            if (android) {
              body = NotificationListener<ScrollMetricsNotification>(
                onNotification: (notification) {
                  final position = scrollController.positions.singleOrNull;
                  if (position?.context.notificationContext !=
                          notification.context ||
                      notification.metrics.axisDirection !=
                          AxisDirection.down) {
                    return false;
                  }
                  final metrics = notification.metrics;
                  final extent = metrics.extentTotal * metrics.devicePixelRatio;
                  if (extent.isFinite &&
                      _androidScrollContentExtent != extent.round()) {
                    _androidScrollContentExtent = extent.round();
                    _androidFlingState.updateContentExtent(metrics.pixels);
                  }
                  return false;
                },
                child: body,
              );
            }
            final behavior = _SheetScrollBehavior(
              ScrollConfiguration.of(context),
              scrollController,
              _controller,
              _resolvedDetents.last,
              canDragSheet: widget.draggable || platform == TargetPlatform.iOS,
              androidScrollConsumesFling: widget.scrollingExpandsSheet,
              iosWindowCoordinates:
                  platform == TargetPlatform.iOS &&
                  _scrollingExpandsSheet &&
                  (geometry?.hasInsets ?? false),
              androidDirectDrag: _androidDirectDrag,
              androidFlingState: android ? _androidFlingState : null,
              onAndroidRelease: android && widget.draggable
                  ? _settleAndroidBodyDrag
                  : null,
            );
            body = ScrollConfiguration(
              behavior: behavior,
              child: _scrollingExpandsSheet ? body : behavior.wrapBodyPan(body),
            );
          }
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_showsGrabber)
                _handle(
                  context,
                  viewportHeight,
                  handleHeight,
                  lowestHeight: _resolvedDetents.first * viewportHeight,
                  surfaceScale: surfaceScale,
                  geometry: geometry,
                )
              else if (_reservesGrabberInset)
                SizedBox(height: handleHeight),
              if (widget.header case final header?)
                _slot(
                  header,
                  headerLimit,
                  _SheetPart.header,
                  viewportHeight: viewportHeight,
                  surfaceScale: surfaceScale,
                  geometry: geometry,
                ),
              Expanded(
                child: PrimaryScrollController(
                  controller: scrollController,
                  child: body,
                ),
              ),
              if (_footer case final footer? when !_absoluteFooter)
                _slot(
                  footer,
                  footerLimit,
                  _SheetPart.footer,
                  viewportHeight: viewportHeight,
                  surfaceScale: surfaceScale,
                  geometry: geometry,
                ),
            ],
          );
          return _overlayFooter(
            context,
            content,
            contentHeight,
            footerSafeArea,
            viewportHeight: viewportHeight,
            surfaceScale: surfaceScale,
            geometry: geometry,
          );
        },
      ),
    );
  }

  Widget _surface(
    BuildContext context, {
    required double viewportHeight,
    required double extent,
    required double detentInset,
    required double keyboardOverhang,
    required double surfaceScale,
    required _FullHeightSheetGeometry? geometry,
    required Widget child,
  }) {
    final tokens = HeroTheme.of(context);
    final animation =
        ModalRoute.of(context)?.animation ??
        const AlwaysStoppedAnimation<double>(1);
    final measuring = _measuredDetents && !_resolvedMeasurements;
    final platform = Theme.of(context).platform;
    final usesWindowDetents =
        platform == TargetPlatform.android || platform == TargetPlatform.iOS;
    final windowHeight = MediaQuery.sizeOf(context).height;
    double detentHeight() =>
        _controller.isAttached ? _controller.pixels : extent * viewportHeight;
    double floatingAmount() => geometry?.floatingAmount(detentHeight()) ?? 0;
    double paintScale() => geometry?.scale(floatingAmount()) ?? surfaceScale;
    final margin = _floating && MediaQuery.viewInsetsOf(context).bottom == 0
        ? _floatingMargin
        : 0.0;
    double paintedHeight(double layoutHeight) =>
        geometry?.visualHeight(layoutHeight) ??
        layoutHeight * surfaceScale + margin;
    final slide = _route?._bodyDismissal == true
        ? const AlwaysStoppedAnimation(Offset.zero)
        : animation.drive(_SheetSlide(_route, paintScale));

    void reportStackExtent(double height) {
      // A keyboard resize moves the top sheet without restacking its parent.
      if (keyboardOverhang > 0 ||
          MediaQuery.viewInsetsOf(this.context).bottom > 0) {
        return;
      }
      final minimum = widget.fitContent
          ? height
          : _resolvedDetents.first * viewportHeight;
      _route?.reportStackExtent((
        height: paintedHeight(height),
        minimum: paintedHeight(minimum),
        expanded:
            platform == TargetPlatform.android && height >= viewportHeight - .5,
      ));
    }

    final radius =
        widget.borderRadius ??
        (_floating
            ? BorderRadius.circular(40)
            : BorderRadius.vertical(
                top: Radius.circular(
                  platform == TargetPlatform.android
                      ? 16
                      : tokens.surfaceRadius,
                ),
              ));
    final scopedBody = AnimatedBuilder(
      animation: Listenable.merge([slide, _controller, _offsetController]),
      child: child,
      builder: (context, child) {
        _reportRestingDetent();
        final height = detentHeight();
        final offset = (height * slide.value.dy + _dragOffset) * paintScale();
        double stopExtent(int index) =>
            widget.fitContent ? extent : _resolvedDetents[index];
        final route = _route;
        if (route != null &&
            route.dimmed &&
            route.dimmedDetentIndex > 0 &&
            !measuring) {
          final index = route.dimmedDetentIndex;
          route.reportDimExtent((
            height: paintedHeight(height),
            below: paintedHeight(stopExtent(index - 1) * viewportHeight),
            threshold: paintedHeight(stopExtent(index) * viewportHeight),
          ));
        }
        double stopFraction(int index) {
          if (!usesWindowDetents || windowHeight <= 0) return stopExtent(index);
          if (widget.detents[index] case final num stop
              when !widget.fitContent) {
            return stop.toDouble();
          }
          return ((stopExtent(index) * viewportHeight - detentInset) /
                  windowHeight)
              .clamp(0.0, 1.0);
        }

        return _SheetMotionScope(
          motion: _motionForHeight(
            paintedHeight(height) - offset,
            widget.fitContent ? 1 : _resolvedDetents.length,
            (index) => paintedHeight(stopExtent(index) * viewportHeight),
            stopFraction,
          ),
          resize: _resize,
          child: child!,
        );
      },
    );
    final customBackground =
        identical(widget.background, defaultHeroThemeBackground)
        ? null
        : widget.background;
    final usePlatformMaterial =
        widget.backgroundColor == null &&
        (HeroThemeBackground.hasDefault(context) || customBackground != null);
    final layer =
        customBackground ??
        (usePlatformMaterial && heroNativeGlassAvailable
            ? const HeroIosBlurView(
                intensity: 100,
                tint: HeroGlassTint.systemMaterial,
                sheetMaterial: true,
              )
            : null);
    final fill =
        widget.backgroundColor ??
        (usePlatformMaterial
            ? switch (platform) {
                _ when heroNativeGlassAvailable => Colors.transparent,
                TargetPlatform.android when !kIsWeb =>
                  MediaQuery.platformBrightnessOf(context) == Brightness.dark
                      ? const Color(0xff1d1b20)
                      : const Color(0xfff7f2fa),
                _ => flattenHeroGlassColor(tokens.overlay, tokens.background),
              }
            : tokens.overlay);
    final content = heroBackgroundBehind(
      layer,
      DefaultTextStyle.merge(
        style: TextStyle(color: tokens.foreground),
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          bottom: _surfaceBottomSafeArea,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) => _dismissFromBody(
              notification,
              detentHeight(),
              paintScale(),
              geometry == null ? margin : _floatingMargin * floatingAmount(),
            ),
            child: IgnorePointer(
              ignoring: measuring,
              child: Opacity(
                opacity: measuring ? 0 : 1,
                child: SheetBodyPullScope(
                  canPull: () =>
                      widget.draggable &&
                      widget.onDismiss != null &&
                      _atLowestDetent,
                  // UIKit translates the floating surface after
                  // scaling its content to the inset width.
                  update: (distance) {
                    final amount = geometry == null
                        ? (_floating &&
                                  MediaQuery.viewInsetsOf(context).bottom == 0
                              ? 1.0
                              : 0.0)
                        : floatingAmount();
                    _updateDirectBodyPull(
                      distance,
                      detentHeight(),
                      geometry?.scale(amount) ?? surfaceScale,
                      _floatingMargin * amount,
                    );
                  },
                  release: (velocity) => _releaseDirectBodyPull(
                    velocity,
                    detentHeight(),
                    geometry?.scale(floatingAmount()) ?? surfaceScale,
                  ),
                  child: scopedBody,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    Widget panel(Widget body, BorderRadius panelRadius) {
      final shape = _floating
          ? RoundedSuperellipseBorder(borderRadius: panelRadius)
          : RoundedRectangleBorder(borderRadius: panelRadius);
      Widget material = Material(
        color: keyboardOverhang > 0 ? Colors.transparent : fill,
        clipBehavior: Clip.antiAlias,
        shape: shape,
        child: body,
      );
      if (_floating || _route?.stackPlatform == TargetPlatform.android) {
        // The keyboard can cover the lower part of the surface independently
        // of the position of the sheet's content.
        material = Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            if (keyboardOverhang > 0)
              Positioned.fill(
                bottom: -keyboardOverhang,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: ShapeDecoration(color: fill, shape: shape),
                  ),
                ),
              ),
            material,
          ],
        );
      }
      return SlideTransition(
        position: slide,
        child: AnimatedBuilder(
          animation: _offsetController,
          builder: (_, child) =>
              Transform.translate(offset: Offset(0, _dragOffset), child: child),
          child: Semantics(
            role: ui.SemanticsRole.dialog,
            scopesRoute: true,
            namesRoute: true,
            label: widget.semanticLabel ?? 'Bottom sheet',
            explicitChildNodes: true,
            onDismiss: platform == TargetPlatform.iOS ? widget.onDismiss : null,
            child: _route?._stack == null
                ? material
                : _SheetSize(onHeight: reportStackExtent, child: material),
          ),
        ),
      );
    }

    final observedContent = _observeAndroidBodyDrag(content);
    final body = _route?.dimCoveredSheet(observedContent) ?? observedContent;
    final surface = geometry == null
        ? panel(body, radius)
        : AnimatedBuilder(
            animation: _controller,
            child: body,
            builder: (_, child) {
              final amount = floatingAmount();
              final panelRadius = radius.copyWith(
                bottomLeft: radius.bottomLeft * amount,
                bottomRight: radius.bottomRight * amount,
              );
              // Paint the inset around the detent instead of resizing its
              // viewport, so the drag and scroll extents stay in one space.
              return Transform.translate(
                offset: Offset(0, -_floatingMargin * amount),
                child: Transform.scale(
                  scale: geometry.scale(amount),
                  alignment: Alignment.bottomCenter,
                  child: panel(child!, panelRadius),
                ),
              );
            },
          );
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child:
            _route?.positionCoveredSheet(
              surface,
              surfaceScale: surfaceScale,
              floatingInset: _floating
                  ? () => _floatingMargin * floatingAmount()
                  : null,
            ) ??
            surface,
      ),
    );
  }

  Widget _buildBody(ScrollController controller, {double? footerInset}) {
    final body = Builder(
      builder: (context) => widget.builder(context, controller),
    );
    if (footerInset == null && _scrollSafeArea) return body;
    return Builder(
      builder: (context) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            padding: media.padding.copyWith(
              bottom: math.max(
                _scrollSafeArea ? media.padding.bottom : 0,
                footerInset ?? 0,
              ),
            ),
          ),
          child: body,
        );
      },
    );
  }

  Widget _overlayFooter(
    BuildContext context,
    Widget content,
    double footerLimit,
    double footerSafeArea, {
    double? viewportHeight,
    double surfaceScale = 1,
    _FullHeightSheetGeometry? geometry,
  }) {
    if (!_absoluteFooter) return content;
    final safeInset = footerSafeArea.clamp(0.0, footerLimit);
    final footer = _slot(
      _footer!,
      footerLimit - safeInset,
      _SheetPart.footer,
      viewportHeight: viewportHeight,
      surfaceScale: surfaceScale,
      geometry: geometry,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        content,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Padding(
            padding: EdgeInsets.only(bottom: safeInset),
            child: _footerUsesBottomSafeArea
                ? MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    child: footer,
                  )
                : footer,
          ),
        ),
      ],
    );
  }

  // Keep unusually large content (or a tiny keyboard-reduced viewport)
  // from overflowing and leaving the entire body with negative space.
  Widget _slot(
    Widget child,
    double height,
    _SheetPart part, {
    double? viewportHeight,
    double surfaceScale = 1,
    _FullHeightSheetGeometry? geometry,
  }) {
    final slot = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height),
      child: SingleChildScrollView(
        primary: false,
        physics: const ClampingScrollPhysics(),
        child:
            _measuredDetents || (part == _SheetPart.footer && _absoluteFooter)
            ? _SheetSize(
                onHeight: (height) => _measure(part, height),
                child: child,
              )
            : child,
      ),
    );
    final iosDrag =
        widget.draggable &&
        _route?.stackPlatform == TargetPlatform.iOS &&
        _resolvedDetents.length >= 2;
    if (viewportHeight == null || (!iosDrag && _androidDirectDrag == null)) {
      return slot;
    }
    return _dragSurface(
      slot,
      viewportHeight,
      height,
      lowestHeight: _resolvedDetents.first * viewportHeight,
      surfaceScale: surfaceScale,
      geometry: geometry,
    );
  }

  Widget _dragSurface(
    Widget child,
    double viewportHeight,
    double height, {
    required double lowestHeight,
    required double surfaceScale,
    _FullHeightSheetGeometry? geometry,
    bool waitForChildGesture = false,
  }) {
    if (_androidDirectDrag case final drag?) {
      return AndroidSheetDragRegion(
        drag: drag,
        waitForChildGesture: waitForChildGesture,
        child: child,
      );
    }
    final regionDrag = _surfaceDrag(
      viewportHeight,
      height,
      lowestHeight: lowestHeight,
      surfaceScale: surfaceScale,
      geometry: geometry,
    );
    if (_usesIosDirectPan) {
      return RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        gestures: {
          _IosSheetSurfaceDragRecognizer:
              GestureRecognizerFactoryWithHandlers<
                _IosSheetSurfaceDragRecognizer
              >(
                _IosSheetSurfaceDragRecognizer.new,
                (gesture) => gesture
                  ..onlyAcceptDragOnThreshold = true
                  ..gestureSettings = const DeviceGestureSettings(
                    touchSlop: iosSheetTouchSlop,
                  )
                  ..onSheetStart = regionDrag.start
                  ..onNativeStart = regionDrag.nativeStart
                  ..onUpdate = regionDrag.update
                  ..onEnd = regionDrag.end
                  ..onCancel = regionDrag.cancel,
              ),
        },
        child: child,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      dragStartBehavior: geometry?.hasInsets == true
          ? DragStartBehavior.down
          : DragStartBehavior.start,
      onVerticalDragStart: regionDrag.start,
      onVerticalDragUpdate: regionDrag.update,
      onVerticalDragEnd: regionDrag.end,
      onVerticalDragCancel: regionDrag.cancel,
      child: child,
    );
  }
}

typedef _IosSheetPanStart = ({int contactTime, int sampleTime, double originY});

final _iosSheetPan = _IosSheetPanChannel();

class _IosSheetPanChannel extends ValueNotifier<_IosSheetPanStart?> {
  _IosSheetPanChannel() : super(null);

  static const _channel = MethodChannel('dev.heroui/sheet_pan');
  int _sheets = 0;

  void addSheet() {
    if (++_sheets != 1) return;
    _channel.setMethodCallHandler(_handle);
    unawaited(_setEnabled(true));
  }

  void removeSheet() {
    if (--_sheets != 0) return;
    _channel.setMethodCallHandler(null);
    value = null;
    unawaited(_setEnabled(false));
  }

  Future<void> _setEnabled(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('setEnabled', enabled);
    } on MissingPluginException {
      // The Flutter recognizer also runs without the platform plugin.
    } on PlatformException {
      // A detached engine can remove its channel while the route closes.
    }
  }

  Future<double?> releaseVelocity(int contact) async {
    try {
      return await _channel
          .invokeMethod<double>('releaseVelocity', contact)
          .timeout(const Duration(milliseconds: 34), onTimeout: () => null);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> _handle(MethodCall call) async {
    if (call case MethodCall(
      method: 'start',
      arguments: [int contact, int sample, num origin],
    )) {
      value = (
        contactTime: contact,
        sampleTime: sample,
        originY: origin.toDouble(),
      );
    }
  }
}

class _IosSheetSurfaceDragRecognizer extends VerticalDragGestureRecognizer {
  _IosSheetSurfaceDragRecognizer() {
    dragStartBehavior = DragStartBehavior.down;
  }

  int? _contactTime;
  bool _started = false;
  bool _deliveredNativeStart = false;
  ValueChanged<_IosSheetPanStart>? onNativeStart;

  set onSheetStart(void Function(DragStartDetails) callback) {
    onStart = (details) {
      callback(details);
      _started = true;
      _deliverNativeStart();
    };
  }

  void _deliverNativeStart() {
    final start = _iosSheetPan.value;
    if (!_started ||
        _deliveredNativeStart ||
        start == null ||
        start.contactTime != _contactTime) {
      return;
    }
    _deliveredNativeStart = true;
    onNativeStart?.call(start);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    // UIKit resets the translation when the pan starts, including when the
    // touch sample that crosses the threshold has already traveled farther.
    dragStartBehavior = event.kind == ui.PointerDeviceKind.touch
        ? DragStartBehavior.start
        : DragStartBehavior.down;
    if (event.kind == ui.PointerDeviceKind.touch && _contactTime == null) {
      _contactTime = event.timeStamp.inMicroseconds;
      _iosSheetPan.addListener(_deliverNativeStart);
    }
    super.addAllowedPointer(event);
  }

  void _clearNativeStart() {
    if (_contactTime == null) return;
    _iosSheetPan.removeListener(_deliverNativeStart);
    _contactTime = null;
    _started = false;
    _deliveredNativeStart = false;
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _clearNativeStart();
    super.didStopTrackingLastPointer(pointer);
  }

  @override
  void dispose() {
    _clearNativeStart();
    super.dispose();
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    ui.PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    if (pointerDeviceKind == ui.PointerDeviceKind.touch) {
      return globalDistanceMoved.abs() >=
          iosSheetTouchSlop - precisionErrorTolerance;
    }
    return super.hasSufficientGlobalDistanceToAccept(
      pointerDeviceKind,
      deviceTouchSlop,
    );
  }
}

class _SheetListController extends ScrollController {
  _SheetListController(
    this._sheet,
    this.platform, {
    required this.scrollingExpandsSheet,
  });

  final ScrollController _sheet;
  final TargetPlatform platform;
  final bool scrollingExpandsSheet;
  bool _dragStartedScrolled = false;

  bool get managesDrag {
    final context = positions.singleOrNull?.context;
    return context is _SheetPanContext && context.managed;
  }

  void beginDrag() {
    _dragStartedScrolled =
        platform == TargetPlatform.iOS &&
        hasClients &&
        offset > position.minScrollExtent + _iosSheetListEdge;
  }

  void endDrag() {
    if (!_dragStartedScrolled) return;
    _dragStartedScrolled = false;
    scheduleMicrotask(() {
      if (_dragStartedScrolled || !hasClients) return;
      final start = position.minScrollExtent;
      if (offset > start && offset - start < _iosSheetListEdge * 2) {
        jumpTo(start);
      }
    });
  }

  // Keep Flutter's sheet-aware scroll position and its extent controller.
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    final behavior = ScrollConfiguration.of(context.storageContext);
    final scrollable = context.storageContext.widget;
    final managed =
        context.axisDirection == AxisDirection.down &&
        scrollable is Scrollable &&
        (!scrollingExpandsSheet ||
            (behavior is _SheetScrollBehavior &&
                identical(behavior.controller, this) &&
                behavior.dragDevices.contains(ui.PointerDeviceKind.touch) &&
                (scrollable.scrollBehavior == null ||
                    identical(scrollable.scrollBehavior, behavior))));
    final previousContext = oldPosition?.context;
    final panContext =
        previousContext is _SheetPanContext &&
            identical(previousContext._scrollable, context)
        ? previousContext
        : _SheetPanContext(context);
    panContext.managed = managed;
    final canAbsorb = identical(previousContext, panContext);
    final sheetPhysics = switch (platform) {
      TargetPlatform.android
          when managed &&
              scrollable.physics == null &&
              physics.runtimeType == ClampingScrollPhysics =>
        AndroidSheetListPhysics(parent: physics),
      TargetPlatform.iOS when managed => _IosSheetPanPhysics(parent: physics),
      TargetPlatform.iOS
          when behavior.dragDevices.contains(ui.PointerDeviceKind.touch) =>
        _IosSheetListPhysics(() => _dragStartedScrolled, parent: physics),
      _ => physics,
    };
    final position = _sheet.createScrollPosition(
      sheetPhysics,
      panContext,
      canAbsorb ? oldPosition : null,
    );
    if (!canAbsorb && oldPosition?.hasPixels == true) {
      position.correctPixels(oldPosition!.pixels);
    }
    return position;
  }

  @override
  void attach(ScrollPosition position) {
    _sheet.attach(position);
    super.attach(position);
  }

  @override
  void detach(ScrollPosition position) {
    _sheet.detach(position);
    super.detach(position);
  }
}

class _SheetScrollBehavior extends ScrollBehavior {
  const _SheetScrollBehavior(
    this._parent,
    this.controller,
    this.extentController,
    this.highestDetent, {
    required this.canDragSheet,
    required this.androidScrollConsumesFling,
    required this.iosWindowCoordinates,
    required this.androidDirectDrag,
    required this.androidFlingState,
    required this.onAndroidRelease,
  });

  final ScrollBehavior _parent;
  final _SheetListController controller;
  final DraggableScrollableController extentController;
  final double highestDetent;
  final bool canDragSheet;
  final bool androidScrollConsumesFling;
  final bool iosWindowCoordinates;
  final AndroidSheetDirectDrag? androidDirectDrag;
  final AndroidSheetFlingState? androidFlingState;
  final void Function(bool movingUp, double? velocity)? onAndroidRelease;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final decorated = _parent.buildOverscrollIndicator(context, child, details);
    final configuration = ScrollConfiguration.of(context);
    if (!controller.scrollingExpandsSheet ||
        !identical(details.controller, controller) ||
        details.direction != AxisDirection.down ||
        configuration is! _SheetScrollBehavior ||
        !identical(configuration.controller, controller)) {
      return decorated;
    }
    return wrapBodyPan(decorated);
  }

  Widget wrapBodyPan(Widget child) => SheetBodyPan(
    controller: controller,
    extentController: extentController,
    replacesScrollableDrag: true,
    platform: controller.platform,
    canDragSheet: canDragSheet,
    scrollingExpandsSheet: controller.scrollingExpandsSheet,
    iosWindowCoordinates: iosWindowCoordinates,
    androidDirectDrag: androidDirectDrag,
    androidHighestDetent: androidFlingState == null ? null : highestDetent,
    androidFlingState: androidFlingState,
    androidScrollConsumesFling: androidScrollConsumesFling,
    onAndroidRelease: onAndroidRelease,
    child: child,
  );

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => _parent.buildScrollbar(context, child, details);

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      _parent.getScrollPhysics(context);

  @override
  TargetPlatform getPlatform(BuildContext context) =>
      _parent.getPlatform(context);

  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(
    BuildContext context,
  ) => _parent.getKeyboardDismissBehavior(context);

  @override
  Set<ui.PointerDeviceKind> get dragDevices => _parent.dragDevices;

  @override
  GestureVelocityTrackerBuilder velocityTrackerBuilder(BuildContext context) =>
      _parent.velocityTrackerBuilder(context);

  @override
  MultitouchDragStrategy getMultitouchDragStrategy(BuildContext context) =>
      _parent.getMultitouchDragStrategy(context);

  @override
  Set<LogicalKeyboardKey> get pointerAxisModifiers =>
      _parent.pointerAxisModifiers;

  @override
  bool shouldNotify(covariant _SheetScrollBehavior oldDelegate) =>
      oldDelegate._parent != _parent ||
      oldDelegate.controller != controller ||
      oldDelegate.extentController != extentController ||
      oldDelegate.highestDetent != highestDetent ||
      oldDelegate.canDragSheet != canDragSheet ||
      oldDelegate.androidScrollConsumesFling != androidScrollConsumesFling ||
      oldDelegate.iosWindowCoordinates != iosWindowCoordinates ||
      oldDelegate.androidDirectDrag != androidDirectDrag ||
      oldDelegate.androidFlingState != androidFlingState ||
      oldDelegate.onAndroidRelease != onAndroidRelease;
}

class _SheetPanContext implements ScrollContext {
  _SheetPanContext(this._scrollable);

  final ScrollContext _scrollable;
  bool managed = false;

  @override
  BuildContext? get notificationContext => _scrollable.notificationContext;

  @override
  BuildContext get storageContext => _scrollable.storageContext;

  @override
  TickerProvider get vsync => _scrollable.vsync;

  @override
  AxisDirection get axisDirection => _scrollable.axisDirection;

  @override
  double get devicePixelRatio => _scrollable.devicePixelRatio;

  @override
  void setIgnorePointer(bool value) => _scrollable.setIgnorePointer(value);

  // The sheet pan replaces this scrollable's drag. Wheel scrolling and
  // semantics still use the original position and scroll context.
  @override
  void setCanDrag(bool value) => _scrollable.setCanDrag(value && !managed);

  @override
  void setSemanticsActions(Set<ui.SemanticsAction> actions) =>
      _scrollable.setSemanticsActions(actions);

  @override
  void saveOffset(double offset) => _scrollable.saveOffset(offset);
}

class _IosSheetPanPhysics extends ScrollPhysics {
  const _IosSheetPanPhysics({super.parent});

  @override
  double? get dragStartDistanceMotionThreshold => null;

  @override
  _IosSheetPanPhysics applyTo(ScrollPhysics? ancestor) =>
      _IosSheetPanPhysics(parent: buildParent(ancestor));
}

const _iosSheetListEdge = .0001;

class _IosSheetListPhysics extends ScrollPhysics {
  const _IosSheetListPhysics(this._dragStartedScrolled, {super.parent});

  final bool Function() _dragStartedScrolled;

  @override
  _IosSheetListPhysics applyTo(ScrollPhysics? ancestor) =>
      _IosSheetListPhysics(_dragStartedScrolled, parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    // Keep a drag that began inside the list from lowering the sheet when
    // the list reaches its start. The next drag starts at the exact edge.
    final start = position.minScrollExtent;
    final edge = math.min(position.pixels, start + _iosSheetListEdge);
    if (_dragStartedScrolled() && position.pixels > start && value < edge) {
      return value - edge;
    }
    return super.applyBoundaryConditions(position, value);
  }
}

final _iosFloatingSheet = heroIosMajorVersion >= 26;

const _defaultSheetRouteDuration = Duration(milliseconds: 320);
const _iosSheetRouteDuration = Duration(milliseconds: 500);
const _sheetPresentationCurve = Curves.easeOutCubic;

double _iosSheetSpring(double progress) {
  if (progress >= 1) return 1;
  // UISheetPresentationController uses a zero-velocity spring with mass 3
  // and stiffness 1000. Core Animation clamps its damping to critical.
  final time =
      _iosSheetRouteDuration.inMicroseconds /
      Duration.microsecondsPerSecond *
      progress;
  final phase = math.sqrt(1000 / 3) * time;
  return 1 - (1 + phase) * math.exp(-phase);
}

const _sheetBodyReleaseDeadZone = 115.0;
const _sheetBodyProjectionSeconds = .11;
const _sheetBodyReturnVelocityThreshold = 250.0;
const _sheetBodyReturnDuration = Duration(milliseconds: 420);
const _sheetBodyReleaseSpring = SpringDescription(
  mass: 1,
  stiffness: 330,
  damping: 36.5,
);
const _iosDetentSpring = SpringDescription(
  mass: 1,
  stiffness: 334.89,
  damping: 36.6,
);
const _iosDetentSpringDuration = Duration(milliseconds: 520);
const _iosDetentProjectionSpeed = 250.0;
const _iosDetentProjectionTime = .1;
const _iosResizeSpringDuration = Duration(milliseconds: 465);
const _floatingMargin = 8.0;
// UIKit layers its rounded keyboard slightly above the inset sheet's content.
const _iosSheetKeyboardOverlap = 5.0;
const _androidSheetFlingSpeed = 125.0;

Duration _androidSheetSettleDuration(
  double distance,
  double speed,
  Size size, {
  double? dragRange,
}) {
  if (distance == 0 || size.isEmpty) return Duration.zero;
  // ViewDragHelper scales a fling by the window width, even for vertical
  // drags. With no fling, it uses the fraction of the vertical drag range.
  final ratio = math.min(1.0, distance / size.width);
  final halfWidth = size.width / 2;
  final weightedDistance =
      halfWidth + halfWidth * math.sin((ratio - .5) * math.pi * .15);
  final milliseconds = speed < 50
      ? ((1 + distance / math.max(1, dragRange ?? size.height)) * 256).floor()
      : 4 * (1000 * weightedDistance / math.min(speed, 8000)).round();
  return Duration(milliseconds: milliseconds.clamp(1, 600));
}

class _AndroidSheetSettleCurve extends Curve {
  const _AndroidSheetSettleCurve();

  @override
  double transformInternal(double t) => 1 - math.pow(1 - t, 5).toDouble();
}

/// Resolves the sheet in screen coordinates while its scroll view retains a
/// fixed layout viewport. All heights are measured from the window bottom.
class _FullHeightSheetGeometry {
  const _FullHeightSheetGeometry({
    required this.insetScale,
    required this.fullHeight,
    required this.floatingHeight,
  });

  final double insetScale, fullHeight, floatingHeight;

  double get _floatingVisualHeight =>
      floatingHeight * insetScale + _floatingMargin;
  double get _visualTravel => fullHeight - _floatingVisualHeight;
  bool get hasInsets =>
      insetScale < 1 && floatingHeight < fullHeight && _visualTravel > 0;

  double scale(double amount) => 1 - (1 - insetScale) * amount;

  double floatingAmount(double height) {
    if (!hasInsets) return 0;
    final clamped = height.clamp(floatingHeight, fullHeight);
    // Solve for the inset using the painted height. Its width and bottom gap
    // both interpolate with the visible travel, even while the box is scaled.
    return (fullHeight - clamped) /
        (_visualTravel + _floatingMargin - (1 - insetScale) * clamped);
  }

  double visualHeight(double height) {
    final amount = floatingAmount(height);
    return height * scale(amount) + _floatingMargin * amount;
  }

  double layoutHeight(double height) {
    if (!hasInsets) return height;
    final amount = ((fullHeight - height) / _visualTravel).clamp(0.0, 1.0);
    return (height - _floatingMargin * amount) / scale(amount);
  }
}

// The ticker counts from its first frame. The platform counts from release.
double _sheetReleaseTime(Stopwatch clock, double tickerTime) => math.max(
  tickerTime,
  clock.elapsedMicroseconds / (Duration.microsecondsPerSecond * timeDilation),
);

class _AndroidSheetSettleSimulation extends Simulation {
  _AndroidSheetSettleSimulation({
    required double start,
    required double end,
    required Duration duration,
    required Stopwatch clock,
  }) : _start = start,
       _end = end,
       _duration = duration.inMicroseconds / Duration.microsecondsPerSecond,
       _clock = clock;

  final double _start;
  final double _end;
  final double _duration;
  final Stopwatch _clock;

  double _remaining(double time) => _duration == 0
      ? 0
      : (1 - _sheetReleaseTime(_clock, time) / _duration).clamp(0.0, 1.0);

  @override
  double x(double time) => ui.lerpDouble(
    _start,
    _end,
    const _AndroidSheetSettleCurve().transform(1 - _remaining(time)),
  )!;

  @override
  double dx(double time) => _duration == 0
      ? 0
      : 5 * (_end - _start) * math.pow(_remaining(time), 4) / _duration;

  @override
  bool isDone(double time) => _remaining(time) == 0;
}

class _SheetReleaseSimulation extends SpringSimulation {
  _SheetReleaseSimulation(
    SpringDescription spring, {
    required double start,
    required double end,
    required double velocity,
    required Duration duration,
    required Stopwatch clock,
  }) : _end = end,
       _duration = duration.inMicroseconds / Duration.microsecondsPerSecond,
       _clock = clock,
       super(spring, start, end, velocity);

  final double _end;
  final double _duration;
  final Stopwatch _clock;

  @override
  double x(double time) {
    final elapsed = _sheetReleaseTime(_clock, time);
    return elapsed >= _duration ? _end : super.x(elapsed);
  }

  @override
  double dx(double time) {
    final elapsed = _sheetReleaseTime(_clock, time);
    return elapsed >= _duration ? 0 : super.dx(elapsed);
  }

  @override
  bool isDone(double time) => _sheetReleaseTime(_clock, time) >= _duration;
}

double _grabberHeight(BuildContext context) =>
    switch (Theme.of(context).platform) {
      TargetPlatform.android => 32,
      TargetPlatform.iOS => 20,
      _ => 44,
    };

HeroSheetMotion _motionForHeight(
  double height,
  int stopCount,
  double Function(int) stopHeight,
  double Function(int) stopFraction,
) {
  if (height <= 0) return (progress: 0, detent: 0, index: -1);
  var lowerHeight = 0.0;
  var lowerFraction = 0.0;
  for (var index = 0; index < stopCount; index++) {
    final upperHeight = stopHeight(index);
    final upperFraction = stopFraction(index);
    if (height <= upperHeight && upperHeight > lowerHeight) {
      final fraction = (height - lowerHeight) / (upperHeight - lowerHeight);
      return (
        progress: index == 0 ? fraction : 1,
        detent: ui.lerpDouble(lowerFraction, upperFraction, fraction)!,
        index: index - 1 + fraction,
      );
    }
    lowerHeight = upperHeight;
    lowerFraction = upperFraction;
  }
  return (
    progress: 1,
    detent: lowerFraction,
    index: (stopCount - 1).toDouble(),
  );
}

class _SheetMotionScope extends InheritedWidget {
  const _SheetMotionScope({
    required this.motion,
    required this.resize,
    required super.child,
  });

  final HeroSheetMotion motion;
  final Future<void> Function(int) resize;

  static _SheetMotionScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SheetMotionScope>() ??
      (throw FlutterError('No HeroBottomSheet above this context.'));

  @override
  bool updateShouldNotify(_SheetMotionScope oldWidget) =>
      motion != oldWidget.motion;
}

enum _SheetPart { header, body, footer }

class _SheetSize extends SingleChildRenderObjectWidget {
  const _SheetSize({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _SheetSizeRender(onHeight);

  @override
  void updateRenderObject(BuildContext context, _SheetSizeRender renderObject) {
    renderObject.onHeight = onHeight;
  }
}

class _SheetSizeRender extends RenderProxyBox {
  _SheetSizeRender(this.onHeight);

  ValueChanged<double> onHeight;
  double? _height;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _height) return;
    _height = height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached && _height == height) onHeight(height);
    });
  }
}

class _SheetFooterSemantics extends SingleChildRenderObjectWidget {
  const _SheetFooterSemantics({required this.onChanged, required super.child});

  final ValueChanged<bool> onChanged;

  @override
  _SheetFooterSemanticsRender createRenderObject(BuildContext context) =>
      _SheetFooterSemanticsRender(onChanged);

  @override
  void updateRenderObject(
    BuildContext context,
    _SheetFooterSemanticsRender renderObject,
  ) {
    renderObject.onChanged = onChanged;
  }
}

class _SheetFooterSemanticsRender extends RenderProxyBox {
  _SheetFooterSemanticsRender(this.onChanged);

  ValueChanged<bool> onChanged;
  SemanticsOwner? _owner;
  SemanticsNode? _node;
  bool? _reportedAccessibleElement;
  bool _readScheduled = false;

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..explicitChildNodes = true;
  }

  @override
  void assembleSemanticsNode(
    SemanticsNode node,
    SemanticsConfiguration config,
    Iterable<SemanticsNode> children,
  ) {
    super.assembleSemanticsNode(node, config, children);
    _node = node;
    final owner = this.owner?.semanticsOwner;
    if (_owner == owner) return;
    _owner?.removeListener(_scheduleRead);
    _owner = owner;
    // A footer item can change its own semantics without rebuilding the footer.
    owner?.addListener(_scheduleRead);
  }

  @override
  void detach() {
    _owner?.removeListener(_scheduleRead);
    _owner = null;
    _node = null;
    _reportedAccessibleElement = null;
    super.detach();
  }

  void _scheduleRead() {
    if (_readScheduled) return;
    _readScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _readScheduled = false;
      final node = _node;
      if (!attached || node == null) return;
      final accessible = node.attached && _containsAccessibleElement(node);
      if (_reportedAccessibleElement == accessible) return;
      _reportedAccessibleElement = accessible;
      onChanged(accessible);
    });
  }

  bool _containsAccessibleElement(SemanticsNode node) {
    // The flag getter is also available on Flutter 3.32.
    // ignore: deprecated_member_use
    if (node.hasFlag(ui.SemanticsFlag.isHidden)) return false;
    final data = node.getSemanticsData();
    if (data.label.isNotEmpty ||
        data.identifier.isNotEmpty ||
        data.value.isNotEmpty ||
        data.hint.isNotEmpty ||
        data.tooltip.isNotEmpty ||
        data.role != ui.SemanticsRole.none ||
        data.actions != 0) {
      return true;
    }
    var found = false;
    node.visitChildren((child) {
      found = _containsAccessibleElement(child);
      return !found;
    });
    return found;
  }
}
