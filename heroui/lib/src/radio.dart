import 'package:flutter/semantics.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'field_shadow.dart';
import 'indicator_transition.dart';
import 'press_gesture.dart';
import 'surface.dart';
import 'theme.dart';
import 'theme_background.dart';

enum HeroRadioVariant { primary, secondary }

/// A controlled, mutually exclusive choice shared by descendant [HeroRadio]s.
///
/// Use the same type argument on the group and its options and give every
/// option a distinct value. A null [value] represents no current selection.
/// A null [onChanged] makes the entire group read-only.
class HeroRadioGroup<T extends Object> extends StatelessWidget {
  const HeroRadioGroup({
    super.key,
    required this.value,
    required this.onChanged,
    required this.child,
    this.semanticLabel,
    this.variant,
    this.enabled = true,
    this.invalid = false,
    this.animate = true,
  });

  final T? value;
  final ValueChanged<T>? onChanged;
  final Widget child;
  final String? semanticLabel;
  final HeroRadioVariant? variant;

  /// Disables activation of every option while leaving the selection intact.
  final bool enabled;

  /// Default validation state for the group's radios.
  final bool invalid;

  /// Enables animations for the options and their descendants.
  final bool animate;

  @override
  Widget build(BuildContext context) => _RadioGroupScope<T>(
    value: value,
    onChanged: enabled ? onChanged : null,
    variant: variant,
    invalid: invalid,
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      role: SemanticsRole.radioGroup,
      child: _withRadioMotion(context, animate, child),
    ),
  );
}

class _RadioGroupScope<T extends Object> extends InheritedWidget {
  const _RadioGroupScope({
    required this.value,
    required this.onChanged,
    required this.variant,
    required this.invalid,
    required super.child,
  });

  final T? value;
  final ValueChanged<T>? onChanged;
  final HeroRadioVariant? variant;
  final bool invalid;

  @override
  bool updateShouldNotify(_RadioGroupScope<T> oldWidget) =>
      oldWidget.value != value ||
      oldWidget.onChanged != onChanged ||
      oldWidget.variant != variant ||
      oldWidget.invalid != invalid;
}

/// One option in a [HeroRadioGroup], or a standalone controlled radio.
///
/// The entire child is the hit target and accessibility node. Put a
/// [HeroRadioIndicator] anywhere in the child to style the indicator without
/// adding a second tap target or focus stop. The child must not contain
/// independently interactive controls.
/// Use a key based on [value] in a list that can reorder to keep focus on
/// the same option when it moves.
class HeroRadio<T extends Object> extends StatefulWidget {
  const HeroRadio({
    super.key,
    required T this.value,
    this.child = const HeroRadioIndicator(),
    this.enabled = true,
    bool? invalid,
    HeroRadioVariant? variant,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.compact = false,
    this.animate = true,
  }) : _variant = variant,
       _invalid = invalid,
       selected = null,
       onSelected = null;

  /// A radio that does not depend on a group.
  const HeroRadio.standalone({
    super.key,
    required bool this.selected,
    required this.onSelected,
    this.child = const HeroRadioIndicator(),
    this.enabled = true,
    bool invalid = false,
    HeroRadioVariant? variant,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.compact = false,
    this.animate = true,
  }) : _variant = variant,
       _invalid = invalid,
       value = null;

  final T? value;
  final bool? selected;
  final VoidCallback? onSelected;
  final Widget child;
  final bool enabled;
  final bool? _invalid;

  /// Explicit validation state. Omit it to inherit the group's state.
  bool get invalid => _invalid ?? false;
  final HeroRadioVariant? _variant;
  HeroRadioVariant get variant => _variant ?? HeroRadioVariant.primary;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Enables animations below this option, subject to the group's preference.
  final bool animate;

  /// Allows the option to use its child's size in a compact group.
  final bool compact;

  /// Replaces the child's accessible text. Supply it for indicator-only rows.
  final String? semanticLabel;

  @override
  State<HeroRadio<T>> createState() => _HeroRadioState<T>();
}

class _HeroRadioState<T extends Object> extends State<HeroRadio<T>> {
  final _localFocus = FocusNode(debugLabel: 'HeroRadio');
  FocusNode get _focus => widget.focusNode ?? _localFocus;
  bool _focusVisible = false;

  @override
  void didUpdateWidget(covariant HeroRadio<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _localFocus.unfocus();
  }

  void _move(_RadioGroupScope<T> group, int delta) {
    final scope = _focus.nearestScope;
    if (scope == null) return;
    final members = <FocusNode, T>{};
    for (final node in scope.traversalDescendants) {
      final memberContext = node.context;
      final member = memberContext
          ?.findAncestorStateOfType<_HeroRadioState<T>>();
      final value = member?.widget.value;
      if (member != null &&
          value != null &&
          identical(member._focus, node) &&
          identical(
            member.context.getInheritedWidgetOfExactType<_RadioGroupScope<T>>(),
            group,
          )) {
        members[node] = value;
      }
    }
    if (members.length < 2 || !members.containsKey(_focus)) return;
    final ordered = _RadioOrder().order(members.keys, _focus);
    final next = ordered[(ordered.indexOf(_focus) + delta) % ordered.length];
    final value = members[next]!;
    FocusTraversalPolicy.defaultTraversalRequestFocusCallback(next);
    if (group.value != value) group.onChanged?.call(value);
  }

  @override
  void dispose() {
    _localFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final group = value == null
        ? null
        : context.dependOnInheritedWidgetOfExactType<_RadioGroupScope<T>>();
    assert(
      value == null || group != null,
      'HeroRadio<$T> requires a HeroRadioGroup<$T> ancestor.',
    );
    final selected = value == null ? widget.selected! : group?.value == value;
    final invalid = widget._invalid ?? group?.invalid ?? false;
    final callback = value == null ? null : group?.onChanged;
    final VoidCallback? request = value == null
        ? widget.onSelected
        : callback == null
        ? null
        : () => callback(value);
    final enabled = widget.enabled && request != null;

    void activate() {
      if (enabled && !selected) request();
    }

    final tokens = HeroTheme.of(context);
    return MergeSemantics(
      child: Semantics(
        checked: selected,
        inMutuallyExclusiveGroup: true,
        enabled: enabled,
        validationResult: invalid
            ? SemanticsValidationResult.invalid
            : SemanticsValidationResult.none,
        label: widget.semanticLabel,
        onTap: enabled ? activate : null,
        child: FocusableActionDetector(
          focusNode: _focus,
          autofocus: widget.autofocus,
          enabled: enabled,
          mouseCursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          shortcuts: {
            const SingleActivator(LogicalKeyboardKey.space):
                const ActivateIntent(),
            const SingleActivator(LogicalKeyboardKey.enter):
                const ActivateIntent(),
            if (group != null) ...const {
              SingleActivator(LogicalKeyboardKey.arrowDown): _MoveRadioIntent(
                1,
              ),
              SingleActivator(LogicalKeyboardKey.arrowRight): _MoveRadioIntent(
                1,
              ),
              SingleActivator(LogicalKeyboardKey.arrowUp): _MoveRadioIntent(-1),
              SingleActivator(LogicalKeyboardKey.arrowLeft): _MoveRadioIntent(
                -1,
              ),
            },
          },
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => activate(),
            ),
            if (group != null)
              _MoveRadioIntent: CallbackAction<_MoveRadioIntent>(
                onInvoke: (intent) => _move(group, intent.delta),
              ),
          },
          onShowFocusHighlight: (visible) {
            if (visible != _focusVisible) {
              setState(() => _focusVisible = visible);
            }
          },
          child: HeroPressGestureDetector(
            key: ValueKey(value),
            onTap: enabled
                ? () {
                    _focus.requestFocus();
                    activate();
                  }
                : null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(tokens.controlRadius),
                border: Border.all(
                  color: enabled && _focusVisible
                      ? tokens.accent
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: ConstrainedBox(
                constraints: widget.compact
                    ? const BoxConstraints()
                    : const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: 1,
                  heightFactor: 1,
                  child: _RadioIndicatorScope(
                    selected: selected,
                    invalid: invalid,
                    variant:
                        widget._variant ??
                        group?.variant ??
                        (HeroSurface.isOnSurface(context)
                            ? HeroRadioVariant.secondary
                            : HeroRadioVariant.primary),
                    child: _withRadioMotion(
                      context,
                      widget.animate,
                      widget.semanticLabel == null
                          ? widget.child
                          : ExcludeSemantics(child: widget.child),
                    ),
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

Widget _withRadioMotion(BuildContext context, bool animate, Widget child) {
  final media = MediaQuery.maybeOf(context) ?? const MediaQueryData();
  return MediaQuery(
    data: animate ? media : media.copyWith(disableAnimations: true),
    child: child,
  );
}

class _RadioOrder extends ReadingOrderTraversalPolicy {
  List<FocusNode> order(Iterable<FocusNode> members, FocusNode current) =>
      sortDescendants(members, current).toList();
}

class _MoveRadioIntent extends Intent {
  const _MoveRadioIntent(this.delta);

  final int delta;
}

class _RadioIndicatorScope extends InheritedWidget {
  const _RadioIndicatorScope({
    required this.selected,
    required this.invalid,
    required this.variant,
    required super.child,
  });

  final bool selected, invalid;
  final HeroRadioVariant variant;

  @override
  bool updateShouldNotify(_RadioIndicatorScope oldWidget) =>
      oldWidget.selected != selected ||
      oldWidget.invalid != invalid ||
      oldWidget.variant != variant;
}

/// Scale and timing for a radio indicator's built-in thumb.
@immutable
class HeroRadioThumbMotion {
  const HeroRadioThumbMotion({
    this.enabled = true,
    this.unselectedScale = 1.5,
    this.selectedScale = 1,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeOut,
  });

  final bool enabled;
  final double unselectedScale, selectedScale;
  final Duration duration;
  final Curve curve;
}

/// Sizing, colors, and motion for a radio indicator and its built-in thumb.
@immutable
class HeroRadioIndicatorStyle {
  const HeroRadioIndicatorStyle({
    this.diameter = 24,
    this.thumbDiameter = 10,
    this.selectedColor,
    this.selectedBorderColor,
    this.unselectedBorderColor,
    this.thumbColor,
    this.thumbMotion = const HeroRadioThumbMotion(),
  });

  final double diameter, thumbDiameter;
  final Color? selectedColor, selectedBorderColor, unselectedBorderColor;
  final Color? thumbColor;
  final HeroRadioThumbMotion thumbMotion;
}

/// A decorative indicator with no tap target or focus stop.
class HeroRadioIndicator extends StatelessWidget {
  /// Inherits its appearance state from an enclosing [HeroRadio].
  const HeroRadioIndicator({
    super.key,
    this.background = defaultHeroThemeBackground,
    this.thumb,
    this.style = const HeroRadioIndicatorStyle(),
  }) : selected = null,
       enabled = true,
       invalid = false,
       variant = HeroRadioVariant.primary;

  /// Uses explicit state when a different widget owns row interaction.
  const HeroRadioIndicator.standalone({
    super.key,
    required bool this.selected,
    this.enabled = true,
    this.invalid = false,
    this.variant = HeroRadioVariant.primary,
    this.background = defaultHeroThemeBackground,
    this.thumb,
    this.style = const HeroRadioIndicatorStyle(),
  });

  final bool? selected;
  final bool enabled, invalid;
  final HeroRadioVariant variant;
  final HeroRadioIndicatorStyle style;
  final Widget? background;

  /// Replaces the built-in thumb when selected. The child owns its motion.
  final Widget? thumb;

  @override
  Widget build(BuildContext context) {
    final state = this.selected == null
        ? context.dependOnInheritedWidgetOfExactType<_RadioIndicatorScope>()
        : null;
    assert(
      this.selected != null || state != null,
      'HeroRadioIndicator requires a HeroRadio ancestor or explicit state.',
    );
    final tokens = HeroTheme.of(context);
    final selected = state?.selected ?? this.selected ?? false;
    final invalid = state?.invalid ?? this.invalid;
    final color = invalid
        ? tokens.danger
        : style.selectedColor ?? tokens.accent;
    final secondary = (state?.variant ?? variant) == HeroRadioVariant.secondary;
    final fill = secondary ? tokens.neutral : tokens.field;
    final border = invalid
        ? color
        : (selected
                  ? style.selectedBorderColor
                  : style.unselectedBorderColor) ??
              tokens.fieldBorder;
    final layer = resolveHeroThemeBackground(
      context,
      background,
      fallbackColor: secondary && !selected && !invalid ? tokens.neutral : null,
    );
    final light = HeroTheme.brightnessOf(context) == Brightness.light;
    final motion = style.thumbMotion;
    final animate =
        motion.enabled &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    return Opacity(
      opacity: enabled ? 1 : .5,
      child: SizedBox.square(
        dimension: style.diameter,
        child: CustomPaint(
          painter: light && !secondary
              ? const HeroExteriorShadow(CircleBorder(), cssBlur: true)
              : null,
          child: ClipOval(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? color
                    : invalid
                    ? Colors.transparent
                    : fill,
                border: Border.all(color: border),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (layer != null)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Padding(
                          padding: EdgeInsets.all(border.a == 0 ? 0 : 1),
                          child: layer,
                        ),
                      ),
                    ),
                  if (thumb == null)
                    HeroIndicatorTransition<double>(
                      target: selected || !animate
                          ? motion.selectedScale
                          : motion.unselectedScale,
                      createTween: (scale) => Tween(begin: scale),
                      duration: animate ? motion.duration : Duration.zero,
                      curve: motion.curve,
                      builder: (scale, child) => Opacity(
                        opacity: selected ? 1 : 0,
                        child: Transform.scale(scale: scale, child: child),
                      ),
                      child: SizedBox.square(
                        dimension: style.thumbDiameter,
                        child: CustomPaint(
                          painter: light
                              ? const HeroExteriorShadow(
                                  CircleBorder(),
                                  cssBlur: true,
                                )
                              : null,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color:
                                  style.thumbColor ??
                                  (invalid
                                      ? Colors.white
                                      : tokens.accentForeground),
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (selected)
                    thumb!,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
