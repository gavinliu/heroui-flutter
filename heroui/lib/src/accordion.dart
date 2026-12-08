import 'package:flutter/material.dart';

import 'separator.dart';
import 'surface.dart';
import 'theme.dart';

enum HeroAccordionSelectionMode { single, multiple }

/// The plain list and raised surface appearances from HeroUI Native.
enum HeroAccordionVariant { defaultVariant, surface }

/// A section identified by its unique [value] within the accordion.
class HeroAccordionItem<T extends Object> {
  const HeroAccordionItem({
    required this.value,
    required this.title,
    required this.content,
    this.disabled = false,
    this.focusNode,
  });

  final T value;
  final Widget title;
  final Widget content;
  final bool disabled;
  final FocusNode? focusNode;
}

/// A controlled accordion. The caller owns the current [expandedValues].
///
/// In single mode, [expandedValues] must contain at most one value. Disabled
/// items can still be expanded by the caller, but their triggers cannot toggle.
class HeroAccordion<T extends Object> extends StatelessWidget {
  const HeroAccordion({
    super.key,
    required this.items,
    required this.expandedValues,
    required this.onChanged,
    this.selectionMode = HeroAccordionSelectionMode.single,
    this.variant = HeroAccordionVariant.defaultVariant,
    this.collapsible = true,
    this.hideSeparator = false,
  });

  final List<HeroAccordionItem<T>> items;
  final Set<T> expandedValues;
  final ValueChanged<Set<T>>? onChanged;
  final HeroAccordionSelectionMode selectionMode;
  final HeroAccordionVariant variant;

  /// Whether the user can close an open section by activating its trigger.
  final bool collapsible;
  final bool hideSeparator;

  void _toggle(T value) {
    final next = <T>{};
    final expanded = expandedValues.contains(value);
    if (selectionMode == HeroAccordionSelectionMode.multiple) {
      next.addAll(expandedValues);
      next.remove(value);
    }
    if (!expanded) next.add(value);
    if (!expanded || collapsible) onChanged?.call(Set<T>.unmodifiable(next));
  }

  @override
  Widget build(BuildContext context) {
    assert(items.map((item) => item.value).toSet().length == items.length);
    assert(
      selectionMode == HeroAccordionSelectionMode.multiple ||
          expandedValues.length <= 1,
      'A single-selection accordion accepts at most one expanded value.',
    );
    final surface = variant == HeroAccordionVariant.surface;
    final accordion = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index != 0 && !hideSeparator)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: surface ? 12 : 0),
              child: const HeroSeparator(),
            ),
          _AccordionSection(
            key: ValueKey(items[index].value),
            item: items[index],
            expanded: expandedValues.contains(items[index].value),
            surface: surface,
            onPressed: onChanged == null || items[index].disabled
                ? null
                : () => _toggle(items[index].value),
          ),
        ],
      ],
    );
    return surface
        ? HeroSurface(padding: EdgeInsets.zero, child: accordion)
        : accordion;
  }
}

class _AccordionSection<T extends Object> extends StatefulWidget {
  const _AccordionSection({
    super.key,
    required this.item,
    required this.expanded,
    required this.surface,
    required this.onPressed,
  });

  final HeroAccordionItem<T> item;
  final bool expanded;
  final bool surface;
  final VoidCallback? onPressed;

  @override
  State<_AccordionSection<T>> createState() => _AccordionSectionState<T>();
}

class _AccordionSectionState<T extends Object>
    extends State<_AccordionSection<T>> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final item = widget.item;
    final expanded = widget.expanded;
    final onPressed = widget.onPressed;
    final inset = widget.surface ? 20.0 : 12.0;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            expanded: expanded,
            enabled: onPressed != null,
            focusable: onPressed != null,
            focused: onPressed == null ? null : _focused,
            child: TextButton(
              focusNode: item.focusNode,
              onFocusChange: (focused) => setState(() => _focused = focused),
              onPressed: onPressed,
              style: ButtonStyle(
                alignment: AlignmentDirectional.centerStart,
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.disabled)
                      ? t.muted
                      : t.foreground,
                ),
                overlayColor: WidgetStatePropertyAll(t.accent.withAlpha(20)),
                side: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.focused)
                      ? BorderSide(color: t.accent, width: 2)
                      : BorderSide.none,
                ),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
                padding: WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: inset, vertical: 16),
                ),
              ),
              child: Row(
                children: [
                  Expanded(child: item.title),
                  const SizedBox(width: 16),
                  ExcludeSemantics(
                    child: AnimatedRotation(
                      turns: expanded ? -.5 : 0,
                      duration: duration,
                      child: const Icon(Icons.keyboard_arrow_down, size: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          alignment: Alignment.topCenter,
          child: expanded
              ? Padding(
                  padding: EdgeInsets.fromLTRB(inset, 0, inset, 16),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: t.foreground),
                    child: item.content,
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
