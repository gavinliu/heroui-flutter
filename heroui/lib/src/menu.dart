// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'popover.dart';
import 'separator.dart';
import 'theme.dart';

/// An entry in a [HeroMenu], [HeroMenuGroup], or [HeroSubMenu].
sealed class HeroMenuEntry<T extends Object> {
  const HeroMenuEntry();
}

/// A command. Activating an enabled item closes the menu and dispatches [value].
class HeroMenuItem<T extends Object> extends HeroMenuEntry<T> {
  const HeroMenuItem({
    required this.value,
    required this.label,
    this.description,
    this.enabled = true,
    this.selected,
  });

  final T value;
  final String label;
  final String? description;
  final bool enabled;

  /// A controlled choice, shown with a checkmark when true.
  /// Null represents a plain command rather than a selectable item. Selection
  /// is display-only: activating still closes the menu and lets the caller
  /// decide what to select before reopening.
  final bool? selected;
}

/// A non-interactive heading and an ordered group of menu entries.
class HeroMenuGroup<T extends Object> extends HeroMenuEntry<T> {
  const HeroMenuGroup({
    this.label,
    this.showSeparator = false,
    required this.entries,
  });

  final String? label;
  final bool showSeparator;
  final List<HeroMenuEntry<T>> entries;
}

/// A disclosure row that expands its entries inline in either presentation.
/// A branch collapses when a sibling opens. Expanding or collapsing it never
/// dispatches an action.
class HeroSubMenu<T extends Object> extends HeroMenuEntry<T> {
  const HeroSubMenu({
    required this.label,
    required this.entries,
    this.enabled = true,
  });

  final String label;
  final List<HeroMenuEntry<T>> entries;
  final bool enabled;
}

/// A menu of typed actions, shown using the shared anchored popover or sheet.
///
/// Attach the focus node and callback supplied by [triggerBuilder] to the
/// trigger control. The menu shows the entries given when it opens; rebuild the
/// trigger with updated entries to show a different selection the next time it
/// opens. Treat the entry lists as immutable. Dismissing never calls [onAction].
class HeroMenu<T extends Object> extends StatefulWidget {
  const HeroMenu({
    super.key,
    required this.triggerBuilder,
    required this.entries,
    required this.onAction,
    this.focusNode,
    this.semanticLabel = 'Menu',
    this.presentation = HeroPopoverPresentation.anchored,
    this.placement = HeroPopoverPlacement.bottom,
    this.alignment = HeroPopoverAlignment.start,
  });

  final HeroPopoverTriggerBuilder triggerBuilder;
  final List<HeroMenuEntry<T>> entries;
  final ValueChanged<T> onAction;
  final FocusNode? focusNode;
  final String semanticLabel;
  final HeroPopoverPresentation presentation;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;

  @override
  State<HeroMenu<T>> createState() => _HeroMenuState<T>();
}

class _HeroMenuState<T extends Object> extends State<HeroMenu<T>> {
  final _anchor = GlobalKey();
  final _ownFocus = FocusNode(debugLabel: 'HeroMenu trigger');
  PopupRoute<T>? _route;

  Future<void> _open({bool focusLast = false}) async {
    if (_route != null) return;
    final origin = _anchor.currentContext ?? context;
    final navigator = Navigator.of(origin);
    final entries = widget.entries;
    late final PopupRoute<T> route;
    route = HeroPopover.route<T>(
      origin,
      presentation: widget.presentation,
      placement: widget.placement,
      alignment: widget.alignment,
      constraints: const BoxConstraints(maxWidth: 300),
      semanticLabel: widget.semanticLabel,
      anchor: () => HeroPopover.anchorRectOf(_anchor.currentContext),
      returnFocus: widget.focusNode ?? _ownFocus,
      builder: (_, controller) => _MenuPanel<T>(
        entries: entries,
        controller: controller,
        focusLast: focusLast,
        onClose: ([result]) {
          if (mounted && route.isCurrent) navigator.pop<T>(result);
        },
      ),
    );
    setState(() => _route = route);
    try {
      final result = await navigator.push(route);
      if (mounted && identical(_route, route) && result != null) {
        widget.onAction(result);
      }
    } finally {
      await route.completed;
      if (mounted && identical(_route, route)) {
        setState(() => _route = null);
      }
    }
  }

  @override
  void dispose() {
    final route = _route;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
    _ownFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    key: _anchor,
    expanded: _route != null,
    child: Focus(
      canRequestFocus: false,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        if (key != LogicalKeyboardKey.arrowDown &&
            key != LogicalKeyboardKey.arrowUp) {
          return KeyEventResult.ignored;
        }
        _open(focusLast: key == LogicalKeyboardKey.arrowUp);
        return KeyEventResult.handled;
      },
      child: widget.triggerBuilder(
        context,
        _open,
        widget.focusNode ?? _ownFocus,
      ),
    ),
  );
}

class _MenuPanel<T extends Object> extends StatefulWidget {
  const _MenuPanel({
    required this.entries,
    required this.controller,
    required this.focusLast,
    required this.onClose,
  });

  final List<HeroMenuEntry<T>> entries;
  final ScrollController? controller;
  final bool focusLast;
  final void Function([T?]) onClose;

  @override
  State<_MenuPanel<T>> createState() => _MenuPanelState<T>();
}

class _MenuPanelState<T extends Object> extends State<_MenuPanel<T>> {
  final _fallback = FocusNode(debugLabel: 'HeroMenu panel');
  final _nodes = <String, FocusNode>{};
  final _branches = <String>{};
  final _enabled = <String>[];
  String? _openPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_enabled.isEmpty) {
        _fallback.requestFocus();
      } else {
        _focus(widget.focusLast ? _enabled.last : _enabled.first);
      }
    });
  }

  @override
  void dispose() {
    _fallback.dispose();
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _focus(String path) {
    final node = _nodes[path];
    final target = node?.context;
    if (target == null || !target.mounted || !_enabled.contains(path)) return;
    node!.requestFocus();
    // Reveal a clipped leading or trailing edge without moving a visible row.
    Scrollable.ensureVisible(
      target,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    );
    Scrollable.ensureVisible(
      target,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  bool _expanded(String path) =>
      _openPath == path || (_openPath?.startsWith('$path/') ?? false);

  String? _parentBranch(String path) {
    var end = path.lastIndexOf('/');
    while (end > 0) {
      final candidate = path.substring(0, end);
      if (_branches.contains(candidate)) return candidate;
      end = candidate.lastIndexOf('/');
    }
    return null;
  }

  void _collapse(String path) {
    setState(() => _openPath = _parentBranch(path));
    _focus(path);
  }

  void _expand(String path) {
    void enter() {
      if (!mounted || !_expanded(path)) return;
      final childIndex = _enabled.indexWhere(
        (child) => child.startsWith('$path/'),
      );
      _focus(childIndex < 0 ? path : _enabled[childIndex]);
    }

    if (_expanded(path)) {
      enter();
    } else {
      setState(() => _openPath = path);
      WidgetsBinding.instance.addPostFrameCallback((_) => enter());
    }
  }

  KeyEventResult _handleKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final current = _enabled.indexWhere(
      (path) => _nodes[path]!.hasPrimaryFocus,
    );
    final path = current < 0 ? null : _enabled[current];
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final open = rtl
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowRight;
    final close = rtl
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft;

    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.home ||
        key == LogicalKeyboardKey.end) {
      if (_enabled.isNotEmpty) {
        final next = switch (key) {
          LogicalKeyboardKey.home => 0,
          LogicalKeyboardKey.end => _enabled.length - 1,
          LogicalKeyboardKey.arrowDown => (current + 1) % _enabled.length,
          _ => current <= 0 ? _enabled.length - 1 : current - 1,
        };
        _focus(_enabled[next]);
      }
    } else if (key == open && path != null && _branches.contains(path)) {
      _expand(path);
    } else if (key == close && path != null) {
      final branch = _branches.contains(path) && _expanded(path)
          ? path
          : _parentBranch(path);
      if (branch == null) return KeyEventResult.ignored;
      _collapse(branch);
    } else if (key == LogicalKeyboardKey.escape) {
      if (event is KeyDownEvent) {
        final branch = _openPath;
        if (branch != null) {
          _collapse(branch);
        } else {
          widget.onClose();
        }
      }
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  List<Widget> _buildEntries(
    List<HeroMenuEntry<T>> entries,
    String prefix,
    int depth,
  ) {
    final widgets = <Widget>[];
    for (var index = 0; index < entries.length; index++) {
      final path = '$prefix/$index';
      switch (entries[index]) {
        case HeroMenuGroup<T>(
          :final label,
          :final entries,
          :final showSeparator,
        ):
          if (showSeparator) {
            widgets.add(
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: HeroSeparator(),
              ),
            );
          }
          if (label != null) {
            widgets.add(
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  12 + depth * 16,
                  8,
                  12,
                  4,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: HeroTheme.of(context).muted,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            );
          }
          widgets.addAll(_buildEntries(entries, path, depth));
        case HeroMenuItem<T>(
          :final label,
          :final value,
          :final description,
          :final enabled,
          :final selected,
        ):
          widgets.add(
            _row(
              path,
              label,
              depth,
              description: description,
              selected: selected,
              onTap: enabled ? () => widget.onClose(value) : null,
            ),
          );
        case HeroSubMenu<T>(:final label, :final entries, :final enabled):
          final expanded = _expanded(path);
          _branches.add(path);
          widgets.add(
            _row(
              path,
              label,
              depth,
              expanded: expanded,
              onTap: enabled
                  ? () => expanded ? _collapse(path) : _expand(path)
                  : null,
            ),
          );
          if (expanded) widgets.addAll(_buildEntries(entries, path, depth + 1));
      }
    }
    return widgets;
  }

  Widget _row(
    String path,
    String label,
    int depth, {
    String? description,
    bool? selected,
    bool? expanded,
    VoidCallback? onTap,
  }) {
    final enabled = onTap != null;
    if (enabled) _enabled.add(path);
    final tokens = HeroTheme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final icon = expanded != null
        ? expanded
              ? Icons.keyboard_arrow_down
              : rtl
              ? Icons.keyboard_arrow_left
              : Icons.keyboard_arrow_right
        : selected == true
        ? Icons.check
        : null;

    return Semantics(
      key: ValueKey(path),
      container: true,
      role: SemanticsRole.menuItem,
      enabled: enabled,
      selected: selected,
      expanded: expanded,
      onTap: onTap,
      child: InkWell(
        focusNode: enabled
            ? _nodes.putIfAbsent(path, () => FocusNode(debugLabel: label))
            : null,
        canRequestFocus: enabled,
        onTap: onTap,
        excludeFromSemantics: true,
        focusColor: tokens.accent.withValues(alpha: 0.20),
        hoverColor: tokens.neutral,
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(12 + depth * 16, 8, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: enabled ? tokens.foreground : tokens.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (description != null)
                        Text(
                          description,
                          style: TextStyle(color: tokens.muted, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(
                    icon,
                    color: selected == true ? tokens.accent : tokens.muted,
                    size: 20,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _enabled.clear();
    _branches.clear();
    final children = _buildEntries(widget.entries, '', 0);
    return SizedBox(
      width: widget.controller == null ? 300 : null,
      child: Semantics(
        role: SemanticsRole.menu,
        container: true,
        explicitChildNodes: true,
        child: Focus(
          focusNode: _fallback,
          skipTraversal: true,
          onKeyEvent: _handleKey,
          child: SingleChildScrollView(
            controller: widget.controller,
            primary: false,
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
