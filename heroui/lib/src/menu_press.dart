part of 'menu.dart';

class _MenuPress extends StatefulWidget {
  const _MenuPress({
    required this.focusNode,
    required this.onTap,
    required this.focusColor,
    required this.hoverColor,
    required this.radius,
    required this.pressColor,
    required this.scaleOnPress,
    required this.motion,
    required this.child,
  });

  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final Color focusColor, hoverColor;
  final double radius;
  final Color? pressColor;
  final bool scaleOnPress;
  final HeroMenuItemMotion motion;
  final Widget child;

  @override
  State<_MenuPress> createState() => _MenuPressState();
}

class _MenuPressState extends State<_MenuPress> with TickerProviderStateMixin {
  late final AnimationController _scale;
  late final AnimationController _highlight;
  late final _feedback = Listenable.merge([_scale, _highlight]);
  final _pressHold = HeroPressFeedbackHold();
  bool _pressed = false;
  bool _reduced = false;
  bool _hovered = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _scale = AnimationController(vsync: this);
    _highlight = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced == _reduced) return;
    _reduced = reduced;
    _updateVisuals();
  }

  @override
  void didUpdateWidget(_MenuPress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null || widget.pressColor == null) {
      _pressHold.cancel();
      _pressTo(false);
    } else if (oldWidget.motion.enabled != widget.motion.enabled ||
        oldWidget.scaleOnPress != widget.scaleOnPress) {
      _updateVisuals();
    }
  }

  void _pressTo(bool pressed) {
    if (_pressed == pressed) return;
    _pressed = pressed;
    _updateVisuals();
  }

  void _updateVisuals() {
    final motion = widget.motion;
    final target = _pressed ? 1.0 : 0.0;
    if (_reduced || !motion.enabled) {
      _scale.value = 0;
      _highlight.value = target;
    } else {
      if (widget.scaleOnPress) {
        _scale.animateTo(
          target,
          duration: motion.scaleDuration,
          curve: motion.scaleCurve,
        );
      } else {
        _scale.value = 0;
      }
      _highlight.animateTo(
        target,
        duration: motion.highlightDuration,
        curve: motion.highlightCurve,
      );
    }
  }

  void _beginPress(bool reentering) {
    _pressHold.start(reentering: reentering);
    _pressTo(true);
  }

  void _endPress() {
    _pressHold.release(() => _pressTo(false));
  }

  void _activate() {
    final onTap = widget.onTap;
    if (onTap == null) return;
    Feedback.forTap(context);
    onTap();
  }

  @override
  void dispose() {
    _pressHold.cancel();
    _scale.dispose();
    _highlight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.pressColor;
    final enabled = widget.onTap != null;
    final feedback = enabled && color != null;
    final radius = BorderRadius.circular(widget.radius);
    return FocusableActionDetector(
      focusNode: widget.focusNode,
      enabled: enabled,
      mouseCursor: enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      onShowHoverHighlight: (value) => setState(() => _hovered = value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => _activate(),
        ),
        ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
          onInvoke: (_) => _activate(),
        ),
      },
      child: HeroPressGestureDetector(
        onTap: enabled ? _activate : null,
        onPressStart: feedback ? _beginPress : null,
        onPressEnd: feedback ? _endPress : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: enabled
                ? Color.alphaBlend(
                    _focused ? widget.focusColor : Colors.transparent,
                    _hovered ? widget.hoverColor : Colors.transparent,
                  )
                : null,
            borderRadius: radius,
          ),
          child: color == null
              ? widget.child
              : AnimatedBuilder(
                  animation: _feedback,
                  child: widget.child,
                  builder: (_, child) => Transform.scale(
                    scale: 1 + (widget.motion.scale - 1) * _scale.value,
                    transformHitTests: false,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color.withValues(
                          alpha: color.a * _highlight.value,
                        ),
                        borderRadius: radius,
                      ),
                      child: child,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
