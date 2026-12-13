import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'android_text_layout.dart';
import 'animated_wrap.dart';
import 'layout_transition.dart';
import 'field_parts.dart';
import 'hit_slop.dart';
import 'press_gesture.dart';
import 'pressable_feedback.dart';
import 'size.dart';
import 'theme.dart';
import 'theme_background.dart';

/// How pressing an item changes the group's selection.
enum HeroTagSelectionMode { none, single, multiple }

/// The fill used for unselected tags.
enum HeroTagVariant { neutral, surface }

/// Builds tag content from the current selection and enabled state.
typedef HeroTagContentBuilder =
    Widget Function(BuildContext context, bool selected, bool enabled);

/// A tag's stable value, visible label, and optional presentation.
@immutable
class HeroTagItem<T extends Object> {
  const HeroTagItem({
    required this.value,
    required this.label,
    this.child,
    this.contentBuilder,
    this.enabled = true,
    this.removable = true,
    this.onPressed,
    this.onRemove,
    this.removeLabel,
    this.padding,
    this.removeIconBuilder,
    this.background = defaultHeroThemeBackground,
  }) : assert(child == null || contentBuilder == null);

  final T value;

  /// The accessible name, and the default visible text.
  final String label;

  /// Optional non-interactive content such as an icon and text.
  final Widget? child;
  final HeroTagContentBuilder? contentBuilder;
  final bool enabled;
  final Widget? background;

  /// Whether to show the remove action when the item or group handles removal.
  final bool removable;

  /// Called when the tag body is activated, after any selection request.
  final VoidCallback? onPressed;

  /// Called when the remove action is activated, after the group's request.
  final VoidCallback? onRemove;

  /// Overrides the default accessibility label, e.g. for localization.
  final String? removeLabel;

  /// Overrides the size's pill padding. Directional values follow the list.
  final EdgeInsetsGeometry? padding;

  /// Builds the remove icon for the current visual selection state.
  final Widget Function(BuildContext context, bool selected, Color foreground)?
  removeIconBuilder;
}

/// A wrapping group of tags with optional caller-owned selection.
class HeroTagGroup<T extends Object> extends StatefulWidget {
  const HeroTagGroup({
    super.key,
    required this.items,
    this.selectionMode = HeroTagSelectionMode.none,
    Set<T>? selectedValues,
    this.defaultSelectedValues = const {},
    this.onSelectionChanged,
    this.disabledValues = const {},
    this.onRemove,
    this.enabled = true,
    this.emptyState,
    this.semanticLabel,
    this.label,
    this.description,
    this.errorText,
    this.invalid = false,
    this.labelInvalid,
    this.requiredField = false,
    this.hideDescriptionOnInvalid = false,
    this.size = HeroSize.medium,
    this.variant = HeroTagVariant.neutral,
    this.alignment = WrapAlignment.start,
    this.animateLayout = false,
  }) : _selectedValues = selectedValues;

  /// Tag values must be unique within the group.
  final List<HeroTagItem<T>> items;
  final HeroTagSelectionMode selectionMode;
  final Set<T>? _selectedValues;

  /// The selection supplied to the group, or its initial uncontrolled value.
  Set<T> get selectedValues => _selectedValues ?? defaultSelectedValues;

  /// Initial selection when the caller omits [selectedValues].
  final Set<T> defaultSelectedValues;

  final ValueChanged<Set<T>>? onSelectionChanged;
  final Set<T> disabledValues;

  /// Requests removal of a value without changing the items or selection.
  /// The caller may remove that value from both collections in the next build.
  final ValueChanged<T>? onRemove;
  final bool enabled;
  final Widget? emptyState;
  final String? semanticLabel;
  final String? label, description;

  /// Displayed below the tags while [invalid] is true.
  final String? errorText;
  final bool requiredField, invalid;

  /// Overrides the label's invalid appearance while keeping group validity.
  final bool? labelInvalid;

  /// Replaces the description with the error while the group is invalid.
  final bool hideDescriptionOnInvalid;
  final HeroSize size;
  final HeroTagVariant variant;
  final WrapAlignment alignment;

  /// Moves surviving tags between their old and new positions after relayout.
  final bool animateLayout;

  @override
  State<HeroTagGroup<T>> createState() => _HeroTagGroupState<T>();
}

class _HeroTagGroupState<T extends Object> extends State<HeroTagGroup<T>> {
  final _wrapKey = GlobalKey();
  late Set<T> _localSelection;

  Set<T> get _selection => widget._selectedValues ?? _localSelection;

  @override
  void initState() {
    super.initState();
    _localSelection = Set<T>.unmodifiable(widget.defaultSelectedValues);
  }

  void _select(T value) {
    final selected = _selection.contains(value);
    final next = switch (widget.selectionMode) {
      HeroTagSelectionMode.none => _selection,
      HeroTagSelectionMode.single => {if (!selected) value},
      HeroTagSelectionMode.multiple => {
        ..._selection.where((entry) => entry != value),
        if (!selected) value,
      },
    };
    final selection = Set<T>.unmodifiable(next);
    if (widget._selectedValues == null) {
      setState(() => _localSelection = selection);
    }
    widget.onSelectionChanged?.call(selection);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    assert(items.map((item) => item.value).toSet().length == items.length);
    final tokens = HeroTheme.of(context);
    final selectable = widget.selectionMode != HeroTagSelectionMode.none;
    final canSelect =
        selectable &&
        (widget._selectedValues == null || widget.onSelectionChanged != null);
    final enabled = widget.enabled;
    final onRemove = widget.onRemove;
    final wrap = HeroAnimatedWrap(
      key: _wrapKey,
      alignment: widget.alignment,
      animate: widget.animateLayout,
      children: [
        for (final item in items)
          _Tag(
            key: ValueKey(item.value),
            label: item.label,
            selected: _selection.contains(item.value),
            selectable: selectable,
            enabled:
                enabled &&
                item.enabled &&
                !widget.disabledValues.contains(item.value),
            onPressed: canSelect || item.onPressed != null
                ? () {
                    if (canSelect) _select(item.value);
                    item.onPressed?.call();
                  }
                : null,
            removeLabel:
                item.removable && (onRemove != null || item.onRemove != null)
                ? item.removeLabel ?? 'Remove ${item.label}'
                : null,
            onRemove: () {
              onRemove?.call(item.value);
              item.onRemove?.call();
            },
            padding: item.padding,
            removeIconBuilder: item.removeIconBuilder,
            tokens: tokens,
            size: widget.size,
            variant: widget.variant,
            background: item.background,
            contentBuilder: item.contentBuilder,
            child: item.child,
          ),
      ],
    );
    final list = items.isEmpty
        ? widget.emptyState ?? const SizedBox.shrink()
        : wrap;
    final label = widget.label;
    final description = widget.description;
    final error = widget.errorText;
    final invalid = widget.invalid;
    final hideDescription = widget.hideDescriptionOnInvalid;
    const captionPadding = EdgeInsets.only(top: 12);
    final descriptionCaption = description == null
        ? null
        : HeroDescription(
            description,
            padding: captionPadding,
            enabled: enabled,
            invalid: invalid,
            hideOnInvalid: hideDescription,
          );
    final errorCaption = error == null
        ? null
        : LayoutTransition(
            animateOnMount: true,
            exitDuration: const Duration(milliseconds: 100),
            child: invalid
                ? Padding(
                    padding: captionPadding,
                    child: HeroFieldError(error, animate: false),
                  )
                : null,
          );
    final caption =
        hideDescription && descriptionCaption != null && errorCaption != null
        ? Stack(
            alignment: AlignmentDirectional.topStart,
            clipBehavior: Clip.none,
            children: [descriptionCaption, errorCaption],
          )
        : null;
    final group = Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      isRequired: widget.requiredField ? true : null,
      validationResult: invalid
          ? SemanticsValidationResult.invalid
          : SemanticsValidationResult.none,
      child: label == null && descriptionCaption == null && errorCaption == null
          ? list
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: HeroLabel(
                      label: label,
                      requiredField: widget.requiredField,
                      invalid: widget.labelInvalid ?? invalid,
                      enabled: enabled,
                    ),
                  ),
                list,
                if (caption != null)
                  caption
                else ...[
                  ?descriptionCaption,
                  ?errorCaption,
                ],
              ],
            ),
    );
    return _TagGroupHitRegion(
      wrapKey: widget.animateLayout ? _wrapKey : null,
      child: group,
    );
  }
}

class _TagGroupHitRegion extends SingleChildRenderObjectWidget {
  const _TagGroupHitRegion({required this.wrapKey, required super.child});

  final GlobalKey? wrapKey;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTagGroupHitRegion(wrapKey);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderTagGroupHitRegion renderObject,
  ) {
    renderObject.wrapKey = wrapKey;
  }
}

class _RenderTagGroupHitRegion extends RenderProxyBox {
  _RenderTagGroupHitRegion(this.wrapKey);

  GlobalKey? wrapKey;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    final wrap = wrapKey?.currentContext?.findRenderObject();
    if (wrap is! RenderBox || !wrap.attached || !wrap.hasSize) return false;
    // The group's semantics and caption layout use the wrap's new size.
    // Forward overhanging touches directly to its painted children.
    return result.addWithPaintTransform(
      transform: wrap.getTransformTo(this),
      position: position,
      hitTest: (result, local) =>
          !wrap.size.contains(local) && wrap.hitTest(result, position: local),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    super.key,
    required this.label,
    required this.selected,
    required this.selectable,
    required this.enabled,
    required this.removeLabel,
    required this.onRemove,
    required this.padding,
    required this.removeIconBuilder,
    required this.size,
    required this.variant,
    required this.background,
    required this.onPressed,
    required this.tokens,
    required this.child,
    required this.contentBuilder,
  });

  final String label;
  final bool selected;
  final bool selectable;
  final bool enabled;
  final VoidCallback? onPressed;
  final String? removeLabel;
  final VoidCallback onRemove;
  final EdgeInsetsGeometry? padding;
  final Widget Function(BuildContext context, bool selected, Color foreground)?
  removeIconBuilder;
  final HeroTokens tokens;
  final HeroSize size;
  final HeroTagVariant variant;
  final Widget? background;
  final Widget? child;
  final HeroTagContentBuilder? contentBuilder;

  static const _removeHitSlop = EdgeInsets.all(8);

  @override
  Widget build(BuildContext context) {
    final (
      horizontal,
      vertical,
      textSize,
      lineHeight,
      radiusSize,
      gap,
    ) = switch (size) {
      HeroSize.small => (8.0, 2.0, 12.0, 16.0, 12.0, 4.0),
      HeroSize.medium => (10.0, 4.0, 14.0, 20.0, 16.0, 4.0),
      HeroSize.large => (12.0, 6.0, 16.0, 24.0, 24.0, 6.0),
    };
    final textDirection = Directionality.of(context);
    final resolved =
        (padding ??
                EdgeInsets.symmetric(
                  horizontal: horizontal,
                  vertical: vertical,
                ))
            .resolve(textDirection);
    final start = textDirection == TextDirection.ltr
        ? resolved.left
        : resolved.right;
    final end = textDirection == TextDirection.ltr
        ? resolved.right
        : resolved.left;
    final labelPadding = EdgeInsetsDirectional.fromSTEB(
      start,
      resolved.top,
      removeLabel == null ? end : 0,
      resolved.bottom,
    );
    final foreground = selected
        ? tokens.accentSoftForeground
        : tokens.foreground;
    final radius = BorderRadius.circular(radiusSize);
    final platform = Theme.of(context).platform;
    final android = !kIsWeb && platform == TargetPlatform.android;
    final shape = platform == TargetPlatform.iOS
        ? RoundedSuperellipseBorder(borderRadius: radius)
        : RoundedRectangleBorder(borderRadius: radius);
    final fill = variant == HeroTagVariant.surface
        ? tokens.surface
        : tokens.neutral;
    final layer = resolveHeroThemeBackground(
      context,
      background,
      fallbackColor: selected ? null : fill,
    );
    final textStyle = TextStyle(
      color: foreground,
      fontSize: textSize,
      height: lineHeight / textSize,
      fontWeight: android ? FontWeight.w400 : FontWeight.w500,
    );
    final height = lineHeight + resolved.vertical;
    final buttonStyle = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, height)),
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: WidgetStatePropertyAll(shape),
      foregroundColor: WidgetStatePropertyAll(foreground),
      textStyle: WidgetStatePropertyAll(textStyle),
      animationDuration: Duration.zero,
    );
    final pressable = selectable || onPressed != null;
    final body = contentBuilder?.call(context, selected, enabled) ?? child;
    final content = Semantics(
      container: !pressable,
      label: label,
      selected: selectable ? selected : null,
      enabled: pressable ? null : enabled,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Padding(
          padding: labelPadding,
          child: body == null
              ? AndroidTextLayout(label, style: textStyle)
              : DefaultTextStyle.merge(style: textStyle, child: body),
        ),
      ),
    );
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: content),
        if (removeLabel case final name?)
          HeroHitSlop(
            insets: enabled ? _removeHitSlop : EdgeInsets.zero,
            padding: EdgeInsetsDirectional.fromSTEB(
              gap,
              resolved.top,
              end,
              resolved.bottom,
            ),
            child: HeroPressableFeedback(
              semanticLabel: name,
              onPressed: enabled ? onRemove : null,
              feedback: HeroFeedback.none,
              pressRetentionOffset: heroPressRetentionOffset + _removeHitSlop,
              style: buttonStyle.copyWith(
                minimumSize: const WidgetStatePropertyAll(Size.zero),
                padding: const WidgetStatePropertyAll(EdgeInsets.zero),
              ),
              child:
                  removeIconBuilder?.call(context, selected, foreground) ??
                  HeroTagRemoveIcon(color: foreground),
            ),
          ),
      ],
    );
    return Opacity(
      opacity: enabled ? 1 : .5,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: selected ? tokens.accentSoft : fill,
          shape: shape,
        ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (layer != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipPath(
                    clipper: ShapeBorderClipper(shape: shape),
                    child: layer,
                  ),
                ),
              ),
            if (pressable)
              HeroPressableFeedback(
                onPressed: enabled ? onPressed : null,
                feedback: HeroFeedback.none,
                style: buttonStyle.copyWith(
                  padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                ),
                child: row,
              )
            else
              row,
          ],
        ),
      ),
    );
  }
}

/// The compact remove glyph for custom tag remove buttons.
class HeroTagRemoveIcon extends StatelessWidget {
  const HeroTagRemoveIcon({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(12),
    painter: _TagRemoveIconPainter(
      color ?? IconTheme.of(context).color ?? HeroTheme.of(context).foreground,
    ),
  );
}

class _TagRemoveIconPainter extends CustomPainter {
  const _TagRemoveIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..strokeWidth = size.width * 1.5 / 16
      ..strokeCap = StrokeCap.round;
    final start = size.width / 4;
    final end = size.width - start;
    canvas.drawLine(Offset(start, start), Offset(end, end), stroke);
    canvas.drawLine(Offset(start, end), Offset(end, start), stroke);
  }

  @override
  bool shouldRepaint(_TagRemoveIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
