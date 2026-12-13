import 'package:flutter/material.dart';

import 'close_mark.dart';
import 'field_parts.dart';
import 'hit_slop.dart';
import 'input.dart';
import 'input_group.dart';
import 'pressable_feedback.dart';
import 'theme.dart';
import 'theme_background.dart';

/// A themed single-line search editor with a search action and a clear control.
///
/// The search icon submits when [onSubmitted] is supplied.
class HeroSearchField extends StatefulWidget {
  const HeroSearchField({
    super.key,
    this.controller,
    this.value,
    this.initialValue,
    this.focusNode,
    this.onChanged,
    this.onClear,
    this.onSubmitted,
    this.placeholder = 'Search…',
    this.semanticLabel = 'Search',
    this.submitLabel = 'Submit search',
    this.clearLabel = 'Clear search',
    this.description,
    this.label,
    this.errorText,
    this.requiredField = false,
    this.searchIcon = const _SearchIcon(),
    this.clearIcon,
    this.showClearButton = true,
    this.refocusOnClear = true,
    this.animate = true,
    this.enabled = true,
    this.background = defaultHeroThemeBackground,
    HeroFieldVariant? variant,
  }) : _variant = variant,
       assert(controller == null || (initialValue == null && value == null)),
       assert(value == null || initialValue == null);

  final TextEditingController? controller;

  /// The current query when the caller controls the editor.
  ///
  /// Handle [onChanged] and rebuild with the new value to accept an edit or
  /// clear action. Supply at most one of [value], [controller], and
  /// [initialValue].
  final String? value;
  final String? initialValue;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged, onSubmitted;

  /// Called after [onChanged] when the clear button is activated.
  final VoidCallback? onClear;
  final String placeholder, semanticLabel, submitLabel, clearLabel;
  final String? description, label, errorText;
  final bool requiredField;

  /// The leading search icon. Pass null to use the input without an icon.
  final Widget? searchIcon;

  /// An optional replacement for the clear button's close mark.
  final Widget? clearIcon;

  /// Composes the clear control and reserves its space while the value is empty.
  final bool showClearButton;

  /// Whether clearing an unfocused input also gives it focus.
  final bool refocusOnClear;

  /// Whether the field and its actions animate.
  final bool animate;
  final bool enabled;
  final Widget? background;
  final HeroFieldVariant? _variant;

  HeroFieldVariant get variant => _variant ?? HeroFieldVariant.primary;

  @override
  State<HeroSearchField> createState() => _HeroSearchFieldState();
}

class _HeroSearchFieldState extends State<HeroSearchField> {
  static const _clearSlotSize = Size(44, 48);

  late final _localController = TextEditingController(
    text: widget.value ?? widget.initialValue,
  );
  final _localFocus = FocusNode();
  final _clearSlot = LayerLink();
  TextEditingController get _controller =>
      widget.controller ?? _localController;
  FocusNode get _focus => widget.focusNode ?? _localFocus;

  @override
  void didUpdateWidget(covariant HeroSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != null && widget.controller == null) {
      _localController.value = oldWidget.controller!.value;
    }
    _syncControlledValue();
  }

  @override
  void dispose() {
    _localController.dispose();
    _localFocus.dispose();
    super.dispose();
  }

  void _syncControlledValue() {
    final value = widget.value;
    if (value == null || _localController.text == value) return;
    final selection = _localController.selection;
    _localController.value = TextEditingValue(
      text: value,
      selection: selection.isValid
          ? selection.copyWith(
              baseOffset: selection.baseOffset.clamp(0, value.length),
              extentOffset: selection.extentOffset.clamp(0, value.length),
            )
          : TextSelection.collapsed(offset: value.length),
    );
  }

  void _editingChanged(String text) {
    widget.onChanged?.call(text);
    // Reconcile after the caller has had a frame to accept the edit.
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (mounted) _syncControlledValue();
    });
    binding.ensureVisualUpdate();
  }

  void _clear() {
    final value = widget.value;
    if (!widget.enabled || (value ?? _controller.text).isEmpty) return;
    if (value == null) _controller.clear();
    if (widget.refocusOnClear) _focus.requestFocus();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  void _submit(String value) {
    if (widget.enabled) widget.onSubmitted?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    final field = _buildField(context);
    return media == null
        ? field
        : MediaQuery(
            data: widget.animate
                ? media
                : media.copyWith(disableAnimations: true),
            child: field,
          );
  }

  Widget _buildField(BuildContext context) {
    final hasSubmitAction = widget.onSubmitted != null;
    final hasClearSlot = widget.showClearButton && widget.enabled;
    final icon = widget.searchIcon;
    final tokens = HeroTheme.of(context);
    final input = FocusTraversalOrder(
      order: const NumericFocusOrder(0),
      child: HeroInputGroup(
        controller: _controller,
        focusNode: _focus,
        variant: widget._variant,
        background: widget.background,
        onChanged: widget.value == null ? widget.onChanged : _editingChanged,
        onSubmitted: hasSubmitAction ? _submit : null,
        enabled: widget.enabled,
        placeholder: widget.placeholder,
        semanticLabel: widget.semanticLabel,
        description: widget.description,
        errorText: widget.errorText,
        requiredField: widget.requiredField,
        textInputAction: TextInputAction.search,
        leadingDecorative: !hasSubmitAction,
        leadingConstraints: hasSubmitAction
            ? const BoxConstraints(minWidth: 48, minHeight: 48)
            : const BoxConstraints(),
        trailingConstraints: const BoxConstraints(),
        leading: icon == null
            ? null
            : hasSubmitAction
            ? FocusTraversalOrder(
                order: const NumericFocusOrder(1),
                child: _SearchAction(
                  label: widget.submitLabel,
                  icon: icon,
                  onPressed: widget.enabled
                      ? () => _submit(_controller.text)
                      : null,
                ),
              )
            : Padding(
                padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
                child: icon,
              ),
        trailing: hasClearSlot
            ? CompositedTransformTarget(
                link: _clearSlot,
                child: SizedBox.fromSize(size: _clearSlotSize),
              )
            : null,
      ),
    );
    final field = FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Stack(
        children: [
          input,
          if (hasClearSlot)
            // Position against the suffix slot without joining the editor's
            // tap and long-press selection gestures.
            Positioned(
              top: 0,
              left: 0,
              width: _clearSlotSize.width,
              height: _clearSlotSize.height,
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (_, editingValue, _) =>
                    (widget.value ?? editingValue.text).isEmpty
                    ? const SizedBox.shrink()
                    : CompositedTransformFollower(
                        link: _clearSlot,
                        showWhenUnlinked: false,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: FocusTraversalOrder(
                            order: const NumericFocusOrder(2),
                            child: TextFieldTapRegion(
                              child: _SearchAction(
                                label: widget.clearLabel,
                                icon:
                                    widget.clearIcon ??
                                    CustomPaint(
                                      size: const Size.square(14),
                                      painter: CloseMarkPainter(tokens.muted),
                                    ),
                                onPressed: _clear,
                                compact: true,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
    final label = widget.label;
    if (label == null) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled ? _focus.requestFocus : null,
            child: HeroLabel(
              label: label,
              invalid: widget.errorText != null,
              enabled: widget.enabled,
              requiredField: widget.requiredField,
            ),
          ),
        ),
        field,
      ],
    );
  }
}

class _SearchAction extends StatelessWidget {
  const _SearchAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.compact = false,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    const clearHitSlop = EdgeInsets.all(8);
    final button = HeroPressableFeedback(
      semanticLabel: label,
      onPressed: onPressed,
      pressColor: compact ? tokens.neutralHover : null,
      style: ButtonStyle(
        fixedSize: WidgetStatePropertyAll(Size.square(compact ? 24 : 48)),
        minimumSize: const WidgetStatePropertyAll(Size.zero),
        tapTargetSize: compact
            ? MaterialTapTargetSize.shrinkWrap
            : MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: compact ? const WidgetStatePropertyAll(CircleBorder()) : null,
        backgroundColor: compact
            ? WidgetStatePropertyAll(tokens.neutral)
            : null,
        foregroundColor: WidgetStatePropertyAll(tokens.muted),
      ),
      child: icon,
    );
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      triggerMode: compact ? TooltipTriggerMode.manual : null,
      child: compact
          ? HeroHitSlop(
              insets: clearHitSlop,
              padding: clearHitSlop,
              child: button,
            )
          : button,
    );
  }
}

class _SearchIcon extends StatelessWidget {
  const _SearchIcon();

  @override
  Widget build(BuildContext context) => Transform.flip(
    flipX: Directionality.of(context) == TextDirection.rtl,
    child: CustomPaint(
      size: const Size.square(16),
      painter: _SearchIconPainter(IconTheme.of(context).color!),
    ),
  );
}

class _SearchIconPainter extends CustomPainter {
  const _SearchIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(const Offset(7, 7), 5.25, stroke);
    canvas.drawLine(const Offset(11.2, 11.2), const Offset(14, 14), stroke);
  }

  @override
  bool shouldRepaint(_SearchIconPainter oldDelegate) =>
      color != oldDelegate.color;
}
