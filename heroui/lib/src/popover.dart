// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'bottom_sheet.dart';
import 'popover_panel.dart';
import 'route_focus.dart';
import 'theme.dart';

export 'popover_panel.dart' show HeroPopoverAlignment, HeroPopoverPlacement;

/// Choose once when opening the popover. Resizing does not change its route.
enum HeroPopoverPresentation { anchored, sheet }

typedef HeroPopoverTriggerBuilder =
    Widget Function(
      BuildContext context,
      VoidCallback open,
      FocusNode focusNode,
    );

/// The controller is non-null in sheet presentation. Use it for a primary
/// vertical scroll view so its dragging is coordinated with the sheet detents.
/// In anchored presentation, size the content within the incoming constraints.
typedef HeroPopoverRouteBuilder =
    Widget Function(BuildContext context, ScrollController? sheetController);

/// A trigger and its modal floating panel, or the same content in a bottom sheet.
class HeroPopover extends StatefulWidget {
  const HeroPopover({
    super.key,
    required this.triggerBuilder,
    required this.builder,
    this.presentation = HeroPopoverPresentation.anchored,
    this.placement = HeroPopoverPlacement.bottom,
    this.alignment = HeroPopoverAlignment.start,
    this.constraints = const BoxConstraints(maxWidth: 360),
    this.isDismissible = true,
    this.focusNode,
    this.semanticLabel,
    this.detents = const [0.5, 0.9],
    this.initialDetent,
  });

  /// Attach the supplied focus node and open callback to the trigger control.
  final HeroPopoverTriggerBuilder triggerBuilder;
  final HeroPopoverRouteBuilder builder;
  final HeroPopoverPresentation presentation;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;
  final BoxConstraints constraints;
  final bool isDismissible;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final List<double> detents;
  final double? initialDetent;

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
  static PopupRoute<T> route<T>(
    BuildContext context, {
    required HeroPopoverRouteBuilder builder,
    required HeroPopoverPresentation presentation,
    Rect? Function()? anchor,
    HeroPopoverPlacement placement = HeroPopoverPlacement.bottom,
    HeroPopoverAlignment alignment = HeroPopoverAlignment.start,
    BoxConstraints constraints = const BoxConstraints(maxWidth: 360),
    bool isDismissible = true,
    FocusNode? returnFocus,
    String? semanticLabel,
    List<double> detents = const [0.5, 0.9],
    double? initialDetent,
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
      );
    }
    final navigation = Navigator.of(context);
    final themes = InheritedTheme.capture(
      from: context,
      to: navigation.context,
    );
    final tokens = HeroTheme.of(context);
    final brightness = HeroTheme.brightnessOf(context);
    final direction = Directionality.of(context);
    final label =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        )?.modalBarrierDismissLabel ??
        'Dismiss';
    final duration = MediaQuery.maybeOf(context)?.disableAnimations == true
        ? Duration.zero
        : const Duration(milliseconds: 150);
    return _HeroPopoverRoute<T>(
      dismissible: isDismissible,
      label: label,
      duration: duration,
      origin: ModalRoute.of(context),
      returnFocus: returnFocus,
      builder: (context) => themes.wrap(
        Directionality(
          textDirection: direction,
          child: HeroTheme(
            mode: brightness == Brightness.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            light: tokens,
            dark: tokens,
            child: HeroControlScope(
              child: _AnchoredPanel(
                builder: builder,
                anchor: anchor,
                placement: placement,
                alignment: alignment,
                constraints: constraints,
                semanticLabel: semanticLabel,
              ),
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
  PopupRoute<void>? _route;

  void _open() {
    if (_route != null) return;
    final origin = _triggerKey.currentContext ?? context;
    final route = HeroPopover.route<void>(
      origin,
      builder: (context, scrollController) {
        if (!mounted) return const SizedBox.shrink();
        return widget.builder(context, scrollController);
      },
      presentation: widget.presentation,
      anchor: () => HeroPopover.anchorRectOf(_triggerKey.currentContext),
      placement: widget.placement,
      alignment: widget.alignment,
      constraints: widget.constraints,
      isDismissible: widget.isDismissible,
      returnFocus: widget.focusNode ?? _ownFocus,
      semanticLabel: widget.semanticLabel,
      detents: widget.detents,
      initialDetent: widget.initialDetent,
    );
    _route = route;
    setState(() {});
    Navigator.of(origin).push(route);
    route.completed.then((_) {
      if (mounted && identical(_route, route)) {
        setState(() => _route = null);
      }
    });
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
    _ownFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    key: _triggerKey,
    expanded: _route != null,
    child: widget.triggerBuilder(context, _open, widget.focusNode ?? _ownFocus),
  );
}

class _HeroPopoverRoute<T> extends PopupRoute<T> {
  _HeroPopoverRoute({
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

  final WidgetBuilder builder;
  final ModalRoute<dynamic>? origin;
  final FocusNode? returnFocus;

  @override
  final bool barrierDismissible;
  @override
  final String barrierLabel;
  @override
  final Duration transitionDuration;
  @override
  Color? get barrierColor => null;

  @override
  bool didPop(T? result) {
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
  ) => builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(opacity: animation, child: child);
}

class _AnchoredPanel extends StatefulWidget {
  const _AnchoredPanel({
    required this.builder,
    required this.anchor,
    required this.placement,
    required this.alignment,
    required this.constraints,
    required this.semanticLabel,
  });

  final HeroPopoverRouteBuilder builder;
  final Rect? Function()? anchor;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;
  final BoxConstraints constraints;
  final String? semanticLabel;

  @override
  State<_AnchoredPanel> createState() => _AnchoredPanelState();
}

class _AnchoredPanelState extends State<_AnchoredPanel> {
  Rect? _anchor;
  late bool _sampled = widget.anchor == null;

  @override
  void initState() {
    super.initState();
    _sampleAnchor();
  }

  // This follows changes already drawing frames (including ancestor scroll)
  // without driving an idle ticker or requiring a specific Scrollable.
  void _sampleAnchor() {
    final read = widget.anchor;
    if (read == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final next = read();
      if (!_sampled || next != _anchor) {
        setState(() {
          _sampled = true;
          _anchor = next;
        });
      }
      _sampleAnchor();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_sampled) return const SizedBox.shrink();
    return PopoverPanel(
      anchor: _anchor,
      placement: widget.placement,
      alignment: widget.alignment,
      constraints: widget.constraints,
      semanticLabel: widget.semanticLabel ?? 'Popover',
      modal: true,
      child: Builder(builder: (context) => widget.builder(context, null)),
    );
  }
}
