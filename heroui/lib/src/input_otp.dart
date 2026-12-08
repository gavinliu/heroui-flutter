import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Character sets accepted by [HeroInputOtp].
enum HeroInputOtpCharacterSet { digits, letters, alphanumeric }

/// A single editable verification code displayed as a row of slots.
///
/// The actual [TextField] remains available to keyboards, paste, autofill and
/// assistive technology. The slots mirror its value without creating separate
/// text fields or accessibility stops.
class HeroInputOtp extends StatefulWidget {
  const HeroInputOtp({
    super.key,
    this.length = 6,
    this.separatorAfter,
    this.controller,
    this.focusNode,
    this.semanticLabel = 'Verification code',
    this.enabled = true,
    this.autofocus = false,
    this.invalid = false,
    this.characterSet = HeroInputOtpCharacterSet.digits,
    this.onChanged,
    this.onComplete,
  }) : assert(length > 0),
       assert(
         separatorAfter == null ||
             (separatorAfter > 0 && separatorAfter < length),
       );

  final int length;
  final int? separatorAfter;

  /// As with [TextField], programmatic changes bypass input formatters and
  /// callbacks. Supply an already formatted value when setting this directly.
  final TextEditingController? controller;

  final FocusNode? focusNode;
  final String semanticLabel;
  final bool enabled, autofocus, invalid;
  final HeroInputOtpCharacterSet characterSet;
  final ValueChanged<String>? onChanged;

  /// Called once for each edit that changes the code to a complete value.
  /// Moving focus, changing the selection, or submitting again does not
  /// complete the same unchanged value. Deleting and reinserting can complete
  /// it again.
  final ValueChanged<String>? onComplete;

  @override
  State<HeroInputOtp> createState() => _HeroInputOtpState();
}

class _HeroInputOtpState extends State<HeroInputOtp> {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  double? _tapX;

  TextEditingController get _controller =>
      widget.controller ?? (_internalController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void didUpdateWidget(covariant HeroInputOtp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == null && oldWidget.controller != null) {
      _controller.value = oldWidget.controller!.value;
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final allowed = switch (widget.characterSet) {
      HeroInputOtpCharacterSet.digits => RegExp('[0-9]'),
      HeroInputOtpCharacterSet.letters => RegExp('[a-zA-Z]'),
      HeroInputOtpCharacterSet.alphanumeric => RegExp('[a-zA-Z0-9]'),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        const slotWidth = 44.0;
        const slotGap = 8.0;
        const separatorWidth = 8.0;
        final separatorExtra = widget.separatorAfter == null
            ? 0.0
            : slotGap + separatorWidth;
        final preferredWidth =
            widget.length * slotWidth +
            (widget.length - 1) * slotGap +
            separatorExtra;
        final width = math.min(preferredWidth, constraints.maxWidth);
        final scale = width / preferredWidth;
        void positionTapCaret() {
          final x = _tapX;
          _tapX = null;
          if (x == null || HardwareKeyboard.instance.isShiftPressed) return;

          // Each glyph's displayed center separates the insertion positions
          // before and after it. Account for the separator and constrained width.
          final controller = _controller;
          final entered = math.min(controller.text.length, widget.length);
          var offset = 0;
          while (offset < entered) {
            final extra = offset >= (widget.separatorAfter ?? widget.length)
                ? separatorExtra
                : 0.0;
            final center =
                (offset * (slotWidth + slotGap) + slotWidth / 2 + extra) *
                scale;
            if (x < center) break;
            offset++;
          }
          controller.selection = TextSelection.collapsed(offset: offset);
        }

        final height = math.max(
          48.0,
          16 + MediaQuery.textScalerOf(context).scale(18) * 1.2,
        );

        return Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox(
            width: width,
            height: height,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_focusNode, _controller]),
                      builder: (context, _) {
                        final value = _controller.value;
                        final selection = value.selection;
                        final focused = widget.enabled && _focusNode.hasFocus;
                        final caret = selection.isValid
                            ? selection.extentOffset
                            : value.text.length;
                        final activeIndex = caret.clamp(0, widget.length - 1);
                        return Row(
                          children: [
                            for (
                              var index = 0;
                              index < widget.length;
                              index++
                            ) ...[
                              if (index != 0) SizedBox(width: slotGap * scale),
                              if (index == widget.separatorAfter) ...[
                                Container(
                                  width: separatorWidth * scale,
                                  height: 2,
                                  decoration: BoxDecoration(
                                    color: tokens.separator,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                SizedBox(width: slotGap * scale),
                              ],
                              Expanded(
                                child: _Slot(
                                  character: index < value.text.length
                                      ? value.text[index]
                                      : null,
                                  active: focused && index == activeIndex,
                                  selected:
                                      focused &&
                                      selection.isValid &&
                                      index >= selection.start &&
                                      index < selection.end,
                                  enabled: widget.enabled,
                                  invalid: widget.invalid,
                                  tokens: tokens,
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                  HeroControlScope(
                    child: Semantics(
                      label: widget.semanticLabel,
                      hint: '${widget.length} characters',
                      child: TextSelectionTheme(
                        data: TextSelectionThemeData(
                          selectionColor: Colors.transparent,
                          selectionHandleColor: tokens.accent,
                        ),
                        // Observe the position without entering the gesture
                        // arena. EditableText still handles selection gestures,
                        // long press, context menus, and assistive technology.
                        child: Listener(
                          onPointerDown: (event) {
                            _tapX = event.buttons == kPrimaryButton
                                ? event.localPosition.dx
                                : null;
                          },
                          onPointerCancel: (_) => _tapX = null,
                          child: TextField(
                            onTap: positionTapCaret,
                            controller: _controller,
                            focusNode: _focusNode,
                            enabled: widget.enabled,
                            autofocus: widget.autofocus,
                            keyboardType:
                                widget.characterSet ==
                                    HeroInputOtpCharacterSet.digits
                                ? TextInputType.number
                                : TextInputType.text,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            autocorrect: false,
                            enableSuggestions: false,
                            showCursor: false,
                            style: const TextStyle(color: Colors.transparent),
                            decoration: const InputDecoration.collapsed(
                              hintText: '',
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(allowed),
                              LengthLimitingTextInputFormatter(
                                widget.length,
                                maxLengthEnforcement:
                                    MaxLengthEnforcement.enforced,
                              ),
                            ],
                            onChanged: (value) {
                              widget.onChanged?.call(value);
                              if (value.length == widget.length) {
                                widget.onComplete?.call(value);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.character,
    required this.active,
    required this.selected,
    required this.enabled,
    required this.invalid,
    required this.tokens,
  });

  final String? character;
  final bool active, selected, enabled, invalid;
  final HeroTokens tokens;

  @override
  Widget build(BuildContext context) {
    final border = !enabled
        ? tokens.border
        : invalid
        ? tokens.danger
        : active
        ? tokens.accent
        : tokens.border;
    return Container(
      height: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: !enabled
            ? tokens.neutral
            : selected
            ? tokens.accent.withValues(alpha: .2)
            : tokens.field,
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        border: Border.all(
          color: border,
          width: enabled && (active || invalid) ? 2 : 1,
        ),
      ),
      child: active && character == null
          ? Container(width: 2, height: 18, color: tokens.muted)
          : Text(
              character ?? '•',
              style: TextStyle(
                color: character == null || !enabled
                    ? tokens.muted
                    : tokens.foreground,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              softWrap: false,
              overflow: TextOverflow.clip,
            ),
    );
  }
}
