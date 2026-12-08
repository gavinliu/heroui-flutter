import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'close_button.dart';
import 'field_parts.dart';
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
  final MenuController _menu = MenuController();
  final FocusNode _internalFocus = FocusNode(debugLabel: 'HeroSelect trigger');
  final FocusNode _firstOption = FocusNode(
    debugLabel: 'HeroSelect first option',
  );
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

  Future<void> _activate(BuildContext context) async {
    if (!_enabled || _modalRoute != null) return;
    final dialog = widget.useDialog;
    if (!dialog && !_usesSheet(context)) {
      if (_menu.isOpen) {
        _menu.close();
      } else {
        _menu.open();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _menu.isOpen && _firstOption.context != null) {
            _firstOption.requestFocus();
          }
        });
      }
      return;
    }
    final t = HeroTheme.of(context);
    final brightness = HeroTheme.brightnessOf(context);
    final navigator = Navigator.of(context, rootNavigator: dialog);
    final triggerRoute = ModalRoute.of(context);
    final capturedThemes = InheritedTheme.capture(
      from: context,
      to: navigator.context,
    );
    final localizations = MaterialLocalizations.of(context);
    late final ModalRoute<T> route;
    bool canInteract() =>
        mounted && identical(_modalRoute, route) && route.isCurrent;
    void close([T? result]) {
      if (canInteract()) navigator.pop(result);
    }

    Widget content(BuildContext routeContext) {
      if (!mounted) return const SizedBox.shrink();
      return HeroTheme(
        mode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        light: t,
        dark: t,
        child: HeroControlScope(
          child: ValueListenableBuilder(
            valueListenable: _routeRevision,
            builder: (context, _, _) {
              // MediaQuery can rebuild this subtree independently of the
              // route builder after the trigger has gone away.
              if (!mounted || !identical(_modalRoute, route)) {
                return const SizedBox.shrink();
              }
              return SafeArea(
                top: false,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .65,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          title: Semantics(
                            header: true,
                            child: Text(widget.label),
                          ),
                          trailing: HeroCloseButton(
                            semanticLabel: 'Close options',
                            onPressed: close,
                          ),
                        ),
                        Flexible(
                          child: ListView(
                            shrinkWrap: true,
                            children: _grouped(
                              (option) => ListTile(
                                key: ValueKey(option.value),
                                enabled: _enabled && option.enabled,
                                selected: _selected(option.value),
                                textColor: t.foreground,
                                selectedColor: t.foreground,
                                selectedTileColor: t.neutral,
                                title: _optionLabel(option),
                                trailing: _selected(option.value)
                                    ? Icon(Icons.check, color: t.accent)
                                    : null,
                                onTap: _enabled && option.enabled
                                    ? () {
                                        if (!canInteract()) return;
                                        if (_multiple) {
                                          _choose(option.value);
                                        } else {
                                          close(option.value);
                                        }
                                      }
                                    : null,
                              ),
                            ).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    route = dialog
        ? DialogRoute<T>(
            context: context,
            themes: capturedThemes,
            traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
            barrierColor: Colors.black26,
            builder: (context) => Dialog(
              backgroundColor: t.overlay,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(t.surfaceRadius),
              ),
              child: SizedBox(width: 400, child: content(context)),
            ),
          )
        : ModalBottomSheetRoute<T>(
            capturedThemes: capturedThemes,
            barrierLabel: localizations.scrimLabel,
            barrierOnTapHint: localizations.scrimOnTapHint(
              localizations.bottomSheetLabel,
            ),
            useSafeArea: true,
            isScrollControlled: true,
            backgroundColor: t.overlay,
            modalBarrierColor: Colors.black26,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(t.surfaceRadius),
              ),
            ),
            builder: content,
          );
    _modalRoute = route;
    setState(() => _open = true);
    final result = await navigator.push(route);
    if (!mounted || !identical(_modalRoute, route)) return;
    _modalRoute = null;
    setState(() => _open = false);
    if (_enabled &&
        _focus.context != null &&
        triggerRoute?.isCurrent != false) {
      _focus.requestFocus();
    }
    if (result != null) _choose(result);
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
    _firstOption.dispose();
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
    final firstEnabled = widget.options.where((o) => o.enabled).firstOrNull;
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
                  MenuAnchor(
                    controller: _menu,
                    crossAxisUnconstrained: false,
                    alignmentOffset: const Offset(0, 4),
                    childFocusNode: _focus,
                    onOpen: () => setState(() => _open = true),
                    onClose: () {
                      if (mounted) {
                        setState(() => _open = false);
                        if (enabled) _focus.requestFocus();
                      }
                    },
                    style: MenuStyle(
                      visualDensity: VisualDensity.standard,
                      backgroundColor: WidgetStatePropertyAll(t.overlay),
                      surfaceTintColor: const WidgetStatePropertyAll(
                        Colors.transparent,
                      ),
                      minimumSize: WidgetStatePropertyAll(Size(width, 0)),
                      padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
                      side: WidgetStatePropertyAll(BorderSide(color: t.border)),
                      shape: WidgetStatePropertyAll(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(t.surfaceRadius),
                        ),
                      ),
                    ),
                    menuChildren: _grouped(
                      (option) => MenuItemButton(
                        key: ValueKey(option.value),
                        closeOnActivate: !_multiple,
                        style: ButtonStyle(
                          foregroundColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.disabled)
                                ? t.muted
                                : t.foreground,
                          ),
                          backgroundColor: _selected(option.value)
                              ? WidgetStatePropertyAll(t.neutral)
                              : null,
                          shape: WidgetStatePropertyAll(
                            RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                t.controlRadius,
                              ),
                            ),
                          ),
                        ),
                        focusNode: identical(option, firstEnabled)
                            ? _firstOption
                            : null,
                        onPressed: enabled && option.enabled
                            ? () => _choose(option.value)
                            : null,
                        trailingIcon: _selected(option.value)
                            ? Icon(Icons.check, color: t.accent, size: 18)
                            : null,
                        child: Semantics(
                          selected: _selected(option.value),
                          child: _optionLabel(option),
                        ),
                      ),
                    ).toList(),
                    builder: (context, controller, child) => Listener(
                      onPointerDown: (event) =>
                          _touch = event.kind == PointerDeviceKind.touch,
                      child: Shortcuts(
                        shortcuts: const {
                          SingleActivator(LogicalKeyboardKey.arrowDown):
                              _OpenSelect(),
                        },
                        child: Actions(
                          actions: {
                            _OpenSelect: CallbackAction<_OpenSelect>(
                              onInvoke: (_) {
                                _touch = false;
                                if (!_menu.isOpen) _activate(context);
                                return null;
                              },
                            ),
                          },
                          child: Semantics(
                            label: widget.requiredField
                                ? '${widget.label} *'
                                : widget.label,
                            expanded: _open,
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
                                side: WidgetStateProperty.resolveWith((states) {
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
                                    _open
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
