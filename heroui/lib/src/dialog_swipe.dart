part of 'dialog.dart';

/// Preserves horizontal gestures in a scrollable region of a dialog.
/// Vertical drags can still reach the dialog when the region leaves them
/// unhandled.
class HeroDialogScrollRegion extends StatelessWidget {
  const HeroDialogScrollRegion({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final swipe = context.findAncestorStateOfType<_DialogSwipeState>();
    return swipe == null
        ? child
        : Listener(onPointerDown: swipe._startInScrollRegion, child: child);
  }
}

class _DialogSwipe extends StatefulWidget {
  const _DialogSwipe({required this.route, required this.child});

  final _HeroDialogRoute<dynamic> route;
  final Widget child;

  @override
  State<_DialogSwipe> createState() => _DialogSwipeState();
}

class _DialogSwipeState extends State<_DialogSwipe>
    with SingleTickerProviderStateMixin {
  static const _touchSlop = 10.0;
  // Flutter's pan threshold is twice the configured touch slop.
  static const _panSettings = DeviceGestureSettings(touchSlop: _touchSlop / 2);
  static const _childSettings = DeviceGestureSettings(touchSlop: _touchSlop);
  static const _spring = SpringDescription(
    mass: 4,
    damping: 120,
    stiffness: 900,
  );
  late final AnimationController _progress =
      AnimationController.unbounded(vsync: this)..addListener(() {
        widget.route._dragProgress.value = _progress.value.clamp(0.0, 1.0);
      });
  double _top = 1;
  double _remainingHeight = 1;
  double _screenHeight = 1;
  Offset _touchOrigin = Offset.zero;
  double _dragOffset = 0;
  double? _reboundStart;
  double _reboundTranslation = 0;
  double? _dismissStart;
  Timer? _dismissTimer;
  final _scrollPointers = <int>{};

  void _startInScrollRegion(PointerDownEvent event) {
    // The child receives the down event before the panel's recognizers.
    _scrollPointers.add(event.pointer);
    scheduleMicrotask(() => _scrollPointers.remove(event.pointer));
  }

  void _configureDrag(DragGestureRecognizer gesture) {
    final verticalOnly = gesture is VerticalDragGestureRecognizer;
    gesture.gestureSettings = verticalOnly ? _childSettings : _panSettings;
    gesture.onlyAcceptDragOnThreshold = true;
    gesture.onDown = (details) => _touchOrigin = details.globalPosition;
    gesture.onStart = (details) => _start(details, verticalOnly: verticalOnly);
    gesture.onUpdate = (details) => _move(details.delta.dy);
    gesture.onEnd = (_) => _release();
    gesture.onCancel = () => _release(canceled: true);
  }

  void _start(DragStartDetails details, {required bool verticalOnly}) {
    if (_dismissStart != null) return;
    final box = context.findRenderObject()! as RenderBox;
    _screenHeight = MediaQuery.sizeOf(context).height;
    _top = box.localToGlobal(Offset.zero).dy.clamp(1.0, _screenHeight);
    _remainingHeight = (_screenHeight - _top).clamp(1.0, _screenHeight);
    // Each pan measures translation from its own activation point.
    _dragOffset = 0;
    if (details.kind == ui.PointerDeviceKind.touch &&
        Theme.of(context).platform == TargetPlatform.iOS) {
      // The iOS dialog pan retains the portion of the first move past slop.
      final offset = details.globalPosition - _touchOrigin;
      final distance = verticalOnly ? offset.dy.abs() : offset.distance;
      if (distance > _touchSlop) {
        _move(offset.dy * (1 - _touchSlop / distance));
      }
    }
  }

  void _move(double dy) {
    if (_dismissStart != null || dy == 0) return;
    _reboundStart = null;
    _dragOffset += dy;
    final normalized =
        _dragOffset / (_dragOffset >= 0 ? _remainingHeight : _top);
    _progress.value = normalized.clamp(-1.0, 1.0);
  }

  double _translation(double progress) {
    if (_reboundStart case final start?) {
      return _reboundTranslation * (progress / start).clamp(0.0, 1.0);
    }
    // The upward resistance uses the full drag even after progress reaches -1.
    return progress >= 0
        ? progress * _remainingHeight
        : 50 * (_dragOffset / _screenHeight).clamp(-1.0, 0.0);
  }

  void _release({bool canceled = false}) {
    if (_dismissStart != null) return;
    final start = _progress.value;
    final dismiss = !canceled && start > .1;
    if (dismiss) {
      _dismissStart = start;
      FocusScope.of(context).unfocus();
      _dismissTimer = Timer(const Duration(milliseconds: 300), () async {
        final route = widget.route;
        _progress.value = 1;
        route._requestDismissal();
        if (route.isCurrent) await WidgetsBinding.instance.endOfFrame;
        if (mounted && route.isActive) {
          _dismissStart = null;
          _progress.value = 0;
        }
      });
    } else if (start != 0) {
      _reboundTranslation = _translation(start);
      _reboundStart = start;
    }
    if (start != 0) {
      _progress.animateWith(
        HeroNativeSpringSimulation(
          _spring,
          start,
          dismiss ? 1 : 0,
          0,
        ).withFrameStepLimit(),
      );
    }
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final settings = media.gestureSettings;
    // Give descendant scrollables a chance to claim their own drags before
    // the panel's native 10-point activation threshold.
    final childSettings = (settings.touchSlop ?? double.infinity) <= _touchSlop
        ? settings
        : _childSettings;
    return RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        _DialogPan: GestureRecognizerFactoryWithHandlers<_DialogPan>(
          () => _DialogPan(_scrollPointers),
          _configureDrag,
        ),
        _DialogScrollDrag:
            GestureRecognizerFactoryWithHandlers<_DialogScrollDrag>(
              () => _DialogScrollDrag(_scrollPointers),
              _configureDrag,
            ),
      },
      child: AnimatedBuilder(
        animation: _progress,
        child: MediaQuery(
          data: media.copyWith(gestureSettings: childSettings),
          child: widget.child,
        ),
        builder: (_, child) {
          final progress = _progress.value.clamp(-1.0, 1.0);
          var translation = _translation(progress);
          var scale = progress >= 0 ? 1 - .05 * progress : 1.0;
          var opacity = 1.0;
          if (_dismissStart case final start?) {
            final departure = start == 1
                ? 1.0
                : ((progress - start) / (1 - start)).clamp(0.0, 1.0);
            final drift = (progress - start).clamp(0.0, 1.0);
            translation =
                start * _remainingHeight +
                (drift <= .1
                    ? 500 * drift
                    : 50 - 200 * (drift - .1) / (1 - start - .1));
            scale = ui.lerpDouble(1 - .05 * start, .75, departure)!;
            opacity = ((.75 - progress) / .25).clamp(0.0, 1.0);
          }
          return Transform.translate(
            offset: Offset(0, translation),
            child: Transform.scale(
              scale: scale,
              child: Opacity(opacity: opacity, child: child),
            ),
          );
        },
      ),
    );
  }
}

class _DialogPan extends PanGestureRecognizer {
  _DialogPan(this.scrollPointers);

  final Set<int> scrollPointers;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      !scrollPointers.contains(event.pointer) && super.isPointerAllowed(event);
}

class _DialogScrollDrag extends VerticalDragGestureRecognizer {
  _DialogScrollDrag(this.scrollPointers);

  final Set<int> scrollPointers;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      scrollPointers.contains(event.pointer) && super.isPointerAllowed(event);
}
