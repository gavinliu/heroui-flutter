import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HeroAndroidSelectionHandles extends MaterialTextSelectionControls
    with TextSelectionHandleControls {
  HeroAndroidSelectionHandles(this.focusNode);

  final FocusNode focusNode;
  static const _size = Size(44, 24);

  @override
  Size getHandleSize(double textLineHeight) => _size;

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) =>
      switch (type) {
        TextSelectionHandleType.collapsed => const Offset(22, 0),
        TextSelectionHandleType.left => const Offset(33, 0),
        TextSelectionHandleType.right => const Offset(11, 0),
      };

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textHeight, [
    VoidCallback? onTap,
  ]) {
    final color =
        TextSelectionTheme.of(context).selectionHandleColor ??
        Theme.of(context).colorScheme.primary;
    return _AndroidSelectionHandle(
      focusNode: focusNode,
      type: type,
      onTap: onTap,
      child: CustomPaint(
        size: _size,
        painter: _AndroidHandlePainter(type, color),
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HeroAndroidSelectionHandles &&
      identical(other.focusNode, focusNode);

  @override
  int get hashCode => identityHashCode(focusNode);
}

class _AndroidSelectionHandle extends StatefulWidget {
  const _AndroidSelectionHandle({
    required this.focusNode,
    required this.type,
    required this.onTap,
    required this.child,
  });

  final FocusNode focusNode;
  final TextSelectionHandleType type;
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<_AndroidSelectionHandle> createState() =>
      _AndroidSelectionHandleState();
}

class _AndroidSelectionHandleState extends State<_AndroidSelectionHandle> {
  EditableTextState? _dragEditor;
  Offset _start = Offset.zero;
  Offset _anchor = Offset.zero;
  Duration _pointerDown = Duration.zero;
  Duration? _pointerUp;
  bool _restoreToolbar = false;
  final _history = <({int offset, Duration time})>[];

  int _handleOffset(TextSelection selection) =>
      widget.type == TextSelectionHandleType.left
      ? selection.start
      : selection.end;

  void _startDrag(DragStartDetails details) {
    final editor = widget.focusNode.context
        ?.findAncestorStateOfType<EditableTextState>();
    if (editor == null || !editor.renderEditable.attached) return;
    final selection = editor.textEditingValue.selection;
    if (!selection.isValid) return;

    final offset = _handleOffset(selection);
    final renderEditable = editor.renderEditable;
    final endpoints = renderEditable.getEndpointsForSelection(selection);
    final endpoint = widget.type == TextSelectionHandleType.left
        ? endpoints.first
        : endpoints.last;
    _dragEditor = editor;
    _start = details.globalPosition;
    _anchor = renderEditable.localToGlobal(
      endpoint.point.translate(0, -renderEditable.preferredLineHeight / 2),
    );
    _restoreToolbar = _HeroAndroidTextMenuState.isShowingFor(editor);
    if (_restoreToolbar) editor.hideToolbar(false);
    _history
      ..clear()
      ..add((offset: offset, time: _pointerDown));
  }

  void _updateDrag(DragUpdateDetails details) {
    final editor = _dragEditor;
    if (editor == null || !editor.mounted || !editor.renderEditable.attached) {
      return;
    }
    // OTP has one line. Keep the horizontal distance between the finger and
    // the caret when the press lands on the body of a selection handle.
    final target = _anchor.translate(details.globalPosition.dx - _start.dx, 0);
    final position = editor.renderEditable.getPositionForPoint(target);
    final offset = _moveHandle(editor, position.offset);
    if (offset != null) {
      if (_history.length == 5) _history.removeAt(0);
      _history.add((
        offset: offset,
        time: details.sourceTimeStamp ?? _pointerDown,
      ));
    }
    editor.showMagnifier(Offset(details.globalPosition.dx, _anchor.dy));
  }

  int? _moveHandle(EditableTextState editor, int offset) {
    final value = editor.textEditingValue;
    final selection = value.selection;
    if (!selection.isValid ||
        selection.end > value.text.length ||
        selection.isCollapsed !=
            (widget.type == TextSelectionHandleType.collapsed)) {
      return null;
    }
    final TextSelection next;
    if (widget.type == TextSelectionHandleType.collapsed) {
      next = TextSelection.collapsed(offset: offset);
    } else {
      var start = selection.start;
      var end = selection.end;
      if (widget.type == TextSelectionHandleType.left) {
        final lastCharacter = value.text.substring(0, end).characters.last;
        start = math.min(offset, end - lastCharacter.length);
      } else {
        final firstCharacter = value.text.substring(start).characters.first;
        end = math.max(offset, start + firstCharacter.length);
      }
      final forward = selection.baseOffset <= selection.extentOffset;
      next = selection.copyWith(
        baseOffset: forward ? start : end,
        extentOffset: forward ? end : start,
      );
    }
    if (next == selection) return null;
    editor.userUpdateTextEditingValue(
      value.copyWith(selection: next),
      SelectionChangedCause.drag,
    );
    return _handleOffset(next);
  }

  void _endDrag(DragEndDetails details) {
    final editor = _dragEditor;
    final up = _pointerUp;
    if (editor != null && editor.mounted && up != null && _history.length > 1) {
      // Android keeps the last stable offset if the handle slips just as the
      // user lifts their finger.
      final latest = _history.last;
      if (up - latest.time < const Duration(milliseconds: 150)) {
        for (final change in _history.reversed.skip(1)) {
          final age = up - change.time;
          if (age < const Duration(milliseconds: 150)) continue;
          if (age > const Duration(milliseconds: 350)) {
            _moveHandle(editor, change.offset);
          }
          break;
        }
      }
    }
    _finishDrag();
  }

  void _finishDrag() {
    final editor = _dragEditor;
    _dragEditor = null;
    _history.clear();
    if (editor == null || !editor.mounted) return;
    editor.hideMagnifier();
    if (_restoreToolbar && editor.widget.focusNode.hasFocus) {
      editor.showToolbar();
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) {
      _pointerDown = event.timeStamp;
      _pointerUp = null;
    },
    onPointerUp: (event) => _pointerUp = event.timeStamp,
    child: RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: {
        // The framework's selection overlay uses the generic 36 dp pan slop.
        // Android handles follow the finger before that threshold.
        PanGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
              () => PanGestureRecognizer(
                debugOwner: this,
                supportedDevices: const {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.stylus,
                  PointerDeviceKind.unknown,
                },
              ),
              (recognizer) => recognizer
                ..gestureSettings = const DeviceGestureSettings(touchSlop: 1.5)
                ..dragStartBehavior = DragStartBehavior.down
                ..onStart = _startDrag
                ..onUpdate = _updateDrag
                ..onEnd = _endDrag
                ..onCancel = _finishDrag,
            ),
      },
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.translucent,
        child: widget.child,
      ),
    ),
  );
}

class _AndroidHandlePainter extends CustomPainter {
  const _AndroidHandlePainter(this.type, this.color);

  final TextSelectionHandleType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    if (type == TextSelectionHandleType.collapsed) {
      const quarterTurn = math.pi / 4;
      canvas.drawPath(
        Path()
          ..moveTo(22, 0)
          ..arcTo(
            const Rect.fromLTRB(12, 4, 32, 24),
            -quarterTurn,
            6 * quarterTurn,
            false,
          )
          ..close(),
        paint,
      );
    } else {
      final x = type == TextSelectionHandleType.left ? 22.0 : 11.0;
      canvas.drawCircle(const Offset(22, 11), 11, paint);
      canvas.drawRect(Rect.fromLTWH(x, 0, 11, 11), paint);
    }
  }

  @override
  bool shouldRepaint(_AndroidHandlePainter oldDelegate) =>
      type != oldDelegate.type || color != oldDelegate.color;
}

/// Hosts Flutter's editing actions in Android's floating action mode.
class HeroAndroidTextMenu extends StatefulWidget {
  const HeroAndroidTextMenu({super.key, required this.editor});

  final EditableTextState editor;

  @override
  State<HeroAndroidTextMenu> createState() => _HeroAndroidTextMenuState();
}

typedef _MenuItem = ({String id, String type, String label});

class _HeroAndroidTextMenuState extends State<HeroAndroidTextMenu> {
  static const _channel = MethodChannel('dev.heroui/android_text_menu');
  static _HeroAndroidTextMenuState? _active;
  static int _nextId = 0;

  static bool isShowingFor(EditableTextState editor) =>
      identical(_active?._editor, editor);

  final _id = _nextId++;
  late final _editor = widget.editor;
  late final _controller = _editor.widget.controller;
  bool _pendingFrame = false;
  bool _fallback = false;
  Rect? _bounds;
  bool? _canAutofill;
  List<_MenuItem> _items = const [];
  final _callbacks = <String, VoidCallback>{};

  @override
  void initState() {
    super.initState();
    _active = this;
    _channel.setMethodCallHandler(_handlePlatformCall);
    _controller.addListener(_scheduleUpdate);
    _editor.clipboardStatus.addListener(_scheduleUpdate);
    _scheduleUpdate();
  }

  @override
  void didUpdateWidget(HeroAndroidTextMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleUpdate();
  }

  static Future<void> _handlePlatformCall(MethodCall call) async {
    final menu = _active;
    if (menu == null || call.arguments['id'] != menu._id) return;
    switch (call.method) {
      case 'action':
        menu._callbacks[call.arguments['item']]?.call();
      case 'dismissed':
        menu._editor.hideToolbar(false);
    }
  }

  void _scheduleUpdate() {
    if (_pendingFrame || _fallback) return;
    _pendingFrame = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingFrame = false;
      if (mounted && _editor.mounted && _active == this) {
        unawaited(_update());
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _update() async {
    final selection = _editor.textEditingValue.selection;
    if (!selection.isValid) return;
    final glyphHeights = _editor.getGlyphHeights();
    final renderEditable = _editor.renderEditable;
    final rect = TextSelectionToolbarAnchors.getSelectionRect(
      renderEditable,
      glyphHeights.startGlyphHeight,
      glyphHeights.endGlyphHeight,
      renderEditable.getEndpointsForSelection(selection),
    );
    if (!rect.isFinite) return;
    final bounds = Rect.fromLTRB(
      rect.left,
      rect.top,
      rect.right,
      rect.bottom + (selection.isCollapsed ? 24 : 22),
    );
    final canAutofill =
        selection.isCollapsed &&
        (_editor.widget.autofillHints?.isNotEmpty ?? false);
    final items = <_MenuItem>[];
    _callbacks.clear();
    for (final button in _editor.contextMenuButtonItems) {
      final action = button.onPressed;
      if (action == null) continue;
      final type = button.type.name;
      final label = AdaptiveTextSelectionToolbar.getButtonLabel(
        context,
        button,
      );
      final id = '$type:$label:${items.length}';
      items.add((id: id, type: type, label: label));
      _callbacks[id] = action;
    }
    if (canAutofill) {
      _callbacks['autofill'] = () {
        _editor.hideToolbar(false);
        unawaited(
          SystemChannels.textInput.invokeMethod<void>(
            'TextInput.requestAutofill',
          ),
        );
      };
    }
    if (bounds == _bounds &&
        canAutofill == _canAutofill &&
        listEquals(items, _items)) {
      return;
    }
    _bounds = bounds;
    _canAutofill = canAutofill;
    _items = items;

    try {
      final shown = await _channel.invokeMethod<bool>('show', {
        'id': _id,
        'bounds': [bounds.left, bounds.top, bounds.right, bounds.bottom],
        'autofill': canAutofill,
        'items': [
          for (final item in items)
            {'id': item.id, 'type': item.type, 'label': item.label},
        ],
      });
      if (shown == true) return;
    } on MissingPluginException {
      // Use the Flutter toolbar when the Android host is unavailable.
    } on PlatformException {
      // The host may have detached between opening the menu and rendering it.
    }
    if (mounted && _active == this) setState(() => _fallback = true);
  }

  Future<void> _hide() async {
    try {
      await _channel.invokeMethod<void>('hide', {'id': _id});
    } on MissingPluginException {
      // The menu was rendered by Flutter.
    } on PlatformException {
      // No native menu remains when its host has detached.
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_scheduleUpdate);
    _editor.clipboardStatus.removeListener(_scheduleUpdate);
    if (_active == this) _active = null;
    if (_bounds != null) unawaited(_hide());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _fallback
      ? AdaptiveTextSelectionToolbar.editableText(editableTextState: _editor)
      : const SizedBox.shrink();
}
