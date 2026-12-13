import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb, listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show BoxHitTestResult, BoxParentData, RenderBox, RenderShiftedBox;
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';

import 'android_text_scaler.dart';
import 'field_parts.dart';
import 'field_shadow.dart';
import 'ios_text_layout.dart';
import 'spring_curve.dart';
import 'theme.dart';
import 'theme_background.dart';

({double trackSlop, double thumbSlop}) _sliderTouchSlop(
  TargetPlatform platform,
) => !kIsWeb && platform == TargetPlatform.android
    ? (trackSlop: 0, thumbSlop: 0)
    : (trackSlop: 8, thumbSlop: 12);

/// Visual overrides for the slider track and thumb.
class HeroSliderStyle {
  const HeroSliderStyle({
    this.trackHeight = 20,
    this.thumbSize = const Size(28, 20),
    this.radius = 12,
    this.trackRadius,
    this.labelGap = 8,
    this.maxLabelTextScale,
    this.maxValueTextScale,
    this.pressedScale = .9,
    this.thumbSpring = const SpringDescription(
      mass: .5,
      stiffness: 200,
      damping: 15,
    ),
    this.animate = true,
    this.trackColor,
    this.fillColor,
    this.fillGradient,
    this.thumbColor,
    this.knobColor,
    this.knobBorderColor,
    this.trackBackground = defaultHeroThemeBackground,
  });

  final double trackHeight, radius, labelGap, pressedScale;
  final double? trackRadius, maxLabelTextScale, maxValueTextScale;
  final SpringDescription thumbSpring;
  final bool animate;
  final Size thumbSize;
  final Color? trackColor, fillColor, thumbColor, knobColor, knobBorderColor;
  final Gradient? fillGradient;

  /// Extra touch space beyond each cross-axis edge of the painted track.
  double crossAxisHitPadding(TargetPlatform platform) {
    final (:trackSlop, :thumbSlop) = _sliderTouchSlop(platform);
    return math.max(
      trackSlop,
      (thumbSize.height - trackHeight) / 2 + thumbSlop,
    );
  }

  /// Overrides the theme layer behind the fill and thumb. Null suppresses it.
  final Widget? trackBackground;
}

/// A slider with one adjustable thumb.
///
/// With the default constructor, update [value] in response to [onChanged].
/// A null [onChanged] disables a controlled slider. Pointer edits round to a
/// step measured from [min] and then clamp to the range.
class HeroSlider extends StatelessWidget {
  const HeroSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.onChangeEnd,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.semanticLabel,
    this.formatValue,
    this.axis = Axis.horizontal,
    this.showValue = true,
    this.style = const HeroSliderStyle(),
  }) : _uncontrolled = false,
       assert(min < max),
       assert(step > 0 && step < double.infinity),
       assert(value >= min && value <= max);

  /// Keeps the value internally, starting at [initialValue] or [min] on mount.
  const HeroSlider.uncontrolled({
    super.key,
    double? initialValue,
    this.onChanged,
    this.enabled = true,
    this.onChangeEnd,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.semanticLabel,
    this.formatValue,
    this.axis = Axis.horizontal,
    this.showValue = true,
    this.style = const HeroSliderStyle(),
  }) : value = initialValue ?? min,
       _uncontrolled = true,
       assert(min < max),
       assert(step > 0 && step < double.infinity);

  /// The controlled value or the configured starting value.
  final double value, min, max, step;
  final ValueChanged<double>? onChanged;
  final bool enabled, _uncontrolled;

  /// Reports a track tap's proposed value and the value committed when a thumb
  /// press ends. A tap on the thumb can trigger both reports.
  final ValueChanged<double>? onChangeEnd;
  final String? label, semanticLabel;
  final String Function(double value)? formatValue;
  final Axis axis;
  final bool showValue;
  final HeroSliderStyle style;

  @override
  Widget build(BuildContext context) => _HeroSliderControl(
    scale: _SliderScale(min, max, step),
    values: [value],
    semanticLabelFor: (_) => semanticLabel ?? label ?? 'Value',
    enabled: enabled,
    uncontrolled: _uncontrolled,
    label: label,
    formatValue: formatValue,
    axis: axis,
    showValue: showValue,
    style: style,
    onChanged: onChanged == null ? null : (values) => onChanged!(values[0]),
    onChangeEnd: onChangeEnd == null
        ? null
        : (values) => onChangeEnd!(values[0]),
  );
}

/// A two-thumb slider. With the default constructor, update [values] in
/// response to [onChanged].
///
/// Dragging is bounded by the neighboring thumb. A track tap moves the nearest
/// thumb and breaks ties in index order, so a tap can reverse coincident
/// endpoints. Each thumb is separately adjustable with the keyboard or
/// assistive technology.
class HeroRangeSlider extends StatelessWidget {
  const HeroRangeSlider({
    super.key,
    required this.values,
    required this.onChanged,
    this.enabled = true,
    this.onChangeEnd,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.lowerSemanticLabel,
    this.upperSemanticLabel,
    this.formatValue,
    this.axis = Axis.horizontal,
    this.showValue = true,
    this.style = const HeroSliderStyle(),
  }) : _uncontrolled = false,
       assert(min < max),
       assert(step > 0 && step < double.infinity);

  /// Keeps the endpoints internally, starting at [initialValues] on mount.
  const HeroRangeSlider.uncontrolled({
    super.key,
    required RangeValues initialValues,
    this.onChanged,
    this.enabled = true,
    this.onChangeEnd,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.lowerSemanticLabel,
    this.upperSemanticLabel,
    this.formatValue,
    this.axis = Axis.horizontal,
    this.showValue = true,
    this.style = const HeroSliderStyle(),
  }) : values = initialValues,
       _uncontrolled = true,
       assert(min < max),
       assert(step > 0 && step < double.infinity);

  /// The controlled endpoints or the configured starting endpoints.
  final RangeValues values;
  final double min, max, step;
  final ValueChanged<RangeValues>? onChanged;
  final bool enabled, _uncontrolled;

  /// Reports a track tap's proposed values and the values committed when a
  /// thumb press ends. A tap on a thumb can trigger both reports.
  final ValueChanged<RangeValues>? onChangeEnd;
  final String? label, lowerSemanticLabel, upperSemanticLabel;
  final String Function(double value)? formatValue;
  final Axis axis;
  final bool showValue;
  final HeroSliderStyle style;

  @override
  Widget build(BuildContext context) {
    assert(
      _uncontrolled ||
          (values.start >= min &&
              values.start <= max &&
              values.end >= min &&
              values.end <= max),
    );
    return _HeroSliderControl(
      scale: _SliderScale(min, max, step),
      values: [values.start, values.end],
      semanticLabelFor: (thumb) => thumb == 0
          ? lowerSemanticLabel ??
                (label == null ? 'Lower value' : '$label, lower value')
          : upperSemanticLabel ??
                (label == null ? 'Upper value' : '$label, upper value'),
      enabled: enabled,
      uncontrolled: _uncontrolled,
      label: label,
      formatValue: formatValue,
      axis: axis,
      showValue: showValue,
      style: style,
      onChanged: onChanged == null
          ? null
          : (values) => onChanged!(RangeValues(values[0], values[1])),
      onChangeEnd: onChangeEnd == null
          ? null
          : (values) => onChangeEnd!(RangeValues(values[0], values[1])),
    );
  }
}

/// A slider with any number of independently adjustable thumbs.
///
/// Supply at least one value in thumb order. Dragging is bounded by neighboring
/// thumbs. A track tap moves the nearest thumb and breaks ties in index order.
/// With the default constructor, update [values] in response to [onChanged].
/// A null [onChanged] disables a controlled slider.
class HeroMultiThumbSlider extends StatelessWidget {
  const HeroMultiThumbSlider({
    super.key,
    required this.values,
    required this.onChanged,
    this.enabled = true,
    this.onChangeEnd,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.semanticLabels,
    this.formatValue,
    this.axis = Axis.horizontal,
    this.showValue = true,
    this.style = const HeroSliderStyle(),
  }) : _uncontrolled = false,
       assert(min < max),
       assert(step > 0 && step < double.infinity);

  /// Keeps the thumb values internally, starting at [initialValues] on mount.
  const HeroMultiThumbSlider.uncontrolled({
    super.key,
    required List<double> initialValues,
    this.onChanged,
    this.enabled = true,
    this.onChangeEnd,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.semanticLabels,
    this.formatValue,
    this.axis = Axis.horizontal,
    this.showValue = true,
    this.style = const HeroSliderStyle(),
  }) : values = initialValues,
       _uncontrolled = true,
       assert(min < max),
       assert(step > 0 && step < double.infinity);

  /// The controlled values or the configured starting values.
  final List<double> values;
  final double min, max, step;
  final ValueChanged<List<double>>? onChanged;
  final bool enabled, _uncontrolled;

  /// Reports all values when a rail tap or thumb gesture ends.
  final ValueChanged<List<double>>? onChangeEnd;
  final String? label;

  /// Optional accessible names in the same order as [values].
  final List<String>? semanticLabels;
  final String Function(double value)? formatValue;
  final Axis axis;
  final bool showValue;
  final HeroSliderStyle style;

  @override
  Widget build(BuildContext context) {
    assert(values.isNotEmpty);
    assert(
      _uncontrolled || values.every((value) => value >= min && value <= max),
    );
    assert(semanticLabels == null || semanticLabels!.length == values.length);

    final change = onChanged;
    final end = onChangeEnd;
    final labels = semanticLabels;
    return _HeroSliderControl(
      scale: _SliderScale(min, max, step),
      values: List<double>.of(values),
      semanticLabelFor: (thumb) => labels != null && thumb < labels.length
          ? labels[thumb]
          : '${label ?? 'Value'} ${thumb + 1}',
      enabled: enabled,
      uncontrolled: _uncontrolled,
      label: label,
      formatValue: formatValue,
      axis: axis,
      showValue: showValue,
      style: style,
      onChanged: change == null ? null : (values) => change(List.of(values)),
      onChangeEnd: end == null
          ? null
          : (values) => end(List<double>.of(values)),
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

  int _nearestIndex(double value) {
    final below = ((value - min) / step).floor().clamp(0, last);
    final above = math.min(below + 1, last);
    final low = at(below), high = at(above);
    return value < low + (high - low) / 2 ? below : above;
  }

  double snap(double value) {
    final stepIndex = ((value.clamp(min, max) - min) / step).round();
    return _grid(stepIndex).clamp(min, max);
  }

  double adjacent(double value, int direction) {
    final nearest = _nearestIndex(value);
    final target = at(nearest);
    final useNearest = direction > 0 ? target > value : target < value;
    return useNearest ? target : at(nearest + direction);
  }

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
    required this.semanticLabelFor,
    required this.enabled,
    required this.uncontrolled,
    required this.onChanged,
    this.onChangeEnd,
    this.label,
    this.formatValue,
    this.axis = Axis.horizontal,
    this.showValue = true,
    this.style = const HeroSliderStyle(),
  });

  final _SliderScale scale;
  final List<double> values;
  final String Function(int thumb) semanticLabelFor;
  final bool enabled, uncontrolled;
  final ValueChanged<List<double>>? onChanged, onChangeEnd;
  final String? label;
  final String Function(double value)? formatValue;
  final Axis axis;
  final bool showValue;
  final HeroSliderStyle style;

  bool get canChange => enabled && (uncontrolled || onChanged != null);

  @override
  State<_HeroSliderControl> createState() => _HeroSliderControlState();
}

class _HeroSliderControlState extends State<_HeroSliderControl> {
  static const _maxTapDuration = Duration(milliseconds: 500);

  late final _thumbs = List.generate(
    _committedValues.length,
    (_) => _SliderThumbInteraction(),
  );
  final _trackKey = GlobalKey();
  final _trackPixels = _SliderTrackPixels();
  ({int thumb, double value})? _iosRangeUpdate;
  int _panOrder = 0;
  int? _tapPointer;
  Duration _tapDownAt = Duration.zero;
  bool _completedTap = false;
  int? _pressedThumb;
  bool _builtWithPressedThumb = false;
  VoidCallback? _reportThumbRelease;
  List<double>? _storedValues;
  List<double>? _pendingChange;

  List<double> get _committedValues => _storedValues ?? widget.values;

  @override
  void initState() {
    super.initState();
    if (widget.uncontrolled) _storedValues = widget.values;
  }

  @override
  void didUpdateWidget(covariant _HeroSliderControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changedOwnership = widget.uncontrolled != oldWidget.uncontrolled;
    if (changedOwnership) {
      _storedValues = widget.uncontrolled ? widget.values : null;
      _pendingChange = null;
    }
    final count = _committedValues.length;
    if (count != _thumbs.length) {
      _tapPointer = null;
      _completedTap = false;
      _reportThumbRelease = null;
      _iosRangeUpdate = null;
      if (_pressedThumb case final pressed? when pressed >= count) {
        _pressedThumb = null;
      }
      while (_thumbs.length > count) {
        _thumbs.removeLast().dispose();
      }
      while (_thumbs.length < count) {
        _thumbs.add(_SliderThumbInteraction());
      }
    }
    if (changedOwnership || (!widget.canChange && oldWidget.canChange)) {
      _tapPointer = null;
      _completedTap = false;
      _pressedThumb = null;
      _reportThumbRelease = null;
      _iosRangeUpdate = null;
      for (final thumb in _thumbs) {
        thumb.focus.unfocus();
        thumb.cancel();
      }
    }
  }

  @override
  void dispose() {
    for (final thumb in _thumbs) {
      thumb.dispose();
    }
    super.dispose();
  }

  double _current(int thumb) {
    final stored = _storedValues;
    if (stored == null) return widget.values[thumb];
    return stored[thumb].clamp(widget.scale.min, widget.scale.max);
  }

  double _minimum(int thumb) =>
      thumb == 0 ? widget.scale.min : _current(thumb - 1);
  double _maximum(int thumb) => thumb == _committedValues.length - 1
      ? widget.scale.max
      : _current(thumb + 1);

  double _bounded(int thumb, double value) {
    // Check the original proposal against each neighbor. Their bounds can be
    // inverted after a tap, and the next neighbor takes precedence if both
    // bounds apply.
    final next = _maximum(thumb);
    return value > next ? next : math.max(value, _minimum(thumb));
  }

  double _adjacent(int thumb, int direction) =>
      _bounded(thumb, widget.scale.adjacent(_current(thumb), direction));

  List<double> _valuesWith(int thumb, double value) => List.generate(
    _committedValues.length,
    (index) => index == thumb ? value : _current(index),
  );

  void _change(int thumb, double proposal) =>
      _setValue(thumb, _bounded(thumb, proposal));

  void _setValue(int thumb, double value) {
    if (value != _committedValues[thumb]) {
      final next = _valuesWith(thumb, value);
      if (widget.uncontrolled) {
        setState(() {
          _storedValues = next;
          _pendingChange = next;
        });
      } else {
        widget.onChanged?.call(next);
      }
    }
  }

  void _queueIosRangeUpdate(int thumb, double value) {
    // Native commits the lower thumb's update last when both pans deliver
    // movement in the same frame. A stationary thumb leaves no competing update.
    final queued = _iosRangeUpdate;
    if (queued == null) {
      WidgetsBinding.instance.scheduleFrameCallback((_) {
        final update = _iosRangeUpdate;
        _iosRangeUpdate = null;
        if (mounted && update != null) _change(update.thumb, update.value);
      });
    }
    if (queued == null || thumb <= queued.thumb) {
      _iosRangeUpdate = (thumb: thumb, value: value);
    }
  }

  KeyEventResult _key(int thumb, KeyEvent event, TextDirection direction) {
    if (!widget.canChange ||
        (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
      return KeyEventResult.ignored;
    }
    final right = direction == TextDirection.ltr ? 1 : -1;
    final next = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => _adjacent(thumb, right),
      LogicalKeyboardKey.arrowLeft => _adjacent(thumb, -right),
      LogicalKeyboardKey.arrowUp => _adjacent(thumb, 1),
      LogicalKeyboardKey.arrowDown => _adjacent(thumb, -1),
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
    final current = _current(thumb);
    final next = _adjacent(thumb, 1);
    final previous = _adjacent(thumb, -1);
    final canIncrease = enabled && next > current;
    final canDecrease = enabled && previous < current;
    final focus = _thumbs[thumb].focus;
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
        label: widget.semanticLabelFor(thumb),
        onFocus: enabled ? focus.requestFocus : null,
        value: format(current),
        increasedValue: canIncrease ? format(next) : null,
        decreasedValue: canDecrease ? format(previous) : null,
        onIncrease: canIncrease ? () => _change(thumb, next) : null,
        onDecrease: canDecrease ? () => _change(thumb, previous) : null,
        child: const SizedBox.expand(),
      ),
    );
  }

  ShapeBorder _shape(
    double radius, {
    BorderSide side = BorderSide.none,
    bool softenEdge = false,
  }) {
    final borderRadius = BorderRadius.circular(radius);
    return switch (Theme.of(context).platform) {
      TargetPlatform.iOS => RoundedSuperellipseBorder(
        borderRadius: borderRadius,
        side: side,
      ),
      TargetPlatform.android when !kIsWeb && softenEdge => _SliderKnobBorder(
        borderRadius: borderRadius,
        side: side,
        sigma: .4 / MediaQuery.devicePixelRatioOf(context),
      ),
      _ => RoundedRectangleBorder(borderRadius: borderRadius, side: side),
    };
  }

  Widget _knob(int thumb, HeroTokens tokens) {
    final style = widget.style;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final focused =
        _thumbs[thumb].focus.hasFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final knobBorder = style.knobBorderColor;
    final shape = _shape(
      style.radius,
      softenEdge: true,
      side: knobBorder == null
          ? BorderSide.none
          : BorderSide(color: knobBorder),
    );
    final showShadow = HeroTheme.brightnessOf(context) == Brightness.light;
    final useExteriorShadow =
        showShadow &&
        !kIsWeb &&
        Theme.of(context).platform == TargetPlatform.android;
    final knob = DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        color: style.knobColor ?? tokens.accentForeground,
        shadows: showShadow && !useExteriorShadow ? heroFieldShadows : null,
      ),
    );
    return IgnorePointer(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: _shape(style.radius, softenEdge: true),
          color: style.thumbColor ?? tokens.accent,
          shadows: focused
              ? [
                  BoxShadow(
                    color: tokens.accent.withValues(alpha: .35),
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: _SliderKnobMotion(
            animate: style.animate && !reducedMotion,
            spring: style.thumbSpring,
            scale: _pressedThumb == thumb ? style.pressedScale : 1,
            child: useExteriorShadow
                ? CustomPaint(
                    painter: HeroExteriorShadow(shape, cssBlur: true),
                    child: knob,
                  )
                : knob,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingChange = _pendingChange;
    _pendingChange = null;
    if (pendingChange != null && widget.onChanged != null) {
      // Native reports uncontrolled changes after committing the new state.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.uncontrolled) {
          widget.onChanged?.call(pendingChange);
        }
      });
    }
    final reportThumbRelease = _reportThumbRelease;
    _reportThumbRelease = null;
    _builtWithPressedThumb = _pressedThumb != null;
    if (reportThumbRelease != null && !_builtWithPressedThumb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.canChange) reportThumbRelease();
      });
    }

    final tokens = HeroTheme.of(context);
    final direction = Directionality.of(context);
    final enabled = widget.canChange;
    final scale = widget.scale;
    final format = widget.formatValue ?? scale.format;
    final vertical = widget.axis == Axis.vertical;
    final showHeader = widget.showValue || widget.label != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final limit = vertical ? constraints.maxHeight : constraints.maxWidth;
        final length = limit.isFinite ? limit : 240.0;
        final track = _track(
          length,
          tokens,
          vertical ? TextDirection.ltr : direction,
          enabled,
          format,
          overlapsHeader: !vertical && showHeader,
        );
        return Opacity(
          opacity: enabled ? 1 : .5,
          child: vertical
              ? Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: RotatedBox(quarterTurns: -1, child: track),
                )
              : !showHeader
              ? track
              : SizedBox(
                  width: length,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: widget.style.labelGap,
                    children: [
                      _header(format),
                      if (constraints.hasBoundedHeight)
                        Flexible(child: track)
                      else
                        track,
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _header(String Function(double) format) {
    final formatted = List.generate(
      _committedValues.length,
      (i) => format(_current(i)),
    ).join(' – ');
    final android = Theme.of(context).platform == TargetPlatform.android;
    Widget headerText(double? max, Widget child) {
      final measured = IosTextLayout(child: child);
      if (max == null) return measured;
      if (!kIsWeb && android) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: AndroidTextScaler(
              media.textScaler,
              media.devicePixelRatio,
              maxFontSizeMultiplier: max,
            ),
          ),
          child: measured,
        );
      }
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: max,
        child: measured,
      );
    }

    return ExcludeSemantics(
      child: Wrap(
        alignment: widget.label == null
            ? WrapAlignment.start
            : WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          if (widget.label case final label?)
            headerText(widget.style.maxLabelTextScale, HeroLabel(label: label)),
          if (widget.showValue)
            headerText(
              widget.style.maxValueTextScale,
              HeroDescription(
                formatted,
                style: TextStyle(
                  fontWeight: android ? FontWeight.w400 : FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _track(
    double width,
    HeroTokens tokens,
    TextDirection direction,
    bool enabled,
    String Function(double) format, {
    required bool overlapsHeader,
  }) {
    final style = widget.style;
    final platform = Theme.of(context).platform;
    final (:trackSlop, :thumbSlop) = _sliderTouchSlop(platform);
    final gestureSettings = MediaQuery.gestureSettingsOf(context);
    final extent = style.trackHeight;
    final hitPadding = style.crossAxisHitPadding(platform);
    final hitExtent = extent + 2 * hitPadding;
    final inset = math.min(style.thumbSize.width / 2, width / 2);
    final travel = width - 2 * inset;
    final rtl = direction == TextDirection.rtl;
    final scale = widget.scale;
    final count = _committedValues.length;
    final fractions = List.generate(count, (i) => scale.fraction(_current(i)));
    final centers = List.generate(count, (i) {
      final fraction = fractions[i];
      return inset + travel * (rtl ? 1 - fraction : fraction);
    });
    final fillStart = count == 1
        ? (rtl ? width - inset : inset)
        : centers.first;
    final fillEnd = centers.last;
    final fillWidth =
        math.max(0.0, rtl ? fillStart - fillEnd : fillEnd - fillStart) +
        2 * inset;

    final roundLayout = !kIsWeb && platform == TargetPlatform.android;
    final density = roundLayout ? MediaQuery.devicePixelRatioOf(context) : 1.0;
    final vertical = widget.axis == Axis.vertical;

    ({double offset, double inset, double travel}) measureTrack() {
      final box = _trackKey.currentContext?.findRenderObject();
      if (roundLayout && box is RenderBox && box.hasSize) {
        final first = box.localToGlobal(Offset.zero);
        final last = box.localToGlobal(Offset(box.size.width, 0));
        final start = vertical ? last.dy : first.dx;
        final end = vertical ? first.dy : last.dx;
        if (start.isFinite && (end - start - box.size.width).abs() < .01) {
          final startPixel = start * density;
          final endPixel = end * density;
          final roundedStart = _SliderTrackPixels.roundEdge(startPixel);
          final roundedEnd = _SliderTrackPixels.roundEdge(endPixel);
          final thumb = _trackPixels.measureThumb(
            start: startPixel,
            end: endPixel,
            thumb: 2 * inset * density,
            reversed: vertical || rtl,
            fractions: fractions,
          );
          return (
            offset:
                (vertical ? roundedEnd - endPixel : startPixel - roundedStart) /
                density,
            inset: thumb / (2 * density),
            travel: (roundedEnd - roundedStart - thumb) / density,
          );
        }
      }
      return (offset: 0, inset: inset, travel: travel);
    }

    if (roundLayout) {
      // Observe controlled changes even when no pointer gesture caused them.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) measureTrack();
      });
    }

    int? hitThumb(Offset position) {
      if ((position.dy - hitExtent / 2).abs() >
          style.thumbSize.height / 2 + thumbSlop) {
        return null;
      }
      // Thumbs paint in index order, so the last hit thumb is in front.
      for (var thumb = count - 1; thumb >= 0; thumb--) {
        if ((position.dx - centers[thumb]).abs() <= inset + thumbSlop) {
          return thumb;
        }
      }
      return null;
    }

    void press(PointerDownEvent event) {
      if (event.buttons != kPrimaryButton) return;
      if (_tapPointer == null) {
        _tapPointer = event.pointer;
        _tapDownAt = event.timeStamp;
        _completedTap = false;
      }
      final thumb = hitThumb(event.localPosition);
      if (thumb == null) return;
      final drag = _thumbs[thumb];
      if (drag.pointer != null) return;
      drag
        ..pointer = event.pointer
        ..startValue = _current(thumb);
      if (event.kind == PointerDeviceKind.mouse) {
        drag.focus.requestFocus();
      }
      setState(() => _pressedThumb = thumb);
    }

    void endThumbPress(int thumb) {
      if (_pressedThumb == null) return;
      final dragged = _thumbs[thumb].activationOrder != null;
      if ((_builtWithPressedThumb || dragged) && widget.onChangeEnd != null) {
        // Android finishes a stationary thumb press against the old value
        // when a track tap also proposes an edit. A pan reports after its
        // final update reaches the owner.
        final snapshot = platform == TargetPlatform.android && !dragged
            ? _committedValues
            : null;
        _reportThumbRelease = () =>
            widget.onChangeEnd?.call(snapshot ?? _committedValues);
      }
      setState(() => _pressedThumb = null);
    }

    void release(PointerEvent event) {
      if (_tapPointer == event.pointer) {
        _tapPointer = null;
        _completedTap =
            event is PointerUpEvent &&
            event.timeStamp - _tapDownAt <= _maxTapDuration;
      }
      final thumb = _thumbs.indexWhere((drag) => drag.pointer == event.pointer);
      if (thumb != -1) endThumbPress(thumb);
    }

    void tap(TapUpDetails details) {
      final position = details.localPosition;
      if (!_completedTap ||
          (position.dy - hitExtent / 2).abs() > extent / 2 + trackSlop) {
        return;
      }
      final measured = measureTrack();
      if (measured.travel <= 0) return;
      final fraction =
          ((position.dx + measured.offset - measured.inset) / measured.travel)
              .clamp(0.0, 1.0);
      final snapped = scale.snap(
        scale.min + (scale.max - scale.min) * (rtl ? 1 - fraction : fraction),
      );
      var thumb = 0;
      var distance = (snapped - _current(0)).abs();
      for (var index = 1; index < count; index++) {
        final candidate = (snapped - _current(index)).abs();
        if (candidate < distance) {
          thumb = index;
          distance = candidate;
        }
      }
      if (details.kind == PointerDeviceKind.mouse) {
        _thumbs[thumb].focus.requestFocus();
      }
      _setValue(thumb, snapped);
      if (widget.onChangeEnd case final notify?) {
        notify(_valuesWith(thumb, snapped));
      }
    }

    void drag(int thumb, DragUpdateDetails details) {
      final drag = _thumbs[thumb];
      final order = drag.activationOrder;
      if (order == null) return;
      final measured = measureTrack();
      if (measured.travel <= 0) return;
      if (drag.iosPanStart case final start?) {
        // Keep movement in the first event beyond the iOS pan threshold.
        final activation = details.localPosition - start;
        if (activation.distance > 0) {
          drag.startX +=
              activation.dx *
              math.min(1, _SliderPanRecognizer.iosSlop / activation.distance);
        }
        drag.iosPanStart = null;
      }
      // Native Android dispatches the first pan to activate last, even when
      // that touch stays still, so its update takes priority.
      if (platform == TargetPlatform.android &&
          _thumbs.any((other) => (other.activationOrder ?? order) < order)) {
        return;
      }
      final distance =
          (details.localPosition.dx - drag.startX) / measured.travel;
      final delta = rtl ? -distance : distance;
      final fraction = scale.fraction(drag.startValue) + delta;
      final value = scale.snap(
        scale.min + (scale.max - scale.min) * fraction.clamp(0, 1),
      );
      if (platform == TargetPlatform.iOS &&
          (_iosRangeUpdate != null ||
              _thumbs.any((other) => other != drag && other.pointer != null))) {
        _queueIosRangeUpdate(thumb, value);
      } else {
        _change(thumb, value);
      }
    }

    void finishDrag(int thumb, _SliderThumbInteraction drag) {
      if (drag.pointer != null) endThumbPress(thumb);
      drag.reset();
    }

    void startDrag(int thumb, DragStartDetails details) {
      final drag = _thumbs[thumb];
      if (drag.pointer == null) return;
      drag.activationOrder = ++_panOrder;
      drag.startX = details.localPosition.dx;
      drag.iosPanStart =
          platform == TargetPlatform.iOS &&
              details.kind == PointerDeviceKind.touch
          ? details.localPosition
          : null;
    }

    if (enabled) {
      for (final (index, thumb) in _thumbs.indexed) {
        final pan = thumb.pan ??= _SliderPanRecognizer();
        pan.platform = platform;
        pan.gestureSettings = gestureSettings;
        pan.onStart = (details) => startDrag(index, details);
        pan.onUpdate = (details) => drag(index, details);
        pan.onCancel = () => finishDrag(index, thumb);
        pan.onEnd = (_) => finishDrag(index, thumb);
      }
    }

    void beginPan(PointerDownEvent event) {
      if (hitThumb(event.localPosition) case final index?) {
        final thumb = _thumbs[index];
        if (thumb.pointer == null) thumb.pan!.addPointer(event);
      }
    }

    final trackShape = _shape(style.trackRadius ?? style.radius);
    final trackTop = (hitExtent - extent) / 2;
    final (trackColor, trackBackground) = resolveHeroGlassSurface(
      context,
      style.trackBackground,
      fill: style.trackColor ?? tokens.neutral,
      fallbackColor: tokens.neutral,
    );
    return _SliderTrackTarget(
      key: roundLayout ? _trackKey : null,
      size: Size(width, overlapsHeader ? extent + hitPadding : hitExtent),
      hitExtent: hitExtent,
      leadingOverlap: overlapsHeader ? hitPadding : 0,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: enabled ? press : null,
          onPointerUp: enabled ? release : null,
          onPointerCancel: enabled ? release : null,
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            gestures: {
              if (enabled && roundLayout)
                _AndroidSliderTrackTapRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                      _AndroidSliderTrackTapRecognizer
                    >(_AndroidSliderTrackTapRecognizer.new, (recognizer) {
                      recognizer
                        ..trackBounds = Rect.fromLTWH(
                          0,
                          trackTop,
                          width,
                          extent,
                        )
                        ..onTapUp = tap;
                    }),
              if (enabled && !roundLayout)
                TapGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                      TapGestureRecognizer.new,
                      (recognizer) => recognizer
                        ..gestureSettings = gestureSettings
                        ..onTapUp = tap,
                    ),
            },
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: enabled ? beginPan : null,
              onPointerPanZoomStart: enabled
                  ? (event) {
                      for (final thumb in _thumbs) {
                        thumb.pan!.addPointerPanZoom(event);
                      }
                    }
                  : null,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: trackTop,
                    height: extent,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: trackColor,
                        shape: trackShape,
                      ),
                      child: trackBackground == null
                          ? null
                          : ClipPath(
                              clipper: ShapeBorderClipper(shape: trackShape),
                              child: IgnorePointer(child: trackBackground),
                            ),
                    ),
                  ),
                  Positioned(
                    left: rtl
                        ? fillStart + inset - fillWidth
                        : fillStart - inset,
                    width: fillWidth,
                    top: trackTop,
                    height: extent,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: style.fillGradient == null
                            ? style.fillColor ?? tokens.accent
                            : null,
                        gradient: style.fillGradient,
                        shape: trackShape,
                      ),
                    ),
                  ),
                  for (var thumb = 0; thumb < count; thumb++)
                    Positioned(
                      key: ObjectKey(_thumbs[thumb].focus),
                      left: (centers[thumb] - hitExtent / 2).clamp(
                        0.0,
                        math.max(0.0, width - hitExtent),
                      ),
                      width: math.min(width, hitExtent),
                      height: hitExtent,
                      child: _accessibleThumb(
                        thumb,
                        enabled,
                        direction,
                        format,
                      ),
                    ),
                  for (var thumb = 0; thumb < count; thumb++)
                    Positioned(
                      key: ObjectKey(_thumbs[thumb]),
                      left: centers[thumb] - inset,
                      width: 2 * inset,
                      top: (hitExtent - style.thumbSize.height) / 2,
                      height: style.thumbSize.height,
                      child: _knob(thumb, tokens),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SliderKnobBorder extends RoundedRectangleBorder {
  const _SliderKnobBorder({
    required super.borderRadius,
    super.side,
    required this.sigma,
  });

  final double sigma;

  // Keep fractional coverage at the knob's edges on Android targets
  // that rasterize transformed rounded rectangles without multisampling.
  @override
  void paintInterior(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    TextDirection? textDirection,
  }) {
    final previous = paint.maskFilter;
    paint.maskFilter ??= MaskFilter.blur(BlurStyle.normal, sigma);
    super.paintInterior(canvas, rect, paint, textDirection: textDirection);
    paint.maskFilter = previous;
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    final outline = borderRadius.resolve(textDirection).toRRect(rect);
    final paint = side.toPaint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    if (side.width == 0) {
      canvas.drawRRect(outline, paint);
    } else {
      canvas.drawDRRect(
        outline.inflate(side.strokeOutset),
        outline.deflate(side.strokeInset),
        paint..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      other is _SliderKnobBorder && other.sigma == sigma && super == other;

  @override
  int get hashCode => Object.hash(super.hashCode, sigma);
}

class _SliderThumbInteraction {
  final focus = FocusNode();
  _SliderPanRecognizer? pan;
  int? pointer;
  int? activationOrder;
  double startX = 0;
  double startValue = 0;
  Offset? iosPanStart;

  void reset() {
    pointer = null;
    activationOrder = null;
    iosPanStart = null;
  }

  void cancel() {
    reset();
    pan?.dispose();
    pan = null;
  }

  void dispose() {
    cancel();
    focus.dispose();
  }
}

/// Android's layout rounds both ends of a thumb to the physical pixel grid.
/// A new measured width changes the travel used by the next layout and gesture.
class _SliderTrackPixels {
  ({double start, double end, double thumb, bool reversed})? _track;
  List<double> _fractions = const [];
  List<({int start, int end})> _thumbs = const [];
  int _thumb = 0;

  static int roundEdge(double pixel) {
    final lower = pixel.floor();
    // Yoga treats values less than .0001 pixels from a half as a tie.
    return pixel - lower > .5 - .0001 ? lower + 1 : lower;
  }

  int measureThumb({
    required double start,
    required double end,
    required double thumb,
    required bool reversed,
    required List<double> fractions,
  }) {
    final track = (start: start, end: end, thumb: thumb, reversed: reversed);
    if (_track == track && listEquals(_fractions, fractions)) return _thumb;

    final trackStart = roundEdge(start);
    final length = roundEdge(end) - trackStart;
    ({int start, int end}) bounds(double fraction, int travel) {
      final offset = fraction * travel;
      final left = reversed ? end - thumb - offset : start + offset;
      return (
        start: roundEdge(left) - trackStart,
        end: roundEdge(left + thumb) - trackStart,
      );
    }

    final initial = bounds(0, 0);
    final previousWidth = _track?.thumb == thumb
        ? _thumb.clamp(0, length)
        : (initial.end - initial.start).clamp(0, length);
    List<({int start, int end})> layout(int width) => [
      for (final fraction in fractions) bounds(fraction, length - width),
    ];

    var measuredWidth = previousWidth;
    final frames = layout(previousWidth);
    for (var i = 0; i < frames.length; i++) {
      final frame = frames[i];
      if (i >= _thumbs.length || _thumbs[i] != frame) {
        // The thumbs share a measurement. Later layout events can replace it.
        measuredWidth = (frame.end - frame.start).clamp(0, length);
      }
    }
    _track = track;
    _fractions = fractions;
    _thumb = measuredWidth;
    // Some positions alternate between the two rounded widths indefinitely.
    // Keep the measured width and retain the frames it produces for the next update.
    _thumbs = measuredWidth == previousWidth ? frames : layout(measuredWidth);
    return measuredWidth;
  }
}

class _SliderKnobMotion extends StatefulWidget {
  const _SliderKnobMotion({
    required this.animate,
    required this.spring,
    required this.scale,
    required this.child,
  });

  final bool animate;
  final SpringDescription spring;
  final double scale;
  final Widget child;

  @override
  State<_SliderKnobMotion> createState() => _SliderKnobMotionState();
}

class _SliderKnobMotionState extends State<_SliderKnobMotion>
    with SingleTickerProviderStateMixin {
  late final _scale = AnimationController.unbounded(
    vsync: this,
    value: widget.scale,
  );

  @override
  void didUpdateWidget(covariant _SliderKnobMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate) {
      if (_scale.isAnimating || _scale.value != widget.scale) {
        _scale.value = widget.scale;
      }
    } else if (widget.scale != oldWidget.scale ||
        widget.spring != oldWidget.spring) {
      _scale.animateWith(
        HeroNativeSpringSimulation(
          widget.spring,
          _scale.value,
          widget.scale,
          _scale.velocity,
        ).withFrameStepLimit(),
      );
    }
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}

class _SliderPanRecognizer extends PanGestureRecognizer {
  static const iosSlop = 10.0;
  late TargetPlatform platform;

  double? _touchSlop(PointerDeviceKind kind, double? deviceTouchSlop) {
    if (kind != PointerDeviceKind.touch) return null;
    return switch (platform) {
      TargetPlatform.android => deviceTouchSlop ?? 8,
      TargetPlatform.iOS => iosSlop,
      _ => null,
    };
  }

  @override
  void addPointer(PointerDownEvent event) {
    dragStartBehavior =
        platform == TargetPlatform.android &&
            event.kind == PointerDeviceKind.touch
        ? DragStartBehavior.start
        : DragStartBehavior.down;
    super.addPointer(event);
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind kind,
    double? deviceTouchSlop,
  ) {
    final slop = _touchSlop(kind, deviceTouchSlop);
    return slop == null
        ? super.hasSufficientGlobalDistanceToAccept(kind, deviceTouchSlop)
        : globalDistanceMoved.abs() >= slop;
  }
}

// Android allows movement within the track during a short tap.
class _AndroidSliderTrackTapRecognizer extends TapGestureRecognizer {
  _AndroidSliderTrackTapRecognizer()
    : super(preAcceptSlopTolerance: null, postAcceptSlopTolerance: null);

  late Rect trackBounds;
  bool _stayedInTrack = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (state == GestureRecognizerState.ready) {
      _stayedInTrack = trackBounds.contains(event.localPosition);
    }
    super.addAllowedPointer(event);
  }

  @override
  void handleTapMove({required PointerMoveEvent move}) {
    _stayedInTrack = _stayedInTrack && trackBounds.contains(move.localPosition);
  }

  @override
  void handleTapUp({
    required PointerDownEvent down,
    required PointerUpEvent up,
  }) {
    if (_stayedInTrack && trackBounds.contains(up.localPosition)) {
      super.handleTapUp(down: down, up: up);
    }
  }
}

/// Reserves touch space on the cross axis. A header can share the leading side.
class _SliderTrackTarget extends SingleChildRenderObjectWidget {
  const _SliderTrackTarget({
    super.key,
    required this.size,
    required this.hitExtent,
    required this.leadingOverlap,
    required super.child,
  });

  final Size size;
  final double hitExtent;
  final double leadingOverlap;

  @override
  _RenderSliderTrackTarget createRenderObject(BuildContext context) =>
      _RenderSliderTrackTarget(size, hitExtent, leadingOverlap);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSliderTrackTarget renderObject,
  ) {
    renderObject.update(size, hitExtent, leadingOverlap);
  }
}

class _RenderSliderTrackTarget extends RenderShiftedBox {
  _RenderSliderTrackTarget(
    this._layoutSize,
    this._hitExtent,
    this._leadingOverlap,
  ) : super(null);

  Size _layoutSize;
  double _hitExtent;
  double _leadingOverlap;

  void update(Size size, double hitExtent, double leadingOverlap) {
    if (size == _layoutSize &&
        hitExtent == _hitExtent &&
        leadingOverlap == _leadingOverlap) {
      return;
    }
    _layoutSize = size;
    _hitExtent = hitExtent;
    _leadingOverlap = leadingOverlap;
    markNeedsLayout();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_layoutSize);

  @override
  void performLayout() {
    size = computeDryLayout(constraints);
    child?.layout(BoxConstraints.tight(Size(size.width, _hitExtent)));
    final parentData = child?.parentData as BoxParentData?;
    final heightDifference = size.height - _layoutSize.height;
    final alignment = _leadingOverlap == 0
        ? heightDifference / 2
        : math.min(0.0, (heightDifference + _leadingOverlap) / 2);
    parentData?.offset = Offset(0, alignment - _leadingOverlap);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestChildren(result, position: position);
}
