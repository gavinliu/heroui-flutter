import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';
import 'touch_input.dart' if (dart.library.js_interop) 'touch_input_web.dart';

enum HeroSelectPresentation { adaptive, popover, bottomSheet }

@immutable
class HeroSelectOption<T extends Object> {
  const HeroSelectOption(this.value, this.label, {this.enabled = true});
  final T value;
  final String label;
  final bool enabled;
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
    this.focusNode,
  });

  final String label, placeholder;
  final List<HeroSelectOption<T>> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String? description, errorText;
  final bool requiredField;
  final HeroSelectPresentation presentation;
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
  bool _touch = false, _sheetOpen = false, _open = false;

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
    if (widget.value != value &&
        widget.options.any((o) => o.enabled && o.value == value)) {
      widget.onChanged?.call(value);
    }
  }

  Future<void> _activate(BuildContext context) async {
    if (widget.onChanged == null || _sheetOpen) return;
    if (!_usesSheet(context)) {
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
    _sheetOpen = true;
    setState(() => _open = true);
    final t = HeroTheme.of(context);
    final result = await showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(t.surfaceRadius),
        ),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .65,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            children: [
              ListTile(
                title: Text(
                  widget.label,
                  style: TextStyle(
                    color: t.foreground,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: IconButton(
                  tooltip: 'Close options',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              for (final option in widget.options)
                ListTile(
                  enabled: option.enabled,
                  selected: option.value == widget.value,
                  textColor: t.foreground,
                  selectedColor: t.accent,
                  title: Text(option.label),
                  trailing: option.value == widget.value
                      ? Icon(Icons.check, color: t.accent)
                      : null,
                  onTap: option.enabled
                      ? () => Navigator.pop(context, option.value)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    _sheetOpen = false;
    setState(() => _open = false);
    _focus.requestFocus();
    if (result != null) _choose(result);
  }

  @override
  void dispose() {
    _firstOption.dispose();
    _internalFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final label = widget.options
        .where((o) => o.value == widget.value)
        .firstOrNull
        ?.label;
    final enabled = widget.onChanged != null;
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
                    child: Text.rich(
                      TextSpan(
                        text: widget.label,
                        children: [
                          if (widget.requiredField)
                            TextSpan(
                              text: ' *',
                              style: TextStyle(color: t.danger),
                            ),
                        ],
                      ),
                      style: TextStyle(
                        color: invalid
                            ? t.danger
                            : enabled
                            ? t.foreground
                            : t.muted,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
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
                      backgroundColor: WidgetStatePropertyAll(t.surface),
                      surfaceTintColor: const WidgetStatePropertyAll(
                        Colors.transparent,
                      ),
                      minimumSize: WidgetStatePropertyAll(Size(width, 0)),
                      padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
                      side: WidgetStatePropertyAll(BorderSide(color: t.border)),
                      shape: WidgetStatePropertyAll(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(t.controlRadius),
                        ),
                      ),
                    ),
                    menuChildren: [
                      for (final option in widget.options)
                        MenuItemButton(
                          style: ButtonStyle(
                            shape: WidgetStatePropertyAll(
                              RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  t.controlRadius / 2,
                                ),
                              ),
                            ),
                          ),
                          focusNode: identical(option, firstEnabled)
                              ? _firstOption
                              : null,
                          onPressed: option.enabled
                              ? () => _choose(option.value)
                              : null,
                          trailingIcon: option.value == widget.value
                              ? Icon(Icons.check, color: t.accent, size: 18)
                              : null,
                          child: Semantics(
                            selected: option.value == widget.value,
                            child: Text(option.label),
                          ),
                        ),
                    ],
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
                            label: widget.label,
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
                                    fontSize: 15,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                backgroundColor: WidgetStatePropertyAll(
                                  enabled
                                      ? t.surface
                                      : t.surface.withValues(alpha: .55),
                                ),
                                foregroundColor: WidgetStatePropertyAll(
                                  enabled && label != null
                                      ? t.foreground
                                      : t.muted,
                                ),
                                side: WidgetStateProperty.resolveWith(
                                  (states) => BorderSide(
                                    color: invalid
                                        ? t.danger
                                        : states.contains(WidgetState.focused)
                                        ? t.accent
                                        : Colors.transparent,
                                    width: states.contains(WidgetState.focused)
                                        ? 2
                                        : 1,
                                  ),
                                ),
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
                      child: Semantics(
                        liveRegion: invalid,
                        child: Text(
                          widget.errorText ?? widget.description!,
                          style: TextStyle(
                            color: invalid ? t.danger : t.muted,
                            fontSize: 13,
                          ),
                        ),
                      ),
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
