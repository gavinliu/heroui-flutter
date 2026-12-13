import 'dart:async';
import 'dart:math' as math;

// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show
        BoxHitTestResult,
        OverflowBoxFit,
        RenderAbstractViewport,
        RenderProxyBox;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'animation_curve.dart';
import 'bottom_sheet.dart';
import 'chevron_mark.dart';
import 'controlled_dismissal.dart';
import 'popover.dart';
import 'popover_panel.dart' show HeroPopoverOpacity, HeroPopoverSurface;
import 'press_gesture.dart';
import 'separator.dart';
import 'spring_curve.dart';
import 'spring_height.dart';
import 'theme.dart';
import 'theme_background.dart';

part 'menu_submenu.dart';
part 'menu_press.dart';

/// An entry in a [HeroMenu], [HeroMenuGroup], or [HeroSubMenu].
sealed class HeroMenuEntry<T extends Object> {
  const HeroMenuEntry();
}

enum HeroMenuIndicator { checkmark, dot }

enum HeroMenuSelectionMode { none, single, multiple }

/// Controls the scale and highlight of a pressed menu item independently.
@immutable
class HeroMenuItemMotion {
  const HeroMenuItemMotion({
    this.enabled = true,
    this.scale = .98,
    this.scaleDuration = const Duration(milliseconds: 150),
    this.scaleCurve = heroNativeEaseInOutQuad,
    this.highlightColor,
    this.highlightDuration = const Duration(milliseconds: 150),
    this.highlightCurve = heroNativeEaseInOutQuad,
  }) : assert(scale >= 0 && scale < double.infinity);

  /// When false, the highlight responds immediately and the row keeps its size.
  final bool enabled;

  /// Pressed scale for root menu items. Submenu items keep their size.
  final double scale;
  final Duration scaleDuration, highlightDuration;
  final Curve scaleCurve, highlightCurve;

  /// Overrides the item or theme highlight. Use a transparent color for
  /// scale-only feedback.
  final Color? highlightColor;
}

/// A command that dispatches [value] when activated.
class HeroMenuItem<T extends Object> extends HeroMenuEntry<T> {
  const HeroMenuItem({
    required this.value,
    required this.label,
    this.description,
    this.leading,
    this.leadingTopInset,
    this.trailing,
    this.destructive = false,
    this.enabled = true,
    this.selected,
    this.indicator = HeroMenuIndicator.checkmark,
    this.selectedIndicator,
    this.indicatorAtStart = false,
    this.pressColor,
    this.motion = const HeroMenuItemMotion(),
    this.closeOnSelect,
  }) : assert(
         leadingTopInset == null ||
             (leadingTopInset >= 0 && leadingTopInset < double.infinity),
       );

  final T value;
  final String label;
  final String? description;
  final Widget? leading;

  /// Aligns the leading content to the row top with this inset, if set.
  final double? leadingTopInset;

  /// Supplementary content at the end of the row, such as a shortcut label.
  final Widget? trailing;
  final bool destructive;
  final bool enabled;

  /// A controlled choice, shown with a checkmark when true. A selectable
  /// group supplies the selected state for its own entries.
  final bool? selected;
  final HeroMenuIndicator indicator;

  /// Replaces the default mark when this choice is selected.
  final Widget? selectedIndicator;
  final bool indicatorAtStart;

  /// Overrides the color shown while holding the row.
  final Color? pressColor;
  final HeroMenuItemMotion motion;

  /// Overrides the menu-wide dismissal behavior for this command.
  final bool? closeOnSelect;
}

/// A decorative separator between rows of a [HeroMenu].
class HeroMenuDivider<T extends Object> extends HeroMenuEntry<T> {
  const HeroMenuDivider({
    this.variant = HeroSeparatorVariant.thin,
    this.opacity = 1,
    this.horizontalInset = 0,
    this.spaceAbove = 0,
    this.spaceBelow = 0,
  }) : assert(opacity >= 0 && opacity <= 1),
       assert(spaceAbove >= 0 && spaceBelow >= 0);

  final HeroSeparatorVariant variant;
  final double opacity;
  final double horizontalInset;
  final double spaceAbove, spaceBelow;
}

/// A heading and an ordered group of commands or selectable entries.
class HeroMenuGroup<T extends Object> extends HeroMenuEntry<T> {
  const HeroMenuGroup({
    this.label,
    this.showSeparator = false,
    this.spacing = 0,
    this.labelSpacing = 4,
    this.selectionMode = HeroMenuSelectionMode.none,
    this.selectedValues,
    this.defaultSelectedValues = const {},
    this.onSelectionChanged,
    this.enabled = true,
    this.disabledValues = const {},
    this.disallowEmptySelection = false,
    this.closeOnSelect,
    required this.entries,
  }) : assert(spacing >= 0 && spacing < double.infinity),
       assert(labelSpacing >= 0 && labelSpacing < double.infinity);

  final String? label;
  final bool showSeparator;
  final double spacing;
  final double labelSpacing;
  final List<HeroMenuEntry<T>> entries;
  final HeroMenuSelectionMode selectionMode;

  /// The current selection of a caller-managed group.
  final Set<T>? selectedValues;

  /// The selection used when an internally managed group mounts in the menu.
  final Set<T> defaultSelectedValues;

  /// Receives an immutable snapshot when an item changes the selection.
  final ValueChanged<Set<T>>? onSelectionChanged;
  final Set<T> disabledValues;
  final bool enabled;

  /// Keeps an already-selected item from being cleared in single mode.
  final bool disallowEmptySelection;

  /// Whether selecting an item closes the menu. Items may override this.
  /// Single-select groups close by default and multi-select groups stay open.
  final bool? closeOnSelect;
}

/// Non-interactive content displayed alongside the menu commands.
class HeroMenuHeader<T extends Object> extends HeroMenuEntry<T> {
  const HeroMenuHeader({required this.child});

  final Widget child;
}

/// A disclosure row that presents its children above the menu.
/// Opening or closing a branch never dispatches an action.
class HeroSubMenu<T extends Object> extends HeroMenuEntry<T> {
  const HeroSubMenu({
    required this.label,
    required this.entries,
    this.enabled = true,
    this.leading,
    this.indicatorAtStart = false,
    this.background = defaultHeroThemeBackground,
  });

  final String label;
  final List<HeroMenuEntry<T>> entries;
  final bool enabled;
  final Widget? leading;
  final bool indicatorAtStart;
  final Widget? background;
}

/// A menu of typed actions, shown using the shared anchored popover or sheet.
///
/// Attach the focus node and callback supplied by [triggerBuilder] to the
/// trigger control. Treat entry lists as immutable. Replacing [entries]
/// updates the visible menu. Dismissing never
/// calls [onAction].
class HeroMenu<T extends Object> extends StatefulWidget {
  const HeroMenu({
    super.key,
    required this.triggerBuilder,
    required this.entries,
    required this.onAction,
    this.isOpen,
    this.isDefaultOpen = false,
    this.onOpenChange,
    this.focusNode,
    this.semanticLabel = 'Menu',
    this.presentation = HeroPopoverPresentation.anchored,
    this.placement = HeroPopoverPlacement.bottom,
    this.alignment = HeroPopoverAlignment.center,
    this.closeOnSelect = true,
    this.width = 300,
    this.background = defaultHeroThemeBackground,
    this.overlay,
    this.motion = const HeroPopoverMotion(),
  }) : assert(width > 0 && width < double.infinity);

  final HeroPopoverTriggerBuilder triggerBuilder;
  final List<HeroMenuEntry<T>> entries;
  final ValueChanged<T> onAction;

  /// The caller-owned open state. Leave null to manage visibility locally.
  final bool? isOpen;

  /// Whether an uncontrolled menu starts open.
  final bool isDefaultOpen;

  /// Reports requests to open and close. Update [isOpen] when supplying it.
  /// A sheet reports dismissal by the barrier, back navigation, or a drag
  /// after its closing transition.
  final ValueChanged<bool>? onOpenChange;

  final FocusNode? focusNode;
  final String semanticLabel;
  final HeroPopoverPresentation presentation;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;
  final bool closeOnSelect;

  /// Width of the anchored panel, bounded by the available viewport.
  final double width;
  final Widget? background;

  /// Optional overlay for anchored presentation.
  final Widget? overlay;

  /// Transitions for the anchored content and overlay.
  final HeroPopoverMotion motion;

  @override
  State<HeroMenu<T>> createState() => _HeroMenuState<T>();
}

class _MenuPath {
  const _MenuPath(this.parent, this.segment);

  final _MenuPath? parent;
  final (Type, Object?, int) segment;

  bool isWithin(_MenuPath ancestor) {
    for (_MenuPath? path = this; path != null; path = path.parent) {
      if (path == ancestor) return true;
    }
    return false;
  }

  HeroMenuEntry<T>? findIn<T extends Object>(List<HeroMenuEntry<T>> entries) {
    if (parent case final path?) {
      switch (path.findIn(entries)) {
        case HeroMenuGroup<T>(entries: final children) ||
            HeroSubMenu<T>(enabled: true, entries: final children):
          entries = children;
        default:
          return null;
      }
    }
    for (final (path, entry) in _menuPaths(entries, parent)) {
      if (path.segment == segment) return entry;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is _MenuPath && other.parent == parent && other.segment == segment;

  @override
  int get hashCode => Object.hash(parent, segment);
}

Iterable<(_MenuPath, HeroMenuEntry<T>)> _menuPaths<T extends Object>(
  List<HeroMenuEntry<T>> entries,
  _MenuPath? parent,
) sync* {
  final occurrences = <(Type, Object?), int>{};
  for (final entry in entries) {
    final (kind, identity) = switch (entry) {
      HeroMenuItem<T>(:final value) => (HeroMenuItem, value),
      HeroSubMenu<T>(:final label) => (HeroSubMenu, label),
      HeroMenuGroup<T>(:final label) => (HeroMenuGroup, label),
      HeroMenuHeader<T>() => (HeroMenuHeader, null),
      HeroMenuDivider<T>() => (HeroMenuDivider, null),
    };
    final occurrence = occurrences.update(
      (kind, identity),
      (count) => count + 1,
      ifAbsent: () => 0,
    );
    yield (_MenuPath(parent, (kind, identity, occurrence)), entry);
  }
}

class _HeroMenuState<T extends Object> extends State<HeroMenu<T>> {
  final _anchor = GlobalKey();
  final _ownFocus = FocusNode(debugLabel: 'HeroMenu trigger');
  PopupRoute<T>? _route;
  ValueNotifier<List<HeroMenuEntry<T>>>? _openEntries;
  late bool _localOpen;
  bool _closingFromState = false;
  bool _dismissedWhileOpen = false;
  bool _focusLastOnOpen = false;

  bool get _isOpen => widget.isOpen ?? _localOpen;

  @override
  void initState() {
    super.initState();
    _localOpen = widget.isDefaultOpen;
    if (_isOpen) _syncAfterLayout();
  }

  @override
  void didUpdateWidget(covariant HeroMenu<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasOpen = oldWidget.isOpen ?? _localOpen;
    if (oldWidget.isOpen != null && widget.isOpen == null) _localOpen = false;
    if (_isOpen != wasOpen) {
      _dismissedWhileOpen = false;
      _syncAfterLayout();
    }

    final openEntries = _openEntries;
    if (openEntries == null || identical(widget.entries, oldWidget.entries)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(_openEntries, openEntries)) {
        openEntries.value = widget.entries;
      }
    });
  }

  void _requestOpen(bool open, {bool focusLast = false}) {
    if (!mounted || _isOpen == open) return;
    if (open) _focusLastOnOpen = focusLast;
    if (widget.isOpen == null) {
      setState(() => _localOpen = open);
      if (open && _route == null) {
        _present();
      } else {
        _syncAfterLayout();
      }
    }
    widget.onOpenChange?.call(open);
  }

  void _toggle() {
    if (mounted) _requestOpen(!_isOpen);
  }

  void _syncAfterLayout() {
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = _route;
      if (_isOpen) {
        if (route == null && !_dismissedWhileOpen) _present();
      } else if (route != null) {
        _closingFromState = true;
        if (route.isCurrent && !route.willHandlePopInternally) {
          route.navigator!.pop();
        } else if (route.isActive) {
          route.navigator?.removeRoute(route);
        }
      }
    });
    binding.ensureVisualUpdate();
  }

  void _reportDismissal(PopupRoute<T> route) {
    if (!mounted ||
        !identical(route, _route) ||
        _closingFromState ||
        !_isOpen) {
      return;
    }
    setState(() {
      _dismissedWhileOpen = widget.isOpen != null;
      if (widget.isOpen == null) _localOpen = false;
    });
    widget.onOpenChange?.call(false);
  }

  void _present() {
    final origin = _anchor.currentContext ?? context;
    final navigator = Navigator.of(origin);
    final entries = ValueNotifier(widget.entries);
    final returnFocus = widget.focusNode ?? _ownFocus;
    final focusLast = _focusLastOnOpen;
    _focusLastOnOpen = false;
    final anchored = widget.presentation == HeroPopoverPresentation.anchored;
    late final PopupRoute<T> route;
    var subMenuOpen = false;
    Widget panel({required bool anchored}) => ValueListenableBuilder(
      valueListenable: entries,
      builder: (_, items, _) => _MenuPanel<T>(
        entries: items,
        currentEntries: () => widget.entries,
        anchored: anchored,
        width: widget.width,
        focusLast: focusLast,
        background: widget.background,
        canActivate: () => mounted && route.isCurrent,
        onSubMenuChanged: (open) => subMenuOpen = open,
        onClose: ([result, dismiss]) {
          if (!mounted || !route.isCurrent) return;
          final close = result == null || (dismiss ?? widget.closeOnSelect);
          if (close && widget.isOpen == null) {
            navigator.pop<T>(result);
          } else {
            if (result != null) widget.onAction(result);
            if (close && route.isActive) _requestOpen(false);
          }
        },
      ),
    );
    route = !anchored
        ? HeroBottomSheet.route<T>(
            origin,
            detents: const [HeroSheetDetent.auto],
            semanticLabel: widget.semanticLabel,
            returnFocus: returnFocus,
            background: widget.background,
            builder: (_, _) => panel(anchored: false),
          )
        : HeroPopover.route<T>(
            origin,
            presentation: HeroPopoverPresentation.anchored,
            placement: widget.placement,
            alignment: widget.alignment,
            constraints: BoxConstraints(maxWidth: widget.width),
            semanticLabel: widget.semanticLabel,
            decorateSurface: false,
            flipOnCollision: false,
            fadeOnlyOnExit: () => subMenuOpen,
            overlay: widget.overlay,
            motion: widget.motion,
            anchor: () => HeroPopover.anchorRectOf(_anchor.currentContext),
            returnFocus: returnFocus,
            builder: (_, _) => panel(anchored: true),
          );
    if (route case final ControlledDismissal<T> dismissal) {
      dismissal.shouldRequestDismissal = () => mounted && widget.isOpen == true;
      dismissal.onDismissRequested = () => _requestOpen(false);
    }
    _route = route;
    _openEntries = entries;
    unawaited(
      navigator.push(route).then((result) {
        try {
          if (mounted && identical(_route, route) && result != null) {
            widget.onAction(result);
          }
        } finally {
          if (anchored) _reportDismissal(route);
        }
      }),
    );
    if (!anchored) {
      unawaited(route.completed.then((_) => _reportDismissal(route)));
    }
    unawaited(
      route.completed.then((_) {
        entries.dispose();
        if (mounted && identical(_route, route)) {
          _route = null;
          _openEntries = null;
          _closingFromState = false;
          if (_isOpen && !_dismissedWhileOpen) _syncAfterLayout();
        }
      }),
    );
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
    expanded: _isOpen && !_dismissedWhileOpen,
    child: Focus(
      canRequestFocus: false,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        if (key != LogicalKeyboardKey.arrowDown &&
            key != LogicalKeyboardKey.arrowUp) {
          return KeyEventResult.ignored;
        }
        _requestOpen(true, focusLast: key == LogicalKeyboardKey.arrowUp);
        return KeyEventResult.handled;
      },
      child: widget.triggerBuilder(
        context,
        _toggle,
        widget.focusNode ?? _ownFocus,
      ),
    ),
  );
}

class _MenuPanel<T extends Object> extends StatefulWidget {
  const _MenuPanel({
    required this.entries,
    required this.currentEntries,
    required this.anchored,
    required this.width,
    required this.focusLast,
    required this.background,
    required this.canActivate,
    required this.onSubMenuChanged,
    required this.onClose,
  });

  final List<HeroMenuEntry<T>> entries;
  final List<HeroMenuEntry<T>> Function() currentEntries;
  final double width;
  final bool anchored;
  final bool focusLast;
  final Widget? background;
  final bool Function() canActivate;
  final ValueChanged<bool> onSubMenuChanged;
  final void Function([T?, bool?]) onClose;

  @override
  State<_MenuPanel<T>> createState() => _MenuPanelState<T>();
}

typedef _MenuGroupScope<T extends Object> = (_MenuPath, HeroMenuGroup<T>);

class _MenuPanelState<T extends Object> extends State<_MenuPanel<T>> {
  final _fallback = FocusNode(debugLabel: 'HeroMenu panel');
  final _nodes = <_MenuPath, FocusNode>{};
  final _branches = <_MenuPath>{};
  final _enabled = <_MenuPath>[];
  Map<_MenuPath, Set<T>> _localGroupSelections = {};
  _MenuPath? _openPath;
  Timer? _settleTimer;
  bool _canScale = false;

  bool get _anchored => widget.anchored;

  @override
  void initState() {
    super.initState();
    _syncGroupSelections();
    if (_anchored) {
      _settleTimer = Timer(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => _canScale = true);
      });
    }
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
  void didUpdateWidget(_MenuPanel<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.entries, oldWidget.entries)) _syncGroupSelections();
    var remaining = _openPath;
    while (remaining != null) {
      if (remaining.findIn(widget.entries) case HeroSubMenu<T>(enabled: true)) {
        break;
      }
      remaining = _parentBranch(remaining);
    }
    if (remaining == _openPath) return;

    final next = remaining;
    _openPath = next;
    widget.onSubMenuChanged(next != null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _openPath != next) return;
      if (next != null) {
        _focusBranch(next);
      } else if (_enabled.isNotEmpty) {
        _focus(_enabled.first);
      } else {
        _fallback.requestFocus();
      }
    });
  }

  void _syncGroupSelections() {
    final selections = <_MenuPath, Set<T>>{};
    void visit(List<HeroMenuEntry<T>> entries, _MenuPath? parent) {
      for (final (path, entry) in _menuPaths(entries, parent)) {
        switch (entry) {
          case HeroMenuGroup<T>(:final entries, :final defaultSelectedValues):
            selections[path] =
                _localGroupSelections[path] ??
                Set<T>.unmodifiable(defaultSelectedValues);
            visit(entries, path);
          case HeroSubMenu<T>(:final entries):
            visit(entries, path);
          default:
            break;
        }
      }
    }

    // Submenus retain their group state while a branch is collapsed.
    visit(widget.entries, null);
    _localGroupSelections = selections;
  }

  Set<T> _groupSelection(_MenuPath path, HeroMenuGroup<T> group) =>
      group.selectedValues ??
      _localGroupSelections[path] ??
      group.defaultSelectedValues;

  _MenuGroupScope<T>? _ancestorGroup(
    _MenuPath path,
    List<HeroMenuEntry<T>> entries,
  ) {
    for (var parent = path.parent; parent != null; parent = parent.parent) {
      if (parent.segment.$1 != HeroMenuGroup) continue;
      if (parent.findIn(entries) case final HeroMenuGroup<T> group) {
        return (parent, group);
      }
    }
    return null;
  }

  bool _groupAllows(HeroMenuGroup<T>? group, T value) =>
      group == null || (group.enabled && !group.disabledValues.contains(value));

  void _activateItem(_MenuPath path) {
    if (!widget.canActivate() || !_canInteractWith(path)) return;
    final entries = widget.currentEntries();
    final entry = path.findIn(entries);
    if (entry is! HeroMenuItem<T> || !entry.enabled) return;

    final scope = _ancestorGroup(path, entries);
    final value = entry.value;
    bool? close = entry.closeOnSelect;
    if (scope case (final groupPath, final group)) {
      if (!_groupAllows(group, value)) return;
      final mode = group.selectionMode;
      if (mode != HeroMenuSelectionMode.none) {
        final current = _groupSelection(groupPath, group);
        final selected = current.contains(value);
        final single = mode == HeroMenuSelectionMode.single;
        if (single && selected && group.disallowEmptySelection) return;
        final updated = <T>{if (!single) ...current};
        if (selected) {
          updated.remove(value);
        } else {
          updated.add(value);
        }
        final selection = Set<T>.unmodifiable(updated);
        if (group.selectedValues == null) {
          setState(() => _localGroupSelections[groupPath] = selection);
        }
        group.onSelectionChanged?.call(selection);
        close ??= group.closeOnSelect ?? single;
      } else {
        close ??= group.closeOnSelect;
      }
    }
    widget.onClose(value, close);
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    _fallback.dispose();
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _focus(_MenuPath path) {
    final node = _nodes[path];
    final target = node?.context;
    if (target == null || !target.mounted || !_enabled.contains(path)) return;
    node!.requestFocus();
    final render = target.findRenderObject();
    if (render == null || RenderAbstractViewport.maybeOf(render) == null) {
      return;
    }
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

  bool _expanded(_MenuPath path) => _openPath?.isWithin(path) ?? false;

  bool _canInteractWith(_MenuPath path) {
    final parent = _parentBranch(path);
    if (parent != null && !_expanded(parent)) return false;
    final branch = _openPath;
    return branch == null || branch.isWithin(path) || path.isWithin(branch);
  }

  _MenuPath? _parentBranch(_MenuPath path) {
    for (
      var candidate = path.parent;
      candidate != null;
      candidate = candidate.parent
    ) {
      if (_branches.contains(candidate)) return candidate;
    }
    return null;
  }

  void _collapse(_MenuPath path) {
    _setOpenPath(_parentBranch(path));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus(path);
    });
  }

  void _focusBranch(_MenuPath path) {
    if (!mounted || !_expanded(path)) return;
    final childIndex = _enabled.indexWhere(
      (child) => child != path && child.isWithin(path),
    );
    _focus(childIndex < 0 ? path : _enabled[childIndex]);
  }

  void _expand(_MenuPath path) {
    if (!_canInteractWith(path)) return;
    final entry = path.findIn(widget.currentEntries());
    if (entry is! HeroSubMenu<T> || !entry.enabled) return;
    if (_expanded(path)) {
      _focusBranch(path);
    } else {
      _setOpenPath(path);
    }
  }

  void _setOpenPath(_MenuPath? path) {
    setState(() => _openPath = path);
    widget.onSubMenuChanged(path != null);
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
    _MenuPath? parent,
    int depth, {
    double spacing = 0,
    _MenuGroupScope<T>? scope,
  }) {
    final android = Theme.of(context).platform == TargetPlatform.android;
    final widgets = <Widget>[];
    for (final (index, (path, entry)) in _menuPaths(entries, parent).indexed) {
      if (index > 0 && spacing > 0) widgets.add(SizedBox(height: spacing));
      switch (entry) {
        case HeroMenuHeader<T>(:final child):
          widgets.add(child);
        case HeroMenuDivider<T>(
          :final variant,
          :final opacity,
          :final horizontalInset,
          :final spaceAbove,
          :final spaceBelow,
        ):
          final color = HeroTheme.of(context).separator;
          final separator = Padding(
            padding: EdgeInsets.only(top: spaceAbove, bottom: spaceBelow),
            child: HeroSeparator(
              variant: variant,
              color: color.withValues(alpha: color.a * opacity),
            ),
          );
          widgets.add(
            LayoutBuilder(
              builder: (_, constraints) {
                final width = math.max(
                  0.0,
                  constraints.maxWidth - 2 * horizontalInset,
                );
                return OverflowBox(
                  minWidth: width,
                  maxWidth: width,
                  fit: OverflowBoxFit.deferToChild,
                  child: separator,
                );
              },
            ),
          );
        case HeroMenuGroup<T>(
          :final label,
          :final entries,
          :final showSeparator,
          :final spacing,
          :final labelSpacing,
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
                  12,
                  0,
                  12,
                  labelSpacing,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: HeroTheme.of(context).muted,
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: android ? FontWeight.w400 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            );
          }
          widgets.addAll(
            _buildEntries(
              entries,
              path,
              depth,
              spacing: spacing,
              scope: (path, entry),
            ),
          );
        case HeroMenuItem<T>(
          :final value,
          :final label,
          :final description,
          :final leading,
          :final leadingTopInset,
          :final trailing,
          :final destructive,
          :final enabled,
          :final selected,
          :final indicator,
          :final selectedIndicator,
          :final indicatorAtStart,
          :final pressColor,
          :final motion,
        ):
          var checked = selected;
          if (scope case (
            final groupPath,
            final group,
          ) when group.selectionMode != HeroMenuSelectionMode.none) {
            checked = _groupSelection(groupPath, group).contains(value);
          }
          widgets.add(
            _row(
              path,
              label,
              depth,
              description: description,
              leading: leading,
              leadingTopInset: leadingTopInset,
              trailing: trailing,
              destructive: destructive,
              dimmed: !enabled,
              selected: checked,
              indicator: indicator,
              selectedIndicator: selectedIndicator,
              indicatorAtStart: indicatorAtStart,
              pressColor: pressColor,
              motion: motion,
              onTap: enabled && _groupAllows(scope?.$2, value)
                  ? () => _activateItem(path)
                  : null,
            ),
          );
        case HeroSubMenu<T>(
          :final label,
          :final entries,
          :final enabled,
          :final leading,
          :final indicatorAtStart,
          :final background,
        ):
          final expanded = _expanded(path);
          _branches.add(path);
          final trigger = _row(
            path,
            label,
            depth,
            leading: leading,
            dimmed: !enabled,
            expanded: expanded,
            indicatorAtStart: indicatorAtStart,
            onTap: enabled
                ? () {
                    if (!_canInteractWith(path)) return;
                    if (_expanded(path)) {
                      _collapse(path);
                    } else {
                      _expand(path);
                    }
                  }
                : null,
          );
          final children = expanded
              ? _buildEntries(entries, path, depth + 1, scope: scope)
              : const <Widget>[];
          widgets.add(
            _FloatingSubMenu(
              key: ValueKey(path),
              trigger: trigger,
              triggerFocus: _nodes[path],
              onPresented: () => _focusBranch(path),
              constrainToViewport: !_anchored,
              background:
                  expanded &&
                      _openPath != path &&
                      identical(background, defaultHeroThemeBackground)
                  ? null
                  : background,
              content: expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    )
                  : null,
            ),
          );
      }
    }
    return widgets;
  }

  Widget _row(
    _MenuPath path,
    String label,
    int depth, {
    String? description,
    Widget? leading,
    double? leadingTopInset,
    Widget? trailing,
    bool destructive = false,
    bool dimmed = false,
    bool? selected,
    bool? expanded,
    HeroMenuIndicator indicator = HeroMenuIndicator.checkmark,
    Widget? selectedIndicator,
    bool indicatorAtStart = false,
    Color? pressColor,
    HeroMenuItemMotion motion = const HeroMenuItemMotion(),
    VoidCallback? onTap,
  }) {
    final inactive = !_canInteractWith(path);
    final enabled = onTap != null && !inactive;
    if (enabled) _enabled.add(path);
    final tokens = HeroTheme.of(context);
    final android = Theme.of(context).platform == TargetPlatform.android;
    final labelColor = onTap == null && !dimmed
        ? tokens.muted
        : destructive
        ? tokens.danger
        : tokens.foreground;
    final mark = expanded != null
        ? _SubMenuChevron(color: tokens.muted)
        : selected == true || (selected != null && indicatorAtStart)
        ? SizedBox(
            width: 20,
            height: 20,
            child: selected == true
                ? Center(
                    child:
                        selectedIndicator ??
                        (indicator == HeroMenuIndicator.dot
                            ? SizedBox.square(
                                dimension: 8,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: tokens.muted,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              )
                            : CustomPaint(
                                size: const Size.square(16),
                                painter: _MenuCheckPainter(tokens.muted),
                              )),
                  )
                : null,
          )
        : null;

    final row = Semantics(
      key: ValueKey(path),
      container: true,
      role: SemanticsRole.menuItem,
      enabled: enabled,
      selected: selected,
      expanded: expanded,
      onTap: enabled ? onTap : null,
      child: _MenuPress(
        focusNode: enabled
            ? _nodes.putIfAbsent(path, () => FocusNode(debugLabel: label))
            : null,
        onTap: enabled ? onTap : null,
        focusColor: tokens.accent.withValues(alpha: 0.20),
        hoverColor: tokens.neutral,
        radius: tokens.controlRadius,
        pressColor: expanded != null
            ? null
            : motion.highlightColor ??
                  pressColor ??
                  (destructive
                      ? tokens.dangerSoft.withValues(alpha: .1)
                      : tokens.neutral),
        scaleOnPress: expanded == null && depth == 0,
        motion: motion,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(10, 8, 10, 8),
            child: Row(
              crossAxisAlignment: leadingTopInset != null
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                if (leading != null) ...[
                  Padding(
                    padding: EdgeInsets.only(top: leadingTopInset ?? 0),
                    child: IconTheme.merge(
                      data: IconThemeData(
                        size: 16,
                        color: destructive && (enabled || dimmed)
                            ? tokens.danger
                            : tokens.muted,
                      ),
                      child: ExcludeSemantics(child: leading),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (indicatorAtStart && mark != null) ...[
                  mark,
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: labelColor,
                          fontSize: 16,
                          height: 1.5,
                          fontWeight: android
                              ? FontWeight.w400
                              : FontWeight.w500,
                        ),
                      ),
                      if (description != null)
                        Text(
                          description,
                          style: TextStyle(
                            color: tokens.muted,
                            fontSize: 14,
                            height: 1.375,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!indicatorAtStart && mark != null) ...[
                  const SizedBox(width: 10),
                  mark,
                ],
                if (trailing != null) ...[const SizedBox(width: 10), trailing],
              ],
            ),
          ),
        ),
      ),
    );
    final opacity = inactive ? .4 : (dimmed ? .5 : 1.0);
    return Opacity(opacity: opacity, child: row);
  }

  @override
  Widget build(BuildContext context) {
    _enabled.clear();
    _branches.clear();
    final children = _buildEntries(widget.entries, null, 0);
    final branch = _openPath;
    final list = Padding(
      padding: _anchored
          ? const EdgeInsets.symmetric(horizontal: 6, vertical: 12)
          : const EdgeInsets.fromLTRB(12, 0, 12, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    final content = Stack(
      children: [
        list,
        if (branch != null)
          Positioned.fill(
            child: HeroPressGestureDetector(
              onTap: () => _collapse(branch),
              child: const SizedBox.expand(),
            ),
          ),
      ],
    );
    return SizedBox(
      width: _anchored ? widget.width : null,
      child: Semantics(
        role: SemanticsRole.menu,
        container: true,
        explicitChildNodes: true,
        child: Focus(
          focusNode: _fallback,
          skipTraversal: true,
          onKeyEvent: _handleKey,
          child: _anchored
              ? _MenuPanelScale(
                  recessed: _canScale && branch != null,
                  animate: !MediaQuery.disableAnimationsOf(context),
                  child: HeroPopoverSurface(
                    showShadow: branch == null,
                    background:
                        branch != null &&
                            identical(
                              widget.background,
                              defaultHeroThemeBackground,
                            )
                        ? null
                        : widget.background,
                    child: SingleChildScrollView(
                      primary: false,
                      child: content,
                    ),
                  ),
                )
              : content,
        ),
      ),
    );
  }
}

class _MenuCheckPainter extends CustomPainter {
  const _MenuCheckPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final check = Path()
      ..moveTo(5.5, 11)
      ..lineTo(10.75, 16.25)
      ..lineTo(19.75, 5.75);
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      check,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MenuCheckPainter oldDelegate) =>
      color != oldDelegate.color;
}
