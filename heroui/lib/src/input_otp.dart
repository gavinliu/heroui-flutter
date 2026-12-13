import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'android_text_editing.dart';
import 'android_text_scaler.dart';
import 'animation_curve.dart';
import 'field_shadow.dart';
import 'input.dart' show HeroFieldVariant;
import 'surface.dart';
import 'theme.dart';
import 'theme_background.dart';

/// Keyboard layouts and optional character filters for [HeroInputOtp].
enum HeroInputOtpCharacterSet { digits, letters, alphanumeric }

/// The two endpoints of a caret pulse and its duration in one direction.
typedef HeroInputOtpCaretPulse = ({
  double minimum,
  double maximum,
  Duration duration,
});

/// Controls the caret's opacity and height on independent clocks.
@immutable
class HeroInputOtpCaretMotion {
  const HeroInputOtpCaretMotion({
    this.enabled = true,
    this.opacity = (
      minimum: 0,
      maximum: 1,
      duration: const Duration(milliseconds: 500),
    ),
    this.height = (
      minimum: 16,
      maximum: 18,
      duration: const Duration(milliseconds: 500),
    ),
  });

  /// When false, the caret uses the two maximum values immediately.
  final bool enabled;
  final HeroInputOtpCaretPulse opacity, height;
}

/// Builds one layer of a slot value transition from zero to one.
typedef HeroInputOtpDigitTransitionBuilder =
    Widget Function(BuildContext context, double progress, Widget child);

/// Timing and an optional replacement for a slot value's fade or flip.
@immutable
class HeroInputOtpDigitTransition {
  const HeroInputOtpDigitTransition({
    required this.duration,
    this.curve = Curves.linear,
    this.builder,
  });

  /// A zero duration skips this layer's animation.
  final Duration duration;
  final Curve curve;
  final HeroInputOtpDigitTransitionBuilder? builder;
}

/// Configures the wrapper and text transitions when a slot gains or loses its
/// value. On exit the value leaves when the first animated layer finishes.
@immutable
class HeroInputOtpDigitMotion {
  const HeroInputOtpDigitMotion({
    this.enabled = true,
    this.wrapperEnter = const HeroInputOtpDigitTransition(
      duration: Duration(milliseconds: 250),
      curve: heroNativeEaseInOutQuad,
    ),
    this.wrapperExit = const HeroInputOtpDigitTransition(
      duration: Duration(milliseconds: 100),
      curve: heroNativeEaseInOutQuad,
    ),
    this.textEnter = const HeroInputOtpDigitTransition(
      duration: Duration(milliseconds: 250),
      curve: Cubic(0, .75, .5, .9),
    ),
    this.textExit = const HeroInputOtpDigitTransition(
      duration: Duration(milliseconds: 250),
      curve: Cubic(.6, .1, .4, .8),
    ),
  });

  final bool enabled;
  final HeroInputOtpDigitTransition wrapperEnter, wrapperExit;
  final HeroInputOtpDigitTransition textEnter, textExit;
}

/// Slot geometry and typography for a verification code.
class HeroInputOtpStyle {
  const HeroInputOtpStyle({
    this.slotWidth = 44,
    this.slotSpacing = 8,
    this.groupSpacing = 24,
    this.showSeparator = true,
    this.fullWidth = false,
    this.padding = EdgeInsets.zero,
    HeroFieldVariant? variant,
    this.valueStyle,
    this.placeholderStyle,
  }) : _variant = variant,
       assert(slotWidth > 0),
       assert(slotSpacing >= 0),
       assert(groupSpacing >= 0);

  final double slotWidth, slotSpacing, groupSpacing;
  final bool showSeparator;

  /// Fills the available width with one editable area and centers the slots.
  final bool fullWidth;

  /// Adds padding inside the editable area, around the slots.
  final EdgeInsetsGeometry padding;

  final HeroFieldVariant? _variant;
  final TextStyle? valueStyle, placeholderStyle;

  HeroFieldVariant get variant => _variant ?? HeroFieldVariant.primary;
}

/// Overrides for a single slot in a [HeroInputOtp]. Null values inherit the
/// field's settings for that slot.
@immutable
class HeroInputOtpSlotOptions {
  const HeroInputOtpSlotOptions({
    this.variant,
    this.decoration,
    this.placeholder,
    this.valueStyle,
    this.placeholderStyle,
    this.caretMotion,
    this.digitMotion,
    this.showCaret = true,
    this.showOutline = true,
  });

  final HeroFieldVariant? variant;
  final BoxDecoration? decoration;

  /// Text displayed while this slot is empty and inactive. Pass an empty
  /// string to omit the placeholder in this slot.
  final String? placeholder;
  final TextStyle? valueStyle, placeholderStyle;
  final HeroInputOtpCaretMotion? caretMotion;
  final HeroInputOtpDigitMotion? digitMotion;
  final bool showCaret, showOutline;
}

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
    this.initialValue = '',
    this.focusNode,
    this.semanticLabel = 'Verification code',
    this.enabled = true,
    this.autofocus = false,
    this.invalid = false,
    this.placeholder = '',
    this.slotDecoration,
    this.slotBackgroundBuilder,
    this.slotOptionsBuilder,
    this.style = const HeroInputOtpStyle(),
    this.animate = true,
    this.caretMotion = const HeroInputOtpCaretMotion(),
    this.digitMotion = const HeroInputOtpDigitMotion(),
    HeroInputOtpCharacterSet? characterSet,
    this.pattern,
    this.pasteTransformer,
    this.onChanged,
    this.onComplete,
  }) : _characterSet = characterSet,
       assert(length > 0),
       assert(
         separatorAfter == null ||
             (separatorAfter > 0 && separatorAfter < length),
       );

  final int length;
  final int? separatorAfter;

  /// As with [TextField], programmatic changes bypass input formatters and
  /// callbacks. Use [HeroInputOtpState.setValue] to validate and notify.
  final TextEditingController? controller;

  /// The initial value for an input that owns its controller.
  final String initialValue;

  final FocusNode? focusNode;
  final String semanticLabel;
  final bool enabled, autofocus, invalid;

  /// One placeholder character per slot. Remaining slots stay empty.
  final String placeholder;

  /// Whether digits and the caret animate.
  final bool animate;
  final HeroInputOtpCaretMotion caretMotion;
  final HeroInputOtpDigitMotion digitMotion;

  /// Overrides the slot fill and shape. The focus outline follows that shape.
  final BoxDecoration? slotDecoration;

  /// Replaces the theme layer for each slot. Returning null removes that layer.
  final Widget? Function(BuildContext context, int index)?
  slotBackgroundBuilder;

  /// Overrides the appearance and motion of the slot at a zero-based index.
  final HeroInputOtpSlotOptions? Function(BuildContext context, int index)?
  slotOptionsBuilder;

  final HeroInputOtpStyle style;

  final HeroInputOtpCharacterSet? _characterSet;

  /// Selects the keyboard layout, which defaults to digits.
  /// Passing a character set also enables character filtering when neither
  /// [pattern] nor [pasteTransformer] is supplied.
  HeroInputOtpCharacterSet get characterSet =>
      _characterSet ?? HeroInputOtpCharacterSet.digits;

  /// Accepts an entire edit when its resulting text matches this expression.
  /// Use anchors to validate the whole string. Deleting all text is allowed.
  final RegExp? pattern;

  /// Transforms the whole, length-limited value when an edit adds more than
  /// one character. The result is limited again before validation. By default,
  /// a paste must fill every slot with ASCII digits.
  /// [HeroInputOtpState.setValue] passes the entire replacement to this
  /// transformer before limiting its length.
  final String Function(String value)? pasteTransformer;

  final ValueChanged<String>? onChanged;

  /// Called once for each edit that changes the code to a complete value.
  /// Moving focus, changing the selection, or submitting again does not
  /// complete the same unchanged value. Deleting and reinserting can complete
  /// it again. [HeroInputOtpState.setValue] also completes each explicitly
  /// submitted full value.
  final ValueChanged<String>? onComplete;

  @override
  HeroInputOtpState createState() => HeroInputOtpState();
}

/// Imperative actions for a mounted [HeroInputOtp]. Access this state with a
/// [GlobalKey] when an action needs to run the field's validation or callbacks.
class HeroInputOtpState extends State<HeroInputOtp> {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;

  TextEditingController get _controller =>
      widget.controller ??
      (_internalController ??= TextEditingController(
        text: widget.initialValue,
      ));

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  /// Sets the code after transforming a longer replacement, limiting it to
  /// [HeroInputOtp.length], and validating it with [HeroInputOtp.pattern].
  void setValue(String value) {
    final previous = _controller.value;
    final filter = _characterFilter();
    final text = filter == null
        ? _normalizeText(previous.text, value)
        : filter
              .formatEditUpdate(previous, _endSelection(value))
              .text
              .characters
              .take(widget.length)
              .string;
    if (text == null) return;
    if (previous.text != text) {
      _controller.value = _endSelection(text);
      widget.onChanged?.call(text);
    }
    if (text.characters.length == widget.length) widget.onComplete?.call(text);
  }

  /// Clears the value and notifies [HeroInputOtp.onChanged] if it changed.
  void clear() {
    if (_controller.text.isEmpty) return;
    _controller.clear();
    widget.onChanged?.call('');
  }

  /// Focuses the editor when the input is enabled.
  void focus() {
    if (widget.enabled) _focusNode.requestFocus();
  }

  /// Removes focus from the editor.
  void blur() => _focusNode.unfocus();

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

  TextEditingValue _endSelection(String text) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );

  TextInputFormatter? _characterFilter() {
    if (widget._characterSet == null ||
        widget.pattern != null ||
        widget.pasteTransformer != null) {
      return null;
    }
    return FilteringTextInputFormatter.allow(switch (widget.characterSet) {
      HeroInputOtpCharacterSet.digits => RegExp('[0-9]'),
      HeroInputOtpCharacterSet.letters => RegExp('[a-zA-Z]'),
      HeroInputOtpCharacterSet.alphanumeric => RegExp('[a-zA-Z0-9]'),
    });
  }

  String? _normalizeText(String previous, String input) {
    final length = widget.length;
    var text = input;
    if (input.characters.length > previous.characters.length + 1) {
      text =
          widget.pasteTransformer?.call(input) ??
          RegExp(
            '(?:^|[^0-9])([0-9]{$length})(?![0-9])',
          ).firstMatch(input)?.group(1) ??
          '';
    }
    text = text.characters.take(length).string;
    final pattern = widget.pattern;
    if (pattern != null && text.isNotEmpty && !pattern.hasMatch(text)) {
      return null;
    }
    return text;
  }

  List<TextInputFormatter> _inputFormatters() {
    final length = widget.length;
    final fallbackLimit = LengthLimitingTextInputFormatter(
      length,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
    );
    final limit = TextInputFormatter.withFunction((previous, edit) {
      if (edit.text.characters.length <= length) return edit;
      final selection = previous.selection;
      if (!selection.isValid || selection.end > previous.text.length) {
        return fallbackLimit.formatEditUpdate(previous, edit);
      }

      final prefix = previous.text.substring(0, selection.start);
      final suffix = previous.text.substring(selection.end);
      final replacementEnd = edit.text.length - suffix.length;
      if (replacementEnd < prefix.length ||
          !edit.text.startsWith(prefix) ||
          !edit.text.endsWith(suffix)) {
        return fallbackLimit.formatEditUpdate(previous, edit);
      }

      // Native limits the replacement range and preserves the rest of the code.
      final available = length - suffix.characters.length;
      if (available <= 0) return fallbackLimit.formatEditUpdate(previous, edit);
      final head = edit.text
          .substring(0, replacementEnd)
          .characters
          .take(available)
          .string;
      if (head.length < prefix.length) return previous;

      final removed = replacementEnd - head.length;
      int adjust(int offset) => offset <= head.length
          ? offset
          : math.max(head.length, offset - removed);
      final composing = edit.composing;
      return edit.copyWith(
        text: head + suffix,
        selection: edit.selection.copyWith(
          baseOffset: adjust(edit.selection.baseOffset),
          extentOffset: adjust(edit.selection.extentOffset),
        ),
        composing: composing.isValid
            ? TextRange(
                start: adjust(composing.start),
                end: adjust(composing.end),
              )
            : TextRange.empty,
      );
    });
    final filter = _characterFilter();
    if (filter != null) return [filter, limit];

    return [
      limit,
      TextInputFormatter.withFunction((previous, edit) {
        final text = _normalizeText(previous.text, edit.text);
        if (text == null) return previous;
        if (text == edit.text) return edit;
        return _endSelection(text);
      }),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final placeholders = widget.placeholder.characters.toList(growable: false);
    final inputFormatters = _inputFormatters();

    return LayoutBuilder(
      builder: (context, constraints) {
        final style = widget.style;
        final slotOptions = List.generate(
          widget.length,
          (index) => widget.slotOptionsBuilder?.call(context, index),
        );
        final slotWidth = style.slotWidth;
        final slotGap = style.slotSpacing;
        final separatorWidth = style.showSeparator
            ? math.min(8.0, style.groupSpacing)
            : 0.0;
        final separatorExtra = widget.separatorAfter == null
            ? 0.0
            : style.groupSpacing - slotGap;
        final preferredWidth =
            widget.length * slotWidth +
            (widget.length - 1) * slotGap +
            separatorExtra;
        final padding = style.padding.resolve(Directionality.of(context));
        final available = math.max(
          0.0,
          constraints.maxWidth - padding.horizontal,
        );
        final slotsWidth = math.min(preferredWidth, available);
        final width = style.fullWidth && constraints.hasBoundedWidth
            ? constraints.maxWidth
            : slotsWidth + padding.horizontal;
        final scale = slotsWidth / preferredWidth;

        final textScaler = MediaQuery.textScalerOf(context);
        var height = 48.0;
        for (final slot in slotOptions) {
          final fontSize =
              slot?.valueStyle?.fontSize ?? style.valueStyle?.fontSize ?? 18;
          height = math.max(height, 16 + textScaler.scale(fontSize) * 1.2);
        }
        final variant =
            style._variant ??
            (HeroSurface.isOnSurface(context)
                ? HeroFieldVariant.secondary
                : HeroFieldVariant.primary);

        final slots = ExcludeSemantics(
          child: AnimatedBuilder(
            animation: Listenable.merge([_focusNode, _controller]),
            builder: (context, _) {
              final value = _controller.value;
              final characters = value.text.characters.toList(growable: false);
              final focused = widget.enabled && _focusNode.hasFocus;
              final animate =
                  widget.animate && !MediaQuery.disableAnimationsOf(context);
              // The slots track progress; EditableText owns selection.
              final activeIndex = characters.length;
              return Row(
                children: [
                  for (final (index, options) in slotOptions.indexed) ...[
                    if (index == widget.separatorAfter) ...[
                      if (separatorWidth > 0) ...[
                        SizedBox(
                          width:
                              (style.groupSpacing - separatorWidth) * scale / 2,
                        ),
                        Container(
                          width: separatorWidth * scale,
                          height: 2,
                          decoration: BoxDecoration(
                            color: tokens.separator.withValues(alpha: .5),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        SizedBox(
                          width:
                              (style.groupSpacing - separatorWidth) * scale / 2,
                        ),
                      ] else
                        SizedBox(width: style.groupSpacing * scale),
                    ] else if (index != 0)
                      SizedBox(width: slotGap * scale),
                    Expanded(
                      key: ValueKey(index),
                      child: _Slot(
                        editorText: value.text,
                        character: index < characters.length
                            ? characters[index]
                            : null,
                        placeholder:
                            options?.placeholder ??
                            (index < placeholders.length
                                ? placeholders[index]
                                : ''),
                        decoration:
                            options?.decoration ?? widget.slotDecoration,
                        style: style,
                        options: options,
                        variant: options?.variant ?? variant,
                        background: widget.slotBackgroundBuilder == null
                            ? defaultHeroThemeBackground
                            : widget.slotBackgroundBuilder!(context, index),
                        focused: focused,
                        active: focused && index == activeIndex,
                        animate: animate,
                        caretMotion: options?.caretMotion ?? widget.caretMotion,
                        digitMotion: options?.digitMotion ?? widget.digitMotion,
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
        );

        return Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox(
            width: width,
            height: height + padding.vertical,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: padding,
                    child: Center(
                      child: SizedBox(width: slotsWidth, child: slots),
                    ),
                  ),
                  _editor(
                    context,
                    inputFormatters: inputFormatters,
                    height: math.min(
                      constraints.maxHeight,
                      height + padding.vertical,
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

  Widget _editor(
    BuildContext context, {
    required List<TextInputFormatter> inputFormatters,
    required double height,
  }) {
    final tokens = HeroTheme.of(context);
    final media = MediaQuery.of(context);
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    final scaler = android
        ? AndroidTextScaler(media.textScaler, media.devicePixelRatio)
        : null;
    const collapsed = InputDecoration.collapsed(hintText: '');
    var decoration = collapsed;
    var textStyle = const TextStyle(color: Colors.transparent);
    if (scaler != null) {
      const fontSize = 14.0;
      final lineHeight = scaler.lineHeightWithFontPadding(fontSize);
      final fontHeight = scaler.scale(fontSize);
      final insets = scaler.defaultEditTextPadding;
      final top = math.max(
        0.0,
        (height - lineHeight + insets.top - insets.bottom) / 2,
      );
      // Keep the full field interactive and position its one editable line
      // where a native EditText places the selection handles and menu anchor.
      decoration = collapsed.copyWith(
        contentPadding: EdgeInsets.fromLTRB(insets.left, top, insets.right, 0),
      );
      textStyle = textStyle.copyWith(
        fontSize: fontSize,
        height: fontHeight == 0 ? 1 : lineHeight / fontHeight,
        letterSpacing: 0,
      );
    }

    final field = TextField(
      controller: _controller,
      focusNode: _focusNode,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      keyboardType: widget.characterSet == HeroInputOtpCharacterSet.digits
          ? TextInputType.number
          : TextInputType.text,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.oneTimeCode],
      autocorrect: false,
      enableSuggestions: false,
      showCursor: false,
      selectionControls: android
          ? HeroAndroidSelectionHandles(_focusNode)
          : null,
      contextMenuBuilder: android
          ? (_, editor) => HeroAndroidTextMenu(editor: editor)
          : const TextField().contextMenuBuilder,
      style: textStyle,
      decoration: decoration,
      inputFormatters: inputFormatters,
      onChanged: (value) {
        widget.onChanged?.call(value);
        if (value.characters.length == widget.length) {
          widget.onComplete?.call(value);
        }
      },
    );
    return HeroControlScope(
      child: Semantics(
        label: widget.semanticLabel,
        hint: '${widget.length} characters',
        child: TextSelectionTheme(
          data: TextSelectionThemeData(
            selectionColor: Colors.transparent,
            selectionHandleColor: android
                ? (media.platformBrightness == Brightness.dark
                      ? const Color(0xff80cbc4)
                      : const Color(0xff008577))
                : tokens.accent,
          ),
          child: scaler == null
              ? field
              : MediaQuery(
                  data: media.copyWith(textScaler: scaler),
                  child: field,
                ),
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.editorText,
    required this.character,
    required this.placeholder,
    required this.decoration,
    required this.style,
    required this.options,
    required this.variant,
    required this.background,
    required this.focused,
    required this.active,
    required this.animate,
    required this.caretMotion,
    required this.digitMotion,
    required this.enabled,
    required this.invalid,
    required this.tokens,
  });

  final String? character;
  final String editorText, placeholder;
  final BoxDecoration? decoration;
  final HeroInputOtpStyle style;
  final HeroInputOtpSlotOptions? options;
  final HeroFieldVariant variant;
  final Widget? background;
  final bool focused, active, enabled, invalid, animate;
  final HeroInputOtpCaretMotion caretMotion;
  final HeroInputOtpDigitMotion digitMotion;
  final HeroTokens tokens;

  @override
  Widget build(BuildContext context) {
    final radius = decoration == null
        ? BorderRadius.circular(tokens.controlRadius)
        : decoration!.borderRadius ?? BorderRadius.zero;
    final side = BorderSide(color: tokens.fieldBorder);
    final shape = decoration?.shape == BoxShape.circle
        ? CircleBorder(side: side)
        : Theme.of(context).platform == TargetPlatform.iOS
        ? RoundedSuperellipseBorder(borderRadius: radius, side: side)
        : RoundedRectangleBorder(borderRadius: radius, side: side);
    final showOutline = (options?.showOutline ?? true) && (active || invalid);
    final baseFill = variant == HeroFieldVariant.secondary
        ? tokens.neutral
        : tokens.field;
    final layer = resolveHeroThemeBackground(
      context,
      background,
      fallbackColor: baseFill,
    );
    final value = character;
    final showCaret = (options?.showCaret ?? true) && active && value == null;
    final media = MediaQuery.of(context);
    final android =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    Text slotText(
      String text,
      Color color,
      TextStyle? overrides, {
      double? maxScale,
    }) {
      final textStyle = TextStyle(
        color: color,
        fontSize: 18,
        height: 28 / 18,
        fontWeight: android ? FontWeight.w400 : FontWeight.w600,
        leadingDistribution: TextLeadingDistribution.even,
      ).merge(overrides);
      final scaler = android
          ? AndroidTextScaler(
              media.textScaler,
              media.devicePixelRatio,
              maxFontSizeMultiplier: maxScale,
            )
          : null;
      return Text(
        text,
        style: scaler?.roundStyle(textStyle) ?? textStyle,
        textScaler: scaler != null
            ? TextScaler.noScaling
            : maxScale == null
            ? null
            : media.textScaler.clamp(maxScaleFactor: maxScale),
        softWrap: false,
        overflow: TextOverflow.clip,
      );
    }

    final valueStyle =
        style.valueStyle?.merge(options?.valueStyle) ?? options?.valueStyle;
    final placeholderStyle =
        style.placeholderStyle?.merge(options?.placeholderStyle) ??
        options?.placeholderStyle;
    final digit = value == null
        ? null
        : slotText(value, tokens.foreground, valueStyle, maxScale: 1.6);
    final content = Stack(
      alignment: Alignment.center,
      children: [
        if (value == null && !active && placeholder.isNotEmpty)
          slotText(
            placeholder,
            tokens.muted.withValues(alpha: .5),
            placeholderStyle,
          ),
        if (!animate || !digitMotion.enabled) ...[
          ?digit,
        ] else
          _OtpDigitSwitcher(
            key: const ValueKey('digit'),
            digit: digit,
            motion: digitMotion,
          ),
        _OtpCaret(
          key: const ValueKey('caret'),
          color: tokens.muted,
          text: editorText,
          focused: focused,
          visible: showCaret,
          animate: animate && caretMotion.enabled,
          motion: caretMotion,
        ),
      ],
    );
    final slot = Container(
      height: double.infinity,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration:
          decoration ??
          ShapeDecoration(
            color: baseFill,
            shape: shape,
            shadows:
                variant == HeroFieldVariant.primary &&
                    HeroTheme.brightnessOf(context) == Brightness.light
                ? heroFieldShadows
                : null,
          ),
      foregroundDecoration: showOutline
          ? ShapeDecoration(
              shape: shape.copyWith(
                side: BorderSide(
                  color: invalid ? tokens.danger : tokens.accent,
                  width: 2,
                  // Android overlaps the paths by 0.8 physical pixels.
                  strokeAlign: android
                      ? BorderSide.strokeAlignOutside -
                            .8 / media.devicePixelRatio
                      : BorderSide.strokeAlignOutside,
                ),
              ),
            )
          // Keep the digit switcher mounted as focus moves between slots.
          : const BoxDecoration(),
      child: layer == null
          ? content
          : SizedBox.expand(
              child: heroBackgroundBehind(layer, Center(child: content)),
            ),
    );
    return Opacity(opacity: enabled ? 1 : .5, child: slot);
  }
}

class _OtpDigitSwitcher extends StatefulWidget {
  const _OtpDigitSwitcher({
    super.key,
    required this.digit,
    required this.motion,
  });

  final Text? digit;
  final HeroInputOtpDigitMotion motion;

  @override
  State<_OtpDigitSwitcher> createState() => _OtpDigitSwitcherState();
}

typedef _OtpDigitPhase = ({
  HeroInputOtpDigitTransition wrapper,
  HeroInputOtpDigitTransition text,
});

class _OtpDigitSwitcherState extends State<_OtpDigitSwitcher>
    with TickerProviderStateMixin {
  AnimationController? _entrance;
  late _OtpDigitPhase _enterPhase;
  final _leaving =
      <AnimationController, ({Text digit, _OtpDigitPhase phase})>{};

  @override
  void didUpdateWidget(_OtpDigitSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.digit;
    if (previous == null && widget.digit != null) {
      _enterPhase = (
        wrapper: widget.motion.wrapperEnter,
        text: widget.motion.textEnter,
      );
      final entrance = _entrance ??= AnimationController(vsync: this);
      final fade = _enterPhase.wrapper.duration;
      final flip = _enterPhase.text.duration;
      entrance.duration = fade > flip ? fade : flip;
      entrance.forward(from: 0);
    } else if (previous != null && widget.digit == null) {
      // Native starts an independent exit even if entry is still in progress.
      _entrance?.stop();
      final phase = (
        wrapper: widget.motion.wrapperExit,
        text: widget.motion.textExit,
      );
      var duration = phase.wrapper.duration;
      final flip = phase.text.duration;
      // The glyph disappears when either animated view is removed.
      if (duration <= Duration.zero ||
          (flip > Duration.zero && flip < duration)) {
        duration = flip;
      }
      if (duration <= Duration.zero) return;
      final exit = AnimationController(vsync: this, duration: duration);
      _leaving[exit] = (digit: previous, phase: phase);
      exit.forward().whenComplete(() {
        if (!mounted) return;
        setState(() => _leaving.remove(exit));
        exit.dispose();
      });
    }
  }

  @override
  void dispose() {
    _entrance?.dispose();
    for (final exit in _leaving.keys) {
      exit.dispose();
    }
    super.dispose();
  }

  Widget _transition(
    Text digit,
    AnimationController controller,
    _OtpDigitPhase phase, {
    required Key key,
    bool exiting = false,
  }) {
    return AnimatedBuilder(
      key: key,
      animation: controller,
      child: digit,
      builder: (context, child) {
        final elapsed = controller.value * controller.duration!.inMicroseconds;

        double progress(HeroInputOtpDigitTransition transition) =>
            transition.curve.transform(
              (elapsed / transition.duration.inMicroseconds).clamp(0, 1),
            );

        var content = child!;
        if (phase.text.duration > Duration.zero) {
          final time = progress(phase.text);
          final turn = exiting ? time : 1 - time;
          content =
              phase.text.builder?.call(context, time, content) ??
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, -1 / 500)
                  ..rotateX(-turn * math.pi / 2),
                child: FractionalTranslation(
                  translation: Offset(0, turn),
                  child: content,
                ),
              );
        }
        if (phase.wrapper.duration <= Duration.zero) return content;
        final time = progress(phase.wrapper);
        return phase.wrapper.builder?.call(context, time, content) ??
            Opacity(
              opacity: (exiting ? 1 - time : time).clamp(0, 1),
              child: content,
            );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final digit = widget.digit;
    final entrance = _entrance;
    return Stack(
      alignment: Alignment.center,
      children: [
        for (final exit in _leaving.entries)
          _transition(
            exit.value.digit,
            exit.key,
            exit.value.phase,
            key: ObjectKey(exit.key),
            exiting: true,
          ),
        if (digit != null)
          entrance == null
              ? digit
              : _transition(
                  digit,
                  entrance,
                  _enterPhase,
                  key: const ValueKey('entering'),
                ),
      ],
    );
  }
}

class _OtpCaretClock {
  Duration? _start;
  double _startOpacity = 1;
  double _startHeight = 18;
  String? _text;
  bool _focused = false;
  bool _animated = true;
  HeroInputOtpCaretMotion _motion = const HeroInputOtpCaretMotion();

  void update({
    required String text,
    required bool focused,
    required bool animated,
    required HeroInputOtpCaretMotion motion,
  }) {
    final opacityChanged = _motion.opacity != motion.opacity;
    final heightChanged = _motion.height != motion.height;
    if (_text == text &&
        _focused == focused &&
        _animated == animated &&
        !opacityChanged &&
        !heightChanged) {
      return;
    }
    // Resume each pulse from its current value on changes to the editor.
    _startOpacity = opacityChanged ? motion.opacity.maximum : opacity;
    _startHeight = heightChanged ? motion.height.maximum : height;
    _start = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    _text = text;
    _focused = focused;
    _animated = animated;
    _motion = motion;
  }

  double get opacity => _sample(_motion.opacity, _startOpacity).clamp(0, 1);
  double get height => math.max(0, _sample(_motion.height, _startHeight));

  double _sample(HeroInputOtpCaretPulse pulse, double initial) {
    final start = _start;
    if (!_animated || start == null || pulse.duration <= Duration.zero) {
      return pulse.maximum;
    }
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final elapsed =
        (now - start).inMicroseconds / pulse.duration.inMicroseconds;
    final phase = elapsed % 2;
    final curve = heroNativeEaseInOutQuad;
    if (phase >= 1) {
      return pulse.minimum +
          (pulse.maximum - pulse.minimum) * curve.transform(phase - 1);
    }
    final from = elapsed < 1 ? initial : pulse.maximum;
    return pulse.minimum +
        (from - pulse.minimum) * (1 - curve.transform(phase));
  }
}

class _OtpCaret extends StatefulWidget {
  const _OtpCaret({
    super.key,
    required this.color,
    required this.text,
    required this.focused,
    required this.visible,
    required this.animate,
    required this.motion,
  });

  final Color color;
  final String text;
  final bool focused, visible, animate;
  final HeroInputOtpCaretMotion motion;

  @override
  State<_OtpCaret> createState() => _OtpCaretState();
}

class _OtpCaretState extends State<_OtpCaret>
    with SingleTickerProviderStateMixin {
  final _clock = _OtpCaretClock();
  Ticker? _ticker;

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(_OtpCaret oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    // Each slot's pulse advances while hidden, as in the native caret hook.
    _clock.update(
      text: widget.text,
      focused: widget.focused,
      animated: widget.animate,
      motion: widget.motion,
    );
    if (!widget.visible || !widget.animate) {
      _ticker?.stop();
    } else {
      final ticker = _ticker ??= createTicker((_) => setState(() {}));
      if (!ticker.isActive) ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) return const SizedBox.shrink();
    return Opacity(
      opacity: _clock.opacity,
      child: Container(
        width: 2,
        height: _clock.height,
        decoration: ShapeDecoration(
          color: widget.color,
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}
