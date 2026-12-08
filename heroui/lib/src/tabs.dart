import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';

import 'theme.dart';

enum HeroTabsVariant { primary, secondary }

/// One tab and its associated panel in a [HeroTabs] group.
@immutable
class HeroTab<T extends Object> {
  const HeroTab({
    required this.value,
    required this.label,
    required this.panel,
    this.enabled = true,
  });

  final T value;
  final String label;
  final Widget panel;
  final bool enabled;
}

/// A controlled tab bar that shows the panel matching [value].
///
/// Each item must have a distinct value. [onChanged] requests a new value;
/// the selection changes only when the caller updates [value]. A null
/// callback makes the group read-only. Inactive panels are not mounted.
class HeroTabs<T extends Object> extends StatefulWidget {
  const HeroTabs({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.variant = HeroTabsVariant.primary,
    this.semanticLabel,
  });

  final List<HeroTab<T>> items;
  final T value;
  final ValueChanged<T>? onChanged;
  final HeroTabsVariant variant;
  final String? semanticLabel;

  @override
  State<HeroTabs<T>> createState() => _HeroTabsState<T>();
}

class _HeroTabsState<T extends Object> extends State<HeroTabs<T>> {
  static int _nextSemanticsId = 0;

  final _panelId = 'hero-tabs-panel-${_nextSemanticsId++}';
  final _nodes = <T, FocusNode>{};
  T? _focusHighlight;

  @override
  void initState() {
    super.initState();
    _revealSelectionAfterLayout();
  }

  @override
  void didUpdateWidget(covariant HeroTabs<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.value;
    if (oldWidget.value != value ||
        oldWidget.items.indexWhere((item) => item.value == value) !=
            widget.items.indexWhere((item) => item.value == value)) {
      _revealSelectionAfterLayout();
    }
    final values = widget.items.map((item) => item.value).toSet();
    for (final value in _nodes.keys.toList()) {
      if (!values.contains(value)) _nodes.remove(value)?.dispose();
    }
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _select(T value) {
    if (value != widget.value) widget.onChanged?.call(value);
  }

  List<T> get _enabled => [
    if (widget.onChanged != null)
      for (final item in widget.items)
        if (item.enabled) item.value,
  ];

  T? get _focused =>
      _nodes.entries.where((entry) => entry.value.hasFocus).firstOrNull?.key;

  void _activateFocused() {
    final value = _focused;
    if (value != null && _enabled.contains(value)) _select(value);
  }

  void _revealSelectionAfterLayout() {
    final value = widget.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.value == value) _reveal(value);
    });
  }

  void _reveal(T value) {
    final tab = _nodes[value]?.context;
    final renderObject = tab?.findRenderObject();
    if (tab != null && renderObject != null) {
      Scrollable.maybeOf(
        tab,
        axis: Axis.horizontal,
      )?.position.ensureVisible(renderObject, alignment: .5);
    }
  }

  void _move({int delta = 0, bool? last}) {
    final enabled = _enabled;
    final current = enabled.indexWhere((value) => value == _focused);
    if (current == -1) return;
    final next = last == null
        ? enabled[(current + delta) % enabled.length]
        : last
        ? enabled.last
        : enabled.first;
    _nodes[next]!.requestFocus();
    if (next != _focused) _reveal(next);
    _select(next);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final value = widget.value;
    if (items.isEmpty) return const SizedBox.shrink();
    assert(
      items.map((item) => item.value).toSet().length == items.length,
      'HeroTabs items must have distinct values.',
    );
    final tokens = HeroTheme.of(context);
    final primary = widget.variant == HeroTabsVariant.primary;
    final radius = BorderRadius.circular(tokens.surfaceRadius);
    final segment = HeroTheme.brightnessOf(context) == Brightness.dark
        ? tokens.surfaceTertiary
        : tokens.surface;
    final selected = items.where((item) => item.value == value).firstOrNull;

    final enabled = _enabled;
    final focused = _focused;
    final entry = enabled.contains(focused)
        ? focused
        : enabled.contains(value)
        ? value
        : enabled.firstOrNull;
    final forward = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: primary ? tokens.neutral : null,
            borderRadius: primary ? radius : null,
            border: primary
                ? null
                : Border(bottom: BorderSide(color: tokens.border)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.all(primary ? 3 : 0),
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                    _move(delta: forward),
                const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                    _move(delta: -forward),
                const SingleActivator(LogicalKeyboardKey.home): () =>
                    _move(last: false),
                const SingleActivator(LogicalKeyboardKey.end): () =>
                    _move(last: true),
                const SingleActivator(LogicalKeyboardKey.enter):
                    _activateFocused,
                const SingleActivator(LogicalKeyboardKey.space):
                    _activateFocused,
              },
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                role: SemanticsRole.tabBar,
                label: widget.semanticLabel,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    for (final item in items)
                      _trigger(
                        item,
                        enabled: item.enabled && widget.onChanged != null,
                        selected: item == selected,
                        traversalEntry: item.value == entry,
                        tokens: tokens,
                        primary: primary,
                        segment: segment,
                        radius: radius,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (selected != null) ...[
          const SizedBox(height: 8),
          Semantics(
            key: ValueKey(value),
            container: true,
            explicitChildNodes: true,
            role: SemanticsRole.tabPanel,
            identifier: _panelId,
            label: selected.label,
            child: selected.panel,
          ),
        ],
      ],
    );
  }

  Widget _trigger(
    HeroTab<T> item, {
    required bool enabled,
    required bool selected,
    required bool traversalEntry,
    required HeroTokens tokens,
    required bool primary,
    required Color segment,
    required BorderRadius radius,
  }) {
    final node = _nodes.putIfAbsent(
      item.value,
      () => FocusNode(debugLabel: item.label),
    )..skipTraversal = !traversalEntry;

    void activate() {
      node.requestFocus();
      _select(item.value);
    }

    return Semantics(
      key: ValueKey(item.value),
      container: true,
      role: SemanticsRole.tab,
      selected: selected,
      enabled: enabled,
      focusable: enabled,
      focused: enabled && node.hasFocus,
      label: item.label,
      onTap: enabled ? activate : null,
      onFocus: enabled ? node.requestFocus : null,
      controlsNodes: selected ? {_panelId} : null,
      child: FocusableActionDetector(
        focusNode: node,
        enabled: enabled,
        includeFocusSemantics: false,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onFocusChange: (_) {
          if (mounted) setState(() {});
        },
        onShowFocusHighlight: (show) {
          if (mounted && (show || _focusHighlight == item.value)) {
            setState(() => _focusHighlight = show ? item.value : null);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: enabled ? activate : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: primary && selected ? segment : null,
              borderRadius: primary ? radius : null,
              boxShadow: primary && selected
                  ? [
                      BoxShadow(
                        color: tokens.foreground.withValues(alpha: .10),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
              border: primary
                  ? null
                  : Border(
                      bottom: BorderSide(
                        color: selected ? tokens.accent : Colors.transparent,
                        width: 2,
                      ),
                    ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: primary ? radius : BorderRadius.circular(4),
                border: Border.all(
                  color: enabled && _focusHighlight == item.value
                      ? tokens.accent
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Opacity(
                opacity: enabled ? 1 : .5,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Center(
                      child: ExcludeSemantics(
                        child: Text(
                          item.label,
                          style: TextStyle(
                            color: selected ? tokens.foreground : tokens.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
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
