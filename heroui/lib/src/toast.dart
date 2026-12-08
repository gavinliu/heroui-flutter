import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'button.dart';
import 'pressable_feedback.dart';
import 'theme.dart';

/// Intent of a toast notification.
enum HeroToastVariant { neutral, accent, success, warning, danger }

/// Edge occupied by the toast stack.
enum HeroToastPlacement { top, bottom }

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
/// While focus is in this host, Alt+Shift+N runs the first visible toast
/// action and Alt+Shift+X dismisses the first visible closable toast. The
/// commands also work from a focused dialog or sheet without leaving its focus
/// scope or changing Tab order.
class HeroToastHost extends StatefulWidget {
  const HeroToastHost({
    super.key,
    required this.child,
    this.maxVisible = 3,
    this.maxQueued = 24,
    this.placement = HeroToastPlacement.top,
  }) : assert(maxVisible > 0),
       assert(maxQueued >= 0);

  final Widget child;

  /// Maximum number of simultaneous notifications.
  final int maxVisible;

  /// Additional notifications retained in FIFO order. On overflow the oldest
  /// waiting notification is dropped without displacing any displayed toast.
  final int maxQueued;

  final HeroToastPlacement placement;

  static HeroToastController of(BuildContext context) {
    final result = maybeOf(context);
    if (result != null) return result;
    throw FlutterError(
      'No HeroToastHost found. Wrap the root Navigator with HeroToastHost.',
    );
  }

  static HeroToastController? maybeOf(BuildContext context) {
    final queue = context
        .dependOnInheritedWidgetOfExactType<_ToastScope>()
        ?.queue;
    if (queue == null) return null;
    return HeroToastController._(
      queue,
      HeroTheme.of(context),
      HeroTheme.brightnessOf(context),
    );
  }

  @override
  State<HeroToastHost> createState() => _HeroToastHostState();
}

/// Shows and dismisses notifications for a single [HeroToastHost].
///
/// Obtain a handle with [HeroToastHost.of] from the caller's themed subtree.
/// The handle snapshots its HeroUI tokens and brightness for new messages;
/// the notifications and their queue remain owned by the shared host.
class HeroToastController {
  HeroToastController._(this._queue, this._tokens, this._brightness);

  final _ToastQueue _queue;
  final HeroTokens _tokens;
  final Brightness _brightness;

  /// Enqueues a message and returns its ID. A null [duration] is persistent.
  ///
  /// The timeout starts when the toast is shown, not while it is waiting.
  /// Interacting with a displayed toast pauses its remaining time. If
  /// [onAction] and [actionLabel] are supplied, activating the action dismisses
  /// that toast before invoking the callback.
  int show(
    String title, {
    String? description,
    HeroToastVariant variant = HeroToastVariant.neutral,
    Duration? duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
    bool showCloseButton = true,
    String dismissLabel = 'Dismiss notification',
  }) {
    assert(duration == null || !duration.isNegative);
    assert((actionLabel == null) == (onAction == null));
    return _queue.show(
      (id) => _ToastEntry(
        id,
        title,
        description,
        variant,
        duration,
        actionLabel,
        onAction,
        showCloseButton,
        dismissLabel,
        _tokens,
        _brightness,
      ),
    );
  }

  /// Dismisses a displayed or queued notification. Unknown IDs are ignored.
  void dismiss(int id) => _queue.dismiss(id);

  /// Dismisses all displayed and waiting notifications for this host.
  void dismissAll() => _queue.dismissAll();
}

class _ToastQueue {
  _ToastQueue(this._notify, this._maxVisible, this._maxQueued);

  VoidCallback? _notify;
  int _maxVisible;
  int _maxQueued;
  int _nextId = 0;
  final List<_ToastEntry> _entries = <_ToastEntry>[];

  int show(_ToastEntry Function(int) create) {
    final notify = _notify;
    if (notify == null) {
      throw StateError('The HeroToastHost is no longer mounted.');
    }
    final entry = create(++_nextId);
    _entries.add(entry);
    _reconcile();
    notify();
    return entry.id;
  }

  void activate(_ToastEntry entry) {
    if (!entry.visible || entry.onAction == null) return;
    dismiss(entry.id);
    entry.onAction!.call();
  }

  void dismiss(int id) {
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index == -1) return;
    _entries.removeAt(index).hide();
    _reconcile();
    _notify?.call();
  }

  /// Dismisses all displayed and waiting notifications.
  void dismissAll() {
    if (_entries.isEmpty) return;
    _clear();
    _notify?.call();
  }

  void _clear() {
    for (final entry in _entries) {
      entry.hide();
    }
    _entries.clear();
  }

  void _reconcile() {
    while (_entries.length > _maxVisible + _maxQueued) {
      _entries.removeAt(_maxVisible).hide();
    }
    for (final (index, entry) in _entries.indexed) {
      entry.visible = index < _maxVisible;
      if (entry.visible) {
        entry.resumeTimeout(() => dismiss(entry.id));
      } else {
        entry.pauseTimeout();
        entry.holds.clear();
      }
    }
  }
}

enum _ToastHold { hover, focus, drag, pointer }

class _ToastEntry {
  _ToastEntry(
    this.id,
    this.title,
    this.description,
    this.variant,
    this.remaining,
    this.actionLabel,
    this.onAction,
    this.showCloseButton,
    this.dismissLabel,
    this.tokens,
    this.brightness,
  );

  final int id;
  final String title;
  final String? description;
  final HeroToastVariant variant;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showCloseButton;
  final String dismissLabel;
  final HeroTokens tokens;
  final Brightness brightness;
  final Set<_ToastHold> holds = {};
  Duration? remaining;
  bool visible = false;
  Timer? _timer;
  final Stopwatch _elapsed = Stopwatch();

  void resumeTimeout(VoidCallback onTimeout) {
    final delay = remaining;
    if (!visible || delay == null || holds.isNotEmpty || _timer != null) return;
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

  void hide() {
    visible = false;
    cancelTimeout();
  }

  void cancelTimeout() {
    _timer?.cancel();
    _timer = null;
    _elapsed.stop();
  }
}

class _ToastScope extends InheritedWidget {
  const _ToastScope({required this.queue, required super.child});
  final _ToastQueue queue;

  @override
  bool updateShouldNotify(_ToastScope oldWidget) => queue != oldWidget.queue;
}

class _HeroToastHostState extends State<HeroToastHost> {
  late final _ToastQueue _queue;

  @override
  void initState() {
    super.initState();
    _queue = _ToastQueue(
      () => setState(() {}),
      widget.maxVisible,
      widget.maxQueued,
    );
  }

  @override
  void didUpdateWidget(HeroToastHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _queue
      .._maxVisible = widget.maxVisible
      .._maxQueued = widget.maxQueued
      .._reconcile();
  }

  @override
  void dispose() {
    _queue
      .._notify = null
      .._clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final toasts = _queue._entries.take(widget.maxVisible);
    final firstAction = toasts
        .where((entry) => entry.onAction != null)
        .firstOrNull;
    final firstDismissible = toasts
        .where((entry) => entry.showCloseButton)
        .firstOrNull;
    final bottom = widget.placement == HeroToastPlacement.bottom;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return _ToastScope(
      queue: _queue,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          if (firstAction != null)
            const SingleActivator(
              LogicalKeyboardKey.keyN,
              alt: true,
              shift: true,
              includeRepeats: false,
            ): () =>
                _queue.activate(firstAction),
          if (firstDismissible != null)
            const SingleActivator(
              LogicalKeyboardKey.keyX,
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
            Positioned.fill(
              child: IgnorePointer(
                ignoring: toasts.isEmpty,
                child: SafeArea(
                  minimum: const EdgeInsets.all(12),
                  child: Padding(
                    padding: EdgeInsets.only(bottom: keyboardInset),
                    child: Align(
                      alignment: bottom
                          ? Alignment.bottomCenter
                          : Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: SingleChildScrollView(
                          primary: false,
                          hitTestBehavior: HitTestBehavior.deferToChild,
                          child: Semantics(
                            container: true,
                            explicitChildNodes: true,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final entry in toasts)
                                  Padding(
                                    key: ValueKey(entry.id),
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: HeroTheme(
                                      mode: entry.brightness == Brightness.dark
                                          ? ThemeMode.dark
                                          : ThemeMode.light,
                                      light: entry.tokens,
                                      dark: entry.tokens,
                                      child: _ToastCard(
                                        entry: entry,
                                        activate: () => _queue.activate(entry),
                                        dismiss: () => _queue.dismiss(entry.id),
                                        keyboardHint: [
                                          if (identical(entry, firstAction))
                                            'Alt+Shift+N: ${entry.actionLabel}',
                                          if (identical(
                                            entry,
                                            firstDismissible,
                                          ))
                                            'Alt+Shift+X: ${entry.dismissLabel}',
                                        ].join('. '),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({
    required this.entry,
    required this.activate,
    required this.dismiss,
    required this.keyboardHint,
  });
  final _ToastEntry entry;
  final VoidCallback activate;
  final VoidCallback dismiss;
  final String keyboardHint;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> {
  double _dragX = 0;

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
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final (icon, intentColor) = switch (entry.variant) {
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
    return MouseRegion(
      opaque: false,
      onEnter: (_) => _hold(_ToastHold.hover, true),
      onExit: (_) => _hold(_ToastHold.hover, false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) => _hold(_ToastHold.focus, focused),
        child: Listener(
          onPointerDown: (_) => _hold(_ToastHold.pointer, true),
          onPointerUp: (_) => _hold(_ToastHold.pointer, false),
          onPointerCancel: (_) => _hold(_ToastHold.pointer, false),
          child: GestureDetector(
            supportedDevices: const {
              PointerDeviceKind.touch,
              PointerDeviceKind.stylus,
              PointerDeviceKind.invertedStylus,
            },
            excludeFromSemantics: true,
            onHorizontalDragStart: (_) => _hold(_ToastHold.drag, true),
            onHorizontalDragUpdate: (details) =>
                setState(() => _dragX += details.delta.dx),
            onHorizontalDragCancel: () {
              setState(() => _dragX = 0);
              _hold(_ToastHold.drag, false);
            },
            onHorizontalDragEnd: (_) {
              if (_dragX.abs() >= 64) {
                widget.dismiss();
              } else {
                setState(() => _dragX = 0);
                _hold(_ToastHold.drag, false);
              }
            },
            child: Transform.translate(
              offset: Offset(_dragX, 0),
              transformHitTests: false,
              child: Material(
                elevation: 5,
                color: tokens.overlay,
                borderRadius: BorderRadius.circular(tokens.surfaceRadius),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (icon != null)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: 8,
                            top: 2,
                          ),
                          child: Icon(icon, color: intentColor, size: 20),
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
                                      fontWeight: FontWeight.w600,
                                      color: tokens.foreground,
                                    ),
                                  ),
                                  if (entry.description case final description?)
                                    Text(
                                      description,
                                      style: TextStyle(color: tokens.muted),
                                    ),
                                ],
                              ),
                            ),
                            if (entry.actionLabel case final label?)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: HeroButton(
                                  size: HeroSize.small,
                                  variant: HeroButtonVariant.secondary,
                                  onPressed: entry.onAction == null
                                      ? null
                                      : widget.activate,
                                  child: Text(label),
                                ),
                              ),
                          ],
                        ),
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
          ),
        ),
      ),
    );
  }
}
