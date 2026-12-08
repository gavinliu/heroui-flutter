import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsValidationResult;

import 'theme.dart';

/// The unchecked treatment of a [HeroCheckbox].
enum HeroCheckboxVariant { primary, secondary }

/// A controlled binary checkbox. A null [onChanged] disables the control.
class HeroCheckbox extends StatelessWidget {
  const HeroCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.variant = HeroCheckboxVariant.primary,
    this.invalid = false,
    this.semanticLabel,
    this.focusNode,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final HeroCheckboxVariant variant;
  final bool invalid;
  final String? semanticLabel;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => HeroBooleanControl(
    value: value,
    onChanged: onChanged,
    invalid: invalid,
    semanticLabel: semanticLabel,
    focusNode: focusNode,
    child: HeroCheckboxIndicator(
      value: value,
      enabled: onChanged != null,
      invalid: invalid,
      variant: variant,
    ),
  );
}

/// A non-interactive checkbox appearance for composing larger controls.
class HeroCheckboxIndicator extends StatelessWidget {
  const HeroCheckboxIndicator({
    super.key,
    required this.value,
    this.enabled = true,
    this.invalid = false,
    this.variant = HeroCheckboxVariant.primary,
  });

  final bool value, enabled, invalid;
  final HeroCheckboxVariant variant;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final fill = value
        ? (invalid ? t.danger : t.accent)
        : invalid
        ? Colors.transparent
        : switch (variant) {
            HeroCheckboxVariant.primary => t.field,
            HeroCheckboxVariant.secondary => t.neutral,
          };
    return ExcludeSemantics(
      child: Opacity(
        opacity: enabled ? 1 : .5,
        child: AnimatedContainer(
          duration: MediaQuery.maybeDisableAnimationsOf(context) ?? false
              ? Duration.zero
              : const Duration(milliseconds: 100),
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(8),
            border: invalid ? Border.all(color: t.danger) : null,
            boxShadow:
                variant == HeroCheckboxVariant.primary && !value && !invalid
                ? heroBooleanFieldShadow(context)
                : null,
          ),
          child: value
              ? Icon(Icons.check_rounded, size: 16, color: t.accentForeground)
              : null,
        ),
      ),
    );
  }
}

// Shared visuals and interaction for the two boolean controls. Neither helper
// is exported by the package entry point.
List<BoxShadow> heroBooleanFieldShadow(BuildContext context) =>
    HeroTheme.brightnessOf(context) == Brightness.dark
    ? const []
    : const [
        BoxShadow(
          color: Color(0x0a000000),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
        BoxShadow(
          color: Color(0x0f000000),
          blurRadius: 2,
          offset: Offset(0, 1),
        ),
        BoxShadow(color: Color(0x0f000000), blurRadius: 1),
      ];

class HeroBooleanControl extends StatefulWidget {
  const HeroBooleanControl({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    required this.focusNode,
    required this.child,
    this.toggle = false,
    this.invalid = false,
  });

  final bool value, toggle, invalid;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final Widget child;

  @override
  State<HeroBooleanControl> createState() => _HeroBooleanControlState();
}

class _HeroBooleanControlState extends State<HeroBooleanControl> {
  final _localFocus = FocusNode();
  FocusNode get _focus => widget.focusNode ?? _localFocus;

  bool _focused = false;
  bool _showFocus = false;
  bool _hovered = false;
  bool _pressed = false;

  void _activate() => widget.onChanged?.call(!widget.value);

  @override
  void dispose() {
    _localFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final t = HeroTheme.of(context);
    final duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : const Duration(milliseconds: 150);
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      checked: widget.toggle ? null : widget.value,
      toggled: widget.toggle ? widget.value : null,
      enabled: enabled,
      focusable: enabled ? true : null,
      focused: enabled ? _focused : null,
      validationResult: widget.invalid
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      onTap: enabled ? _activate : null,
      onFocus: enabled ? _focus.requestFocus : null,
      child: ExcludeSemantics(
        child: FocusableActionDetector(
          enabled: enabled,
          focusNode: _focus,
          mouseCursor: enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onFocusChange: (value) => setState(() => _focused = value),
          onShowFocusHighlight: (value) => setState(() => _showFocus = value),
          onShowHoverHighlight: (value) => setState(() => _hovered = value),
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => _activate(),
            ),
          },
          child: Builder(
            builder: (context) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled
                  ? () {
                      if (FocusManager.instance.highlightMode ==
                          FocusHighlightMode.traditional) {
                        Focus.of(context).requestFocus();
                      }
                      _activate();
                    }
                  : null,
              onTapDown: enabled
                  ? (_) => setState(() => _pressed = true)
                  : null,
              onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
              onTapCancel: enabled
                  ? () => setState(() => _pressed = false)
                  : null,
              child: Container(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: enabled && _hovered
                      ? t.foreground.withValues(alpha: .05)
                      : null,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    width: 2,
                    color: enabled && _showFocus
                        ? t.accent
                        : Colors.transparent,
                  ),
                ),
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AnimatedScale(
                    scale: enabled && _pressed && duration != Duration.zero
                        ? .96
                        : 1,
                    duration: duration,
                    child: widget.child,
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
