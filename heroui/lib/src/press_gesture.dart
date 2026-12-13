import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

const heroPressRetentionOffset = EdgeInsets.fromLTRB(20, 20, 20, 30);

Rect heroPressRetentionRect(
  BuildContext context, {
  EdgeInsets insets = heroPressRetentionOffset,
}) {
  final box = context.findRenderObject()! as RenderBox;
  final bounds = MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
  return insets.inflateRect(bounds);
}

// Pressability excludes touches exactly on any edge of the retention area.
bool heroPressRegionContains(Rect region, Offset position) =>
    position.dx > region.left &&
    position.dx < region.right &&
    position.dy > region.top &&
    position.dy < region.bottom;

class HeroPressFeedbackHold {
  // Native Pressability holds its pressed state briefly even for short taps.
  static const _duration = Duration(milliseconds: 130);
  final _windows = <Timer, VoidCallback?>{};
  Timer? _currentWindow;

  void start({bool reentering = false}) {
    // A new responder cancels a pending press-out. Re-entry on the same
    // responder starts a fresh minimum duration without cancelling it.
    if (!reentering) cancel();
    late final Timer window;
    window = Timer(_duration, () {
      if (_currentWindow == window) _currentWindow = null;
      final release = _windows.remove(window);
      release?.call();
    });
    _currentWindow = window;
    _windows[window] = null;
  }

  void release(VoidCallback callback) {
    final window = _currentWindow;
    if (window == null) {
      callback();
    } else {
      _windows[window] = callback;
    }
  }

  void cancel() {
    for (final window in _windows.keys) {
      window.cancel();
    }
    _windows.clear();
    _currentWindow = null;
  }
}

class HeroPressGestureDetector extends StatelessWidget {
  const HeroPressGestureDetector({
    super.key,
    required this.onTap,
    this.onPressStart,
    this.onPressEnd,
    required this.child,
  });

  final VoidCallback? onTap, onPressEnd;
  final ValueChanged<bool>? onPressStart;
  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    gestures: {
      if (onTap != null)
        _PressTapRecognizer:
            GestureRecognizerFactoryWithHandlers<_PressTapRecognizer>(
              _PressTapRecognizer.new,
              (recognizer) => recognizer
                ..onTap = onTap
                ..onPressStart = onPressStart
                ..onPressEnd = onPressEnd
                ..pressRegion = () => heroPressRetentionRect(context),
            ),
    },
    child: child,
  );
}

class _PressTapRecognizer extends TapGestureRecognizer {
  _PressTapRecognizer()
    : super(
        preAcceptSlopTolerance: double.infinity,
        postAcceptSlopTolerance: double.infinity,
      );

  late Rect Function() pressRegion;
  ValueChanged<bool>? onPressStart;
  VoidCallback? onPressEnd;
  late Rect _region;
  bool _pressed = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    final firstPointer = state == GestureRecognizerState.ready;
    if (firstPointer) _region = pressRegion();
    super.addAllowedPointer(event);
    // Pressability shows feedback while the scroll view can still win the
    // gesture. Only the press-down notification bypasses Flutter's deadline.
    if (firstPointer && state == GestureRecognizerState.possible) {
      didExceedDeadline();
    }
  }

  @override
  void handleTapDown({required PointerDownEvent down}) => _setPressed(true);

  @override
  void handleTapMove({required PointerMoveEvent move}) {
    if (!move.synthesized) {
      _setPressed(
        heroPressRegionContains(_region, move.position),
        reentering: true,
      );
    }
  }

  @override
  void handleTapUp({
    required PointerDownEvent down,
    required PointerUpEvent up,
  }) {
    // A release uses the press state set by the last move.
    final activate = _pressed;
    _setPressed(false);
    if (activate) {
      super.handleTapUp(down: down, up: up);
    }
  }

  @override
  void handleTapCancel({
    required PointerDownEvent down,
    PointerCancelEvent? cancel,
    required String reason,
  }) => _setPressed(false);

  void _setPressed(bool value, {bool reentering = false}) {
    if (_pressed == value) return;
    _pressed = value;
    if (value) {
      onPressStart?.call(reentering);
    } else {
      onPressEnd?.call();
    }
  }
}
