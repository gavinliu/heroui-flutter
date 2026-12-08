import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'theme.dart';

/// Native-inspired visual feedback for a press.
enum HeroFeedback {
  /// A slight scale and an even tint across the control.
  highlight,

  /// A slight scale and a ripple originating at the press.
  ripple,

  /// A slight scale, without ink.
  scale,

  /// No press effect.
  none,
}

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

  /// Enables visual effects on press, independent of hover and keyboard focus.
  final bool animate;
  final ButtonStyle? style;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final animations =
        animate && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final ripple = animations && feedback == HeroFeedback.ripple;
    // Reduced motion keeps a tint in place of the moving ripple. An explicit
    // opt-out, unlike reduced motion, removes all press effects.
    final highlight =
        animate &&
        (feedback == HeroFeedback.highlight ||
            (feedback == HeroFeedback.ripple && !animations));
    final defaults = ButtonStyle(
      foregroundColor: WidgetStatePropertyAll(tokens.foreground),
      minimumSize: const WidgetStatePropertyAll(Size(40, 40)),
      splashFactory: ripple
          ? const _PressRippleFactory()
          : NoSplash.splashFactory,
      animationDuration: animations
          ? const Duration(milliseconds: 100)
          : Duration.zero,
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return tokens.foreground.withValues(alpha: highlight ? .12 : 0);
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
    final resolvedStyle = style?.merge(defaults) ?? defaults;
    return HeroControlScope(
      child: _Pressable(
        onPressed: onPressed,
        focusNode: focusNode,
        semanticLabel: semanticLabel,
        scale:
            animations &&
            (feedback == HeroFeedback.highlight ||
                feedback == HeroFeedback.scale ||
                feedback == HeroFeedback.ripple),
        style: animations
            ? resolvedStyle
            : resolvedStyle.copyWith(
                splashFactory: NoSplash.splashFactory,
                animationDuration: Duration.zero,
                overlayColor: WidgetStateProperty.resolveWith((states) {
                  if (!animate && states.contains(WidgetState.pressed)) {
                    return Colors.transparent;
                  }
                  return resolvedStyle.overlayColor?.resolve(states);
                }),
              ),
        child: child,
      ),
    );
  }
}

// InkWell uses the pressed overlay for both its full-surface highlight and
// its splash. Keep that overlay transparent and give the splash its own alpha.
class _PressRippleFactory extends InteractiveInkFeatureFactory {
  const _PressRippleFactory();

  @override
  InteractiveInkFeature create({
    required MaterialInkController controller,
    required RenderBox referenceBox,
    required Offset position,
    required Color color,
    required TextDirection textDirection,
    bool containedInkWell = false,
    RectCallback? rectCallback,
    BorderRadius? borderRadius,
    ShapeBorder? customBorder,
    double? radius,
    VoidCallback? onRemoved,
  }) => InkRipple.splashFactory.create(
    controller: controller,
    referenceBox: referenceBox,
    position: position,
    color: color.withValues(alpha: .12),
    textDirection: textDirection,
    containedInkWell: containedInkWell,
    rectCallback: rectCallback,
    borderRadius: borderRadius,
    customBorder: customBorder,
    radius: radius,
    onRemoved: onRemoved,
  );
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
