import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show PipelineOwner, RenderAligningShiftedBox;
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';

import 'android_text_scaler.dart';
import 'animation_curve.dart';
import 'ios_text_layout.dart';
import 'paint_snapshot.dart';
import 'press_gesture.dart';
import 'spring_curve.dart';
import 'theme.dart';
import 'theme_background.dart';

enum HeroTabsVariant { primary, secondary }

enum HeroTabsScrollAlign { none, start, center, end }

/// Motion for one measured property of the tab indicator.
@immutable
class HeroTabsIndicatorMotion {
  const HeroTabsIndicatorMotion.spring({
    SpringDescription spring = const SpringDescription(
      mass: 4,
      stiffness: 1200,
      damping: 120,
    ),
  }) : _spring = spring,
       _timing = null;

  const HeroTabsIndicatorMotion.timing({
    Duration duration = const Duration(milliseconds: 200),
    Curve curve = heroNativeEaseInOutQuad,
  }) : _timing = (duration: duration, curve: curve),
       _spring = null;

  final SpringDescription? _spring;
  final ({Duration duration, Curve curve})? _timing;
}

/// Independent motion for the indicator's measured width, height, and offset.
@immutable
class HeroTabsIndicatorAnimation {
  const HeroTabsIndicatorAnimation({
    this.enabled = true,
    this.width = const HeroTabsIndicatorMotion.spring(),
    this.height = const HeroTabsIndicatorMotion.spring(),
    this.translateX = const HeroTabsIndicatorMotion.spring(),
  });

  final bool enabled;
  final HeroTabsIndicatorMotion width, height, translateX;
}

/// A decorative separator following a [HeroTab] in the tab strip.
@immutable
class HeroTabsSeparator<T extends Object> {
  const HeroTabsSeparator({
    this.hiddenFor,
    this.alwaysVisible = false,
    this.hiddenOpacity = 0,
    this.visibleOpacity = 1,
    this.duration = const Duration(milliseconds: 200),
    this.curve = heroNativeEaseInOutQuad,
    this.width = 1,
    this.height,
    this.child,
  }) : assert(hiddenOpacity >= 0 && hiddenOpacity <= 1),
       assert(visibleOpacity >= 0 && visibleOpacity <= 1),
       assert(width >= 0 && width < double.infinity),
       assert(height == null || (height >= 0 && height < double.infinity));

  /// Selection values that use [hiddenOpacity]. Defaults to the two
  /// adjoining tabs. An empty set uses [visibleOpacity] for every selection.
  final Set<T>? hiddenFor;

  /// Keeps the separator at full opacity, allowing [child] to set its own.
  final bool alwaysVisible;
  final double hiddenOpacity, visibleOpacity;

  /// Use [Duration.zero] to apply opacity changes immediately.
  final Duration duration;
  final Curve curve;
  final double width;

  /// Defaults to 60% of [HeroTabs.tabHeight].
  final double? height;
  final Widget? child;
}

/// One tab trigger and its inline panel in a [HeroTabs] group.
@immutable
class HeroTab<T extends Object> {
  const HeroTab({
    required this.value,
    required this.label,
    this.panel = const SizedBox.shrink(),
    this.enabled = true,
    this.separatorAfter,
  });

  final T value;
  final String label;
  final Widget panel;
  final bool enabled;

  /// Customizes the gap after this tab. The last tab has no following gap.
  final HeroTabsSeparator<T>? separatorAfter;
}

/// A controlled tab bar that shows the panel matching [value].
///
/// Each item must have a distinct value. [onChanged] reports tab activations;
/// the selection changes only when the caller updates [value]. A null
/// callback makes the group read-only. An animated outgoing panel remains
/// mounted for its fade, with focus and interaction limited to the active panel.
/// On mobile, tapping the tab strip first dismisses an open software keyboard.
class HeroTabs<T extends Object> extends StatefulWidget {
  const HeroTabs({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.variant = HeroTabsVariant.primary,
    this.semanticLabel,
    this.expands = false,
    this.indicatorColor,
    this.selectedLabelColor,
    this.selectedLabelStyle,
    this.tabHeight = 36,
    this.scrollAlign = HeroTabsScrollAlign.center,
    this.listInset = EdgeInsets.zero,
    this.listPadding,
    this.listBackground = defaultHeroThemeBackground,
    this.showDivider = true,
    this.showSeparators = false,
    this.panelGap = 8,
    this.panels,
    this.panelBuilder,
    this.animate = true,
    this.animatePanel = true,
    this.indicatorAnimation = const HeroTabsIndicatorAnimation(),
  });

  final List<HeroTab<T>> items;
  final T value;
  final ValueChanged<T>? onChanged;
  final HeroTabsVariant variant;
  final String? semanticLabel;
  final bool expands;
  final Color? indicatorColor, selectedLabelColor;
  final TextStyle? selectedLabelStyle;

  /// Minimum trigger height. The label and its padding can grow with text size.
  final double tabHeight;
  final HeroTabsScrollAlign scrollAlign;
  final EdgeInsetsGeometry listInset;
  final EdgeInsets? listPadding;
  final Widget? listBackground;
  final bool showDivider;

  /// Fills any gap without a [HeroTab.separatorAfter] with a default line.
  final bool showSeparators;
  final double panelGap;

  /// Panels keyed by selection, independent of the visible [items].
  ///
  /// When supplied, this map defines the entire set of panels. Otherwise each
  /// panel comes from its matching [HeroTab.panel].
  final Map<T, Widget>? panels;

  /// Wraps the animated panel area in shared padding or decoration.
  final Widget Function(BuildContext context, Widget panel)? panelBuilder;
  final bool animate;

  /// Controls panel transitions independently of the indicator animation.
  final bool animatePanel;

  /// Controls indicator motion independently of the panel and scroll strip.
  final HeroTabsIndicatorAnimation indicatorAnimation;

  @override
  State<HeroTabs<T>> createState() => _HeroTabsState<T>();
}

class _HeroTabsState<T extends Object> extends State<HeroTabs<T>>
    with TickerProviderStateMixin {
  static int _nextSemanticsId = 0;
  static const _panelDuration = Duration(milliseconds: 200);
  static const _primaryListInset = 3.0;
  static const _iosIndicatorShadows = [
    BoxShadow(color: Color(0x1a000000), offset: Offset(0, 1), blurRadius: 3),
    BoxShadow(
      color: Color(0x1a000000),
      offset: Offset(0, 1),
      blurRadius: 2,
      spreadRadius: -1,
    ),
  ];

  final _panelId = 'hero-tabs-panel-${_nextSemanticsId++}';
  final _nodes = <T, FocusNode>{};
  final _strip = GlobalKey();
  final _scroll = _TabsScrollController();
  Future<void>? _revealMotion;
  final _tabBounds = <T, Rect>{};
  ({
    T value,
    Rect? bounds,
    double stripWidth,
    double viewport,
    double screen,
    HeroTabsScrollAlign align,
    AxisDirection direction,
  })?
  _lastReveal;
  bool _measureScheduled = false;
  T? _focusHighlight;

  void _measureLayout() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted) return;
      final strip = _strip.currentContext?.findRenderObject();
      if (strip is! RenderBox || !strip.hasSize) return;
      // Native keeps each trigger's last measurement when it is removed.
      final previous = _tabBounds[widget.value];
      for (final value in _nodes.keys) {
        if (_boundsOf(value, strip) case final bounds?) {
          _tabBounds[value] = bounds;
        }
      }
      final bounds = _tabBounds[widget.value];
      if (previous != bounds) setState(() {});
      if (!_scroll.hasClients) return;
      final position = _scroll.position;
      final next = (
        value: widget.value,
        bounds: bounds,
        stripWidth: strip.size.width,
        viewport: position.viewportDimension,
        screen: MediaQuery.sizeOf(context).width,
        align: widget.scrollAlign,
        direction: position.axisDirection,
      );
      if (_lastReveal == next) return;
      _lastReveal = next;
      if (bounds != null) _reveal(bounds, next.stripWidth);
    });
  }

  Rect? _boundsOf(T value, RenderBox strip) {
    final tab = _nodes[value]?.context?.findRenderObject();
    return tab is RenderBox && tab.hasSize
        ? tab.localToGlobal(Offset.zero, ancestor: strip) & tab.size
        : null;
  }

  void _reveal(Rect bounds, double stripWidth) {
    if (widget.scrollAlign == HeroTabsScrollAlign.none) return;
    final position = _scroll.position;
    final reversed = position.axisDirection == AxisDirection.left;
    final leading = reversed ? _listPadding.right : _listPadding.left;
    final start =
        (reversed ? stripWidth - bounds.right : bounds.left) + leading;
    // Native measures items in the scroll view inside the primary list inset.
    final measuredStart =
        widget.variant == HeroTabsVariant.primary && widget.listPadding == null
        ? start - _primaryListInset
        : start;
    final free = MediaQuery.sizeOf(context).width - bounds.width;
    final aligned = switch (widget.scrollAlign) {
      HeroTabsScrollAlign.none || HeroTabsScrollAlign.start => measuredStart,
      HeroTabsScrollAlign.center => measuredStart - free / 2,
      HeroTabsScrollAlign.end => measuredStart - free,
    };
    final available = (position.viewportDimension - bounds.width).clamp(
      0,
      double.infinity,
    );
    final offset = aligned
        .clamp(start - available, start)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((offset - position.pixels).abs() < .01) {
      // A new selection can return to this offset before the old reveal ticks.
      if (_revealMotion != null) position.jumpTo(offset);
      return;
    }
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(offset);
    } else {
      final android = Theme.of(context).platform == TargetPlatform.android;
      const duration = Duration(milliseconds: 250);
      final curve = android ? Curves.easeInOutSine : Curves.easeInOut;
      final motion = android && !kIsWeb
          ? position.reveal(offset, duration: duration, curve: curve)
          : position.animateTo(offset, duration: duration, curve: curve);
      _revealMotion = motion;
      unawaited(
        motion.whenComplete(() {
          if (identical(_revealMotion, motion)) _revealMotion = null;
        }),
      );
    }
  }

  @override
  void didUpdateWidget(covariant HeroTabs<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty) {
      _lastReveal = null;
    }
    final values = widget.items.map((item) => item.value).toSet();
    for (final value in _nodes.keys.toList()) {
      if (!values.contains(value)) _nodes.remove(value)?.dispose();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  bool get _isMobile =>
      !kIsWeb &&
      switch (Theme.of(context).platform) {
        TargetPlatform.android || TargetPlatform.iOS => true,
        _ => false,
      };

  bool _dismissSoftwareKeyboard() {
    if (!_isMobile || View.of(context).viewInsets.bottom == 0) return false;
    final focus = FocusManager.instance.primaryFocus;
    final editor = focus?.context
        ?.findAncestorWidgetOfExactType<EditableText>();
    if (editor == null || editor.readOnly) return false;
    focus!.unfocus();
    return true;
  }

  List<T> get _enabled => [
    if (widget.onChanged != null)
      for (final item in widget.items)
        if (item.enabled) item.value,
  ];

  T? get _focused =>
      _nodes.entries.where((entry) => entry.value.hasFocus).firstOrNull?.key;

  void _activateFocused() {
    final value = _focused;
    if (value != null && _enabled.contains(value)) {
      widget.onChanged?.call(value);
    }
  }

  void _move({int delta = 0, bool? last}) {
    final enabled = _enabled;
    final current = enabled.indexWhere((value) => value == _focused);
    if (current == -1) return;
    final next = last == null
        ? enabled[(current + delta) % enabled.length]
        : last
        ? enabled.last
        : enabled.first;
    _nodes[next]!.requestFocus();
    if (next != widget.value) widget.onChanged?.call(next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || widget.value == next) return;
      final strip = _strip.currentContext?.findRenderObject();
      if (strip is! RenderBox || !strip.hasSize) return;
      if (_boundsOf(next, strip) case final bounds?) {
        _reveal(bounds, strip.size.width);
      }
    });
  }

  EdgeInsets get _listPadding =>
      widget.listPadding ??
      (widget.variant == HeroTabsVariant.primary
          ? const EdgeInsets.symmetric(
              horizontal: _primaryListInset + 1,
              vertical: _primaryListInset,
            )
          : EdgeInsets.zero);

  Widget _buildSeparator(
    HeroTabsSeparator<T> separator, {
    required T leading,
    required T trailing,
    required bool animate,
    required Color color,
  }) {
    final value = widget.value;
    final hidden =
        separator.hiddenFor?.contains(value) ??
        (leading == value || trailing == value);
    return _TabsSeparator(
      key: ValueKey((leading, trailing)),
      opacity: separator.alwaysVisible
          ? 1
          : hidden
          ? separator.hiddenOpacity
          : separator.visibleOpacity,
      duration: animate && !separator.alwaysVisible
          ? separator.duration
          : Duration.zero,
      curve: separator.curve,
      child: SizedBox(
        width: separator.width,
        height: separator.height ?? widget.tabHeight * .6,
        child: separator.child ?? ColoredBox(color: color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final value = widget.value;
    final selected = items.where((item) => item.value == value).firstOrNull;
    final panels = widget.panels;
    final panel = panels == null ? selected?.panel : panels[value];
    if (items.isEmpty && panel == null) return const SizedBox.shrink();
    assert(
      items.map((item) => item.value).toSet().length == items.length,
      'HeroTabs items must have distinct values.',
    );
    final tokens = HeroTheme.of(context);
    final primary = widget.variant == HeroTabsVariant.primary;
    final platform = Theme.of(context).platform;
    final layer = resolveHeroThemeBackground(
      context,
      widget.listBackground,
      fallbackColor: primary ? tokens.neutral : null,
    );
    final radius = BorderRadius.circular(tokens.surfaceRadius);
    final pill = platform == TargetPlatform.iOS
        ? RoundedSuperellipseBorder(borderRadius: radius)
        : RoundedRectangleBorder(borderRadius: radius);
    final segment = HeroTheme.brightnessOf(context) == Brightness.dark
        ? const Color(0xff46464c)
        : tokens.surface;
    final indicatorShadows = switch ((kIsWeb, platform)) {
      (false, TargetPlatform.iOS) => _iosIndicatorShadows,
      (false, TargetPlatform.android) => const [
        BoxShadow(
          color: Color(0x29000000),
          blurRadius: 2,
          offset: Offset(0, 1),
        ),
      ],
      _ => [
        BoxShadow(
          color: tokens.surface.withValues(alpha: .25),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
      ],
    };
    _measureLayout();
    final bounds = _tabBounds[value];
    final animate = widget.animate && !MediaQuery.disableAnimationsOf(context);

    final enabled = _enabled;
    final focused = _focused;
    final entry = enabled.contains(focused)
        ? focused
        : enabled.contains(value)
        ? value
        : enabled.firstOrNull;
    final direction = Directionality.of(context);
    final forward = direction == TextDirection.ltr ? 1 : -1;
    const tabGap = 4.0;
    final defaultSeparator = widget.showSeparators
        ? HeroTabsSeparator<T>()
        : null;
    final separators = [
      for (final (index, item) in items.indexed)
        index < items.length - 1
            ? item.separatorAfter ?? defaultSeparator
            : null,
    ];
    final separatorWidth = separators.whereType<HeroTabsSeparator<T>>().fold(
      0.0,
      (width, separator) => width + tabGap + separator.width,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = widget.listInset.resolve(direction);
        final width =
            constraints.maxWidth -
            inset.horizontal -
            _listPadding.horizontal -
            tabGap * (items.length - 1) -
            separatorWidth;
        final tabWidth =
            widget.expands && constraints.hasBoundedWidth && items.isNotEmpty
            ? (width / items.length).clamp(44.0, double.infinity)
            : null;
        final scrollableStrip = SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          padding: _listPadding,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                  _move(delta: forward),
              const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                  _move(delta: -forward),
              const SingleActivator(LogicalKeyboardKey.home): () =>
                  _move(last: false),
              const SingleActivator(LogicalKeyboardKey.end): () =>
                  _move(last: true),
              const SingleActivator(LogicalKeyboardKey.enter): _activateFocused,
              const SingleActivator(LogicalKeyboardKey.space): _activateFocused,
            },
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              role: SemanticsRole.tabBar,
              label: widget.semanticLabel,
              child: NotificationListener<SizeChangedLayoutNotification>(
                onNotification: (_) {
                  _measureLayout();
                  return false;
                },
                child: Stack(
                  key: _strip,
                  clipBehavior: Clip.none,
                  children: [
                    _TabsIndicator(
                      bounds: bounds == null || primary
                          ? bounds
                          : Rect.fromLTWH(bounds.left, 0, bounds.width, 2),
                      alignBottom: !primary,
                      animate: animate,
                      motion: widget.indicatorAnimation,
                      decoration: primary
                          ? ShapeDecoration(
                              color: widget.indicatorColor ?? segment,
                              shape: pill,
                              shadows: indicatorShadows,
                            )
                          : BoxDecoration(
                              color: widget.indicatorColor ?? tokens.accent,
                            ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: tabGap,
                      children: [
                        for (final (index, item) in items.indexed) ...[
                          SizeChangedLayoutNotifier(
                            key: ValueKey(item.value),
                            child: SizedBox(
                              width: tabWidth,
                              child: _trigger(
                                item,
                                enabled:
                                    item.enabled && widget.onChanged != null,
                                selected: item == selected,
                                controlsPanel:
                                    item == selected && panel != null,
                                traversalEntry: item.value == entry,
                                tokens: tokens,
                                primary: primary,
                                radius: radius,
                              ),
                            ),
                          ),
                          if (separators[index] case final separator?)
                            _buildSeparator(
                              separator,
                              leading: item.value,
                              trailing: items[index + 1].value,
                              animate: animate,
                              color: tokens.separator.withValues(alpha: .30),
                            ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final strip = _isMobile
            ? GestureDetector(
                behavior: HitTestBehavior.translucent,
                excludeFromSemantics: true,
                onTap: _dismissSoftwareKeyboard,
                child: scrollableStrip,
              )
            : scrollableStrip;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: inset,
              child: DecoratedBox(
                decoration: primary
                    ? ShapeDecoration(color: tokens.neutral, shape: pill)
                    : BoxDecoration(
                        border: widget.showDivider
                            ? Border(bottom: BorderSide(color: tokens.border))
                            : null,
                      ),
                child: primary
                    ? ClipPath(
                        clipper: ShapeBorderClipper(shape: pill),
                        child: Stack(
                          fit: StackFit.passthrough,
                          children: [
                            if (layer != null)
                              Positioned.fill(
                                child: IgnorePointer(child: layer),
                              ),
                            strip,
                          ],
                        ),
                      )
                    : heroBackgroundBehind(
                        layer == null
                            ? null
                            : ClipPath(
                                clipper: ShapeBorderClipper(shape: pill),
                                child: layer,
                              ),
                        strip,
                      ),
              ),
            ),
            if (panel != null) ...[
              SizedBox(height: widget.panelGap),
              _panel(
                value,
                panel,
                label: selected?.label,
                animate: animate && widget.animatePanel,
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _panel(
    T value,
    Widget panel, {
    required String? label,
    required bool animate,
  }) {
    final duration = animate ? _panelDuration : Duration.zero;
    final sized = _TabPanelSize(
      vsync: this,
      duration: duration,
      child: _TabPanelTransition(
        duration: duration,
        panel: Semantics(
          key: ValueKey(value),
          container: true,
          explicitChildNodes: true,
          role: SemanticsRole.tabPanel,
          identifier: _panelId,
          label: label,
          child: panel,
        ),
      ),
    );
    return widget.panelBuilder?.call(context, sized) ?? sized;
  }

  Widget _trigger(
    HeroTab<T> item, {
    required bool enabled,
    required bool selected,
    required bool controlsPanel,
    required bool traversalEntry,
    required HeroTokens tokens,
    required bool primary,
    required BorderRadius radius,
  }) {
    final node = _nodes.putIfAbsent(
      item.value,
      () => FocusNode(debugLabel: item.label),
    )..skipTraversal = !traversalEntry;
    final platform = Theme.of(context).platform;
    final android = !kIsWeb && platform == TargetPlatform.android;
    final ios = !kIsWeb && platform == TargetPlatform.iOS;
    final media = MediaQuery.maybeOf(context);
    final androidScaler = android && media != null
        ? AndroidTextScaler(media.textScaler, media.devicePixelRatio)
        : null;
    final iosScale = ios ? heroIosDynamicType(context)?.multiplier : null;
    final labelScaler = androidScaler != null
        ? TextScaler.noScaling
        : iosScale == null
        ? null
        : TextScaler.linear(iosScale);
    final labelStyle = TextStyle(
      color: selected
          ? widget.selectedLabelColor ?? tokens.foreground
          : tokens.muted,
      fontSize: 16,
      height: 1.5,
      fontWeight: android ? FontWeight.w400 : FontWeight.w500,
    ).merge(selected ? widget.selectedLabelStyle : null);

    void activate() {
      node.requestFocus();
      widget.onChanged?.call(item.value);
    }

    return Semantics(
      key: ValueKey(item.value),
      container: true,
      role: SemanticsRole.tab,
      selected: selected,
      enabled: enabled,
      focusable: enabled,
      focused: enabled && node.hasFocus,
      label: item.label,
      onTap: enabled ? activate : null,
      onFocus: enabled ? node.requestFocus : null,
      controlsNodes: controlsPanel ? {_panelId} : null,
      child: FocusableActionDetector(
        focusNode: node,
        enabled: enabled,
        includeFocusSemantics: false,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onFocusChange: (_) {
          if (mounted) setState(() {});
        },
        onShowFocusHighlight: (show) {
          if (mounted && (show || _focusHighlight == item.value)) {
            setState(() => _focusHighlight = show ? item.value : null);
          }
        },
        child: HeroPressGestureDetector(
          onTap: enabled
              ? () {
                  if (!_dismissSoftwareKeyboard()) activate();
                }
              : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: primary ? radius : BorderRadius.circular(4),
              border: Border.all(
                color: enabled && _focusHighlight == item.value
                    ? tokens.accent
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: Opacity(
              opacity: enabled ? 1 : .5,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: 44,
                  minHeight: widget.tabHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Center(
                    child: ExcludeSemantics(
                      child: Text(
                        item.label,
                        style:
                            androidScaler?.roundStyle(labelStyle) ?? labelStyle,
                        textScaler: labelScaler,
                      ),
                    ),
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

class _TabPanelTransition extends StatefulWidget {
  const _TabPanelTransition({required this.duration, required this.panel});

  final Duration duration;
  final Widget panel;

  @override
  State<_TabPanelTransition> createState() => _TabPanelTransitionState();
}

class _TabPanelTransitionState extends State<_TabPanelTransition>
    with TickerProviderStateMixin {
  late _TabPanelEntry _active;
  final _outgoing = <_TabPanelEntry>[];

  _TabPanelEntry _enter() {
    final duration = widget.duration;
    final controller = AnimationController(
      vsync: this,
      duration: duration,
      value: duration == Duration.zero ? 1 : 0,
    );
    if (duration != Duration.zero) controller.forward();
    return _TabPanelEntry(widget.panel, controller);
  }

  @override
  void initState() {
    super.initState();
    _active = _enter();
  }

  @override
  void didUpdateWidget(_TabPanelTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration == Duration.zero) {
      _discardExits();
      _active.controller.value = 1;
    }
    if (widget.panel.key == oldWidget.panel.key) {
      _active.panel = widget.panel;
      return;
    }

    final departing = _active;
    _active = _enter();
    if (widget.duration == Duration.zero) {
      departing.dispose();
      return;
    }

    // A returning tab can reuse GlobalKeys in its descendants. Preserve the
    // earlier exit as paint so only the new copy owns the live widget tree.
    final density = View.of(context).devicePixelRatio;
    for (final entry in _outgoing.toList()) {
      if (entry.panel.key != widget.panel.key || entry.freeze(density)) {
        continue;
      }
      _outgoing.remove(entry);
      entry.dispose();
    }
    _outgoing.add(departing);
    departing.controller.duration = widget.duration;
    // Native starts a full FadeOut even if the entrance was interrupted.
    departing.controller.reverse(from: 1).whenCompleteOrCancel(() {
      if (!mounted || !_outgoing.remove(departing)) return;
      departing.dispose();
      setState(() {});
    });
  }

  void _discardExits() {
    final entries = _outgoing.toList();
    _outgoing.clear();
    for (final entry in entries) {
      entry.dispose();
    }
  }

  @override
  void dispose() {
    _discardExits();
    _active.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: AlignmentDirectional.topStart,
    clipBehavior: Clip.none,
    fit: StackFit.passthrough,
    children: [
      for (final entry in _outgoing)
        _TabPanelLayer(
          key: ObjectKey(entry),
          outgoing: true,
          child: entry.fade,
        ),
      _TabPanelLayer(key: ObjectKey(_active), child: _active.fade),
    ],
  );
}

class _TabPanelEntry {
  _TabPanelEntry(this.panel, this.controller);

  Widget panel;
  final AnimationController controller;
  final GlobalKey boundary = GlobalKey();
  late final opacity = controller.drive(
    CurveTween(curve: heroNativeEaseInOutQuad),
  );
  HeroPaintSnapshot? _snapshot;

  bool freeze(double density) {
    if (_snapshot != null) return true;
    final render = boundary.currentContext?.findRenderObject();
    if (render is! RenderHeroPaintBoundary) return false;
    _snapshot = render.capture(density);
    return _snapshot != null;
  }

  Widget get fade => FadeTransition(
    opacity: opacity,
    alwaysIncludeSemantics: true,
    child: switch (_snapshot) {
      final snapshot? => SizedBox.fromSize(
        size: snapshot.size,
        child: RawImage(image: snapshot.image, fit: BoxFit.fill),
      ),
      null => HeroPaintBoundary(key: boundary, child: panel),
    },
  );

  void dispose() {
    controller.dispose();
    _snapshot?.image.dispose();
  }
}

class _TabPanelLayer extends StatelessWidget {
  const _TabPanelLayer({super.key, this.outgoing = false, required this.child});

  final bool outgoing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    top: outgoing ? 0 : null,
    left: outgoing ? 0 : null,
    right: outgoing ? 0 : null,
    child: IgnorePointer(
      ignoring: outgoing,
      child: ExcludeFocus(
        excluding: outgoing,
        child: ExcludeSemantics(excluding: outgoing, child: child),
      ),
    ),
  );
}

class _TabPanelSize extends SingleChildRenderObjectWidget {
  const _TabPanelSize({
    required this.vsync,
    required this.duration,
    required super.child,
  });

  final TickerProvider vsync;
  final Duration duration;

  @override
  _RenderTabPanelSize createRenderObject(BuildContext context) =>
      _RenderTabPanelSize(vsync, duration, Directionality.of(context));

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTabPanelSize renderObject,
  ) {
    renderObject
      ..duration = duration
      ..textDirection = Directionality.of(context);
  }
}

class _RenderTabPanelSize extends RenderAligningShiftedBox {
  _RenderTabPanelSize(
    TickerProvider vsync,
    Duration duration,
    TextDirection direction,
  ) : super(
        alignment: AlignmentDirectional.topStart,
        textDirection: direction,
      ) {
    _motion = AnimationController(vsync: vsync, duration: duration, value: 1)
      ..addListener(() {
        if (_motion.value != _laidOutProgress) markNeedsLayout();
      });
  }

  late final AnimationController _motion;
  double _laidOutProgress = 1;
  Size? _target;
  Size _from = Size.zero;

  set duration(Duration value) {
    if (value == _motion.duration) return;
    _motion.duration = value;
    markNeedsLayout();
  }

  Size get _visibleSize => Size.lerp(
    _from,
    _target,
    heroNativeEaseInOutQuad.transform(_motion.value),
  )!;

  @override
  void performLayout() {
    child?.layout(constraints, parentUsesSize: true);
    final target = child?.size ?? constraints.smallest;
    if (_target == null || _motion.duration == Duration.zero) {
      _from = _target = target;
      _laidOutProgress = 1;
      _motion.value = 1;
    } else if (target != _target) {
      // Layout transitions start from the on-screen size even when the
      // selection changes on consecutive frames.
      _from = constraints.constrain(_visibleSize);
      _target = target;
      _laidOutProgress = 0;
      _motion.forward(from: 0);
    }
    _laidOutProgress = _motion.value;
    size = constraints.constrain(_visibleSize);
    if (child != null) alignChild();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    if (_target == null || _motion.duration == Duration.zero) {
      return child?.getDryLayout(constraints) ?? constraints.smallest;
    }
    return constraints.constrain(_visibleSize);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (!_motion.isCompleted) _motion.forward();
  }

  @override
  void detach() {
    _motion.stop();
    super.detach();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }
}

class _TabsSeparator extends StatefulWidget {
  const _TabsSeparator({
    super.key,
    required this.opacity,
    required this.duration,
    required this.curve,
    required this.child,
  });

  final double opacity;
  final Duration duration;
  final Curve curve;
  final Widget child;

  @override
  State<_TabsSeparator> createState() => _TabsSeparatorState();
}

class _TabsSeparatorState extends State<_TabsSeparator>
    with SingleTickerProviderStateMixin {
  late final _opacity = AnimationController(
    vsync: this,
    value: widget.opacity,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void didUpdateWidget(covariant _TabsSeparator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration <= Duration.zero) {
      if (_opacity.isAnimating || _opacity.value != widget.opacity) {
        _opacity.value = widget.opacity;
      }
    } else if (widget.opacity != oldWidget.opacity) {
      _opacity.animateTo(
        widget.opacity,
        duration: widget.duration,
        curve: widget.curve,
      );
    }
  }

  @override
  void dispose() {
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: FadeTransition(opacity: _opacity, child: widget.child),
    ),
  );
}

class _TabsScrollController extends ScrollController {
  @override
  _TabsScrollPosition get position => super.position as _TabsScrollPosition;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _TabsScrollPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _TabsScrollPosition extends ScrollPositionWithSingleContext {
  _TabsScrollPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  Future<void> reveal(
    double offset, {
    required Duration duration,
    required Curve curve,
  }) {
    final reveal = _TabsRevealActivity(
      this,
      from: pixels,
      to: offset,
      duration: duration,
      curve: curve,
      vsync: context.vsync,
    );
    beginActivity(reveal);
    return reveal.done;
  }

  @override
  ScrollHoldController hold(VoidCallback holdCancelCallback) {
    // A touch can select a moving tab. Only a recognized drag takes control
    // of the scroll position away from the reveal animation.
    return activity is _TabsRevealActivity
        ? _TabsRevealHold(holdCancelCallback)
        : super.hold(holdCancelCallback);
  }
}

class _TabsRevealActivity extends DrivenScrollActivity {
  _TabsRevealActivity(
    super.delegate, {
    required super.from,
    required super.to,
    required super.duration,
    required super.curve,
    required super.vsync,
  });

  @override
  bool get shouldIgnorePointer => false;
}

class _TabsRevealHold implements ScrollHoldController {
  const _TabsRevealHold(this.onCancel);

  final VoidCallback onCancel;

  @override
  void cancel() => onCancel();
}

class _TabsIndicator extends StatefulWidget {
  const _TabsIndicator({
    required this.bounds,
    required this.alignBottom,
    required this.animate,
    required this.motion,
    required this.decoration,
  });

  final Rect? bounds;
  final bool alignBottom;
  final bool animate;
  final HeroTabsIndicatorAnimation motion;
  final Decoration decoration;

  @override
  State<_TabsIndicator> createState() => _TabsIndicatorState();
}

class _TabsIndicatorState extends State<_TabsIndicator>
    with TickerProviderStateMixin {
  late final AnimationController _left, _width, _height;
  late final _motion = Listenable.merge([_left, _width, _height]);
  late bool _hasMeasured;

  @override
  void initState() {
    super.initState();
    final bounds = widget.bounds;
    _hasMeasured = bounds != null;
    _left = AnimationController.unbounded(
      vsync: this,
      value: bounds?.left ?? 0,
    );
    _width = AnimationController.unbounded(
      vsync: this,
      value: bounds?.width ?? 0,
    );
    _height = AnimationController.unbounded(
      vsync: this,
      value: bounds?.height ?? 0,
    );
  }

  @override
  void didUpdateWidget(covariant _TabsIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bounds = widget.bounds ?? Rect.zero;
    final previous = oldWidget.bounds ?? Rect.zero;
    final motion = widget.motion;
    // Hide at zero when there is no measurement. After the first measured
    // tab, restoring a selection animates from those zero bounds.
    final animate =
        _hasMeasured &&
        widget.bounds != null &&
        widget.animate &&
        motion.enabled;
    _hasMeasured |= widget.bounds != null;
    _move(_left, previous.left, bounds.left, motion.translateX, animate);
    _move(_width, previous.width, bounds.width, motion.width, animate);
    _move(_height, previous.height, bounds.height, motion.height, animate);
  }

  void _move(
    AnimationController controller,
    double previous,
    double target,
    HeroTabsIndicatorMotion motion,
    bool animate,
  ) {
    final timing = motion._timing;
    if (!animate || timing?.duration == Duration.zero) {
      if (controller.isAnimating || controller.value != target) {
        controller.value = target;
      }
      return;
    }
    if (previous == target) return;
    if (timing != null) {
      controller.animateTo(
        target,
        duration: timing.duration,
        curve: timing.curve,
      );
    } else {
      controller.animateWith(
        HeroNativeSpringSimulation(
          motion._spring!,
          controller.value,
          target,
          controller.velocity,
        ).withFrameStepLimit(),
      );
    }
  }

  @override
  void dispose() {
    _left.dispose();
    _width.dispose();
    _height.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bounds = widget.bounds;
    if (bounds == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _motion,
      child: IgnorePointer(child: DecoratedBox(decoration: widget.decoration)),
      builder: (_, child) => Positioned(
        left: _left.value,
        top: widget.alignBottom ? null : bounds.top,
        bottom: widget.alignBottom ? 0 : null,
        width: _width.value.clamp(0, double.infinity),
        height: _height.value.clamp(0, double.infinity),
        child: child!,
      ),
    );
  }
}
