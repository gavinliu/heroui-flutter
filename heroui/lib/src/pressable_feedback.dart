import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'theme.dart';

/// Native-inspired visual feedback for a press.
enum HeroFeedback { highlight, ripple, scale, none }

/// A keyboard-focusable, independently usable pressable control.
class HeroPressableFeedback extends StatelessWidget {
  const HeroPressableFeedback({
    super.key,
    required this.child,
    this.onPressed,
    this.focusNode,
    this.semanticLabel,
    this.feedback = HeroFeedback.highlight,
    this.animate = true,
    this.style,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final HeroFeedback feedback;
  final bool animate;
  final ButtonStyle? style;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final animations =
        animate && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final defaults = ButtonStyle(
      foregroundColor: WidgetStatePropertyAll(tokens.foreground),
      minimumSize: const WidgetStatePropertyAll(Size(40, 40)),
      splashFactory: feedback == HeroFeedback.ripple && animations
          ? InkRipple.splashFactory
          : NoSplash.splashFactory,
      animationDuration: animations
          ? const Duration(milliseconds: 100)
          : Duration.zero,
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return feedback == HeroFeedback.highlight ||
                  feedback == HeroFeedback.ripple
              ? tokens.foreground.withValues(alpha: .12)
              : Colors.transparent;
        }
        return states.contains(WidgetState.hovered)
            ? tokens.foreground.withValues(alpha: .08)
            : Colors.transparent;
      }),
      side: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? BorderSide(color: tokens.foreground, width: 2)
            : BorderSide.none,
      ),
    );
    return HeroControlScope(
      child: _Pressable(
        onPressed: onPressed,
        focusNode: focusNode,
        semanticLabel: semanticLabel,
        scale:
            animations &&
            (feedback == HeroFeedback.highlight ||
                feedback == HeroFeedback.scale),
        style: style?.merge(defaults) ?? defaults,
        child: child,
      ),
    );
  }
}

class _Pressable extends StatefulWidget {
  const _Pressable({
    this.onPressed,
    this.focusNode,
    this.semanticLabel,
    required this.scale,
    required this.style,
    required this.child,
  });
  final VoidCallback? onPressed;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final bool scale;
  final ButtonStyle style;
  final Widget child;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  final _states = WidgetStatesController();

  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  void _onStates() {
    final pressed = _states.value.contains(WidgetState.pressed);
    if (pressed == _pressed) return;
    // ButtonStyleButton can publish a state during its own build.
    if (WidgetsBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(
            () => _pressed = _states.value.contains(WidgetState.pressed),
          );
        }
      });
    } else {
      setState(() => _pressed = pressed);
    }
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: widget.scale && _pressed ? .96 : 1,
    duration: widget.scale ? const Duration(milliseconds: 100) : Duration.zero,
    child: TextButton(
      onPressed: widget.onPressed,
      focusNode: widget.focusNode,
      statesController: _states,
      style: widget.style,
      child: widget.semanticLabel == null
          ? widget.child
          : Semantics(
              label: widget.semanticLabel,
              excludeSemantics: true,
              child: widget.child,
            ),
    ),
  );
}
