import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show
        BoxHitTestResult,
        ContainerBoxParentData,
        ContainerRenderObjectMixin,
        PaintingContext,
        RenderAbstractViewport,
        RenderBoxContainerDefaultsMixin;
import 'package:flutter/scheduler.dart' show SchedulerPhase;
import 'package:flutter/services.dart';

import 'android_scroll.dart';
import 'android_scroll_indicator.dart';
import 'bottom_sheet.dart';
import 'check_mark.dart';
import 'chevron_mark.dart';
import 'close_button.dart';
import 'controlled_dismissal.dart';
import 'dialog.dart';
import 'field_parts.dart';
import 'field_shadow.dart';
import 'ios_text_layout.dart';
import 'popover.dart' show HeroPopover, HeroPopoverMotion;
import 'popover_panel.dart';
import 'press_gesture.dart';
import 'pressable_feedback.dart';
import 'scroll_shadow.dart';
import 'separator.dart';
import 'sheet_body_pull.dart';
import 'spring_curve.dart';
import 'theme.dart';
import 'theme_background.dart';
import 'touch_input.dart' if (dart.library.js_interop) 'touch_input_web.dart';

part 'select_option_layout.dart';
part 'select_trigger_indicator.dart';
part 'select_popover_motion.dart';

enum HeroSelectPresentation { adaptive, popover, bottomSheet }

typedef HeroSelectTriggerBuilder =
    Widget Function(
      BuildContext context,
      VoidCallback? open,
      FocusNode focusNode,
      String valueLabel,
    );

@immutable
class HeroSelectOption<T extends Object> {
  const HeroSelectOption(
    this.value,
    this.label, {
    this.enabled = true,
    this.closeOnPress,
    this.description,
    this.group,
    this.content,
    this.selectedIndicator,
  });
  final T value;
  final String label;
  final bool enabled;

  /// Whether pressing this option dismisses the list. Defaults to true for
  /// single selection and false for multiple selection.
  final bool? closeOnPress;

  final String? description, group;

  /// Replaces the rendered option label and description. The trigger still uses [label].
  final Widget? content;

  /// Replaces the checkmark when the option is selected.
  final Widget? selectedIndicator;
}

/// Layout options for a Select shown in a bottom sheet.
@immutable
class HeroSelectSheetOptions {
  const HeroSelectSheetOptions({
    this.detents = const [.5, .65, .9],
    this.initialDetentIndex = 1,
    this.showHeader = true,
    this.padding,
    this.showScrollShadow = false,
  });

  final List<double> detents;
  final int initialDetentIndex;
  final bool showHeader;
  final EdgeInsets? padding;
  final bool showScrollShadow;
}

/// A single-select with a popover, dialog, or sheet presentation.
///
/// Update [value] in response to [onChanged], or set [uncontrolled] to keep
/// the selection inside the component. A controlled select needs a callback
/// to accept edits.
class HeroSelect<T extends Object> extends StatefulWidget {
  const HeroSelect({
    super.key,
    required this.label,
    required this.options,
    this.value,
    this.onChanged,
    this.uncontrolled = false,
    this.isOpen,
    this.isDefaultOpen = false,
    this.onOpenChange,
    this.enabled = true,
    this.placeholder = 'Select an option',
    this.description,
    this.errorText,
    this.requiredField = false,
    this.presentation = HeroSelectPresentation.adaptive,
    this.useDialog = false,
    this.focusNode,
    this.showLabel = true,
    this.placement = HeroPopoverPlacement.bottom,
    this.alignment = HeroPopoverAlignment.center,
    this.popoverWidthMode = HeroPopoverWidth.contentFit,
    this.popoverWidth,
    this.popoverHeight,
    this.popoverOffset = 8,
    this.popoverAlignOffset = 0,
    this.centerSelectedOption = false,
    this.firstPopoverCenterIndex,
    this.consumeOutsideTaps = false,
    this.showPopoverScrollShadow = false,
    this.optionHeight,
    this.optionHorizontalInset = 8,
    this.sheetOptions = const HeroSelectSheetOptions(),
    this.triggerBuilder,
    this.triggerIndicator = const HeroSelectTriggerIndicator(),
    this.listLabel,
    this.triggerBackground = defaultHeroThemeBackground,
    this.popupBackground = defaultHeroThemeBackground,
    this.popoverOverlay,
    this.popoverMotion = const HeroPopoverMotion(),
    this.dialogMotion = const HeroDialogMotion(),
    this.showOptionSeparators = false,
  }) : values = null,
       onChangedMultiple = null,
       assert(firstPopoverCenterIndex == null || firstPopoverCenterIndex >= 0),
       assert(popoverHeight == null || popoverHeight > 0),
       assert(optionHeight == null || optionHeight > 0);

  /// A multi-select that reports an immutable selection on each toggle.
  const HeroSelect.multiple({
    super.key,
    required this.label,
    required this.options,
    Set<T> this.values = const {},
    this.onChangedMultiple,
    this.uncontrolled = false,
    this.isOpen,
    this.isDefaultOpen = false,
    this.onOpenChange,
    this.enabled = true,
    this.placeholder = 'Select options',
    this.description,
    this.errorText,
    this.requiredField = false,
    this.presentation = HeroSelectPresentation.adaptive,
    this.useDialog = false,
    this.focusNode,
    this.showLabel = true,
    this.placement = HeroPopoverPlacement.bottom,
    this.alignment = HeroPopoverAlignment.center,
    this.popoverWidthMode = HeroPopoverWidth.contentFit,
    this.popoverWidth,
    this.popoverHeight,
    this.popoverOffset = 8,
    this.popoverAlignOffset = 0,
    this.centerSelectedOption = false,
    this.firstPopoverCenterIndex,
    this.consumeOutsideTaps = false,
    this.showPopoverScrollShadow = false,
    this.optionHeight,
    this.optionHorizontalInset = 8,
    this.sheetOptions = const HeroSelectSheetOptions(),
    this.triggerBuilder,
    this.triggerIndicator = const HeroSelectTriggerIndicator(),
    this.listLabel,
    this.triggerBackground = defaultHeroThemeBackground,
    this.popupBackground = defaultHeroThemeBackground,
    this.popoverOverlay,
    this.popoverMotion = const HeroPopoverMotion(),
    this.dialogMotion = const HeroDialogMotion(),
    this.showOptionSeparators = false,
  }) : value = null,
       onChanged = null,
       assert(firstPopoverCenterIndex == null || firstPopoverCenterIndex >= 0),
       assert(popoverHeight == null || popoverHeight > 0),
       assert(optionHeight == null || optionHeight > 0);

  final String label, placeholder;
  final List<HeroSelectOption<T>> options;

  /// The controlled value or the initial value when [uncontrolled] is true.
  final T? value;
  final ValueChanged<T>? onChanged;

  /// The controlled values or the initial values when [uncontrolled] is true.
  final Set<T>? values;
  final ValueChanged<Set<T>>? onChangedMultiple;

  /// Reads the initial selection on mount and handles edits internally.
  final bool uncontrolled;

  /// The caller-owned open state. Leave null to manage visibility locally.
  final bool? isOpen;

  /// Whether a select with locally managed visibility starts open.
  final bool isDefaultOpen;

  /// Reports requests to open and close. Update [isOpen] when supplying it.
  /// A sheet reports dismissal by the barrier, back navigation, or a drag
  /// after its closing transition.
  final ValueChanged<bool>? onOpenChange;

  /// Whether the select can open and accept edits.
  final bool enabled;
  final String? description, errorText;
  final bool requiredField;
  final HeroSelectPresentation presentation;
  final bool showLabel;
  final HeroPopoverPlacement placement;
  final HeroPopoverAlignment alignment;

  /// How the anchored panel sizes horizontally. The viewport caps its width.
  final HeroPopoverWidth popoverWidthMode;

  /// An explicit anchored width that takes priority over [popoverWidthMode].
  final double? popoverWidth;

  /// A fixed height for the anchored panel, capped by the viewport.
  final double? popoverHeight;

  /// The row height when the popover uses a fixed-size options list.
  final double? optionHeight;
  final double optionHorizontalInset;
  final HeroSelectSheetOptions sheetOptions;

  /// Replaces the default field. Attach the supplied focus node and callback.
  final HeroSelectTriggerBuilder? triggerBuilder;

  /// The indicator to render in the default trigger. Null omits the indicator.
  final Widget? triggerIndicator;

  /// The gap from the trigger to its anchored list, in logical pixels.
  final double popoverOffset;

  /// An offset along the side of the trigger before applying screen insets.
  final double popoverAlignOffset;

  /// Centers the selected row when opening a fixed-height popover.
  final bool centerSelectedOption;

  /// Alternate row to center when there is no selection or the first row is
  /// selected. Applies when [centerSelectedOption] is enabled.
  final int? firstPopoverCenterIndex;

  /// Dismisses the popover on an outside tap and consumes taps through its exit.
  final bool consumeOutsideTaps;

  final bool showPopoverScrollShadow;
  final String? listLabel;

  /// Overrides the standard trigger's theme layer. Null suppresses it.
  final Widget? triggerBackground;

  /// Overrides the background of the open options panel.
  final Widget? popupBackground;

  /// Optional decoration behind the anchored options. Outside tap behavior
  /// remains controlled by [consumeOutsideTaps].
  final Widget? popoverOverlay;

  /// Independent anchored content and overlay transitions, sampled on open.
  final HeroPopoverMotion popoverMotion;

  /// Transitions used when the options are presented as a dialog.
  final HeroDialogMotion dialogMotion;
  final bool showOptionSeparators;

  /// Presents the options in a dialog instead of using [presentation].
  ///
  /// This takes precedence over adaptive, popover, and bottom sheet modes.
  final bool useDialog;
  final FocusNode? focusNode;

  bool get _acceptsInput =>
      enabled &&
      (uncontrolled ||
          (values != null ? onChangedMultiple != null : onChanged != null));

  @override
  State<HeroSelect<T>> createState() => _HeroSelectState<T>();
}

class _SelectIosScrollPhysics extends ScrollPhysics {
  const _SelectIosScrollPhysics({super.parent});

  static const touchSlop = 10.0;

  @override
  _SelectIosScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _SelectIosScrollPhysics(parent: buildParent(ancestor));

  // UIScrollView starts moving once the pan is recognized. Flutter's
  // bouncing physics otherwise adds a second threshold to that gesture.
  @override
  double? get dragStartDistanceMotionThreshold => null;
}

class _SelectAndroidScrollBehavior extends ScrollBehavior {
  const _SelectAndroidScrollBehavior(this._parent);

  final ScrollBehavior _parent;

  @override
  GestureVelocityTrackerBuilder velocityTrackerBuilder(BuildContext context) {
    final fallback = _parent.velocityTrackerBuilder(context);
    return (event) => event.kind == PointerDeviceKind.touch
        ? AndroidScrollVelocityTracker(event.kind)
        : fallback(event);
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const AndroidScrollPhysics().applyTo(_parent.getScrollPhysics(context));

  @override
  TargetPlatform getPlatform(BuildContext context) =>
      _parent.getPlatform(context);

  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(
    BuildContext context,
  ) => _parent.getKeyboardDismissBehavior(context);

  @override
  Set<PointerDeviceKind> get dragDevices => _parent.dragDevices;

  @override
  MultitouchDragStrategy getMultitouchDragStrategy(BuildContext context) =>
      _parent.getMultitouchDragStrategy(context);

  @override
  Set<LogicalKeyboardKey> get pointerAxisModifiers =>
      _parent.pointerAxisModifiers;

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => _parent.buildOverscrollIndicator(context, child, details);

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => _parent.buildScrollbar(context, child, details);

  @override
  bool shouldNotify(covariant _SelectAndroidScrollBehavior oldDelegate) =>
      _parent != oldDelegate._parent;
}

class _SelectPopoverScrollController extends ScrollController {
  _SelectPopoverScrollController() : super(keepScrollOffset: false);

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _SelectPopoverScrollPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _SelectPopoverScrollPosition extends ScrollPositionWithSingleContext {
  _SelectPopoverScrollPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  @override
  Drag drag(DragStartDetails details, VoidCallback dragCancelCallback) {
    final drag = super.drag(details, dragCancelCallback);
    if (physics is _SelectIosScrollPhysics &&
        details.kind == PointerDeviceKind.touch) {
      return _SelectPopoverTouchDrag(drag);
    }
    return drag;
  }
}

class _SelectPopoverTouchDrag implements Drag {
  _SelectPopoverTouchDrag(this._drag);

  final Drag _drag;
  double? _initialTravel = 0;

  @override
  void update(DragUpdateDetails details) {
    final initialTravel = _initialTravel;
    if (initialTravel == null) {
      _drag.update(details);
      return;
    }

    final travel = initialTravel + details.primaryDelta!;
    const slop = _SelectIosScrollPhysics.touchSlop;
    if (travel.abs() <= slop) {
      _initialTravel = travel;
      return;
    }

    // Preserve the part of the first pointer sample beyond UIKit's threshold.
    _initialTravel = null;
    final delta = travel - travel.sign * slop;
    _drag.update(
      DragUpdateDetails(
        globalPosition: details.globalPosition,
        localPosition: details.localPosition,
        sourceTimeStamp: details.sourceTimeStamp,
        delta: Offset(0, delta),
        primaryDelta: delta,
      ),
    );
  }

  @override
  void end(DragEndDetails details) => _drag.end(details);

  @override
  void cancel() => _drag.cancel();
}

class _OpenSelect extends Intent {
  const _OpenSelect();
}

class _HeroSelectState<T extends Object> extends State<HeroSelect<T>>
    with TickerProviderStateMixin {
  final _anchorKey = GlobalKey();
  final _anchoredMenu = OverlayPortalController();
  final _anchoredOptionFocus = <T, FocusNode>{};
  final _popoverScroll = _SelectPopoverScrollController();
  final FocusNode _internalFocus = FocusNode(debugLabel: 'HeroSelect trigger');
  FocusNode get _focus => widget.focusNode ?? _internalFocus;
  final _routeRevision = ValueNotifier<int>(0);
  _SelectPopoverAnimation? _panelAnimation, _overlayAnimation;
  HeroPopoverMotion _anchoredMotion = const HeroPopoverMotion();
  Widget? _anchoredOverlay;
  Set<T>? _popoverExitSelection;
  ModalRoute<T>? _modalRoute;
  ScrollPosition? _anchorScroll;
  Rect? _anchorRect;
  bool _anchoredOpen = false, _trackingAnchor = false;
  int _popoverOpenSequence = 0;
  int? _popoverPositioningSequence;
  bool _touch = false, _open = false;
  bool _closingModalFromState = false;
  bool _reopenAfterModalExit = false;
  bool _returnFocusOnAnchoredClose = true;
  Set<T>? _requestedExitSelection;
  T? _localValue;
  Set<T> _localValues = const {};
  VoidCallback? _pendingSelectionReport;

  bool get _multiple => widget.values != null;
  bool get _enabled => widget._acceptsInput;
  T? get _value => widget.uncontrolled ? _localValue : widget.value;
  Set<T>? get _values =>
      widget.uncontrolled && _multiple ? _localValues : widget.values;
  bool _selected(T value) => _values?.contains(value) ?? _value == value;

  @override
  void initState() {
    super.initState();
    _resetLocalSelection();
    if (widget.isOpen ?? widget.isDefaultOpen) {
      _syncOpenAfterLayout(initial: true);
    }
  }

  void _resetLocalSelection() {
    _localValue = widget.uncontrolled ? widget.value : null;
    final values = widget.values;
    _localValues = widget.uncontrolled && values != null
        ? Set<T>.unmodifiable(values)
        : const {};
    _pendingSelectionReport = null;
  }

  String? _selectionLabel() {
    final labelsByValue = {
      for (final option in widget.options.reversed) option.value: option.label,
    };
    final labels = [
      for (final value in _values ?? [_value]) ?labelsByValue[value],
    ];
    return switch (labels) {
      [] => null,
      [final label] => label,
      [...final first, final last] => '${first.join(', ')} and $last',
    };
  }

  @override
  void didUpdateWidget(covariant HeroSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.uncontrolled != oldWidget.uncontrolled ||
        _multiple != (oldWidget.values != null)) {
      _resetLocalSelection();
    }
    if (widget.isOpen != oldWidget.isOpen ||
        widget.isOpen == true && !oldWidget._acceptsInput && _enabled) {
      _syncOpenAfterLayout();
    }
    final route = _modalRoute;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_modalRoute, route)) _routeRevision.value++;
      });
    }
  }

  void _syncOpenAfterLayout({bool initial = false}) {
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.isOpen ?? (initial && widget.isDefaultOpen)) {
        if (!_enabled || _anchoredOpen || _open) return;
        if (_modalRoute != null) {
          _reopenAfterModalExit = true;
        } else {
          unawaited(_present(_anchorKey.currentContext ?? context));
        }
      } else {
        _reopenAfterModalExit = false;
        if (_anchoredOpen) {
          _closeAnchored(
            returnFocus: _returnFocusOnAnchoredClose,
            exitSelection: _requestedExitSelection,
          );
        }
        final route = _modalRoute;
        if (route != null) {
          _closingModalFromState = true;
          if (route.isCurrent && !route.willHandlePopInternally) {
            route.navigator!.pop();
          } else if (route.isActive) {
            route.navigator?.removeRoute(route);
          }
        }
      }
    });
    binding.ensureVisualUpdate();
  }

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

  HeroSelectOption<T>? _enabledOption(T value) {
    if (!_enabled) return null;
    return widget.options
        .where((option) => option.enabled && option.value == value)
        .firstOrNull;
  }

  void _choose(T value) {
    if (_enabledOption(value) == null) return;
    if (_multiple) {
      final next = {..._values!};
      if (!next.remove(value)) next.add(value);
      final selection = Set<T>.unmodifiable(next);
      if (widget.uncontrolled) {
        setState(() {
          _localValues = selection;
          _pendingSelectionReport = () =>
              widget.onChangedMultiple?.call(selection);
        });
      } else {
        widget.onChangedMultiple?.call(selection);
      }
    } else if (_value != value) {
      if (widget.uncontrolled) {
        setState(() {
          _localValue = value;
          _pendingSelectionReport = () => widget.onChanged?.call(value);
        });
      } else {
        widget.onChanged?.call(value);
      }
    }
    if (widget.uncontrolled && _modalRoute?.isCurrent == true) {
      _routeRevision.value++;
    }
  }

  Widget _groupLabel(
    String name, {
    bool listLabel = false,
    bool anchored = false,
  }) => Padding(
    padding: EdgeInsets.fromLTRB(8, 6, 8, listLabel ? 14 : 6),
    child: Semantics(
      header: true,
      child: _optionTextLayout(
        HeroDescription(name, style: TextStyle(fontWeight: _optionFontWeight)),
        anchored,
      ),
    ),
  );

  FontWeight get _optionFontWeight =>
      Theme.of(context).platform == TargetPlatform.android
      ? FontWeight.w400
      : FontWeight.w500;

  Widget _optionTextLayout(Widget text, bool anchored) =>
      anchored ? IosTextLayout(child: text) : text;

  Widget _optionLabel(HeroSelectOption<T> option, bool anchored) =>
      option.content ??
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _optionTextLayout(
            Text(
              option.label,
              style: TextStyle(
                fontSize: 16,
                height: 1.5,
                letterSpacing: 0,
                fontWeight: _optionFontWeight,
              ),
            ),
            anchored,
          ),
          if (option.description != null)
            _optionTextLayout(HeroDescription(option.description!), anchored),
        ],
      );

  Iterable<Widget> _grouped(
    Widget Function(HeroSelectOption<T>) item,
    bool anchored,
  ) sync* {
    if (widget.listLabel case final label?) {
      yield _groupLabel(label, listLabel: true, anchored: anchored);
    }
    String? previous;
    for (final (index, option) in widget.options.indexed) {
      final group = option.group;
      if (group != null && group != previous) {
        yield _groupLabel(group, anchored: anchored);
      } else if (index > 0 && widget.showOptionSeparators) {
        yield const HeroSeparator();
      }
      yield item(option);
      previous = group;
    }
  }

  Widget _optionList(
    BuildContext context,
    Map<T, FocusNode> optionFocus, {
    required bool Function() canInteract,
    required ValueChanged<HeroSelectOption<T>> onSelect,
    bool anchored = false,
  }) {
    final t = HeroTheme.of(context);
    final enabledOptions = _enabled
        ? widget.options
              .where((option) => option.enabled)
              .map((option) => option.value)
              .toList()
        : <T>[];
    final values = widget.options.map((option) => option.value).toSet();
    for (final value in optionFocus.keys.toList()) {
      if (values.contains(value)) continue;
      final obsolete = optionFocus.remove(value)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        obsolete.dispose();
      });
    }
    final exitSelection = anchored ? _popoverExitSelection : null;
    final items = _grouped((option) {
      final selected =
          exitSelection?.contains(option.value) ?? _selected(option.value);
      final enabled = _enabled && option.enabled;
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.controlRadius),
      );
      final color = enabled ? t.foreground : t.muted;
      final minHeight = widget.optionHeight ?? 48;
      final label = widget.optionHeight == null
          ? _optionLabel(option, anchored)
          : MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1,
              child: _optionLabel(option, anchored),
            );
      final marker = selected
          ? option.selectedIndicator ??
                HeroCheckMark(color: t.accentSoftForeground)
          : null;
      return _SelectOptionPress(
        key: ValueKey(option.value),
        focusNode: optionFocus.putIfAbsent(
          option.value,
          () => FocusNode(debugLabel: 'HeroSelect option: ${option.label}'),
        ),
        autofocus: option.value == enabledOptions.firstOrNull,
        shape: shape,
        onTap: enabled
            ? () {
                if (!canInteract()) return;
                // A modal can still be showing the previous frame's options.
                if (_enabledOption(option.value) case final current?) {
                  Feedback.forTap(context);
                  onSelect(current);
                }
              }
            : null,
        child: anchored
            ? _SelectAnchoredOptionTile(
                enabled: enabled,
                selected: selected,
                color: color,
                minHeight: minHeight,
                verticalInset: widget.optionHeight == null ? 12 : null,
                horizontalInset: widget.optionHorizontalInset,
                shape: shape,
                marker: marker,
                label: label,
              )
            : ListTile(
                enabled: enabled,
                mouseCursor: MouseCursor.defer,
                selected: selected,
                textColor: color,
                selectedColor: color,
                minTileHeight: minHeight,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: widget.optionHorizontalInset,
                ),
                shape: shape,
                title: label,
                trailing: marker,
              ),
      );
    }, anchored).toList();
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
          return KeyEventResult.ignored;
        }
        final step = switch (event.logicalKey) {
          LogicalKeyboardKey.arrowDown => 1,
          LogicalKeyboardKey.arrowUp => -1,
          _ => 0,
        };
        if (step == 0 || !canInteract()) return KeyEventResult.ignored;
        final index = enabledOptions.indexWhere(
          (value) => optionFocus[value]?.hasPrimaryFocus == true,
        );
        if (index < 0) return KeyEventResult.ignored;
        final next = index + step;
        if (next >= 0 && next < enabledOptions.length) {
          final focus = optionFocus[enabledOptions[next]]!;
          if (focus.context != null && focus.canRequestFocus) {
            FocusTraversalPolicy.defaultTraversalRequestFocusCallback(
              focus,
              alignmentPolicy: step > 0
                  ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
                  : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
            );
          }
        }
        // Keep Arrow keys in the option list even at an endpoint.
        return KeyEventResult.handled;
      },
      child: anchored
          ? _SelectAnchoredOptions(children: items)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items,
            ),
    );
  }

  void _watchAnchor() {
    if (_trackingAnchor) return;
    _trackingAnchor = true;
    WidgetsBinding.instance.addPostFrameCallback(_updateAnchor);
  }

  void _updateAnchor(Duration _) {
    if (!mounted || !_anchoredOpen) {
      _trackingAnchor = false;
      return;
    }
    final next = HeroPopover.anchorRectOf(_anchorKey.currentContext);
    if (next != null && next != _anchorRect) {
      setState(() => _anchorRect = next);
    }
    WidgetsBinding.instance.addPostFrameCallback(_updateAnchor);
  }

  void _stopWatchingAnchorScroll() {
    _anchorScroll?.isScrollingNotifier.removeListener(_dismissAnchored);
    _anchorScroll = null;
  }

  void _dismissAnchored() {
    final binding = WidgetsBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      binding.addPostFrameCallback((_) {
        if (mounted) _requestAnchoredClose(returnFocus: false);
      });
    } else {
      _requestAnchoredClose(returnFocus: false);
    }
  }

  void _requestAnchoredClose({bool returnFocus = true, Set<T>? exitSelection}) {
    if (!_anchoredOpen || widget.isOpen == false) return;
    if (widget.isOpen == null) {
      _closeAnchored(returnFocus: returnFocus);
    } else {
      _returnFocusOnAnchoredClose = returnFocus;
      _requestedExitSelection = exitSelection;
      if (exitSelection != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              widget.isOpen == true &&
              identical(_requestedExitSelection, exitSelection)) {
            _requestedExitSelection = null;
          }
        });
      }
    }
    widget.onOpenChange?.call(false);
  }

  void _closeAnchored({required bool returnFocus, Set<T>? exitSelection}) {
    if (!_anchoredOpen) return;
    setState(() => _anchoredOpen = false);
    _stopWatchingAnchorScroll();
    if (returnFocus && _enabled && _focus.canRequestFocus) {
      _focus.requestFocus();
    }
    final panel = _panelAnimation!;
    final overlay = _anchoredOverlay == null ? null : _overlayAnimation;
    panel.stop();
    overlay?.stop();
    if (!_anchoredMotion.enabled ||
        MediaQuery.disableAnimationsOf(context) ||
        (panel.entrance.value == 0 && (overlay?.entrance.value ?? 0) == 0)) {
      _popoverExitSelection = null;
      _anchoredMenu.hide();
      return;
    }
    // Commit the collapsed trigger before starting the portal's exit.
    // The old panel stays in place with its checkmarks during this frame.
    _popoverExitSelection = exitSelection ?? {...?_values, ?_value};
    final sequence = _popoverOpenSequence;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _anchoredOpen || sequence != _popoverOpenSequence) {
        return;
      }
      overlay?.close(fromFullyEntered: true);
      panel.close();
    });
  }

  void _onPopoverExitStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        !_anchoredOpen &&
        _panelAnimation?.exit.value == 0 &&
        (_anchoredOverlay == null || _overlayAnimation?.exit.value == 0)) {
      _popoverExitSelection = null;
      _anchoredMenu.hide();
    }
  }

  void _centerPopoverOption({required bool reopening, required bool animate}) {
    final height = widget.optionHeight;
    if (!widget.centerSelectedOption ||
        height == null ||
        widget.popoverHeight == null ||
        !_popoverScroll.hasClients) {
      return;
    }
    final position = _popoverScroll.position;
    final selectedIndex = widget.options.indexWhere(
      (option) => _selected(option.value),
    );
    final first = widget.firstPopoverCenterIndex;
    final centerIndex =
        selectedIndex <= 0 && first != null && first < widget.options.length
        ? first
        : selectedIndex;
    if (centerIndex < 0) return;

    double offsetFor(int index, double alignment) {
      final row = _anchoredOptionFocus[widget.options[index].value]?.context
          ?.findRenderObject();
      final viewport = row != null && row.attached
          ? RenderAbstractViewport.maybeOf(row)
          : null;
      final offset =
          viewport?.getOffsetToReveal(row!, alignment).offset ??
          (index + alignment) * height - position.viewportDimension * alignment;
      return offset.clamp(0.0, position.maxScrollExtent);
    }

    final sequence = _popoverOpenSequence;
    _popoverPositioningSequence = sequence;
    void finish() {
      if (_popoverPositioningSequence == sequence) {
        _popoverPositioningSequence = null;
      }
    }

    final offset = offsetFor(centerIndex, .5);
    if (animate && !reopening && selectedIndex > 0) {
      // A fresh native list starts at the selected row before centering it.
      _popoverScroll.jumpTo(offsetFor(selectedIndex, 0));
    }
    if (!animate || offset == position.pixels) {
      if (offset != position.pixels) _popoverScroll.jumpTo(offset);
      finish();
      return;
    }
    unawaited(
      _popoverScroll
          .animateTo(
            offset,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          )
          .whenComplete(finish),
    );
  }

  bool _shouldRevealPopoverScrollbar(ScrollNotification notification) {
    if (!defaultScrollNotificationPredicate(notification)) return false;
    if (_popoverPositioningSequence == null) return true;
    return switch (notification) {
      ScrollUpdateNotification(:final dragDetails) => dragDetails != null,
      OverscrollNotification(:final dragDetails) => dragDetails != null,
      _ => false,
    };
  }

  Widget _buildAnchoredPanel(BuildContext context) {
    final anchor = _anchorRect;
    final height = widget.popoverHeight;
    final platform = Theme.of(context).platform;
    final ios = !kIsWeb && platform == TargetPlatform.iOS;
    final android = !kIsWeb && platform == TargetPlatform.android;
    Widget scroll = SingleChildScrollView(
      controller: _popoverScroll,
      primary: false,
      physics: ios ? const _SelectIosScrollPhysics() : null,
      dragStartBehavior: ios ? DragStartBehavior.down : DragStartBehavior.start,
      child: _optionList(
        context,
        _anchoredOptionFocus,
        anchored: true,
        canInteract: () => mounted && _anchoredOpen,
        onSelect: (option) {
          final close = option.closeOnPress ?? !_multiple;
          if (close && widget.isOpen == null) {
            _closeAnchored(returnFocus: true);
            _choose(option.value);
            widget.onOpenChange?.call(false);
          } else {
            final previous = close ? {...?_values, ?_value} : null;
            _choose(option.value);
            if (close && mounted) {
              _requestAnchoredClose(exitSelection: previous);
            }
          }
        },
      ),
    );
    if (android) {
      scroll = ScrollConfiguration(
        behavior: _SelectAndroidScrollBehavior(ScrollConfiguration.of(context)),
        child: scroll,
      );
    }
    if (ios || height != null) {
      final media = MediaQuery.of(context);
      scroll = MediaQuery(
        data: ios
            ? media.copyWith(
                gestureSettings: const DeviceGestureSettings(
                  touchSlop: _SelectIosScrollPhysics.touchSlop,
                ),
              )
            : media,
        child: scroll,
      );
    }
    if (height != null) {
      final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
      // The panel is already inside the safe area. Its scrollbar uses the
      // list viewport for its track, without inheriting screen edge padding.
      scroll = MediaQuery.removePadding(
        context: context,
        removeLeft: true,
        removeTop: true,
        removeRight: true,
        removeBottom: true,
        child: ios
            ? RawScrollbar(
                controller: _popoverScroll,
                interactive: false,
                thickness: 3,
                radius: const Radius.circular(1.5),
                thumbColor: dark
                    ? const Color(0x80ffffff)
                    : const Color(0x59000000),
                mainAxisMargin: 3,
                crossAxisMargin: 3,
                minThumbLength: 36,
                minOverscrollLength: 8,
                timeToFade: const Duration(milliseconds: 1200),
                fadeDuration: const Duration(milliseconds: 250),
                notificationPredicate: _shouldRevealPopoverScrollbar,
                child: scroll,
              )
            : android
            ? AndroidScrollIndicator(
                controller: _popoverScroll,
                open: _anchoredOpen,
                shouldReveal: _shouldRevealPopoverScrollbar,
                thumbColor: dark
                    ? const Color(0x5dffffff)
                    : const Color(0x4f000000),
                child: scroll,
              )
            : RawScrollbar(
                controller: _popoverScroll,
                interactive: false,
                thickness: 3,
                radius: const Radius.circular(2),
                child: scroll,
              ),
      );
    }
    if (widget.showPopoverScrollShadow) {
      scroll = HeroScrollShadow(
        color: HeroTheme.of(context).overlay,
        child: scroll,
      );
    }
    final panel = IgnorePointer(
      ignoring: !_anchoredOpen,
      child: ExcludeSemantics(
        excluding: !_anchoredOpen,
        child: ExcludeFocus(
          excluding: !_anchoredOpen,
          child: HeroPopoverPanel(
            anchor: anchor,
            width: widget.popoverWidthMode,
            constraints: BoxConstraints.tightFor(
              width: widget.popoverWidth,
              height: height,
            ),
            placement: widget.placement,
            alignment: widget.alignment,
            animation: _panelAnimation?.entrance,
            exitAnimation: _panelAnimation?.exit,
            enterTransition: _anchoredMotion.enabled
                ? _anchoredMotion.enter?.builder
                : null,
            exitTransition: _anchoredMotion.enabled
                ? _anchoredMotion.exit?.builder
                : null,
            offset: widget.popoverOffset,
            alignOffset: widget.popoverAlignOffset,
            flipOnCollision: false,
            semanticLabel: 'Options for ${widget.label}',
            background: widget.popupBackground,
            child: TapRegion(
              groupId: _anchorKey,
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape):
                      _requestAnchoredClose,
                },
                child: FocusScope(
                  autofocus: true,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: scroll,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final backdrop = _anchoredOverlay;
    final content = widget.consumeOutsideTaps || backdrop != null
        ? Stack(
            fit: StackFit.expand,
            children: [
              if (backdrop != null) _buildAnchoredOverlay(backdrop),
              if (widget.consumeOutsideTaps)
                if (_anchoredOpen)
                  Semantics(
                    label: MaterialLocalizations.of(
                      context,
                    ).modalBarrierDismissLabel,
                    button: true,
                    onTap: _requestAnchoredClose,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTap: _requestAnchoredClose,
                    ),
                  )
                else
                  const AbsorbPointer(child: SizedBox.expand()),
              panel,
            ],
          )
        : panel;
    if (!android) return content;
    return PopScope<Object?>(
      canPop: !_anchoredOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestAnchoredClose();
      },
      child: content,
    );
  }

  Widget _buildAnchoredOverlay(Widget child) {
    final motion = _anchoredMotion;
    final overlay = _overlayAnimation!;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: !motion.enabled
            ? child
            : AnimatedBuilder(
                animation: overlay.frames,
                child: child,
                builder: (context, child) => buildHeroPopoverOverlayFrame(
                  context,
                  child!,
                  entrance: overlay.entrance.value,
                  exit: 1 - overlay.exit.value,
                  enterBuilder: motion.overlayEnter?.builder,
                  exitBuilder: motion.overlayExit?.builder,
                ),
              ),
      ),
    );
  }

  void _openAnchored(BuildContext context) {
    // Keep the trigger in focus history before the menu takes focus.
    _focus.requestFocus();
    final reopening = _anchoredMenu.isShowing;
    if (!reopening) {
      _anchoredMotion = MediaQuery.disableAnimationsOf(context)
          ? const HeroPopoverMotion(enabled: false)
          : widget.popoverMotion;
      _anchoredOverlay = widget.popoverOverlay;
    }
    final motion = _anchoredMotion;
    final panel = _panelAnimation ??= _SelectPopoverAnimation(
      this,
      _onPopoverExitStatus,
    );
    final overlay = _anchoredOverlay == null
        ? null
        : _overlayAnimation ??= _SelectPopoverAnimation(
            this,
            _onPopoverExitStatus,
          );
    panel.prepare(
      motion.enter?.duration,
      motion.exit?.duration,
      reopening: reopening,
    );
    overlay?.prepare(
      motion.overlayEnter?.duration,
      motion.overlayExit?.duration,
      reopening: reopening,
    );
    _anchorScroll = Scrollable.maybeOf(context)?.position;
    _anchorScroll?.isScrollingNotifier.addListener(_dismissAnchored);
    final sequence = ++_popoverOpenSequence;
    _returnFocusOnAnchoredClose = true;
    _requestedExitSelection = null;
    setState(() {
      _anchorRect = HeroPopover.anchorRectOf(_anchorKey.currentContext);
      _popoverExitSelection = null;
      _anchoredOpen = true;
      _anchoredMenu.show();
    });
    _watchAnchor();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_anchoredOpen || sequence != _popoverOpenSequence) {
        return;
      }
      final animate = !MediaQuery.disableAnimationsOf(this.context);
      _centerPopoverOption(reopening: reopening, animate: animate);
      panel.open(animate: animate && motion.enabled);
      overlay?.open(animate: animate && motion.enabled);
    });
  }

  void _activate(BuildContext context) {
    if (!_enabled || _modalRoute != null) return;
    if (_anchoredOpen) {
      _requestAnchoredClose();
      return;
    }
    if (widget.isOpen case final open?) {
      widget.onOpenChange?.call(!open);
      return;
    }
    unawaited(_present(context));
    widget.onOpenChange?.call(true);
  }

  Future<void> _present(BuildContext context) async {
    final dialog = widget.useDialog;
    if (!dialog && !_usesSheet(context)) {
      _openAnchored(context);
      return;
    }
    final navigator = Navigator.of(context, rootNavigator: dialog);
    final platform = Theme.of(context).platform;
    final iosExtentController =
        !dialog &&
            platform == TargetPlatform.iOS &&
            widget.sheetOptions.detents.length > 1
        ? DraggableScrollableController()
        : null;
    final extendSheetScroll = switch (platform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
    final triggerRoute = ModalRoute.of(context);
    // A root dialog can cover a nested navigator. Check the originating
    // routes in both navigators before returning focus to the trigger.
    var origin = triggerRoute;
    while (origin != null && origin.navigator != navigator) {
      final parent = origin.navigator?.context;
      if (parent == null) break;
      final outer = ModalRoute.of(parent);
      if (identical(origin, outer)) break;
      origin = outer;
    }
    final semanticLabel = 'Options for ${widget.label}';
    late final ModalRoute<T> route;
    final optionFocus = <T, FocusNode>{};
    var closedByAction = false;

    bool canInteract() =>
        mounted && identical(_modalRoute, route) && route.isCurrent;
    void close([T? result]) {
      if (!canInteract()) return;
      if (widget.isOpen == null) {
        closedByAction = true;
        navigator.pop(result);
      } else {
        if (result != null) _choose(result);
        if (mounted && route.isActive && widget.isOpen == true) {
          widget.onOpenChange?.call(false);
        }
      }
    }

    Widget options({ScrollController? controller}) => Builder(
      builder: (_) {
        // The trigger can go away before the route's first layout. Do not
        // mount a listener on its notifier once disposal has begun.
        if (!mounted || !identical(_modalRoute, route)) {
          return const SizedBox.shrink();
        }
        return ValueListenableBuilder(
          valueListenable: _routeRevision,
          builder: (context, _, _) {
            if (!mounted || !identical(_modalRoute, route)) {
              return const SizedBox.shrink();
            }
            final list = _optionList(
              context,
              optionFocus,
              canInteract: canInteract,
              onSelect: (option) {
                if (option.closeOnPress ?? !_multiple) {
                  close(option.value);
                } else {
                  _choose(option.value);
                }
              },
            );
            // The dialog already provides a scroll view around the list.
            if (dialog) return list;
            final sheet = widget.sheetOptions;
            final padding =
                sheet.padding ??
                EdgeInsets.all(widget.showOptionSeparators ? 12 : 4);
            final bottomInset = extendSheetScroll
                ? MediaQuery.paddingOf(context).bottom
                : 0.0;
            final scroll = SingleChildScrollView(
              controller: controller,
              primary: false,
              physics: platform == TargetPlatform.iOS
                  ? const _SelectIosScrollPhysics()
                  : null,
              padding: padding.copyWith(bottom: padding.bottom + bottomInset),
              child: list,
            );
            final content = sheet.showScrollShadow
                ? HeroScrollShadow(
                    color: HeroTheme.of(context).overlay,
                    child: scroll,
                  )
                : scroll;
            if (platform != TargetPlatform.iOS) return content;
            return SheetBodyPan(
              controller: controller!,
              extentController: iosExtentController,
              child: content,
            );
          },
        );
      },
    );

    if (dialog) {
      route = HeroDialog.route<T>(
        context,
        title: Text(widget.label),
        body: options(),
        useRootNavigator: true,
        closeLabel: 'Close options',
        background: widget.popupBackground,
        motion: widget.dialogMotion,
      );
    } else {
      final sheet = widget.sheetOptions;
      route = HeroBottomSheet.route<T>(
        context,
        detents: sheet.detents,
        initialDetentIndex: sheet.initialDetentIndex,
        detentController: iosExtentController,
        useBottomSafeArea: !extendSheetScroll,
        semanticLabel: semanticLabel,
        background: widget.popupBackground,
        header: sheet.showHeader
            ? ListTile(
                title: Semantics(header: true, child: Text(widget.label)),
                trailing: HeroCloseButton(
                  semanticLabel: 'Close options',
                  onPressed: close,
                ),
              )
            : null,
        builder: (_, controller) => options(controller: controller),
      );
    }
    if (route case final ControlledDismissal<T> dismissal) {
      dismissal.shouldRequestDismissal = () => mounted && widget.isOpen == true;
      dismissal.onDismissRequested = close;
    }
    _modalRoute = route;
    _closingModalFromState = false;
    setState(() => _open = true);
    final resultFuture = navigator.push(route);
    final finished = route.completed.then((_) {
      iosExtentController?.dispose();
      for (final node in optionFocus.values) {
        node.dispose();
      }
      optionFocus.clear();
    });
    try {
      final result = await resultFuture;
      if (mounted && identical(_modalRoute, route)) {
        setState(() => _open = false);
        if (result != null) _choose(result);
        if ((dialog || closedByAction) && !_closingModalFromState) {
          widget.onOpenChange?.call(false);
        }
      }
    } finally {
      await finished;
      if (mounted && identical(_modalRoute, route)) {
        _modalRoute = null;
        if (_reopenAfterModalExit) {
          _reopenAfterModalExit = false;
          _syncOpenAfterLayout();
        }
        final focus = _focus;
        if (_enabled &&
            focus.context?.mounted == true &&
            focus.canRequestFocus &&
            triggerRoute?.isCurrent != false &&
            navigator.mounted &&
            origin?.isCurrent != false) {
          focus.requestFocus();
        }
        if (!dialog && !closedByAction && !_closingModalFromState) {
          widget.onOpenChange?.call(false);
        }
      }
    }
  }

  @override
  void dispose() {
    final route = _modalRoute;
    _modalRoute = null;
    if (route != null) {
      // Disposal may run while the Navigator is building. Remove this
      // specific route after the frame, not whichever route is then on top.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navigator = route.navigator;
        if (navigator != null && navigator.mounted && route.isActive) {
          navigator.removeRoute(route);
        }
      });
    }
    for (final node in _anchoredOptionFocus.values) {
      node.dispose();
    }
    _internalFocus.dispose();
    _routeRevision.dispose();
    _stopWatchingAnchorScroll();
    _popoverScroll.dispose();
    _panelAnimation?.dispose();
    _overlayAnimation?.dispose();
    super.dispose();
  }

  Widget _fieldTrigger(
    BuildContext context,
    VoidCallback? open,
    String? label,
  ) {
    final tokens = HeroTheme.of(context);
    final enabled = _enabled;
    final invalid = widget.errorText != null;
    final platform = Theme.of(context).platform;
    final ios = platform == TargetPlatform.iOS;
    final borderRadius = BorderRadius.circular(tokens.controlRadius);
    final shape = ios
        ? RoundedSuperellipseBorder(borderRadius: borderRadius)
        : RoundedRectangleBorder(borderRadius: borderRadius);
    final showShadow =
        (ios || platform == TargetPlatform.android) &&
        HeroTheme.brightnessOf(context) == Brightness.light;
    final layer = resolveHeroThemeBackground(
      context,
      widget.triggerBackground,
      fallbackColor: tokens.surface,
    );
    final trigger = HeroPressableFeedback(
      feedback: HeroFeedback.none,
      focusNode: _focus,
      onPressed: open,
      style: ButtonStyle(
        visualDensity: VisualDensity.standard,
        minimumSize: const WidgetStatePropertyAll(Size(double.infinity, 48)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        shape: WidgetStatePropertyAll(shape),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
        ),
        backgroundColor: WidgetStatePropertyAll(
          enabled || layer != null
              ? tokens.field
              : tokens.field.withValues(alpha: .55),
        ),
        backgroundBuilder: layer == null
            ? null
            : (_, states, child) => heroBackgroundBehind(
                Padding(
                  padding: EdgeInsets.all(
                    states.contains(WidgetState.focused) ? 2 : 1,
                  ),
                  child: layer,
                ),
                child!,
              ),
        foregroundColor: WidgetStatePropertyAll(
          enabled && label != null ? tokens.foreground : tokens.muted,
        ),
        side: WidgetStateProperty.resolveWith((states) {
          final focused = states.contains(WidgetState.focused);
          return BorderSide(
            color: invalid
                ? tokens.danger
                : focused
                ? tokens.accent
                : enabled
                ? tokens.fieldBorder
                : tokens.fieldBorder.withValues(
                    alpha: tokens.fieldBorder.a * .55,
                  ),
            width: focused ? 2 : 1,
          );
        }),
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
          ?widget.triggerIndicator,
        ],
      ),
    );
    if (layer != null) {
      if (!enabled) return Opacity(opacity: .5, child: trigger);
      return showShadow
          ? CustomPaint(painter: HeroExteriorShadow(shape), child: trigger)
          : trigger;
    }
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: showShadow && enabled ? heroFieldShadows : null,
      ),
      child: trigger,
    );
  }

  Widget _buildTrigger(BuildContext context, String? label) {
    final expanded = _open || _anchoredOpen;
    final open = _enabled ? () => _activate(context) : null;
    final child =
        widget.triggerBuilder?.call(
          context,
          open,
          _focus,
          label ?? widget.placeholder,
        ) ??
        _fieldTrigger(context, open, label);
    return OverlayPortal(
      controller: _anchoredMenu,
      overlayChildBuilder: _buildAnchoredPanel,
      child: TapRegion(
        key: _anchorKey,
        groupId: _anchorKey,
        // A click outside can still activate an editor or an enclosing action.
        onTapOutside: _anchoredOpen && !widget.consumeOutsideTaps
            ? (_) => _dismissAnchored()
            : null,
        child: Listener(
          onPointerDown: (event) =>
              _touch = event.kind == PointerDeviceKind.touch,
          child: Shortcuts(
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.arrowDown): _OpenSelect(),
            },
            child: Actions(
              actions: {
                _OpenSelect: CallbackAction<_OpenSelect>(
                  onInvoke: (_) {
                    _touch = false;
                    _activate(context);
                    return null;
                  },
                ),
              },
              child: Semantics(
                label: widget.requiredField
                    ? '${widget.label} *'
                    : widget.label,
                expanded: expanded,
                child: _SelectTriggerState(
                  expanded: expanded,
                  enabled: _enabled,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = _pendingSelectionReport;
    _pendingSelectionReport = null;
    if (report != null) {
      // Native reports internally managed changes after committing the value.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.uncontrolled) report();
      });
    }
    final label = _selectionLabel();
    final invalid = widget.errorText != null;
    return HeroControlScope(
      child: LayoutBuilder(
        builder: (context, box) {
          final width = widget.triggerBuilder != null
              ? null
              : box.hasBoundedWidth
              ? box.maxWidth
              : 240.0;
          return SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.showLabel)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 6,
                      bottom: 4,
                    ),
                    child: ExcludeSemantics(
                      child: HeroLabel(
                        label: widget.label,
                        invalid: invalid,
                        enabled: _enabled,
                        requiredField: widget.requiredField,
                      ),
                    ),
                  ),
                _buildTrigger(context, label),
                if (widget.errorText != null || widget.description != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: invalid
                        ? HeroFieldError(widget.errorText!)
                        : HeroDescription(widget.description!),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SelectOptionPress extends StatefulWidget {
  const _SelectOptionPress({
    super.key,
    required this.focusNode,
    required this.autofocus,
    required this.shape,
    required this.onTap,
    required this.child,
  });

  final FocusNode focusNode;
  final bool autofocus;
  final ShapeBorder shape;
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<_SelectOptionPress> createState() => _SelectOptionPressState();
}

class _SelectOptionPressState extends State<_SelectOptionPress> {
  bool _showFocus = false;
  bool _showHover = false;

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    final enabled = onTap != null;
    final theme = Theme.of(context);
    return Semantics(
      button: enabled,
      onTap: onTap,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (show) => setState(() => _showFocus = show),
        onShowHoverHighlight: (show) => setState(() => _showHover = show),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => onTap?.call(),
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => onTap?.call(),
          ),
        },
        child: HeroPressGestureDetector(
          onTap: onTap,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: widget.shape,
              color: Color.alphaBlend(
                enabled && _showFocus ? theme.focusColor : Colors.transparent,
                enabled && _showHover ? theme.hoverColor : Colors.transparent,
              ),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
