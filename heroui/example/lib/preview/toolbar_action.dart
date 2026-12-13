part of '../main.dart';

enum _PreviewToolbarSlot { leading, trailing }

Widget _previewToolbarFlight({
  required _PreviewToolbarSlot slot,
  required bool enabled,
  required Widget child,
  _PreviewBackSwipeRoute? swipeRoute,
}) {
  if (!enabled) return child;
  Widget buildHero(Widget action, {bool retainOnSwipe = false}) => Hero(
    tag: slot,
    transitionOnUserGestures: true,
    // A cancelled swipe returns this toolbar to the original page.
    placeholderBuilder: retainOnSwipe
        ? (_, size, child) => SizedBox.fromSize(
            size: size,
            child: Offstage(child: TickerMode(enabled: false, child: child)),
          )
        : null,
    flightShuttleBuilder: (_, animation, direction, from, to) {
      // The top page owns the back button until the pop finishes.
      final popping = direction == HeroFlightDirection.pop;
      final top = popping ? from : to;
      // Carry the destination's theme button into place so its UIKit view
      // stays mounted when the flight hands it back to the page.
      final owner = slot == _PreviewToolbarSlot.trailing ? to : top;
      final action = owner.widget as Hero;
      final route = ModalRoute.of(top);
      final swiping =
          popping && route is _PreviewBackSwipeRoute && route._ownsBackSwipe;
      final routeAnimation = route?.animation ?? animation;
      final progress = popping
          ? ReverseAnimation(routeAnimation)
          : routeAnimation;
      final blurWindow = popping
          ? const Interval(.05, .55)
          : const Interval(.17, .67);
      final child = slot == _PreviewToolbarSlot.trailing
          ? _PreviewToolbarFlightMotion(
              // Keep a sharp glyph while UIKit moves the backing view.
              progress: swiping
                  ? kAlwaysDismissedAnimation
                  : progress.drive(CurveTween(curve: blurWindow)),
              child: action.child,
            )
          : action.child;
      return InheritedTheme.captureAll(
        owner,
        Material(type: MaterialType.transparency, child: child),
      );
    },
    child: action,
  );

  final navigator = swipeRoute?.navigator;
  if (swipeRoute == null || navigator == null) return buildHero(child);
  return ValueListenableBuilder<bool>(
    valueListenable: navigator.userGestureInProgressNotifier,
    child: child,
    builder: (_, swiping, action) =>
        buildHero(action!, retainOnSwipe: swiping && swipeRoute._ownsBackSwipe),
  );
}

class _PreviewThemeActionKey
    extends GlobalObjectKey<_PreviewToolbarActionState> {
  const _PreviewThemeActionKey(super.value);
}

class _PreviewToolbarFlightMotion extends InheritedWidget {
  const _PreviewToolbarFlightMotion({
    required this.progress,
    required super.child,
  });

  final Animation<double> progress;

  @override
  bool updateShouldNotify(_PreviewToolbarFlightMotion oldWidget) =>
      progress != oldWidget.progress;
}

class _PreviewToolbarAction extends StatefulWidget {
  const _PreviewToolbarAction({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.size,
    required this.onPressed,
    required this.useUIKit,
    required this.reduceMotion,
    this.animateIcon = false,
    this.nativeBack = false,
    this.backHistory = const [],
    this.onHistorySelected,
    this.decoration,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Size size;
  final VoidCallback onPressed;
  final bool useUIKit;
  final bool animateIcon;
  final bool nativeBack;
  final List<_PreviewHistoryChoice> backHistory;
  final ValueChanged<int>? onHistorySelected;
  final bool reduceMotion;
  final BoxDecoration? decoration;

  @override
  State<_PreviewToolbarAction> createState() => _PreviewToolbarActionState();
}

class _PreviewToolbarActionState extends State<_PreviewToolbarAction> {
  static const _viewType = 'dev.heroui.example/toolbar_glass_action';
  MethodChannel? _channel;
  int? _pointer;
  bool _pressed = false;
  Animation<double>? _flight;

  Animation<double>? get _glyphFlight =>
      widget.animateIcon && !widget.reduceMotion ? _flight : null;

  Widget get _icon => Icon(widget.icon, size: 20, color: widget.color);

  Map<String, Object> get _appearance => {
    if (widget.nativeBack) ...{
      'symbol': 'chevron.backward',
      'history': [
        for (final entry in widget.backHistory)
          {'id': entry.id, 'title': entry.title},
      ],
    } else ...{
      'font': widget.icon.fontFamily!,
      'codePoint': widget.icon.codePoint,
      'hideGlyph': _glyphFlight != null,
    },
    'color': widget.color.toARGB32(),
    'reduceMotion': widget.reduceMotion,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final hadFlight = _glyphFlight != null;
    _flight = context
        .dependOnInheritedWidgetOfExactType<_PreviewToolbarFlightMotion>()
        ?.progress;
    if (hadFlight != (_glyphFlight != null)) {
      _channel?.invokeMethod<void>('configure', _appearance);
    }
  }

  @override
  void didUpdateWidget(_PreviewToolbarAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.useUIKit && !widget.useUIKit) {
      _channel?.setMethodCallHandler(null);
      _channel = null;
    }
    if (oldWidget.icon != widget.icon ||
        oldWidget.animateIcon != widget.animateIcon ||
        oldWidget.nativeBack != widget.nativeBack ||
        oldWidget.color != widget.color ||
        oldWidget.reduceMotion != widget.reduceMotion ||
        !listEquals(oldWidget.backHistory, widget.backHistory)) {
      _channel?.invokeMethod<void>('configure', _appearance);
    }
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  void _press(bool pressed) {
    if (_pressed == pressed) return;
    setState(() => _pressed = pressed);
    if (pressed) {
      _lightImpact();
    } else {
      widget.onPressed();
    }
  }

  void _pointerDown(PointerDownEvent event) {
    if (_pointer != null || event.buttons != kPrimaryButton) return;
    _pointer = event.pointer;
    _press(true);
  }

  void _pointerMove(PointerMoveEvent event) {
    if (_pointer != event.pointer) return;
    // TouchableOpacity adds its 12-point hit slop to the press retention area.
    final size = widget.size;
    final retention = Rect.fromLTRB(
      -32,
      -32,
      size.width + 32,
      size.height + 42,
    );
    _press(retention.contains(event.localPosition));
  }

  void _pointerEnd(PointerEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    _press(false);
  }

  Widget _buildPlatformView() => UiKitView(
    viewType: _viewType,
    creationParams: _appearance,
    creationParamsCodec: const StandardMessageCodec(),
    gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
      Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
    },
    onPlatformViewCreated: (id) {
      if (!mounted || !widget.useUIKit) return;
      final channel = MethodChannel('$_viewType/$id');
      _channel = channel;
      channel.setMethodCallHandler((call) async {
        if (!mounted) return;
        switch (call.method) {
          case 'activate':
            widget.onPressed();
          case 'selectHistory' when call.arguments is int:
            widget.onHistorySelected?.call(call.arguments as int);
        }
      });
      channel.invokeMethod<void>('configure', _appearance);
    },
  );

  Widget _buildNativeAction() {
    final flight = _glyphFlight;
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildPlatformView(),
        if (flight != null)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: flight,
              child: Center(child: _icon),
              builder: (_, glyph) {
                // UIKit briefly softens the glyph as the new header enters.
                final progress = flight.value;
                if (progress == 0 || progress == 1) return glyph!;
                final amount = math.sin(math.pi * progress);
                final sigma = amount * 3.9;
                return ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(
                    sigmaX: sigma,
                    sigmaY: sigma,
                  ),
                  child: Opacity(opacity: 1 - .22 * amount, child: glyph),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildIcon() {
    final icon = _icon;
    if (!widget.animateIcon || widget.reduceMotion) return icon;

    const duration = Duration(milliseconds: 300);
    // A glyph can finish zooming in while it fades out.
    return AnimatedSwitcher(
      duration: Duration.zero,
      reverseDuration: duration,
      switchOutCurve: heroNativeEaseInOutQuad,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(widget.icon),
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        curve: heroNativeEaseInOutQuad,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: icon,
      ),
    );
  }

  Widget _buildFlutterAction() => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: _pointerDown,
    onPointerMove: _pointerMove,
    onPointerUp: _pointerEnd,
    onPointerCancel: _pointerEnd,
    child: Container(
      decoration: widget.decoration,
      alignment: Alignment.center,
      child: AnimatedOpacity(
        opacity: _pressed ? .8 : 1,
        duration: _pressed ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.easeInOutQuad,
        child: _buildIcon(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Tooltip(
    message: widget.label,
    triggerMode: TooltipTriggerMode.manual,
    excludeFromSemantics: true,
    child: Semantics(
      label: widget.label,
      button: true,
      onTap: widget.onPressed,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed();
              return null;
            },
          ),
        },
        child: SizedBox.fromSize(
          size: widget.size,
          child: widget.useUIKit ? _buildNativeAction() : _buildFlutterAction(),
        ),
      ),
    ),
  );
}
