import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'bottom_sheet.dart';
import 'close_button.dart';
import 'dialog.dart';
import 'field_parts.dart';
import 'popover_panel.dart';
import 'theme.dart';
import 'touch_input.dart' if (dart.library.js_interop) 'touch_input_web.dart';

enum HeroSelectPresentation { adaptive, popover, bottomSheet }

@immutable
class HeroSelectOption<T extends Object> {
  const HeroSelectOption(
    this.value,
    this.label, {
    this.enabled = true,
    this.description,
    this.group,
  });
  final T value;
  final String label;
  final bool enabled;
  final String? description, group;
}

/// A controlled single-select. Menus and sheets share the same item values and
/// report one change only when the user chooses an enabled, different option.
class HeroSelect<T extends Object> extends StatefulWidget {
  const HeroSelect({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.placeholder = 'Select an option',
    this.description,
    this.errorText,
    this.requiredField = false,
    this.presentation = HeroSelectPresentation.adaptive,
    this.useDialog = false,
    this.focusNode,
  }) : values = null,
       onChangedMultiple = null;

  /// A controlled multi-select that reports an immutable selection on each toggle.
  const HeroSelect.multiple({
    super.key,
    required this.label,
    required this.options,
    required Set<T> this.values,
    required this.onChangedMultiple,
    this.placeholder = 'Select options',
    this.description,
    this.errorText,
    this.requiredField = false,
    this.presentation = HeroSelectPresentation.adaptive,
    this.useDialog = false,
    this.focusNode,
  }) : value = null,
       onChanged = null;

  final String label, placeholder;
  final List<HeroSelectOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final Set<T>? values;
  final ValueChanged<Set<T>>? onChangedMultiple;
  final String? description, errorText;
  final bool requiredField;
  final HeroSelectPresentation presentation;

  /// Presents the options in a dialog instead of using [presentation].
  ///
  /// This takes precedence over adaptive, popover, and bottom sheet modes.
  final bool useDialog;
  final FocusNode? focusNode;

  @override
  State<HeroSelect<T>> createState() => _HeroSelectState<T>();
}

class _OpenSelect extends Intent {
  const _OpenSelect();
}

class _HeroSelectState<T extends Object> extends State<HeroSelect<T>> {
  final _anchorGroup = MenuController();
  final _anchoredMenu = MenuController();
  final _anchoredOptionFocus = <T, FocusNode>{};
  final FocusNode _internalFocus = FocusNode(debugLabel: 'HeroSelect trigger');
  FocusNode get _focus => widget.focusNode ?? _internalFocus;
  final _routeRevision = ValueNotifier<int>(0);
  ModalRoute<T>? _modalRoute;
  bool _touch = false, _open = false;

  bool get _multiple => widget.values != null;
  bool get _enabled =>
      _multiple ? widget.onChangedMultiple != null : widget.onChanged != null;
  bool _selected(T value) =>
      widget.values?.contains(value) ?? widget.value == value;

  @override
  void didUpdateWidget(covariant HeroSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final route = _modalRoute;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_modalRoute, route)) _routeRevision.value++;
      });
    }
  }

  bool _usesSheet(BuildContext context) {
    return switch (widget.presentation) {
      HeroSelectPresentation.bottomSheet => true,
      HeroSelectPresentation.popover => false,
      HeroSelectPresentation.adaptive =>
        kIsWeb
            ? (_touch || hasTouchInput) &&
                  MediaQuery.sizeOf(context).width < 600
            : defaultTargetPlatform == TargetPlatform.android ||
                  defaultTargetPlatform == TargetPlatform.iOS,
    };
  }

  void _choose(T value) {
    if (!_enabled ||
        !widget.options.any((o) => o.enabled && o.value == value)) {
      return;
    }
    if (_multiple) {
      final next = {...widget.values!};
      if (!next.remove(value)) next.add(value);
      widget.onChangedMultiple?.call(Set<T>.unmodifiable(next));
    } else if (widget.value != value) {
      widget.onChanged?.call(value);
    }
  }

  Widget _groupLabel(String name) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
    child: Semantics(header: true, child: HeroDescription(name)),
  );

  Widget _optionLabel(HeroSelectOption<T> option) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(option.label),
      if (option.description != null) HeroDescription(option.description!),
    ],
  );

  Iterable<Widget> _grouped(Widget Function(HeroSelectOption<T>) item) sync* {
    String? previous;
    for (final option in widget.options) {
      final group = option.group;
      if (group != null && group != previous) yield _groupLabel(group);
      yield item(option);
      previous = group;
    }
  }

  Widget _optionList(
    BuildContext context,
    Map<T, FocusNode> optionFocus, {
    required bool Function() canInteract,
    required ValueChanged<T> onSelect,
  }) {
    final t = HeroTheme.of(context);
    final enabledOptions = _enabled
        ? widget.options
              .where((option) => option.enabled)
              .map((option) => option.value)
              .toList()
        : <T>[];
    final values = widget.options.map((option) => option.value).toSet();
    for (final value in optionFocus.keys.toList()) {
      if (values.contains(value)) continue;
      final obsolete = optionFocus.remove(value)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        obsolete.dispose();
      });
    }
    final items = _grouped((option) {
      final selected = _selected(option.value);
      final enabled = _enabled && option.enabled;
      return ListTile(
        key: ValueKey(option.value),
        focusNode: optionFocus.putIfAbsent(
          option.value,
          () => FocusNode(debugLabel: 'HeroSelect option: ${option.label}'),
        ),
        autofocus: option.value == enabledOptions.firstOrNull,
        enabled: enabled,
        selected: selected,
        textColor: enabled ? t.foreground : t.muted,
        selectedColor: enabled ? t.foreground : t.muted,
        selectedTileColor: t.neutral,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.controlRadius),
        ),
        title: _optionLabel(option),
        trailing: selected
            ? Icon(Icons.check, color: t.accent, size: 18)
            : null,
        onTap: enabled
            ? () {
                if (canInteract()) onSelect(option.value);
              }
            : null,
      );
    }).toList();
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
          return KeyEventResult.ignored;
        }
        final step = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowDown => 1,
          LogicalKeyboardKey.arrowUp => -1,
          _ => 0,
        };
        if (step == 0 || !canInteract()) return KeyEventResult.ignored;
        final index = enabledOptions.indexWhere(
          (value) => optionFocus[value]?.hasPrimaryFocus == true,
        );
        if (index < 0) return KeyEventResult.ignored;
        final next = index + step;
        if (next >= 0 && next < enabledOptions.length) {
          final focus = optionFocus[enabledOptions[next]]!;
          if (focus.context != null && focus.canRequestFocus) {
            FocusTraversalPolicy.defaultTraversalRequestFocusCallback(
              focus,
              alignmentPolicy: step > 0
                  ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
                  : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
            );
          }
        }
        // Keep Arrow keys in the option list even at an endpoint.
        return KeyEventResult.handled;
      },
      child: Column(children: items),
    );
  }

  Widget _scrollOptions(Widget list, {ScrollController? controller}) =>
      SingleChildScrollView(
        controller: controller,
        primary: false,
        padding: const EdgeInsets.all(4),
        child: list,
      );

  void _closeAnchored() {
    if (!_anchoredMenu.isOpen) return;
    _anchoredMenu.close();
    if (_enabled && _focus.canRequestFocus) _focus.requestFocus();
  }

  void _disposeAnchoredOptions() {
    final nodes = _anchoredOptionFocus.values.toList();
    _anchoredOptionFocus.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final node in nodes) {
        node.dispose();
      }
    });
  }

  Widget _buildAnchoredPanel(BuildContext context, RawMenuOverlayInfo info) {
    return PopoverPanel(
      anchor: info.anchorRect,
      constraints: BoxConstraints.tightFor(width: info.anchorRect.width),
      semanticLabel: 'Options for ${widget.label}',
      child: TapRegion(
        groupId: info.tapRegionGroupId,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): _closeAnchored,
          },
          child: FocusScope(
            autofocus: true,
            child: _scrollOptions(
              _optionList(
                context,
                _anchoredOptionFocus,
                canInteract: () => mounted && _anchoredMenu.isOpen,
                onSelect: (value) {
                  if (!_multiple) _closeAnchored();
                  _choose(value);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _activate(BuildContext context) async {
    if (!_enabled || _modalRoute != null) return;
    if (_anchoredMenu.isOpen) {
      _closeAnchored();
      return;
    }
    final dialog = widget.useDialog;
    if (!dialog && !_usesSheet(context)) {
      // Leave the trigger in focus history before the menu takes focus.
      _focus.requestFocus();
      _anchoredMenu.open();
      return;
    }
    final navigator = Navigator.of(context, rootNavigator: dialog);
    final triggerRoute = ModalRoute.of(context);
    // A root dialog can cover a nested navigator. Check the originating
    // routes in both navigators before returning focus to the trigger.
    var origin = triggerRoute;
    while (origin != null && origin.navigator != navigator) {
      final parent = origin.navigator?.context;
      if (parent == null) break;
      final outer = ModalRoute.of(parent);
      if (identical(origin, outer)) break;
      origin = outer;
    }
    final semanticLabel = 'Options for ${widget.label}';
    late final ModalRoute<T> route;
    final optionFocus = <T, FocusNode>{};

    bool canInteract() =>
        mounted && identical(_modalRoute, route) && route.isCurrent;
    void close([T? result]) {
      if (canInteract()) navigator.pop(result);
    }

    Widget options({ScrollController? controller}) => Builder(
      builder: (_) {
        // The trigger can go away before the route's first layout. Do not
        // mount a listener on its notifier once disposal has begun.
        if (!mounted || !identical(_modalRoute, route)) {
          return const SizedBox.shrink();
        }
        return ValueListenableBuilder(
          valueListenable: _routeRevision,
          builder: (context, _, _) {
            if (!mounted || !identical(_modalRoute, route)) {
              return const SizedBox.shrink();
            }
            final list = _optionList(
              context,
              optionFocus,
              canInteract: canInteract,
              onSelect: (value) {
                if (_multiple) {
                  _choose(value);
                } else {
                  close(value);
                }
              },
            );
            // The dialog already provides a scroll view around the list.
            if (dialog) return list;
            return _scrollOptions(list, controller: controller);
          },
        );
      },
    );

    if (dialog) {
      route = HeroDialog.route<T>(
        context,
        title: Text(widget.label),
        body: options(),
        useRootNavigator: true,
        closeLabel: 'Close options',
      );
    } else {
      route = HeroBottomSheet.route<T>(
        context,
        detents: const [0.5, 0.65, 0.9],
        initialDetent: 0.65,
        semanticLabel: semanticLabel,
        header: ListTile(
          title: Semantics(header: true, child: Text(widget.label)),
          trailing: HeroCloseButton(
            semanticLabel: 'Close options',
            onPressed: close,
          ),
        ),
        builder: (_, controller) => options(controller: controller),
      );
    }
    _modalRoute = route;
    setState(() => _open = true);
    final resultFuture = navigator.push(route);
    final finished = route.completed.then((_) {
      for (final node in optionFocus.values) {
        node.dispose();
      }
      optionFocus.clear();
    });
    try {
      final result = await resultFuture;
      if (mounted && identical(_modalRoute, route)) {
        setState(() => _open = false);
        if (result != null) _choose(result);
      }
    } finally {
      await finished;
      if (mounted && identical(_modalRoute, route)) {
        _modalRoute = null;
        final focus = _focus;
        if (_enabled &&
            focus.context?.mounted == true &&
            focus.canRequestFocus &&
            triggerRoute?.isCurrent != false &&
            navigator.mounted &&
            origin?.isCurrent != false) {
          focus.requestFocus();
        }
      }
    }
  }

  @override
  void dispose() {
    final route = _modalRoute;
    _modalRoute = null;
    if (route != null) {
      // Disposal may run while the Navigator is building. Remove this
      // specific route after the frame, not whichever route is then on top.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navigator = route.navigator;
        if (navigator != null && navigator.mounted && route.isActive) {
          navigator.removeRoute(route);
        }
      });
    }
    for (final node in _anchoredOptionFocus.values) {
      node.dispose();
    }
    _internalFocus.dispose();
    _routeRevision.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final selected = widget.options.where((o) => _selected(o.value));
    final label = selected.isEmpty
        ? null
        : selected.map((o) => o.label).join(', ');
    final enabled = _enabled;
    final invalid = widget.errorText != null;
    return HeroControlScope(
      child: Builder(
        builder: (context) => LayoutBuilder(
          builder: (context, box) {
            final width = box.hasBoundedWidth ? box.maxWidth : 240.0;
            return SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ExcludeSemantics(
                      child: HeroLabel(
                        label: widget.label,
                        invalid: invalid,
                        enabled: enabled,
                        requiredField: widget.requiredField,
                      ),
                    ),
                  ),
                  Listener(
                    onPointerDown: (event) =>
                        _touch = event.kind == PointerDeviceKind.touch,
                    child: RawMenuAnchorGroup(
                      controller: _anchorGroup,
                      // Keep the menu off the Navigator stack so an outside
                      // click can act on the enclosing route.
                      child: RawMenuAnchor(
                        controller: _anchoredMenu,
                        onClose: _disposeAnchoredOptions,
                        overlayBuilder: _buildAnchoredPanel,
                        builder: (context, controller, _) {
                          final expanded = _open || controller.isOpen;
                          return Shortcuts(
                            shortcuts: const {
                              SingleActivator(LogicalKeyboardKey.arrowDown):
                                  _OpenSelect(),
                            },
                            child: Actions(
                              actions: {
                                _OpenSelect: CallbackAction<_OpenSelect>(
                                  onInvoke: (_) {
                                    _touch = false;
                                    _activate(context);
                                    return null;
                                  },
                                ),
                              },
                              child: Semantics(
                                label: widget.requiredField
                                    ? '${widget.label} *'
                                    : widget.label,
                                expanded: expanded,
                                child: TextButton(
                                  focusNode: _focus,
                                  onPressed: enabled
                                      ? () => _activate(context)
                                      : null,
                                  style: ButtonStyle(
                                    visualDensity: VisualDensity.standard,
                                    minimumSize: const WidgetStatePropertyAll(
                                      Size(double.infinity, 48),
                                    ),
                                    padding: const WidgetStatePropertyAll(
                                      EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                    ),
                                    shape: WidgetStatePropertyAll(
                                      RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          t.controlRadius,
                                        ),
                                      ),
                                    ),
                                    textStyle: const WidgetStatePropertyAll(
                                      TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    backgroundColor: WidgetStatePropertyAll(
                                      enabled
                                          ? t.field
                                          : t.field.withValues(alpha: .55),
                                    ),
                                    foregroundColor: WidgetStatePropertyAll(
                                      enabled && label != null
                                          ? t.foreground
                                          : t.muted,
                                    ),
                                    side: WidgetStateProperty.resolveWith((
                                      states,
                                    ) {
                                      final focused = states.contains(
                                        WidgetState.focused,
                                      );
                                      return BorderSide(
                                        color: invalid
                                            ? t.danger
                                            : focused
                                            ? t.accent
                                            : enabled
                                            ? t.border
                                            : t.border.withValues(
                                                alpha: t.border.a * .55,
                                              ),
                                        width: focused ? 2 : 1,
                                      );
                                    }),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          label ?? widget.placeholder,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Icon(
                                        expanded
                                            ? Icons.expand_less
                                            : Icons.expand_more,
                                        color: t.muted,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  if (widget.errorText != null || widget.description != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: invalid
                          ? HeroFieldError(widget.errorText!)
                          : HeroDescription(widget.description!),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
