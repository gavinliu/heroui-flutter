import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Builds sheet content. Use the supplied controller for the primary vertical
/// scroll view so a touch drag first expands the sheet, then scrolls the content.
typedef HeroBottomSheetBuilder =
    Widget Function(BuildContext context, ScrollController controller);

/// A Flutter modal sheet. Unlike HeroUI Native's `auto` and `peek` detents,
/// this route uses explicit fractions of the viewport above the keyboard,
/// inside the top and horizontal safe areas. The bottom safe inset is included
/// in the sheet and protects its content, not its background.
abstract final class HeroBottomSheet {
  /// Opens the sheet in the nearest navigator and completes with its result.
  ///
  /// [header] and [footer] stay visible as the body scrolls. They are optional.
  /// The lowest detent is used if [initialDetent] is not specified.
  static Future<T?> show<T>(
    BuildContext context, {
    required HeroBottomSheetBuilder builder,
    Widget? header,
    Widget? footer,
    List<double> detents = const [0.5, 0.9],
    double? initialDetent,
    bool isDismissible = true,
    bool showDragHandle = true,
    FocusNode? returnFocus,
    String? semanticLabel,
  }) => Navigator.of(context).push(
    route<T>(
      context,
      builder: builder,
      header: header,
      footer: footer,
      detents: detents,
      initialDetent: initialDetent,
      isDismissible: isDismissible,
      showDragHandle: showDragHandle,
      returnFocus: returnFocus,
      semanticLabel: semanticLabel,
    ),
  );

  /// Creates an unpushed route for callers that own its lifecycle. Keep the
  /// returned route and use `route.navigator?.removeRoute(route)` to remove it
  /// without popping a newer route. A button inside the route may instead pop
  /// it with a typed result.
  ///
  /// [detents] must contain increasing values in (0, 1]. [initialDetent], if
  /// supplied, must be one of those values. The handle can drag between detents
  /// and dismiss below the lowest one when [isDismissible] is true.
  /// [isDismissible] controls this and barrier/Escape dismissal; platform back
  /// continues to follow Navigator conventions.
  static PopupRoute<T> route<T>(
    BuildContext context, {
    required HeroBottomSheetBuilder builder,
    Widget? header,
    Widget? footer,
    List<double> detents = const [0.5, 0.9],
    double? initialDetent,
    bool isDismissible = true,
    bool showDragHandle = true,
    FocusNode? returnFocus,
    String? semanticLabel,
  }) {
    if (detents.isEmpty ||
        detents.any((e) => !e.isFinite || e <= 0 || e > 1) ||
        Iterable<int>.generate(
          detents.length - 1,
        ).any((i) => detents[i] >= detents[i + 1])) {
      throw ArgumentError.value(detents, 'detents', 'Must increase in (0, 1].');
    }
    if (initialDetent != null && !detents.contains(initialDetent)) {
      throw ArgumentError.value(
        initialDetent,
        'initialDetent',
        'Not a detent.',
      );
    }
    final sizes = List<double>.unmodifiable(detents);
    final brightness = HeroTheme.brightnessOf(context);
    final direction = Directionality.of(context);
    final tokens = HeroTheme.of(context);
    final themes = InheritedTheme.capture(
      from: context,
      to: Navigator.of(context).context,
    );
    return _HeroSheetRoute<T>(
      builder: (_, close) => themes.wrap(
        HeroTheme(
          mode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          light: tokens,
          dark: tokens,
          child: Directionality(
            textDirection: direction,
            child: HeroControlScope(
              child: _Sheet(
                builder: builder,
                header: header,
                footer: footer,
                detents: sizes,
                initialDetent: initialDetent ?? sizes.first,
                showDragHandle: showDragHandle,
                semanticLabel: semanticLabel,
                onDismiss: isDismissible ? close : null,
              ),
            ),
          ),
        ),
      ),
      dismissible: isDismissible,
      label:
          Localizations.of<MaterialLocalizations>(
            context,
            MaterialLocalizations,
          )?.modalBarrierDismissLabel ??
          'Dismiss',
      duration: MediaQuery.maybeOf(context)?.disableAnimations == true
          ? Duration.zero
          : const Duration(milliseconds: 220),
      origin: ModalRoute.of(context),
      returnFocus: returnFocus,
    );
  }
}

class _HeroSheetRoute<T> extends PopupRoute<T> {
  _HeroSheetRoute({
    required this.builder,
    required bool dismissible,
    required String label,
    required Duration duration,
    required this.origin,
    this.returnFocus,
  }) : barrierDismissible = dismissible,
       barrierLabel = label,
       transitionDuration = duration,
       super(
         requestFocus: true,
         traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
       );

  final Widget Function(BuildContext, VoidCallback) builder;
  final ModalRoute<dynamic>? origin;
  final FocusNode? returnFocus;

  @override
  final bool barrierDismissible;
  @override
  final String barrierLabel;
  @override
  final Duration transitionDuration;
  @override
  Color get barrierColor => const Color(0x66000000);

  @override
  bool didPop(T? result) {
    final popped = super.didPop(result);
    final node = returnFocus;
    if (popped && node != null) {
      completed.then((_) {
        if (origin?.isCurrent == true &&
            node.context?.mounted == true &&
            node.canRequestFocus) {
          node.requestFocus();
        }
      });
    }
    return popped;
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
  ) => FadeTransition(opacity: animation, child: child);
}

class _Sheet extends StatefulWidget {
  const _Sheet({
    required this.builder,
    required this.header,
    required this.footer,
    required this.detents,
    required this.initialDetent,
    required this.showDragHandle,
    required this.semanticLabel,
    required this.onDismiss,
  });

  final HeroBottomSheetBuilder builder;
  final Widget? header, footer;
  final List<double> detents;
  final double initialDetent;
  final bool showDragHandle;
  final String? semanticLabel;
  final VoidCallback? onDismiss;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  final _controller = DraggableScrollableController();
  double _dragSize = 0;
  bool _showHandleFocus = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _moveTo(double size) {
    if (!_controller.isAttached || _controller.size == size) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpTo(size);
      return;
    }
    _controller.animateTo(
      size,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  void _step(bool increase) {
    if (!_controller.isAttached) return;
    final size = _controller.size;
    final detents = widget.detents;
    if (increase) {
      _moveTo(
        detents.firstWhere((e) => e > size + 0.001, orElse: () => detents.last),
      );
    } else {
      _moveTo(
        detents.lastWhere((e) => e < size - 0.001, orElse: () => detents.first),
      );
    }
  }

  void _settle(double velocity, double height, {bool allowDismiss = true}) {
    final detents = widget.detents;
    if (!_controller.isAttached) return;
    if (allowDismiss &&
        widget.onDismiss != null &&
        (_dragSize < detents.first - 40 / height ||
            (_dragSize < detents.first && velocity > 700))) {
      widget.onDismiss!();
      return;
    }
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

  Widget _handle(BuildContext context, double viewport, double maxHeight) {
    final adjustable = widget.detents.length > 1;
    final tokens = HeroTheme.of(context);
    return Semantics(
      label: adjustable ? 'Resize sheet' : null,
      slider: adjustable,
      onIncrease: adjustable ? () => _step(true) : null,
      onDecrease: adjustable ? () => _step(false) : null,
      child: CallbackShortcuts(
        bindings: {
          if (adjustable) ...{
            const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                _step(true),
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
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: (_) {
              if (_controller.isAttached) _dragSize = _controller.size;
            },
            onVerticalDragUpdate: (details) {
              if (!_controller.isAttached || viewport <= 0) return;
              _dragSize -= details.delta.dy / viewport;
              _controller.jumpTo(
                _dragSize.clamp(widget.detents.first, widget.detents.last),
              );
            },
            onVerticalDragEnd: (details) {
              if (viewport > 0) _settle(details.primaryVelocity ?? 0, viewport);
            },
            onVerticalDragCancel: () {
              if (viewport > 0) _settle(0, viewport, allowDismiss: false);
            },
            child: SizedBox(
              height: maxHeight.clamp(0, 44),
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _showHandleFocus ? tokens.accent : tokens.muted,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: _showHandleFocus
                        ? [BoxShadow(color: tokens.accent, spreadRadius: 2)]
                        : null,
                  ),
                  child: const SizedBox(width: 36, height: 4),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detents = widget.detents;
    final tokens = HeroTheme.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedPadding(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: keyboard),
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, viewport) {
              return DraggableScrollableSheet(
                controller: _controller,
                minChildSize: detents.first,
                maxChildSize: detents.last,
                initialChildSize: widget.initialDetent,
                snap: detents.length > 1,
                snapSizes: detents.length > 2
                    ? detents.sublist(1, detents.length - 1)
                    : null,
                shouldCloseOnMinExtent: false,
                builder: (context, controller) => Align(
                  alignment: Alignment.bottomCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Semantics(
                      scopesRoute: true,
                      namesRoute: true,
                      label: widget.semanticLabel ?? 'Bottom sheet',
                      explicitChildNodes: true,
                      child: Material(
                        color: tokens.overlay,
                        clipBehavior: Clip.antiAlias,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(tokens.surfaceRadius),
                        ),
                        child: DefaultTextStyle.merge(
                          style: TextStyle(color: tokens.foreground),
                          child: SafeArea(
                            top: false,
                            left: false,
                            right: false,
                            child: LayoutBuilder(
                              builder: (context, space) {
                                final height = space.maxHeight;
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (widget.showDragHandle)
                                      _handle(
                                        context,
                                        viewport.maxHeight,
                                        height * 0.25,
                                      ),
                                    if (widget.header case final header?)
                                      _slot(header, height),
                                    Expanded(
                                      child: PrimaryScrollController(
                                        controller: controller,
                                        child: Builder(
                                          builder: (context) => widget.builder(
                                            context,
                                            controller,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (widget.footer case final footer?)
                                      _slot(footer, height),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // Keep unusually large content (or a tiny keyboard-reduced viewport)
  // from overflowing and leaving the entire body with negative space.
  Widget _slot(Widget child, double height) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: height * 0.35),
    child: SingleChildScrollView(primary: false, child: child),
  );
}
