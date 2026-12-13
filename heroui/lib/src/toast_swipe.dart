part of 'toast.dart';

const _toastPanSlop = 10.0;

class _StackedToastSwipe extends StatefulWidget {
  const _StackedToastSwipe({
    required this.placement,
    required this.motion,
    required this.enabled,
    required this.onHold,
    required this.onDismiss,
    required this.child,
    this.onDragChanged,
  });

  final HeroToastPlacement placement;
  final HeroToastStackMotion motion;
  final bool enabled;
  final ValueChanged<bool> onHold;
  final ValueChanged<Duration> onDismiss;
  final Widget child;
  final ValueChanged<bool>? onDragChanged;

  @override
  State<_StackedToastSwipe> createState() => _StackedToastSwipeState();
}

class _StackedToastSwipeState extends State<_StackedToastSwipe>
    with TickerProviderStateMixin {
  static const _pressSpring = SpringDescription(
    mass: 4,
    damping: 120,
    stiffness: 900,
  );
  late final _offset = AnimationController.unbounded(vsync: this);
  late final _scale = AnimationController.unbounded(vsync: this, value: 1);
  late final _motion = Listenable.merge([_offset, _scale]);
  double _drag = 0;
  bool _holding = false;
  bool _dismissing = false;
  bool _applyInitialSlop = false;

  double get _direction => widget.placement == HeroToastPlacement.top ? -1 : 1;
  bool get _usesUIKitSlop =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  void _start(DragDownDetails details) {
    if (_dismissing) return;
    _holding = true;
    _drag = 0;
    _applyInitialSlop = _usesUIKitSlop;
    _offset.value = 0;
    _scale.animateWith(
      HeroNativeSpringSimulation(
        _pressSpring,
        _scale.value,
        .995,
        0,
      ).withFrameStepLimit(),
    );
    widget.onHold(true);
  }

  void _update(DragUpdateDetails details) {
    if (_dismissing) return;
    final dy = details.delta.dy;
    // UIKit subtracts up to ten points from each axis at recognition.
    _drag += _applyInitialSlop
        ? dy - dy.clamp(-_toastPanSlop, _toastPanSlop)
        : dy;
    _applyInitialSlop = false;
    final height = MediaQuery.sizeOf(context).height;
    _offset.value = _drag * _direction > 0
        ? _drag
        : 40 * (_drag / height).clamp(-1.0, 1.0);
  }

  void _recognize(DragStartDetails _) {
    if (!_dismissing) widget.onDragChanged?.call(true);
  }

  void _returnToRest() {
    if (!_holding || _dismissing) return;
    _holding = false;
    widget.onHold(false);
    widget.onDragChanged?.call(false);
    widget.motion.offset._animateTo(_offset, 0);
    widget.motion.scale._animateTo(_scale, 1);
  }

  void _end(DragEndDetails details) {
    if (_dismissing) return;
    final velocity = details.velocity.pixelsPerSecond.dy;
    if (_drag * _direction <= 0 ||
        (_drag.abs() <= 50 && velocity.abs() <= 500)) {
      _returnToRest();
      return;
    }
    _dismissing = true;
    _offset.animateWith(
      _ToastSwipeDecay(_offset.value, velocity * 1.5, _direction),
    );
    widget.onDismiss(
      Duration(milliseconds: math.min(200, velocity.abs()).floor()),
    );
  }

  @override
  void didUpdateWidget(_StackedToastSwipe oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled || !oldWidget.enabled) return;
    if (_holding && !_dismissing) widget.onHold(false);
    _holding = false;
    _offset.value = 0;
    _scale.value = 1;
  }

  @override
  void dispose() {
    if (_holding && !_dismissing) widget.onHold(false);
    _offset.dispose();
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final androidSlop =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? MediaQuery.gestureSettingsOf(context).touchSlop ?? 8.0
        : null;
    return RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        if (widget.enabled)
          _ToastPanGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<_ToastPanGestureRecognizer>(
                () => _ToastPanGestureRecognizer(debugOwner: this),
                (gesture) => gesture
                  ..usesUIKitSlop = _usesUIKitSlop
                  ..androidSlop = androidSlop
                  ..dragStartBehavior = _usesUIKitSlop
                      ? DragStartBehavior.down
                      : DragStartBehavior.start
                  ..onlyAcceptDragOnThreshold = true
                  ..onDown = _start
                  ..onStart = _recognize
                  ..onUpdate = _update
                  ..onEnd = _end
                  ..onCancel = _returnToRest,
              ),
      },
      child: AnimatedBuilder(
        animation: _motion,
        child: widget.child,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, _offset.value),
          transformHitTests: false,
          child: Transform.scale(
            scale: _scale.value,
            transformHitTests: false,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _ToastPanGestureRecognizer extends PanGestureRecognizer {
  _ToastPanGestureRecognizer({required super.debugOwner})
    : super(
        supportedDevices: const {
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.invertedStylus,
        },
      ) {
    // PanGestureRecognizer uses twice the configured touch slop.
    gestureSettings = const DeviceGestureSettings(touchSlop: _toastPanSlop / 2);
  }

  bool usesUIKitSlop = false;
  double? androidSlop;
  Offset _movement = Offset.zero;

  @override
  void handleEvent(PointerEvent event) {
    if ((usesUIKitSlop || androidSlop != null) && event is PointerMoveEvent) {
      _movement += event.delta;
    }
    super.handleEvent(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _movement = Offset.zero;
    super.didStopTrackingLastPointer(pointer);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    if (usesUIKitSlop) {
      return math.max(_movement.dx.abs(), _movement.dy.abs()) > _toastPanSlop;
    }
    if (androidSlop case final slop?) {
      return _movement.distanceSquared >= slop * slop;
    }
    return super.hasSufficientGlobalDistanceToAccept(
      pointerDeviceKind,
      deviceTouchSlop,
    );
  }
}

/// Integrates Reanimated's rigid decay until the toast starts its exit.
class _ToastSwipeDecay extends Simulation {
  _ToastSwipeDecay(this._position, this._velocity, this._direction);

  double _position;
  double _velocity;
  double _lastTime = 0;
  final double _direction;

  void _advance(double time) {
    if (time <= _lastTime) return;
    final delta = math.min(time - _lastTime, .064);
    _lastTime = time;
    _velocity *= math.exp(-.2 * time);
    _position += _velocity * delta;
    if (_position * _direction < 0) {
      _position = 0;
      _velocity = 0;
    }
  }

  @override
  double x(double time) {
    _advance(time);
    return _position;
  }

  @override
  double dx(double time) {
    _advance(time);
    return _velocity;
  }

  @override
  bool isDone(double time) => dx(time).abs() < .05;
}
