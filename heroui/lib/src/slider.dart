import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';

import 'theme.dart';

/// A controlled slider. Update [value] in response to [onChanged].
///
/// Values snap to steps measured from [min], with [max] selectable even if the
/// interval is not an exact multiple of [step]. A null [onChanged] disables
/// the control.
class HeroSlider extends StatelessWidget {
  const HeroSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.semanticLabel,
    this.formatValue,
  }) : assert(min < max),
       assert(step > 0 && step < double.infinity),
       assert(value >= min && value <= max);

  final double value, min, max, step;
  final ValueChanged<double>? onChanged;
  final String? label, semanticLabel;
  final String Function(double value)? formatValue;

  @override
  Widget build(BuildContext context) => _HeroSliderControl(
    scale: _SliderScale(min, max, step),
    values: [value],
    semanticLabels: [semanticLabel ?? label ?? 'Value'],
    label: label,
    formatValue: formatValue,
    onChanged: onChanged == null ? null : (_, value) => onChanged!(value),
  );
}

/// A controlled two-thumb slider. Update [values] in response to [onChanged].
///
/// Endpoints can meet but cannot cross. Each thumb is separately adjustable
/// with the keyboard or assistive technology. Provide localized semantic labels
/// when needed to identify the lower and upper values.
class HeroRangeSlider extends StatelessWidget {
  const HeroRangeSlider({
    super.key,
    required this.values,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.lowerSemanticLabel,
    this.upperSemanticLabel,
    this.formatValue,
  }) : assert(min < max),
       assert(step > 0 && step < double.infinity);

  final RangeValues values;
  final double min, max, step;
  final ValueChanged<RangeValues>? onChanged;
  final String? label, lowerSemanticLabel, upperSemanticLabel;
  final String Function(double value)? formatValue;

  @override
  Widget build(BuildContext context) {
    assert(
      values.start >= min && values.end <= max && values.start <= values.end,
    );
    final scale = _SliderScale(min, max, step);
    final lower = scale.snap(values.start), upper = scale.snap(values.end);
    return _HeroSliderControl(
      scale: scale,
      values: [lower, upper],
      semanticLabels: [
        lowerSemanticLabel ??
            (label == null ? 'Lower value' : '$label, lower value'),
        upperSemanticLabel ??
            (label == null ? 'Upper value' : '$label, upper value'),
      ],
      label: label,
      formatValue: formatValue,
      onChanged: onChanged == null
          ? null
          : (index, value) {
              onChanged!(
                index == 0
                    ? RangeValues(value, upper)
                    : RangeValues(lower, value),
              );
            },
    );
  }
}

class _SliderScale {
  _SliderScale(this.min, this.max, this.step)
    : assert(min.isFinite && max.isFinite),
      _precision = math.max(_decimalPlaces(min), _decimalPlaces(step));

  final double min, max, step;
  final int _precision;

  static int _decimalPlaces(double value) {
    final parts = value.toString().split('e');
    final decimal = parts.first.split('.');
    return math.max(
      0,
      (decimal.length == 2 ? decimal.last.length : 0) -
          (parts.length == 2 ? int.parse(parts.last) : 0),
    );
  }

  double _grid(int index) {
    final value = min + index * step;
    return _precision <= 20
        ? double.parse(value.toStringAsFixed(_precision))
        : value;
  }

  late final int last = _lastIndex();

  int _lastIndex() {
    final count = (max - min) / step;
    final preceding = count.floor();
    return math.max(1, _grid(preceding) >= max ? preceding : preceding + 1);
  }

  double at(int index) => index <= 0
      ? min
      : index >= last
      ? max
      : _grid(index);

  int indexOf(double value) {
    final below = ((value - min) / step).floor().clamp(0, last);
    final above = math.min(below + 1, last);
    final low = at(below), high = at(above);
    return value < low + (high - low) / 2 ? below : above;
  }

  double snap(double value) => at(indexOf(value.clamp(min, max)));

  double fraction(double value) => (value - min) / (max - min);

  String format(double value) {
    final result = value.toString();
    return result.endsWith('.0')
        ? result.substring(0, result.length - 2)
        : result;
  }
}

class _HeroSliderControl extends StatefulWidget {
  const _HeroSliderControl({
    required this.scale,
    required this.values,
    required this.semanticLabels,
    required this.onChanged,
    this.label,
    this.formatValue,
  });

  final _SliderScale scale;
  final List<double> values;
  final List<String> semanticLabels;
  final void Function(int index, double value)? onChanged;
  final String? label;
  final String Function(double value)? formatValue;

  @override
  State<_HeroSliderControl> createState() => _HeroSliderControlState();
}

class _HeroSliderControlState extends State<_HeroSliderControl> {
  static const _height = 44.0;
  static const _trackHeight = 20.0;
  static const _thumbWidth = 28.0;
  static const _radius = BorderRadius.all(Radius.circular(12));
  final _focus = [FocusNode(), FocusNode()];
  bool _dragging = false;
  int? _dragThumb;
  double _dragOffset = 0;

  @override
  void didUpdateWidget(covariant _HeroSliderControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onChanged == null && oldWidget.onChanged != null) {
      for (final node in _focus) {
        node.unfocus();
      }
      _dragging = false;
      _dragThumb = null;
    }
  }

  @override
  void dispose() {
    for (final node in _focus) {
      node.dispose();
    }
    super.dispose();
  }

  double _current(int thumb) => widget.scale.snap(widget.values[thumb]);

  int _minimum(int thumb) => thumb == 0 ? 0 : widget.scale.indexOf(_current(0));
  int _maximum(int thumb) => thumb == 1 || widget.values.length == 1
      ? widget.scale.last
      : widget.scale.indexOf(_current(1));

  void _change(int thumb, int index) {
    final value = widget.scale.at(
      index.clamp(_minimum(thumb), _maximum(thumb)),
    );
    if (value != _current(thumb)) widget.onChanged?.call(thumb, value);
  }

  KeyEventResult _key(int thumb, KeyEvent event, TextDirection direction) {
    if (widget.onChanged == null ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    final index = widget.scale.indexOf(_current(thumb));
    final right = direction == TextDirection.ltr ? 1 : -1;
    final next = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => index + right,
      LogicalKeyboardKey.arrowLeft => index - right,
      LogicalKeyboardKey.arrowUp => index + 1,
      LogicalKeyboardKey.arrowDown => index - 1,
      LogicalKeyboardKey.home => _minimum(thumb),
      LogicalKeyboardKey.end => _maximum(thumb),
      _ => null,
    };
    if (next == null) return KeyEventResult.ignored;
    _change(thumb, next);
    return KeyEventResult.handled;
  }

  Widget _accessibleThumb(
    int thumb,
    bool enabled,
    TextDirection direction,
    String Function(double) format,
  ) {
    final scale = widget.scale;
    final current = _current(thumb);
    final index = scale.indexOf(current);
    final canIncrease = enabled && index < _maximum(thumb);
    final canDecrease = enabled && index > _minimum(thumb);
    final focus = _focus[thumb];
    return Focus(
      focusNode: focus,
      includeSemantics: false,
      canRequestFocus: enabled,
      onFocusChange: (_) => setState(() {}),
      onKeyEvent: (_, event) => _key(thumb, event, direction),
      child: Semantics(
        container: true,
        sortKey: OrdinalSortKey(thumb.toDouble()),
        slider: true,
        enabled: enabled,
        focusable: enabled ? true : null,
        focused: enabled ? focus.hasFocus : null,
        label: widget.semanticLabels[thumb],
        onFocus: enabled ? focus.requestFocus : null,
        value: format(current),
        increasedValue: canIncrease ? format(scale.at(index + 1)) : null,
        decreasedValue: canDecrease ? format(scale.at(index - 1)) : null,
        onIncrease: canIncrease ? () => _change(thumb, index + 1) : null,
        onDecrease: canDecrease ? () => _change(thumb, index - 1) : null,
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _knob(int thumb, HeroTokens tokens, bool enabled) => IgnorePointer(
    child: Transform.scale(
      scale: _dragging && _dragThumb == thumb ? 1.08 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: _radius,
          color: tokens.accent,
          boxShadow: _focus[thumb].hasFocus && enabled
              ? [
                  BoxShadow(
                    color: tokens.accent.withValues(alpha: 0.35),
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.accentForeground,
              borderRadius: _radius,
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final direction = Directionality.of(context);
    final enabled = widget.onChanged != null;
    final scale = widget.scale;
    final format = widget.formatValue ?? scale.format;
    final count = widget.values.length;
    final formatted = List.generate(
      count,
      (i) => format(_current(i)),
    ).join(' – ');

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 240.0;
        return SizedBox(
          width: width,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: Wrap(
                    alignment: widget.label == null
                        ? WrapAlignment.start
                        : WrapAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      if (widget.label case final label?)
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 14,
                            color: tokens.foreground,
                          ),
                        ),
                      Text(
                        formatted,
                        style: TextStyle(
                          fontSize: 14,
                          color: tokens.muted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: _height,
                  child: _track(
                    width,
                    tokens,
                    direction,
                    enabled,
                    scale,
                    format,
                    count,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _track(
    double width,
    HeroTokens tokens,
    TextDirection direction,
    bool enabled,
    _SliderScale scale,
    String Function(double) format,
    int count,
  ) {
    final inset = math.min(_thumbWidth / 2, width / 2);
    final travel = width - 2 * inset;
    final rtl = direction == TextDirection.rtl;
    double position(double value) {
      final fraction = scale.fraction(value);
      return inset + travel * (rtl ? 1 - fraction : fraction);
    }

    final centers = List.generate(count, (i) => position(_current(i)));
    final start = count == 1 ? position(scale.min) : centers.first;
    final end = centers.last;

    int? thumbAt(double x) {
      if (count == 1) return 0;
      if (start == end) {
        if (x == start) return null;
        return (x < start) != rtl ? 0 : 1;
      }
      return (x - start).abs() <= (x - end).abs() ? 0 : 1;
    }

    void move(int thumb, double x) {
      if (travel == 0) return;
      final fraction = ((x - inset) / travel).clamp(0.0, 1.0);
      final distance =
          (scale.max - scale.min) * (rtl ? 1 - fraction : fraction);
      _change(thumb, scale.indexOf(scale.min + distance));
    }

    void finishDrag() {
      setState(() {
        _dragging = false;
        _dragThumb = null;
      });
    }

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onTapUp: enabled
            ? (details) {
                final x = details.localPosition.dx;
                final thumb = thumbAt(x) ?? (_focus[1].hasFocus ? 1 : 0);
                _focus[thumb].requestFocus();
                move(thumb, x);
              }
            : null,
        onHorizontalDragStart: enabled
            ? (details) {
                final x = details.localPosition.dx;
                final thumb =
                    count == 2 && start == end && (x - start).abs() <= inset
                    ? null
                    : thumbAt(x);
                setState(() {
                  _dragging = true;
                  _dragThumb = thumb;
                  _dragOffset =
                      thumb != null && (x - centers[thumb]).abs() <= inset
                      ? x - centers[thumb]
                      : thumb == null
                      ? x - start
                      : 0;
                });
                if (thumb != null) {
                  _focus[thumb].requestFocus();
                  move(thumb, x - _dragOffset);
                }
              }
            : null,
        onHorizontalDragUpdate: enabled
            ? (details) {
                final x = details.localPosition.dx;
                final thumb = _dragThumb ?? thumbAt(x - _dragOffset);
                if (thumb == null) return;
                if (_dragThumb == null) {
                  setState(() => _dragThumb = thumb);
                  _focus[thumb].requestFocus();
                }
                move(thumb, x - _dragOffset);
              }
            : null,
        onHorizontalDragEnd: enabled ? (_) => finishDrag() : null,
        onHorizontalDragCancel: enabled ? finishDrag : null,
        child: SizedBox(
          width: width,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: (_height - _trackHeight) / 2,
                height: _trackHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.neutral,
                    borderRadius: _radius,
                  ),
                ),
              ),
              Positioned(
                left: math.min(start, end),
                width: (end - start).abs(),
                top: (_height - _trackHeight) / 2,
                height: _trackHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.accent,
                    borderRadius: _radius,
                  ),
                ),
              ),
              for (var thumb = 0; thumb < count; thumb++)
                Positioned(
                  left: (centers[thumb] - _height / 2).clamp(
                    0.0,
                    math.max(0.0, width - _height),
                  ),
                  width: math.min(width, _height),
                  height: _height,
                  child: _accessibleThumb(thumb, enabled, direction, format),
                ),
              for (final thumb in [
                for (var i = 0; i < count; i++)
                  if (!_focus[i].hasFocus) i,
                for (var i = 0; i < count; i++)
                  if (_focus[i].hasFocus) i,
              ])
                Positioned(
                  left: centers[thumb] - inset,
                  width: 2 * inset,
                  top: (_height - _trackHeight) / 2,
                  height: _trackHeight,
                  child: _knob(thumb, tokens, enabled),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
