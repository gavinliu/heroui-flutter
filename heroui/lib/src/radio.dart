import 'package:flutter/semantics.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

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
  });

  final T? value;
  final ValueChanged<T>? onChanged;
  final Widget child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _RadioGroupScope<T>(
    value: value,
    onChanged: onChanged,
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      role: SemanticsRole.radioGroup,
      child: child,
    ),
  );
}

class _RadioGroupScope<T extends Object> extends InheritedWidget {
  const _RadioGroupScope({
    required this.value,
    required this.onChanged,
    required super.child,
  });

  final T? value;
  final ValueChanged<T>? onChanged;

  @override
  bool updateShouldNotify(_RadioGroupScope<T> oldWidget) =>
      oldWidget.value != value || oldWidget.onChanged != onChanged;
}

/// One option in a [HeroRadioGroup], or a standalone controlled radio.
///
/// The entire child is the hit target and accessibility node. Put a
/// [HeroRadioIndicator] anywhere in the child to style the indicator without
/// adding a second tap target or focus stop. The child must not contain
/// independently interactive controls.
class HeroRadio<T extends Object> extends StatefulWidget {
  const HeroRadio({
    super.key,
    required T this.value,
    this.child = const HeroRadioIndicator(),
    this.enabled = true,
    this.invalid = false,
    this.variant = HeroRadioVariant.primary,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  }) : selected = null,
       onSelected = null;

  /// A radio that does not depend on a group.
  const HeroRadio.standalone({
    super.key,
    required bool this.selected,
    required this.onSelected,
    this.child = const HeroRadioIndicator(),
    this.enabled = true,
    this.invalid = false,
    this.variant = HeroRadioVariant.primary,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  }) : value = null;

  final T? value;
  final bool? selected;
  final VoidCallback? onSelected;
  final Widget child;
  final bool enabled;
  final bool invalid;
  final HeroRadioVariant variant;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Replaces the child's accessible text. Supply it for indicator-only rows.
  final String? semanticLabel;

  @override
  State<HeroRadio<T>> createState() => _HeroRadioState<T>();
}

class _HeroRadioState<T extends Object> extends State<HeroRadio<T>> {
  final _localFocus = FocusNode(debugLabel: 'HeroRadio');
  FocusNode get _focus => widget.focusNode ?? _localFocus;
  bool _focusVisible = false;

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
        validationResult: widget.invalid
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
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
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
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: 1,
                  heightFactor: 1,
                  child: _RadioIndicatorScope(
                    selected: selected,
                    enabled: enabled,
                    invalid: widget.invalid,
                    variant: widget.variant,
                    child: widget.semanticLabel == null
                        ? widget.child
                        : ExcludeSemantics(child: widget.child),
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
    required this.enabled,
    required this.invalid,
    required this.variant,
    required super.child,
  });

  final bool selected, enabled, invalid;
  final HeroRadioVariant variant;

  @override
  bool updateShouldNotify(_RadioIndicatorScope oldWidget) =>
      oldWidget.selected != selected ||
      oldWidget.enabled != enabled ||
      oldWidget.invalid != invalid ||
      oldWidget.variant != variant;
}

/// A decorative indicator with no tap target or focus stop.
class HeroRadioIndicator extends StatelessWidget {
  /// Inherits its appearance state from an enclosing [HeroRadio].
  const HeroRadioIndicator({super.key})
    : selected = null,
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
  });

  final bool? selected;
  final bool enabled, invalid;
  final HeroRadioVariant variant;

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
    final color = invalid ? tokens.danger : tokens.accent;
    final fill = (state?.variant ?? variant) == HeroRadioVariant.secondary
        ? tokens.neutral
        : tokens.field;
    return Opacity(
      opacity: (state?.enabled ?? enabled) ? 1 : .5,
      child: SizedBox.square(
        dimension: 24,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected
                ? color
                : invalid
                ? Colors.transparent
                : fill,
            border: Border.all(
              color: selected || invalid ? color : tokens.border,
              width: 2,
            ),
          ),
          child: selected
              ? Center(
                  child: SizedBox.square(
                    dimension: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.accentForeground,
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
