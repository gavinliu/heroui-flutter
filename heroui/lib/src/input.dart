import 'dart:math' as math;

import 'package:flutter/cupertino.dart'
    show CupertinoTheme, NoDefaultCupertinoThemeData;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'android_paragraph_layout.dart';
import 'android_text_scaler.dart';
import 'dialog_exit_focus.dart';
import 'layout_transition.dart';
import 'field_parts.dart';
import 'field_shadow.dart';
import 'glass_view.dart';
import 'ios_selection_handles.dart';
import 'ios_text_layout.dart';
import 'ios_version.dart';
import 'surface.dart';
import 'theme.dart';
import 'theme_background.dart';

part 'input_outline.dart';

const _mobileInputFontSize = 14.0;

enum HeroFieldVariant { primary, secondary }

/// A themed Flutter form input, usable without a label or layout wrapper.
class HeroInput extends StatelessWidget {
  const HeroInput({
    super.key,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.statesController,
    this.onChanged,
    this.onSubmitted,
    this.onSaved,
    this.validator,
    this.errorText,
    this.description,
    this.placeholder,
    this.semanticLabel,
    this.selectionColor,
    this.captionTextScaler,
    this.errorTextScaler,
    this.enabled = true,
    this.editable = true,
    this.requiredField = false,
    this.readOnly = false,
    this.showReadOnlyIndicator = true,
    this.obscureText = false,
    this.autocorrect = true,
    this.autofocus = false,
    this.animateCaption = true,
    this.animateDescriptionOnMount = false,
    this.keyboardType,
    this.minLines,
    this.maxLines = 1,
    this.height,
    this.scrollController,
    this.scrollPhysics,
    this.scrollPadding = const EdgeInsets.all(20),
    this.textAlignVertical,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.inputFormatters,
    HeroFieldVariant? variant,
    this.leading,
    this.trailing,
    this.leadingConstraints,
    this.trailingConstraints,
    this.background = defaultHeroThemeBackground,
  }) : _variant = variant,
       assert(height == null || (height > 0 && height < double.infinity)),
       assert(controller == null || initialValue == null);

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final WidgetStatesController? statesController;
  final ValueChanged<String>? onChanged, onSubmitted;
  final FormFieldSetter<String>? onSaved;
  final FormFieldValidator<String>? validator;
  final String? initialValue,
      errorText,
      description,
      placeholder,
      semanticLabel;
  final bool enabled, readOnly, obscureText, autocorrect, autofocus;

  /// Tints the insertion point, selection handles, and selected text background.
  /// On Android and iOS this defaults to the theme accent, or danger while
  /// invalid. iOS uses the tint at 20 percent opacity for the background.
  final Color? selectionColor;

  /// Scales the description and error message independently of the editor.
  final TextScaler? captionTextScaler;

  /// Overrides [captionTextScaler] for the validation message.
  final TextScaler? errorTextScaler;

  /// Allows editing and focus without changing the field's enabled styling.
  final bool editable;

  /// Whether the description and validation message animate when they change.
  final bool animateCaption;

  /// Fades in the description on mount when [animateCaption] is enabled.
  final bool animateDescriptionOnMount;

  /// Whether to show a lock next to the value of a read-only field.
  final bool showReadOnlyIndicator;

  /// Marks this editor as required for assistive technology.
  /// Supply a [validator] to enforce the field requirement on submission.
  final bool requiredField;
  final TextInputType? keyboardType;
  final int? minLines, maxLines;

  /// The editor's height, excluding its description or error message.
  /// A multiline editor scrolls within this height when it is set.
  final double? height;
  final ScrollController? scrollController;
  final ScrollPhysics? scrollPhysics;

  /// Space to leave around the caret when scrolling it into view.
  final EdgeInsets scrollPadding;

  final TextAlignVertical? textAlignVertical;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;

  /// Hints for the system autofill service.
  /// An empty list lets the platform infer a type. Null disables autofill.
  final Iterable<String>? autofillHints;

  final List<TextInputFormatter>? inputFormatters;
  final HeroFieldVariant? _variant;

  /// The requested variant. When omitted, the nearest surface supplies the default.
  HeroFieldVariant get variant => _variant ?? HeroFieldVariant.primary;

  /// Optional content within the editor's leading and trailing bounds.
  ///
  /// Use HeroInputGroup to compose decorative or actionable content that
  /// follows the editor's enabled state.
  final Widget? leading, trailing;

  /// Overrides the default minimum size for the corresponding editor slot.
  final BoxConstraints? leadingConstraints, trailingConstraints;

  /// Overrides the theme layer behind the editor. Null suppresses the layer.
  final Widget? background;

  @override
  Widget build(BuildContext context) => _InputLayout(
    input: this,
    retainsFocusOutline: DialogExitFocus.wasFocused(context),
  );

  Widget _buildEditor(
    BuildContext context, {
    required bool retainsFocusOutline,
    int? androidLinePixels,
    ValueChanged<String>? handleChanged,
  }) {
    final t = HeroTheme.of(context);
    final platform = Theme.of(context).platform;
    final ios = platform == TargetPlatform.iOS;
    final android = platform == TargetPlatform.android;
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final primary = _variant == null
        ? !HeroSurface.isOnSurface(context)
        : _variant == HeroFieldVariant.primary;
    final mobile = ios || android;
    final radius = BorderRadius.circular(t.controlRadius);
    final opacity = enabled ? 1.0 : .5;
    final focusWidth = ios ? 1.0 : (android ? 1.5 : 2.0);
    final fontSize = mobile ? _mobileInputFontSize : 16.0;
    final horizontalPadding = ios ? 8.0 : (android ? 9.5 : 12.0);
    final textArea =
        mobile && maxLines != 1 && textAlignVertical == TextAlignVertical.top;
    final fixedMultiline = height != null && maxLines != 1;
    final clipAtFieldEdge = fixedMultiline && ios;
    final iosSingleLine = ios && !kIsWeb && maxLines == 1 && height == null;
    final iosDynamicType = iosSingleLine ? heroIosDynamicType(context) : null;
    final iosEditorScaler = iosDynamicType == null
        ? null
        : TextScaler.linear(iosDynamicType.multiplier);
    // Use the system display face at larger sizes for UIKit's tighter spacing.
    final usesDisplayFont =
        iosSingleLine &&
        (iosEditorScaler ?? MediaQuery.textScalerOf(context)).scale(fontSize) >=
            28;
    final androidLine = android && !kIsWeb && maxLines == 1 && height == null
        ? _androidInputLine(
            MediaQuery.of(context),
            fontSize,
            focusWidth,
            androidLinePixels,
          )
        : null;
    final lineHeight = textArea ? (android ? 20.5 : 17.0) : 24.0;
    // The native single-line UITextField supplies its own intrinsic line
    // height. The input style sets a 48-point minimum and no vertical padding.
    final topPadding = iosSingleLine
        ? 0.0
        : androidLine?.top ?? (textArea ? (android ? 9.5 : 8.0) : 12.0);
    final bottomPadding = iosSingleLine
        ? 0.0
        : androidLine?.bottom ?? (textArea ? 8.0 : 12.0);
    final fill = primary ? t.field : t.neutral;
    final layer = resolveHeroThemeBackground(
      context,
      background,
      fallbackColor: fill,
    );
    // Compose the native text field's translucent fill in the same UIKit
    // view as its blur. A Flutter overlay surface blends these colors in a
    // different color space on iOS.
    final usesUIKitFill =
        heroNativeGlassAvailable &&
        layer != null &&
        identical(background, defaultHeroThemeBackground);
    // UIKit applies the disabled opacity after composing the field and shadow.
    final fadeIosField = ios && !enabled && !usesUIKitFill;
    final shadow = primary && (android || !dark)
        ? (fadeIosField ? 1.0 : opacity)
        : 0.0;
    // Android dims the disabled text against the field fill before fading the
    // editor. Keep the elevation below that composited layer.
    final foreground = android && !enabled
        ? Color.lerp(fill, t.foreground, opacity)!
        : t.foreground;
    Color fieldColor(Color color) => android || fadeIosField
        ? color
        : color.withValues(alpha: color.a * opacity);
    InputBorder outline(Color color, [double width = 1]) {
      final side = BorderSide(
        color: fieldColor(color),
        width: width,
        strokeAlign: ios
            ? BorderSide.strokeAlignOutside
            : BorderSide.strokeAlignInside,
      );
      return mobile
          ? _HeroInputOutline(
              borderRadius: radius,
              borderSide: side,
              continuous: ios,
            )
          : OutlineInputBorder(borderRadius: radius, borderSide: side);
    }

    Widget viewport(Widget editor) {
      // UIKit scrolls the text insets with the content. Android clips at
      // the padded text bounds.
      if (height != null) {
        editor = SizedBox(
          height: height,
          child: clipAtFieldEdge
              ? ClipRect(clipper: const _EditorOutlineClipper(), child: editor)
              : editor,
        );
      }
      if (android) editor = Opacity(opacity: opacity, child: editor);
      // Keep the editable subtree mounted when the theme layer changes while
      // the editor is focused. Only the background follows the field's shape.
      final surface = Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          if (layer != null)
            Positioned.fill(
              child: IgnorePointer(
                child: ClipPath(
                  clipper: ShapeBorderClipper(
                    shape: ios
                        ? RoundedSuperellipseBorder(borderRadius: radius)
                        : RoundedRectangleBorder(borderRadius: radius),
                  ),
                  child: usesUIKitFill
                      ? HeroIosBlurView(
                          intensity: 25,
                          tint: dark ? HeroGlassTint.dark : HeroGlassTint.light,
                          foregroundColor: fieldColor(fill),
                        )
                      : layer,
                ),
              ),
            ),
          editor,
        ],
      );
      // The shadow belongs to the field exterior in every Flutter version.
      final painted = mobile
          ? CustomPaint(
              painter: shadow > 0 && !usesUIKitFill
                  ? _EditorShadow(radius, continuous: ios, opacity: shadow)
                  : null,
              child: surface,
            )
          : surface;
      return fadeIosField ? Opacity(opacity: opacity, child: painted) : painted;
    }

    final focusedOutline = outline(t.accent, focusWidth);
    final resting = retainsFocusOutline
        ? focusedOutline
        : outline(t.configuredFieldBorder ?? Colors.transparent);
    final readOnlyIcon =
        readOnly && editable && enabled && showReadOnlyIndicator
        ? Tooltip(
            message: 'Read only',
            child: Icon(Icons.lock_outline, size: 16, color: t.muted),
          )
        : null;
    final style = TextStyle(
      color: fieldColor(foreground),
      fontFamily: ios
          ? (usesDisplayFont ? 'CupertinoSystemDisplay' : 'CupertinoSystemText')
          : null,
      fontSize: fontSize,
      height: iosSingleLine
          ? kTextHeightNone
          : androidLine?.heightFactor ?? lineHeight / fontSize,
      letterSpacing: mobile ? 0 : null,
    );
    // The native line already includes fallback glyph metrics. Constrain the
    // hint to that line just as EditableText does for the typed value.
    final measuredHint = androidLinePixels == null || placeholder == null
        ? null
        : Text(
            placeholder!,
            style: style.copyWith(color: fieldColor(t.muted)),
            strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
    final input = _HeroFormEditor(
      semanticLabel: semanticLabel,
      description: description,
      requiredField: requiredField,
      animateCaption: animateCaption,
      animateDescriptionOnMount: animateDescriptionOnMount,
      viewport: viewport,
      selectionColor: selectionColor,
      captionTextScaler: captionTextScaler,
      errorTextScaler: errorTextScaler,
      editorTextScaler: androidLine?.scaler ?? iosEditorScaler,
      controller: controller,
      initialValue: initialValue,
      focusNode: focusNode,
      statesController: statesController,
      onChanged: handleChanged ?? onChanged,
      onFieldSubmitted: onSubmitted,
      onSaved: onSaved,
      validator: validator,
      forceErrorText: errorText,
      enabled: enabled,
      editable: editable,
      readOnly: readOnly || !editable,
      obscureText: obscureText,
      autocorrect: autocorrect,
      autofocus: autofocus,
      keyboardType: keyboardType,
      minLines: fixedMultiline ? null : minLines,
      maxLines: fixedMultiline ? null : maxLines,
      expands: fixedMultiline,
      scrollController: scrollController,
      scrollPhysics: scrollPhysics,
      scrollPadding: scrollPadding,
      dragStartBehavior: android && textArea
          ? DragStartBehavior.down
          : DragStartBehavior.start,
      clipBehavior: clipAtFieldEdge ? Clip.none : Clip.hardEdge,
      textAlignVertical: textAlignVertical,
      textInputAction:
          textInputAction ??
          (ios && maxLines == 1 ? TextInputAction.newline : null),
      textCapitalization: textCapitalization,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      cursorColor: selectionColor ?? t.accent,
      cursorErrorColor: selectionColor ?? t.danger,
      selectionControls: ios && heroIosMajorVersion >= 27
          ? HeroIosSelectionHandles(
              fontSize: MediaQuery.textScalerOf(context).scale(fontSize),
            )
          : null,
      cursorHeight: ios
          ? (MediaQuery.textScalerOf(context).scale(20) - 2).clamp(
              0,
              double.infinity,
            )
          : null,
      style: style,
      decoration: InputDecoration(
        isDense: iosSingleLine ? false : null,
        maintainHintSize: androidLine == null,
        hint: measuredHint,
        hintText: measuredHint == null ? placeholder : null,
        hintMaxLines: androidLine == null ? null : 1,
        prefixIcon: leading,
        prefixIconConstraints: leadingConstraints,
        suffixIconConstraints: trailingConstraints,
        suffixIcon: readOnlyIcon != null && trailing != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [readOnlyIcon, trailing!],
              )
            : trailing ?? readOnlyIcon,
        hintStyle: TextStyle(color: fieldColor(t.muted)),
        filled: !usesUIKitFill,
        fillColor: fieldColor(fill),
        border: resting,
        enabledBorder: resting,
        disabledBorder: outline(Colors.transparent),
        focusedBorder: focusedOutline,
        errorBorder: outline(
          t.danger,
          mobile || retainsFocusOutline ? focusWidth : 1,
        ),
        focusedErrorBorder: outline(t.danger, focusWidth),
        hoverColor: mobile
            ? Colors.transparent
            : t.foreground.withValues(alpha: .04),
        contentPadding: EdgeInsets.fromLTRB(
          horizontalPadding,
          topPadding,
          horizontalPadding,
          bottomPadding,
        ),
      ),
    );
    // HeroControlScope preserves ambient Directionality for the slots. Keep
    // the editor at the same tree position when a slot is added or removed.
    return HeroControlScope(child: input);
  }
}

({AndroidTextScaler scaler, double heightFactor, double top, double bottom})
_androidInputLine(
  MediaQueryData media,
  double fontSize,
  double borderWidth,
  int? measuredPixels,
) {
  final density = media.devicePixelRatio;
  final scaler = AndroidTextScaler(media.textScaler, density);
  final scaledSize = scaler.scale(fontSize);
  final lineHeight = measuredPixels == null
      ? scaler.lineHeightWithFontPadding(fontSize)
      : measuredPixels / density;
  final insets = scaler.defaultEditTextPadding;
  final top = insets.top + borderWidth;
  final bottom = insets.bottom + borderWidth;
  final minimumHeightInset =
      math.max(0.0, 48 - (lineHeight + top + bottom)) / 2;
  // Flutter rounds the rendered line to a logical pixel. Keep that rounding
  // in the insets so the outer box still follows Android's physical metrics.
  final roundingInset = (lineHeight - lineHeight.roundToDouble()) / 2;
  return (
    scaler: scaler,
    heightFactor: scaledSize == 0 ? 1 : lineHeight / scaledSize,
    top: top + minimumHeightInset + roundingInset,
    bottom: bottom + minimumHeightInset + roundingInset,
  );
}

class _InputLayout extends StatefulWidget {
  const _InputLayout({required this.input, required this.retainsFocusOutline});

  final HeroInput input;
  final bool retainsFocusOutline;

  @override
  State<_InputLayout> createState() => _InputLayoutState();
}

class _InputLayoutState extends State<_InputLayout> {
  late String _text;
  bool _measureAndroidLine = false;
  ({String text, int fontSize})? _request;
  int? _linePixels;

  @override
  void initState() {
    super.initState();
    final input = widget.input;
    _text = input.controller?.text ?? input.initialValue ?? '';
    input.controller?.addListener(_controllerChanged);
  }

  @override
  void didUpdateWidget(_InputLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldController = oldWidget.input.controller;
    final controller = widget.input.controller;
    if (oldController != controller) {
      oldController?.removeListener(_controllerChanged);
      // TextFormField retains the last value when switching to its controller.
      _text = controller?.text ?? oldController!.text;
      controller?.addListener(_controllerChanged);
    }
  }

  @override
  void dispose() {
    widget.input.controller?.removeListener(_controllerChanged);
    super.dispose();
  }

  String? _textForMeasurement(String value) {
    final input = widget.input;
    final visible = value.isEmpty
        ? input.placeholder ?? ''
        : input.obscureText
        ? ''
        : value;
    // ASCII uses the Roboto bounds and needs no round trip to Android.
    return visible.codeUnits.any((unit) => unit > 0x7f) ? visible : null;
  }

  void _controllerChanged() => _updateText(widget.input.controller!.text);

  void _updateText(String value) {
    final previous = _text;
    _text = value;
    if (_measureAndroidLine &&
        _textForMeasurement(value) != _textForMeasurement(previous)) {
      setState(() {});
    }
  }

  void _handleChanged(String value) {
    _updateText(value);
    widget.input.onChanged?.call(value);
  }

  Future<void> _measure(({String text, int fontSize}) request) async {
    final pixels = await measureAndroidInputLine(
      request.text,
      request.fontSize,
    );
    if (mounted && identical(_request, request) && pixels != _linePixels) {
      setState(() => _linePixels = pixels);
    }
  }

  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    _measureAndroidLine =
        !kIsWeb &&
        Theme.of(context).platform == TargetPlatform.android &&
        input.maxLines == 1 &&
        input.height == null;
    ({String text, int fontSize})? request;
    final text = _measureAndroidLine ? _textForMeasurement(_text) : null;
    if (text != null) {
      final media = MediaQuery.of(context);
      final density = media.devicePixelRatio;
      final scaler = AndroidTextScaler(media.textScaler, density);
      final fontSize = (scaler.scale(_mobileInputFontSize) * density).round();
      if (fontSize > 0) request = (text: text, fontSize: fontSize);
    }
    if (_request != request) {
      if (_request?.fontSize != request?.fontSize) _linePixels = null;
      _request = request;
      if (request != null) _measure(request);
    }
    return input._buildEditor(
      context,
      retainsFocusOutline: widget.retainsFocusOutline,
      androidLinePixels: _linePixels,
      handleChanged: _handleChanged,
    );
  }
}

class _InputSelectionStyle extends StatelessWidget {
  const _InputSelectionStyle({required this.tint, required this.child});

  final Color? tint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ios = theme.platform == TargetPlatform.iOS;
    final color = tint;
    final inherited = DefaultSelectionStyle.of(context);
    final selection = TextSelectionTheme.of(context).copyWith(
      cursorColor: inherited.cursorColor,
      selectionColor: color == null
          ? inherited.selectionColor
          : ios
          ? color.withValues(alpha: .20 * color.a)
          : color,
      selectionHandleColor: color,
    );
    return CupertinoTheme(
      data: ios && color != null
          ? MaterialBasedCupertinoThemeData(
              materialTheme: theme.copyWith(
                textSelectionTheme: selection,
                // Older Flutter versions use the primary color for handles.
                cupertinoOverrideTheme: NoDefaultCupertinoThemeData(
                  primaryColor: color,
                ),
              ),
            )
          : CupertinoTheme.of(context),
      child: TextSelectionTheme(data: selection, child: child),
    );
  }
}

class _HeroFormEditor extends TextFormField {
  _HeroFormEditor({
    required this.semanticLabel,
    required this.description,
    required this.requiredField,
    required this.animateCaption,
    required this.animateDescriptionOnMount,
    required this.editable,
    required this.viewport,
    required this.selectionColor,
    required this.captionTextScaler,
    required this.errorTextScaler,
    required this.editorTextScaler,
    super.controller,
    super.initialValue,
    super.focusNode,
    super.statesController,
    super.onChanged,
    super.onFieldSubmitted,
    super.onSaved,
    super.validator,
    super.forceErrorText,
    super.enabled,
    super.readOnly,
    super.obscureText,
    super.autocorrect,
    super.autofocus,
    super.keyboardType,
    super.minLines,
    super.maxLines,
    super.expands,
    super.scrollController,
    super.scrollPhysics,
    super.scrollPadding,
    super.dragStartBehavior,
    super.clipBehavior,
    super.textAlignVertical,
    super.textInputAction,
    super.textCapitalization,
    super.autofillHints,
    super.inputFormatters,
    super.cursorColor,
    super.cursorErrorColor,
    super.cursorHeight,
    super.selectionControls,
    super.style,
    super.decoration,
  }) : super(
         canRequestFocus: editable,
         ignorePointers: !editable,
         enableInteractiveSelection: editable ? null : false,
         errorBuilder: (_, _) => const SizedBox.shrink(),
       );

  final String? semanticLabel, description;
  final bool requiredField, animateCaption, animateDescriptionOnMount, editable;
  final Widget Function(Widget editor) viewport;
  final Color? selectionColor;
  final TextScaler? captionTextScaler;
  final TextScaler? errorTextScaler;
  final TextScaler? editorTextScaler;

  // Read the same FormFieldState as Flutter's error decoration. This keeps the
  // focused editor's hint up to date even when one error changes into another,
  // without rerunning the validator or bypassing Flutter's form lifecycle.
  @override
  FormFieldBuilder<String> get builder => (field) {
    final error = field.errorText;
    final tokens = HeroTheme.of(field.context);
    final tint =
        selectionColor ??
        switch (Theme.of(field.context).platform) {
          TargetPlatform.android ||
          TargetPlatform.iOS => error == null ? tokens.accent : tokens.danger,
          _ => null,
        };
    final hint = [?description, ?error].join('\n');
    final text = error ?? description;
    Widget? message;
    if (text != null) {
      Widget content = error != null
          ? HeroFieldError(error, animate: false)
          : ExcludeSemantics(child: HeroDescription(text, enabled: enabled));
      final scaler = error == null
          ? captionTextScaler
          : errorTextScaler ?? captionTextScaler;
      if (scaler != null) {
        content = MediaQuery(
          data: MediaQuery.of(field.context).copyWith(textScaler: scaler),
          child: content,
        );
      }
      message = Padding(
        key: ValueKey(error != null),
        padding: const EdgeInsets.only(top: 6),
        child: content,
      );
    }
    final caption = LayoutTransition(
      animate: animateCaption,
      animateOnMount: error != null || animateDescriptionOnMount,
      exitDuration: Duration(milliseconds: error == null ? 150 : 100),
      child: message,
    );
    Widget editor = super.builder(field);
    if (editorTextScaler case final scaler?) {
      editor = MediaQuery(
        data: MediaQuery.of(field.context).copyWith(textScaler: scaler),
        child: editor,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: Semantics(
            label: semanticLabel,
            enabled: editable ? null : false,
            isRequired: requiredField ? true : null,
            hint: hint.isEmpty ? null : hint,
            child: viewport(_InputSelectionStyle(tint: tint, child: editor)),
          ),
        ),
        caption,
      ],
    );
  };
}
