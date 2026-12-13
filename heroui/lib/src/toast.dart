import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show
        ClipRRectLayer,
        LayerHandle,
        OverflowBoxFit,
        PaintingContext,
        PipelineOwner,
        RenderAligningShiftedBox,
        RenderProxyBox;
import 'package:flutter/services.dart';

import 'android_paragraph_layout.dart';
import 'animation_curve.dart';
import 'button.dart';
import 'glass_view.dart';
import 'overlay_shadow.dart';
import 'pressable_feedback.dart';
import 'spring_curve.dart';
import 'theme.dart';
import 'theme_background.dart';

part 'toast_swipe.dart';
part 'toast_stack.dart';

/// Intent of a toast notification.
enum HeroToastVariant { neutral, accent, success, warning, danger }

/// Edge occupied by the toast stack.
enum HeroToastPlacement { top, bottom }

/// Two adjacent stack values and the timing used to reach them.
@immutable
class HeroToastStackValue {
  const HeroToastStackValue(
    this.first,
    this.next, {
    this.duration = const Duration(milliseconds: 300),
    this.curve = heroNativeEaseInOutQuad,
  }) : assert(first > -double.infinity && first < double.infinity),
       assert(next > -double.infinity && next < double.infinity);

  final double first, next;
  final Duration duration;
  final Curve curve;

  double _at(int depth) => first + (next - first) * depth;

  void _animateTo(AnimationController controller, double target) {
    controller.animateTo(
      target,
      duration: duration.isNegative ? Duration.zero : duration,
      curve: curve,
    );
  }
}

/// One end of a toast's entrance or exit, relative to its stacked position.
@immutable
class HeroToastTransition {
  const HeroToastTransition({
    required this.duration,
    this.curve = Curves.easeOut,
    this.offset = Offset.zero,
    this.scale = 1,
    this.opacity = 1,
    this.startFromCurrent = false,
  }) : assert(scale >= 0 && scale < double.infinity),
       assert(opacity >= 0 && opacity <= 1);

  final Duration duration;
  final Curve curve;

  /// Logical-pixel position at the start of entry or the end of exit.
  final Offset offset;
  final double scale, opacity;

  /// For an exit, begins at the current entrance pose if interrupted.
  final bool startFromCurrent;
}

/// Controls one toast's movement and visibility in a stacked host.
@immutable
class HeroToastStackMotion {
  const HeroToastStackMotion({
    this.enabled = true,
    this.opacity = const HeroToastStackValue(1, 0),
    this.offset = const HeroToastStackValue(0, 10),
    this.scale = const HeroToastStackValue(1, .97),
    this.enterTop,
    this.enterBottom,
    this.exitTop,
    this.exitBottom,
  });

  /// Runs the toast's entrance, exit, depth transitions, and swipe motion.
  final bool enabled;

  /// Opacity of the last visible depth and the first depth past the limit.
  final HeroToastStackValue opacity;

  /// The front card's vertical offset and the next card's offset inward.
  /// The timing also controls vertical return after a swipe.
  final HeroToastStackValue offset;

  /// Scale of the front card and the one directly behind it.
  /// The timing also controls release of the pressed scale.
  final HeroToastStackValue scale;

  /// Optional transitions for each edge. An omitted value uses stock motion.
  final HeroToastTransition? enterTop, enterBottom, exitTop, exitBottom;

  HeroToastTransition? _entering(HeroToastPlacement placement) =>
      placement == HeroToastPlacement.top ? enterTop : enterBottom;

  HeroToastTransition? _exiting(HeroToastPlacement placement) =>
      placement == HeroToastPlacement.top ? exitTop : exitBottom;

  double _translation(int depth, double edgeDirection) =>
      offset.first + (-edgeDirection * offset.next - offset.first) * depth;
}

/// Presentation defaults shared by the toasts in a [HeroToastHost].
@immutable
class HeroToastDefaults {
  const HeroToastDefaults({
    this.variant,
    this.placement,
    this.swipeable,
    this.stackMotion,
  });

  final HeroToastVariant? variant;
  final HeroToastPlacement? placement;
  final bool? swipeable;
  final HeroToastStackMotion? stackMotion;
}

/// Optional distances between the toast layer and the physical screen edges.
///
/// A supplied distance replaces the safe area and default margin for that
/// edge. Leave an edge null to use the host's default. The built-in layout
/// also avoids the software keyboard.
@immutable
class HeroToastInsets {
  const HeroToastInsets({this.top, this.bottom, this.left, this.right})
    : assert(top == null || (top >= 0 && top < double.infinity)),
      assert(bottom == null || (bottom >= 0 && bottom < double.infinity)),
      assert(left == null || (left >= 0 && left < double.infinity)),
      assert(right == null || (right >= 0 && right < double.infinity));

  final double? top, bottom, left, right;
}

/// Provides a nonmodal toast layer and a controller to its descendants.
///
/// Wrap the root Navigator using the app's builder, rather than a page's body,
/// to let the same host serve pages, dialogs, and bottom sheets:
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => HeroToastHost(child: child!),
///   home: const MyHomePage(),
/// )
/// ```
///
/// The toast layer paints above all routes in [child], has no modal barrier,
/// and does not request focus when a notification appears.
///
/// While focus is in this host, Alt+Shift+F8 runs the first visible toast
/// action and Alt+Shift+F9 dismisses the first visible closable toast. The
/// commands also work from a focused dialog or sheet without leaving its focus
/// scope or changing Tab order.
class HeroToastHost extends StatefulWidget {
  const HeroToastHost({
    super.key,
    required this.child,
    this.maxVisible = 3,
    int? maxQueued,
    this.maxToasts,
    this.placement = HeroToastPlacement.top,
    this.insets = const HeroToastInsets(),
    this.defaultProps = const HeroToastDefaults(),
    this.contentWrapper,
    this.stacked = false,
  }) : assert(maxVisible > 0),
       assert(maxQueued == null || maxQueued >= 0),
       _maxQueued = maxQueued;

  final Widget child;

  /// Maximum number of simultaneous notifications.
  final int maxVisible;

  final int? _maxQueued;

  /// Additional notifications retained beyond those displayed. The unstacked
  /// queue defaults to 24. A stack has no limit unless one is supplied.
  int get maxQueued => _maxQueued ?? 24;

  /// Total capacity of a stacked host, including cards hidden behind it.
  /// Overrides the combined visible and queued capacity on the next addition.
  /// A nonpositive value removes the limit.
  final int? maxToasts;

  int? get _capacity {
    if (!stacked) return maxVisible + maxQueued;
    if (maxToasts case final limit?) return limit > 0 ? limit : null;
    return _maxQueued == null ? null : maxVisible + maxQueued;
  }

  final HeroToastPlacement placement;

  /// Overrides the screen insets for specified edges of the toast layer.
  final HeroToastInsets insets;

  /// Supplies the presentation defaults when [HeroToastController.show] omits
  /// an option.
  final HeroToastDefaults defaultProps;

  /// Wraps the layer containing both the top and bottom toasts, inside the
  /// configured [insets]. The wrapper receives the available overlay space
  /// and can use [MediaQuery.viewInsetsOf] to provide its own keyboard
  /// avoidance. The host handles keyboard avoidance when this is null.
  final Widget Function(BuildContext context, Widget content)? contentWrapper;

  /// Layer notifications behind the most recent visible message.
  final bool stacked;

  static HeroToastController of(BuildContext context) {
    final result = maybeOf(context);
    if (result != null) return result;
    throw FlutterError(
      'No HeroToastHost found. Wrap the root Navigator with HeroToastHost.',
    );
  }

  static HeroToastController? maybeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_ToastScope>();
    if (scope == null) return null;
    final theme = heroThemeSettingsOf(context);
    return HeroToastController._(
      scope.queue,
      _ToastTheme(
        mode: identical(scope.modeSource, theme.modeSource) ? null : theme.mode,
        light: theme.light,
        dark: theme.dark,
        appearance: theme.appearance,
      ),
      Directionality.of(context),
      DefaultTextStyle.of(context).style.fontFamily ??
          Theme.of(context).textTheme.bodyMedium?.fontFamily,
    );
  }

  /// Whether the nearest host currently displays a notification.
  static bool hasVisibleToastOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_ToastScope>()
          ?.hasVisibleToast ??
      false;

  @override
  State<HeroToastHost> createState() => _HeroToastHostState();
}

/// Shows and dismisses notifications for a single [HeroToastHost].
///
/// Obtain a handle with [HeroToastHost.of] from the caller's themed subtree.
/// The handle keeps the caller's palettes, text direction and font family.
/// An inherited theme mode follows the host while the notification is visible.
class HeroToastController {
  HeroToastController._(
    this._queue,
    this._theme,
    this._textDirection,
    this._fontFamily,
  );

  final _ToastQueue _queue;
  final _ToastTheme _theme;
  final TextDirection _textDirection;
  final String? _fontFamily;

  /// Enqueues a message and returns its ID. A null [duration] is persistent.
  ///
  /// A stacked toast starts its timeout after [onShow] runs. A queued toast
  /// in an unstacked host starts its timeout when promoted to a visible slot.
  /// Hover and keyboard focus pause the timer. A touch on a stacked toast
  /// pauses the timer when its swipe gesture begins. In stacked hosts,
  /// [leading] and [showCloseButton] are opt-in, and [onAction] owns dismissal
  /// unless [dismissOnAction] is enabled. In unstacked hosts, the close button
  /// and dismissal before [onAction] are enabled by default.
  /// [onShow] runs when the notification is added, and [onHide] runs when it
  /// is removed, including after a timeout. An [id] that is already present
  /// returns the existing handle without calling [onShow] again.
  ///
  /// [background] overrides the built-in card's theme background. Null removes
  /// the automatic layer.
  /// [contentBuilder] replaces the default card. It receives a dismiss callback
  /// and supplies its own styling, content and accessible controls.
  /// The [variant], [placement], [swipeable], and [stackMotion] options
  /// override the corresponding [HeroToastHost.defaultProps].
  int show(
    String title, {
    String? id,
    String? description,
    Widget? leading,
    Widget? background = defaultHeroThemeBackground,
    Widget Function(BuildContext context, VoidCallback dismiss)? contentBuilder,
    HeroToastVariant? variant,
    Duration? duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
    bool? dismissOnAction,
    VoidCallback? onShow,
    VoidCallback? onHide,
    bool? showCloseButton,
    bool? swipeable,
    String dismissLabel = 'Dismiss notification',
    HeroToastPlacement? placement,
    HeroToastStackMotion? stackMotion,
  }) {
    assert(duration == null || !duration.isNegative);
    assert((actionLabel == null) == (onAction == null));
    // Standard cards capture the configured defaults when shown. Custom cards
    // use the host's live defaults for any options they omit.
    final defaults = contentBuilder == null
        ? _queue._defaultProps
        : const HeroToastDefaults();
    return _queue.show(
      id,
      (handle) => _ToastEntry(
        handle,
        id,
        title,
        description,
        leading,
        background,
        contentBuilder,
        HeroToastDefaults(
          variant: variant ?? defaults.variant,
          placement: placement ?? defaults.placement,
          swipeable: swipeable ?? defaults.swipeable,
          stackMotion: stackMotion ?? defaults.stackMotion,
        ),
        duration,
        actionLabel,
        onAction,
        dismissOnAction ?? !_queue._stacked,
        onHide,
        (showCloseButton ?? !_queue._stacked) && contentBuilder == null,
        dismissLabel,
        _theme,
        _textDirection,
        _fontFamily,
        _queue,
      ),
      onShow: onShow,
    );
  }

  /// Dismisses the given notification, or the newest one when [id] is omitted.
  /// Unknown IDs are ignored.
  void dismiss([int? id]) => _queue.dismiss(id);

  /// Dismisses the given displayed or queued notifications together.
  void dismissMany(Iterable<int> ids) => _queue.dismissMany(ids);

  /// Dismisses all displayed and waiting notifications for this host.
  void dismissAll() => _queue.dismissAll();
}

class _ToastQueue {
  _ToastQueue(
    this._notify,
    this._maxVisible,
    this._capacity,
    this._stacked,
    this._defaultProps,
  );

  VoidCallback? _notify;
  int _maxVisible;
  int? _capacity;
  bool _stacked;
  HeroToastDefaults _defaultProps;
  int _nextId = 0;
  int _revision = 0;
  final List<_ToastEntry> _entries = <_ToastEntry>[];

  int get _firstVisible =>
      (_entries.length - _maxVisible).clamp(0, _entries.length);
  Iterable<_ToastEntry> get displayed =>
      _stacked ? _entries.skip(_firstVisible) : _entries.take(_maxVisible);

  _ToastEntry? get fadingStackEntry =>
      _stacked && _firstVisible > 0 ? _entries[_firstVisible - 1] : null;

  int show(
    String? identifier,
    _ToastEntry Function(int) create, {
    VoidCallback? onShow,
  }) {
    if (_notify == null) {
      throw StateError('The HeroToastHost is no longer mounted.');
    }
    if (identifier != null) {
      final existing = _entries
          .where((entry) => entry.identifier == identifier)
          .firstOrNull;
      if (existing != null) return existing.id;
    }
    final entry = create(++_nextId).._timeoutReady = !_stacked;
    _entries.add(entry);
    final dropped = _reconcile();
    try {
      _notifyStackChanged();
      for (final item in dropped) {
        item.onHide?.call();
      }
      onShow?.call();
    } finally {
      entry._timeoutReady = true;
      entry.resumeTimeout(() => dismiss(entry.id));
    }
    return entry.id;
  }

  void activate(_ToastEntry entry) {
    if (!entry.visible || entry.onAction == null) return;
    if (entry.dismissOnAction) dismiss(entry.id);
    entry.onAction!.call();
  }

  void dismiss([int? id]) {
    final target = id ?? _entries.lastOrNull?.id;
    if (target == null) return;
    _dismissWhere((entry) => entry.id == target);
  }

  void dismissMany(Iterable<int> ids) {
    final targets = ids.toSet();
    _dismissWhere((entry) => targets.contains(entry.id));
  }

  /// Dismisses all displayed and waiting notifications.
  void dismissAll() => _dismissWhere((_) => true);

  void _dismissWhere(bool Function(_ToastEntry) matches) {
    final removed = <_ToastEntry>[];
    _entries.removeWhere((entry) {
      if (!matches(entry)) return false;
      removed.add(entry..hide());
      return true;
    });
    if (removed.isEmpty) return;
    _reconcile(enforceCapacity: false);
    _notifyStackChanged();
    for (final entry in removed) {
      entry.onHide?.call();
    }
  }

  void _notifyStackChanged() {
    _revision++;
    _notify?.call();
  }

  void _clear() {
    for (final entry in _entries) {
      entry.hide();
    }
    _entries.clear();
  }

  List<_ToastEntry> _reconcile({bool enforceCapacity = true}) {
    final dropped = <_ToastEntry>[];
    final capacity = enforceCapacity ? _capacity : null;
    while (capacity != null && _entries.length > capacity) {
      dropped.add(_entries.removeAt(_stacked ? 0 : _maxVisible)..hide());
    }
    for (final (index, entry) in _entries.indexed) {
      entry.visible = _stacked ? index >= _firstVisible : index < _maxVisible;
      entry.timingEnabled = _stacked || entry.visible;
      if (!entry.visible) entry.holds.clear();
      if (entry.timingEnabled) {
        entry.resumeTimeout(() => dismiss(entry.id));
      } else {
        entry.pauseTimeout();
      }
    }
    return dropped;
  }
}

class _ToastTheme {
  const _ToastTheme({
    required this.mode,
    required this.light,
    required this.dark,
    required this.appearance,
  });

  final ThemeMode? mode;
  final HeroTokens light, dark;
  final HeroThemeAppearance appearance;

  Brightness brightnessOf(BuildContext context) => switch (mode) {
    null => HeroTheme.brightnessOf(context),
    ThemeMode.light => Brightness.light,
    ThemeMode.dark => Brightness.dark,
    ThemeMode.system =>
      MediaQuery.maybePlatformBrightnessOf(context) ??
          View.of(context).platformDispatcher.platformBrightness,
  };

  Color coverColor(HeroTokens tokens) => appearance == HeroThemeAppearance.glass
      ? flattenHeroGlassColor(tokens.overlay, tokens.background)
      : Color.alphaBlend(tokens.overlay, tokens.background);
}

enum _ToastHold { hover, focus, drag, pointer }

class _ToastEntry {
  _ToastEntry(
    this.id,
    this.identifier,
    this.title,
    this.description,
    this.leading,
    this.background,
    this.contentBuilder,
    this._props,
    this.remaining,
    this.actionLabel,
    this.onAction,
    this.dismissOnAction,
    this.onHide,
    this.showCloseButton,
    this.dismissLabel,
    this.theme,
    this.textDirection,
    this.fontFamily,
    this._queue,
  );

  final int id;
  final String? identifier;
  final String title;
  final String? description;
  final Widget? leading;
  final Widget? background;
  final Widget Function(BuildContext context, VoidCallback dismiss)?
  contentBuilder;
  final HeroToastDefaults _props;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool dismissOnAction;
  final VoidCallback? onHide;
  final bool showCloseButton;
  final String dismissLabel;
  final _ToastTheme theme;
  final TextDirection textDirection;
  final String? fontFamily;
  final _ToastQueue _queue;

  HeroToastVariant get variant =>
      _props.variant ??
      _queue._defaultProps.variant ??
      HeroToastVariant.neutral;
  HeroToastPlacement? get placement =>
      _props.placement ?? _queue._defaultProps.placement;
  bool get swipeable =>
      _props.swipeable ?? _queue._defaultProps.swipeable ?? true;
  HeroToastStackMotion get stackMotion =>
      _props.stackMotion ??
      _queue._defaultProps.stackMotion ??
      const HeroToastStackMotion();

  final Set<_ToastHold> holds = {};
  Duration? remaining;
  bool visible = false;
  bool timingEnabled = false;
  bool _timeoutReady = false;
  Timer? _timer;
  Timer? _swipeDismiss;
  final Stopwatch _elapsed = Stopwatch();

  void resumeTimeout(VoidCallback onTimeout) {
    final delay = remaining;
    if (!_timeoutReady ||
        !timingEnabled ||
        delay == null ||
        holds.isNotEmpty ||
        _timer != null) {
      return;
    }
    _elapsed
      ..reset()
      ..start();
    _timer = Timer(delay, onTimeout);
  }

  void pauseTimeout() {
    final delay = remaining;
    if (delay == null || _timer == null) return;
    final elapsed = _elapsed.elapsed;
    remaining = elapsed < delay ? delay - elapsed : Duration.zero;
    cancelTimeout();
  }

  void dismissAfterSwipe(Duration delay, VoidCallback dismiss) {
    _swipeDismiss ??= Timer(delay, dismiss);
  }

  void hide() {
    visible = false;
    timingEnabled = false;
    cancelTimeout();
    _swipeDismiss?.cancel();
    _swipeDismiss = null;
  }

  void cancelTimeout() {
    _timer?.cancel();
    _timer = null;
    _elapsed.stop();
  }
}

class _ToastScope extends InheritedWidget {
  const _ToastScope({
    required this.queue,
    required this.hasVisibleToast,
    required this.modeSource,
    required super.child,
  });
  final _ToastQueue queue;
  final bool hasVisibleToast;
  final Object? modeSource;

  @override
  bool updateShouldNotify(_ToastScope oldWidget) =>
      queue != oldWidget.queue ||
      hasVisibleToast != oldWidget.hasVisibleToast ||
      modeSource != oldWidget.modeSource;
}

class _HeroToastHostState extends State<HeroToastHost> {
  static const _overlayExitHold = Duration(milliseconds: 400);

  late final _ToastQueue _queue;
  bool _wrappedOverlayMounted = false;
  Timer? _wrappedOverlayExit;

  @override
  void initState() {
    super.initState();
    _queue = _ToastQueue(
      () => setState(_updateWrappedOverlay),
      widget.maxVisible,
      widget._capacity,
      widget.stacked,
      widget.defaultProps,
    );
  }

  @override
  void didUpdateWidget(HeroToastHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _queue
      .._maxVisible = widget.maxVisible
      .._capacity = widget._capacity
      .._stacked = widget.stacked
      .._defaultProps = widget.defaultProps;
    for (final entry in _queue._reconcile(
      enforceCapacity: !widget.stacked || widget.maxToasts == null,
    )) {
      if (entry.onHide case final onHide?) scheduleMicrotask(onHide);
    }
    _updateWrappedOverlay();
  }

  void _updateWrappedOverlay() {
    final usesWrapper = widget.contentWrapper != null;
    final hasToasts = _queue._entries.isNotEmpty;
    if (usesWrapper && !hasToasts && _wrappedOverlayMounted) {
      _wrappedOverlayExit ??= Timer(_overlayExitHold, () {
        _wrappedOverlayExit = null;
        setState(() => _wrappedOverlayMounted = false);
      });
      return;
    }
    _wrappedOverlayExit?.cancel();
    _wrappedOverlayExit = null;
    _wrappedOverlayMounted = usesWrapper && hasToasts;
  }

  @override
  void dispose() {
    _wrappedOverlayExit?.cancel();
    _queue
      .._notify = null
      .._clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final toasts = _queue.displayed.toList();
    HeroToastPlacement edge(_ToastEntry entry) =>
        entry.placement ?? widget.placement;
    final ordered = widget.stacked ? toasts.reversed.take(1) : toasts;
    final firstAction = ordered
        .where((entry) => entry.onAction != null)
        .firstOrNull;
    final firstDismissible = ordered
        .where((entry) => entry.showCloseButton)
        .firstOrNull;
    final contentWrapper = widget.contentWrapper;
    final keyboardInset = contentWrapper == null
        ? MediaQuery.viewInsetsOf(context).bottom
        : 0.0;
    final platform = Theme.of(context).platform;
    final insets = widget.insets;
    final minimum = widget.stacked ? 0.0 : 12.0;
    final ios = platform == TargetPlatform.iOS;
    final toastMargin = widget.stacked
        ? EdgeInsets.fromLTRB(
            insets.left == null ? 12 : 0,
            insets.top == null && !ios ? 12 : 0,
            insets.right == null ? 12 : 0,
            insets.bottom == null ? (ios ? 6 : 12) : 0,
          )
        : EdgeInsets.zero;
    Widget layoutLane(HeroToastPlacement placement, Widget content) => Align(
      alignment: placement == HeroToastPlacement.bottom
          ? Alignment.bottomCenter
          : Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: widget.stacked ? double.infinity : 440,
        ),
        child: SingleChildScrollView(
          primary: false,
          hitTestBehavior: HitTestBehavior.deferToChild,
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            child: content,
          ),
        ),
      ),
    );
    Widget card(_ToastEntry entry, [ValueChanged<bool>? onDragChanged]) =>
        _toastCard(
          entry,
          edge(entry),
          firstAction,
          firstDismissible,
          onDragChanged,
        );
    final layer = widget.stacked
        ? _ToastStack(
            entries: toasts,
            fadingEntry: _queue.fadingStackEntry,
            revision: _queue._revision,
            maxVisible: widget.maxVisible,
            placementOf: edge,
            layoutLane: layoutLane,
            reduceMotion: MediaQuery.disableAnimationsOf(context),
            buildCard: card,
          )
        : Stack(
            children: [
              for (final placement in HeroToastPlacement.values)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: toasts.isEmpty,
                    child: layoutLane(
                      placement,
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: [
                          for (final entry in toasts)
                            if (edge(entry) == placement) card(entry),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
    return _ToastScope(
      queue: _queue,
      hasVisibleToast: toasts.isNotEmpty,
      modeSource: heroThemeSettingsOf(context).modeSource,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          if (firstAction != null)
            const SingleActivator(
              LogicalKeyboardKey.f8,
              alt: true,
              shift: true,
              includeRepeats: false,
            ): () =>
                _queue.activate(firstAction),
          if (firstDismissible != null)
            const SingleActivator(
              LogicalKeyboardKey.f9,
              alt: true,
              shift: true,
              includeRepeats: false,
            ): () =>
                _queue.dismiss(firstDismissible.id),
        },
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            // Preserve separate semantics subtrees, including while the last
            // toast is dismissed. On Web, reparenting a route's semantics can
            // detach its active text editing element and blur the editor.
            Semantics(
              container: true,
              explicitChildNodes: true,
              child: widget.child,
            ),
            if (contentWrapper == null || _wrappedOverlayMounted)
              Positioned.fill(
                child: SafeArea(
                  left: insets.left == null,
                  top: insets.top == null,
                  right: insets.right == null,
                  bottom: insets.bottom == null,
                  minimum: EdgeInsets.fromLTRB(
                    insets.left ?? minimum,
                    insets.top ?? minimum,
                    insets.right ?? minimum,
                    insets.bottom ?? minimum,
                  ),
                  child: Padding(
                    padding: toastMargin.add(
                      EdgeInsets.only(bottom: keyboardInset),
                    ),
                    child: contentWrapper == null
                        ? layer
                        : Builder(
                            builder: (context) =>
                                contentWrapper(context, layer),
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _toastCard(
    _ToastEntry entry,
    HeroToastPlacement placement,
    _ToastEntry? firstAction,
    _ToastEntry? firstDismissible,
    ValueChanged<bool>? onDragChanged,
  ) => HeroTheme(
    key: ValueKey(entry.id),
    mode: entry.theme.mode,
    light: entry.theme.light,
    dark: entry.theme.dark,
    appearance: entry.theme.appearance,
    child: Directionality(
      textDirection: entry.textDirection,
      child: _ToastCard(
        entry: entry,
        swipePlacement: widget.stacked ? placement : null,
        onDragChanged: onDragChanged,
        activate: () => _queue.activate(entry),
        dismiss: () => _queue.dismiss(entry.id),
        keyboardHint: [
          if (identical(entry, firstAction))
            'Alt+Shift+F8: ${entry.actionLabel}',
          if (identical(entry, firstDismissible))
            'Alt+Shift+F9: ${entry.dismissLabel}',
        ].join('. '),
      ),
    ),
  );
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({
    required this.entry,
    required this.swipePlacement,
    required this.activate,
    required this.dismiss,
    required this.keyboardHint,
    this.onDragChanged,
  });
  final _ToastEntry entry;
  final HeroToastPlacement? swipePlacement;
  final VoidCallback activate;
  final VoidCallback dismiss;
  final String keyboardHint;
  final ValueChanged<bool>? onDragChanged;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> {
  double _drag = 0;

  void _hold(_ToastHold reason, bool holding) {
    final entry = widget.entry;
    if (holding) {
      entry.holds.add(reason);
      entry.pauseTimeout();
    } else {
      entry.holds.remove(reason);
      entry.resumeTimeout(widget.dismiss);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final customContent = entry.contentBuilder;
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final vertical = widget.swipePlacement != null;
    final rounded = BorderRadius.circular(tokens.surfaceRadius);
    void start(DragStartDetails _) => _hold(_ToastHold.drag, true);
    void update(DragUpdateDetails details) =>
        setState(() => _drag += details.delta.dx);
    void reset() {
      setState(() => _drag = 0);
      _hold(_ToastHold.drag, false);
    }

    void end(DragEndDetails _) {
      if (_drag.abs() >= 64) {
        widget.dismiss();
      } else {
        reset();
      }
    }

    final (icon, iconColor) = switch (entry.variant) {
      HeroToastVariant.neutral => (null, tokens.foreground),
      HeroToastVariant.accent => (Icons.info_outline, tokens.accent),
      HeroToastVariant.success => (
        Icons.check_circle_outline,
        dark ? const Color(0xff74df94) : const Color(0xff087b36),
      ),
      HeroToastVariant.warning => (
        Icons.warning_amber_rounded,
        dark ? const Color(0xffffce63) : const Color(0xff805600),
      ),
      HeroToastVariant.danger => (Icons.error_outline, tokens.danger),
    };
    final titleColor = !vertical
        ? tokens.foreground
        : switch (entry.variant) {
            HeroToastVariant.neutral => tokens.foreground,
            HeroToastVariant.accent => tokens.accentSoftForeground,
            HeroToastVariant.success => tokens.successSoftForeground,
            HeroToastVariant.warning => tokens.warningSoftForeground,
            HeroToastVariant.danger => tokens.dangerSoftForeground,
          };
    final leading =
        entry.leading ??
        (!vertical && icon != null
            ? Icon(icon, color: iconColor, size: 20)
            : null);
    final actionLabel = entry.actionLabel;
    final (actionFill, actionFillForeground) = switch (entry.variant) {
      HeroToastVariant.success when vertical => (
        tokens.success,
        tokens.successForeground,
      ),
      HeroToastVariant.warning when vertical => (
        tokens.warning,
        tokens.warningForeground,
      ),
      _ => (null, null),
    };
    final action = actionLabel == null
        ? null
        : HeroButton(
            size: HeroSize.small,
            variant: vertical
                ? switch (entry.variant) {
                    HeroToastVariant.accent => HeroButtonVariant.primary,
                    HeroToastVariant.danger => HeroButtonVariant.danger,
                    _ => HeroButtonVariant.tertiary,
                  }
                : HeroButtonVariant.secondary,
            backgroundDecoration: actionFill == null
                ? null
                : BoxDecoration(color: actionFill),
            pressColor: actionFill == null
                ? null
                : Color.lerp(actionFill, actionFillForeground, .1),
            onPressed: entry.onAction == null ? null : widget.activate,
            child: Text(
              actionLabel,
              style: vertical ? TextStyle(fontFamily: entry.fontFamily) : null,
            ),
          );
    final automaticBackground = identical(
      entry.background,
      defaultHeroThemeBackground,
    );
    final background = automaticBackground ? null : entry.background;
    final card = customContent != null
        ? Material(
            type: MaterialType.transparency,
            child: Builder(
              builder: (context) => customContent(context, widget.dismiss),
            ),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: rounded,
              boxShadow: vertical && !dark ? heroOverlayShadows : null,
            ),
            child: Material(
              elevation: vertical ? 0 : 5,
              color:
                  automaticBackground &&
                      entry.theme.appearance == HeroThemeAppearance.glass
                  ? entry.theme.coverColor(tokens)
                  : tokens.overlay,
              borderRadius: rounded,
              clipBehavior: background == null ? Clip.none : Clip.antiAlias,
              child: heroBackgroundBehind(
                background,
                Padding(
                  padding: EdgeInsets.all(vertical ? 16 : 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (leading != null)
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: vertical ? 12 : 8,
                            top: 2,
                          ),
                          child: ExcludeSemantics(child: leading),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              container: true,
                              liveRegion: true,
                              hint: widget.keyboardHint.isEmpty
                                  ? null
                                  : widget.keyboardHint,
                              label: entry.description == null
                                  ? entry.title
                                  : '${entry.title}\n${entry.description}',
                              excludeSemantics: true,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.title,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontFamily: vertical
                                          ? entry.fontFamily
                                          : null,
                                      height: vertical ? 1.5 : null,
                                      letterSpacing: vertical ? 0 : null,
                                      fontWeight: vertical
                                          ? (Theme.of(context).platform ==
                                                    TargetPlatform.android
                                                ? FontWeight.w400
                                                : FontWeight.w500)
                                          : FontWeight.w600,
                                      color: titleColor,
                                    ),
                                  ),
                                  if (entry.description case final description?)
                                    vertical
                                        ? AndroidParagraphText(
                                            description,
                                            style: TextStyle(
                                              fontFamily: entry.fontFamily,
                                              color: tokens.muted,
                                              fontSize: 14,
                                              height: 20 / 14,
                                              fontWeight: FontWeight.w400,
                                              letterSpacing: 0,
                                            ),
                                          )
                                        : Text(
                                            description,
                                            style: TextStyle(
                                              color: tokens.muted,
                                            ),
                                          ),
                                ],
                              ),
                            ),
                            if (!vertical && action != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: action,
                              ),
                          ],
                        ),
                      ),
                      if (vertical && action != null)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 12),
                          child: action,
                        ),
                      if (entry.showCloseButton)
                        HeroPressableFeedback(
                          semanticLabel: entry.dismissLabel,
                          onPressed: widget.dismiss,
                          style: const ButtonStyle(
                            minimumSize: WidgetStatePropertyAll(
                              Size.square(44),
                            ),
                            padding: WidgetStatePropertyAll(EdgeInsets.zero),
                          ),
                          child: const Icon(Icons.close, size: 16),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
    Widget interactiveCard = card;
    if (entry.swipeable) {
      if (widget.swipePlacement case final placement?) {
        interactiveCard = _StackedToastSwipe(
          placement: placement,
          motion: entry.stackMotion,
          enabled:
              entry.stackMotion.enabled &&
              !MediaQuery.disableAnimationsOf(context),
          onHold: (holding) => _hold(_ToastHold.drag, holding),
          onDragChanged: widget.onDragChanged,
          onDismiss: (delay) => entry.dismissAfterSwipe(delay, widget.dismiss),
          child: card,
        );
      } else {
        interactiveCard = GestureDetector(
          supportedDevices: const {
            PointerDeviceKind.touch,
            PointerDeviceKind.stylus,
            PointerDeviceKind.invertedStylus,
          },
          excludeFromSemantics: true,
          onHorizontalDragStart: start,
          onHorizontalDragUpdate: update,
          onHorizontalDragCancel: reset,
          onHorizontalDragEnd: end,
          child: Transform.translate(
            offset: Offset(_drag, 0),
            transformHitTests: false,
            child: card,
          ),
        );
      }
    }
    return MouseRegion(
      opaque: false,
      onEnter: (_) => _hold(_ToastHold.hover, true),
      onExit: (_) => _hold(_ToastHold.hover, false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) => _hold(_ToastHold.focus, focused),
        child: vertical
            ? interactiveCard
            : Listener(
                onPointerDown: (_) => _hold(_ToastHold.pointer, true),
                onPointerUp: (_) => _hold(_ToastHold.pointer, false),
                onPointerCancel: (_) => _hold(_ToastHold.pointer, false),
                child: interactiveCard,
              ),
      ),
    );
  }
}
