import 'package:flutter/material.dart';

import 'close_button.dart';
import 'pressable_feedback.dart';
import 'size.dart';
import 'theme.dart';

/// How pressing an item changes the group's selection.
enum HeroTagSelectionMode { none, single, multiple }

/// The fill used for unselected tags.
enum HeroTagVariant { neutral, surface }

/// A tag's stable value, visible label, and optional presentation.
@immutable
class HeroTagItem<T extends Object> {
  const HeroTagItem({
    required this.value,
    required this.label,
    this.child,
    this.enabled = true,
    this.removable = true,
    this.removeLabel,
  });

  final T value;

  /// The accessible name, and the visible text when [child] is not supplied.
  final String label;

  /// Optional non-interactive content such as an icon and text.
  final Widget? child;
  final bool enabled;

  /// Whether to show the remove action when the group has an onRemove handler.
  final bool removable;

  /// Overrides the default accessibility label, e.g. for localization.
  final String? removeLabel;
}

/// A wrapping group of tags with caller-owned selection.
class HeroTagGroup<T extends Object> extends StatelessWidget {
  const HeroTagGroup({
    super.key,
    required this.items,
    this.selectionMode = HeroTagSelectionMode.none,
    this.selectedValues = const {},
    this.onSelectionChanged,
    this.disabledValues = const {},
    this.onRemove,
    this.enabled = true,
    this.emptyState,
    this.semanticLabel,
    this.size = HeroSize.medium,
    this.variant = HeroTagVariant.neutral,
  });

  /// Tag values must be unique within the group.
  final List<HeroTagItem<T>> items;
  final HeroTagSelectionMode selectionMode;
  final Set<T> selectedValues;
  final ValueChanged<Set<T>>? onSelectionChanged;
  final Set<T> disabledValues;

  /// Requests removal of a value without changing the items or selection.
  /// The caller may remove that value from both collections in the next build.
  final ValueChanged<T>? onRemove;
  final bool enabled;
  final Widget? emptyState;
  final String? semanticLabel;
  final HeroSize size;
  final HeroTagVariant variant;

  void _select(T value, bool selected) {
    final next = switch (selectionMode) {
      HeroTagSelectionMode.none => selectedValues,
      HeroTagSelectionMode.single => {if (!selected) value},
      HeroTagSelectionMode.multiple => {
        ...selectedValues.where((entry) => entry != value),
        if (!selected) value,
      },
    };
    onSelectionChanged?.call(Set<T>.unmodifiable(next));
  }

  @override
  Widget build(BuildContext context) {
    assert(items.map((item) => item.value).toSet().length == items.length);
    final tokens = HeroTheme.of(context);
    final canSelect =
        selectionMode != HeroTagSelectionMode.none &&
        onSelectionChanged != null;
    final wrap = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items)
          _Tag(
            key: ValueKey(item.value),
            label: item.label,
            selected: selectedValues.contains(item.value),
            selectable: selectionMode != HeroTagSelectionMode.none,
            enabled:
                enabled && item.enabled && !disabledValues.contains(item.value),
            onSelect: canSelect
                ? () => _select(item.value, selectedValues.contains(item.value))
                : null,
            removeLabel: item.removable && onRemove != null
                ? item.removeLabel ?? 'Remove ${item.label}'
                : null,
            onRemove: onRemove == null ? null : () => onRemove!(item.value),
            tokens: tokens,
            size: size,
            variant: variant,
            child: item.child ?? Text(item.label),
          ),
      ],
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: items.isEmpty ? emptyState ?? const SizedBox.shrink() : wrap,
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    super.key,
    required this.label,
    required this.selected,
    required this.selectable,
    required this.enabled,
    required this.removeLabel,
    required this.onRemove,
    required this.size,
    required this.variant,
    required this.onSelect,
    required this.tokens,
    required this.child,
  });

  final String label;
  final bool selected;
  final bool selectable;
  final bool enabled;
  final VoidCallback? onSelect;
  final String? removeLabel;
  final VoidCallback? onRemove;
  final HeroTokens tokens;
  final HeroSize size;
  final HeroTagVariant variant;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final (height, inset, textSize) = switch (size) {
      HeroSize.small => (32.0, 8.0, 12.0),
      HeroSize.medium => (36.0, 10.0, 14.0),
      HeroSize.large => (44.0, 12.0, 16.0),
    };
    final foreground = enabled ? tokens.foreground : tokens.muted;
    final radius = BorderRadius.circular(tokens.controlRadius);
    final textStyle = TextStyle(
      color: foreground,
      fontSize: textSize,
      fontWeight: FontWeight.w500,
    );
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (selected) ...[
          Icon(Icons.check, color: foreground, size: textSize),
          const SizedBox(width: 4),
        ],
        Flexible(child: child),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected
            ? Color.alphaBlend(
                tokens.accent.withValues(alpha: .16),
                tokens.surface,
              )
            : variant == HeroTagVariant.surface
            ? tokens.surface
            : tokens.neutral,
        borderRadius: radius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: selectable
                ? MergeSemantics(
                    child: Semantics(
                      selected: selected,
                      child: HeroPressableFeedback(
                        semanticLabel: label,
                        onPressed: enabled ? onSelect : null,
                        style: ButtonStyle(
                          minimumSize: WidgetStatePropertyAll(Size(0, height)),
                          padding: WidgetStatePropertyAll(
                            EdgeInsets.symmetric(
                              horizontal: inset,
                              vertical: 6,
                            ),
                          ),
                          shape: WidgetStatePropertyAll(
                            RoundedRectangleBorder(borderRadius: radius),
                          ),
                          foregroundColor: WidgetStatePropertyAll(foreground),
                          textStyle: WidgetStatePropertyAll(textStyle),
                        ),
                        child: content,
                      ),
                    ),
                  )
                : Semantics(
                    container: true,
                    label: label,
                    enabled: enabled,
                    excludeSemantics: true,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: height),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: inset,
                          vertical: 6,
                        ),
                        child: DefaultTextStyle.merge(
                          style: textStyle,
                          child: content,
                        ),
                      ),
                    ),
                  ),
          ),
          if (removeLabel case final label?)
            MergeSemantics(
              child: HeroCloseButton(
                semanticLabel: label,
                onPressed: enabled ? onRemove : null,
              ),
            ),
        ],
      ),
    );
  }
}
