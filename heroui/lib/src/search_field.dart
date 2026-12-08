import 'package:flutter/material.dart';

import 'input.dart';
import 'input_group.dart';
import 'pressable_feedback.dart';
import 'theme.dart';

/// A themed single-line search editor with a search action and a clear control.
///
/// The search icon submits when [onSubmitted] is supplied. Clearing fires
/// [onChanged] with an empty string, not [onSubmitted], and refocuses the editor.
class HeroSearchField extends StatefulWidget {
  const HeroSearchField({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.placeholder = 'Search…',
    this.semanticLabel = 'Search',
    this.submitLabel = 'Submit search',
    this.clearLabel = 'Clear search',
    this.description,
    this.enabled = true,
    this.variant = HeroFieldVariant.primary,
  }) : assert(controller == null || initialValue == null);

  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged, onSubmitted;
  final String placeholder, semanticLabel, submitLabel, clearLabel;
  final String? description;
  final bool enabled;
  final HeroFieldVariant variant;

  @override
  State<HeroSearchField> createState() => _HeroSearchFieldState();
}

class _HeroSearchFieldState extends State<HeroSearchField> {
  late final _localController = TextEditingController(
    text: widget.initialValue,
  );
  final _localFocus = FocusNode();
  TextEditingController get _controller =>
      widget.controller ?? _localController;
  FocusNode get _focus => widget.focusNode ?? _localFocus;

  @override
  void didUpdateWidget(covariant HeroSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != null && widget.controller == null) {
      _localController.value = oldWidget.controller!.value;
    }
  }

  @override
  void dispose() {
    _localController.dispose();
    _localFocus.dispose();
    super.dispose();
  }

  void _clear() {
    if (!widget.enabled || _controller.text.isEmpty) return;
    _controller.clear();
    _focus.requestFocus();
    widget.onChanged?.call('');
  }

  void _submit(String value) {
    if (widget.enabled) widget.onSubmitted?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final hasSubmitAction = widget.onSubmitted != null;
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: FocusTraversalOrder(
        order: const NumericFocusOrder(0),
        child: HeroInputGroup(
          controller: _controller,
          focusNode: _focus,
          variant: widget.variant,
          onChanged: widget.onChanged,
          onSubmitted: hasSubmitAction ? _submit : null,
          enabled: widget.enabled,
          placeholder: widget.placeholder,
          semanticLabel: widget.semanticLabel,
          description: widget.description,
          textInputAction: TextInputAction.search,
          leadingDecorative: !hasSubmitAction,
          leading: hasSubmitAction
              ? FocusTraversalOrder(
                  order: const NumericFocusOrder(1),
                  child: _SearchAction(
                    label: widget.submitLabel,
                    icon: Icons.search,
                    onPressed: widget.enabled
                        ? () => _submit(_controller.text)
                        : null,
                  ),
                )
              : const Icon(Icons.search),
          trailing: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (_, value, _) {
              if (value.text.isEmpty) {
                return const SizedBox.square(dimension: 48);
              }
              return FocusTraversalOrder(
                order: const NumericFocusOrder(2),
                child: _SearchAction(
                  label: widget.clearLabel,
                  icon: Icons.close,
                  onPressed: widget.enabled ? _clear : null,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SearchAction extends StatelessWidget {
  const _SearchAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: HeroPressableFeedback(
      semanticLabel: label,
      onPressed: onPressed,
      style: ButtonStyle(
        fixedSize: const WidgetStatePropertyAll(Size.square(48)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        foregroundColor: WidgetStatePropertyAll(HeroTheme.of(context).muted),
      ),
      child: Icon(icon, size: 18),
    ),
  );
}
