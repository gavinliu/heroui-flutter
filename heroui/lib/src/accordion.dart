import 'dart:math' as math;
import 'dart:ui' as ui show Image;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'chevron_mark.dart';
import 'paint_snapshot.dart';
import 'pressable_feedback.dart';
import 'separator.dart';
import 'spring_curve.dart';
import 'spring_height.dart';
import 'surface.dart';
import 'theme.dart';
import 'theme_background.dart';

enum HeroAccordionSelectionMode { single, multiple }

/// The plain list and raised surface appearances from HeroUI Native.
enum HeroAccordionVariant { defaultVariant, surface }

/// Builds the visual transition for an accordion panel.
typedef HeroAccordionContentTransition =
    Widget Function(BuildContext, Animation<double>, Widget);

/// A section identified by its unique [value] within the accordion.
class HeroAccordionItem<T extends Object> {
  const HeroAccordionItem({
    required this.value,
    required this.title,
    required this.content,
    this.disabled = false,
    this.focusNode,
    this.indicatorBuilder,
    this.contentTransition,
    this.contentExitTransition,
    this.contentEnterDuration = const Duration(milliseconds: 200),
    this.contentEnterCurve = Curves.easeOut,
    this.contentExitDuration = const Duration(milliseconds: 200),
    this.contentExitCurve = Curves.easeIn,
    this.animateContent = true,
    this.indicatorSpring,
  });

  final T value;
  final Widget title;
  final Widget content;
  final bool disabled;
  final FocusNode? focusNode;

  /// Builds the collapsed or expanded indicator in place of the chevron.
  final Widget Function(BuildContext, bool)? indicatorBuilder;

  /// Builds the entrance from a progress value that moves from zero to one.
  /// Also builds the exit when [contentExitTransition] is omitted.
  final HeroAccordionContentTransition? contentTransition;

  /// Builds the exit from a progress value that moves from one to zero.
  final HeroAccordionContentTransition? contentExitTransition;

  final Duration contentEnterDuration, contentExitDuration;
  final Curve contentEnterCurve, contentExitCurve;

  /// Animates the content independently of the layout and indicator.
  final bool animateContent;

  /// Overrides the default chevron spring for this item.
  final SpringDescription? indicatorSpring;
}

/// A disclosure group with controlled or internally managed expansion.
///
/// Supply [expandedValues] to control expansion. Otherwise the accordion starts
/// with [defaultExpandedValues] and updates its own selection. Single mode
/// accepts at most one expanded value.
class HeroAccordion<T extends Object> extends StatefulWidget {
  const HeroAccordion({
    super.key,
    required this.items,
    Set<T>? expandedValues,
    this.defaultExpandedValues = const {},
    this.onChanged,
    this.selectionMode = HeroAccordionSelectionMode.single,
    this.variant = HeroAccordionVariant.defaultVariant,
    this.collapsible = true,
    this.enabled = true,
    this.hideSeparator = false,
    this.animate = true,
    this.animateLayout = true,
    this.layoutSpring = const SpringDescription(
      mass: 4,
      stiffness: 1600,
      damping: 140,
    ),
    this.horizontalPadding,
    this.pressColor,
    this.scaleTitleOnPress = false,
    this.itemBuilder,
    this.background = defaultHeroThemeBackground,
  }) : _expandedValues = expandedValues;

  final List<HeroAccordionItem<T>> items;
  final Set<T>? _expandedValues;

  /// The supplied expansion, or the initial value of an uncontrolled group.
  Set<T> get expandedValues => _expandedValues ?? defaultExpandedValues;

  /// Initial expansion when the caller omits [expandedValues].
  final Set<T> defaultExpandedValues;

  /// Reports a requested change. A controlled group with no callback is read-only.
  final ValueChanged<Set<T>>? onChanged;
  final HeroAccordionSelectionMode selectionMode;
  final HeroAccordionVariant variant;
  final Widget? background;

  /// Whether the user can close an open section by activating its trigger.
  final bool collapsible;

  /// Controls trigger interaction while preserving the expanded panels.
  final bool enabled;
  final bool hideSeparator;

  /// Whether to animate the panel layout, content, and chevron.
  final bool animate;

  /// Whether changes to the panel extent use [layoutSpring].
  final bool animateLayout;

  /// Spring used when the panel changes size.
  final SpringDescription layoutSpring;

  /// Optional override for the shared trigger and content inset.
  final double? horizontalPadding;
  final Color? pressColor;

  /// Adds a press highlight and scales the title independently of its indicator.
  final bool scaleTitleOnPress;

  /// Wraps a section's trigger and panel, for example to animate its surface.
  final Widget Function(BuildContext, int, bool, Widget)? itemBuilder;

  @override
  State<HeroAccordion<T>> createState() => _HeroAccordionState<T>();
}

class _HeroAccordionState<T extends Object> extends State<HeroAccordion<T>> {
  late Set<T> _localExpandedValues;

  Set<T> get _expandedValues => widget._expandedValues ?? _localExpandedValues;

  @override
  void initState() {
    super.initState();
    _localExpandedValues = Set<T>.unmodifiable(widget.defaultExpandedValues);
  }

  @override
  void didUpdateWidget(HeroAccordion<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget._expandedValues != null && widget._expandedValues == null) {
      _localExpandedValues = {};
    } else if (oldWidget.selectionMode == HeroAccordionSelectionMode.multiple &&
        widget.selectionMode == HeroAccordionSelectionMode.single &&
        _localExpandedValues.length > 1) {
      _localExpandedValues = {_localExpandedValues.first};
    }
  }

  void _toggle(T value) {
    final expandedValues = _expandedValues;
    final expanded = expandedValues.contains(value);
    if (expanded && !widget.collapsible) return;
    final next = Set<T>.unmodifiable({
      if (widget.selectionMode == HeroAccordionSelectionMode.multiple)
        ...expandedValues.where((entry) => entry != value),
      if (!expanded) value,
    });
    if (widget._expandedValues == null) {
      setState(() => _localExpandedValues = next);
    }
    widget.onChanged?.call(next);
  }

  Widget _section(BuildContext context, int index, bool surface) {
    final item = widget.items[index];
    final expanded = _expandedValues.contains(item.value);
    final interactive =
        widget.enabled &&
        !item.disabled &&
        (widget._expandedValues == null || widget.onChanged != null);
    final section = _AccordionSection(
      key: ValueKey(item.value),
      item: item,
      expanded: expanded,
      surface: surface,
      animate: widget.animate,
      animateLayout: widget.animateLayout,
      layoutSpring: widget.layoutSpring,
      horizontalPadding: widget.horizontalPadding,
      pressColor: widget.pressColor,
      scaleTitleOnPress: widget.scaleTitleOnPress,
      onPressed: interactive ? () => _toggle(item.value) : null,
    );
    final builder = widget.itemBuilder;
    return builder == null
        ? section
        : KeyedSubtree(
            key: ValueKey(item.value),
            child: builder(context, index, expanded, section),
          );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    assert(items.map((item) => item.value).toSet().length == items.length);
    assert(
      widget.selectionMode == HeroAccordionSelectionMode.multiple ||
          _expandedValues.length <= 1,
      'A single-selection accordion accepts at most one expanded value.',
    );
    final surface = widget.variant == HeroAccordionVariant.surface;
    final background = widget.background;
    final accordion = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index != 0 && !widget.hideSeparator)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: surface ? 12 : 0),
              child: const HeroSeparator(),
            ),
          _section(context, index, surface),
        ],
      ],
    );
    if (!surface &&
        (background == null ||
            identical(background, defaultHeroThemeBackground))) {
      return accordion;
    }
    return HeroSurface(
      variant: surface
          ? HeroSurfaceVariant.defaultSurface
          : HeroSurfaceVariant.transparent,
      padding: surface ? const EdgeInsets.all(1) : EdgeInsets.zero,
      background: background,
      child: accordion,
    );
  }
}

class _AccordionSection<T extends Object> extends StatefulWidget {
  const _AccordionSection({
    super.key,
    required this.item,
    required this.expanded,
    required this.surface,
    required this.animate,
    required this.animateLayout,
    required this.layoutSpring,
    required this.horizontalPadding,
    required this.pressColor,
    required this.scaleTitleOnPress,
    required this.onPressed,
  });

  final HeroAccordionItem<T> item;
  final bool expanded;
  final bool surface;
  final bool animate;
  final bool animateLayout;
  final SpringDescription layoutSpring;
  final double? horizontalPadding;
  final Color? pressColor;
  final bool scaleTitleOnPress;
  final VoidCallback? onPressed;

  @override
  State<_AccordionSection<T>> createState() => _AccordionSectionState<T>();
}

class _AccordionSectionState<T extends Object>
    extends State<_AccordionSection<T>>
    with TickerProviderStateMixin {
  late final _rotation = AnimationController.unbounded(vsync: this);
  late AnimationController _opacity = AnimationController(vsync: this);
  final _panelBoundary = GlobalKey();
  var _transitionBoundary = GlobalKey();
  final _exits = <_AccordionExit>[];
  Key _contentKey = UniqueKey();
  TickerFuture? _closing;
  bool _focused = false;
  bool _initialized = false;
  bool _reduceMotion = false;

  bool get _animate => widget.animate && !_reduceMotion;
  bool get _animateContent => _animate && widget.item.animateContent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_initialized || reduced != _reduceMotion) {
      final initial = !_initialized;
      _initialized = true;
      _reduceMotion = reduced;
      _syncDisclosure(restart: initial);
    }
  }

  @override
  void didUpdateWidget(_AccordionSection<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed = oldWidget.expanded != widget.expanded;
    if (changed && widget.expanded) {
      if (_animateContent) _captureExit();
      _contentKey = UniqueKey();
      _transitionBoundary = GlobalKey();
    }
    if (changed || oldWidget.animate != widget.animate) {
      _syncDisclosure(restart: changed);
    } else if (oldWidget.item.animateContent != widget.item.animateContent) {
      _syncContent(restart: false);
    }
  }

  void _captureExit() {
    final closing = _closing;
    if (closing == null || _opacity.value == 0 || !_opacity.isAnimating) return;
    final dpr = View.of(context).devicePixelRatio;
    final panelBoundary = _panelBoundary.currentContext?.findRenderObject();
    final transitionContext = _transitionBoundary.currentContext;
    _AccordionExit? exit;
    if (panelBoundary is _RenderAccordionPaintBoundary &&
        !heroHasDescendantGlobalKey(
          transitionContext,
          exclude: _panelBoundary,
        )) {
      final snapshot = panelBoundary.capture(dpr);
      if (snapshot != null) {
        exit = _AccordionExit(
          _contentKey,
          snapshot.image,
          snapshot.size,
          _opacity,
          transitionBoundary: transitionContext == null
              ? null
              : _transitionBoundary,
        );
      }
    }
    if (exit == null) {
      // A caller may reuse a GlobalKey in its transition wrapper as well as
      // its content. In that case only the captured paint can remain mounted.
      final boundary = transitionContext?.findRenderObject();
      if (boundary is _RenderAccordionPaintBoundary) {
        final snapshot = boundary.capture(dpr);
        if (snapshot != null) {
          exit = _AccordionExit(
            UniqueKey(),
            snapshot.image,
            snapshot.size,
            _opacity,
            capturedOpacity: boundary.paintedOpacity ?? _opacity.value,
          );
        }
      }
    }
    if (exit == null) return;
    final outgoing = exit;
    _opacity = AnimationController(vsync: this);
    _exits.add(outgoing);
    closing.whenCompleteOrCancel(() {
      if (!mounted || !_exits.remove(outgoing)) return;
      outgoing.dispose();
      setState(() {});
    });
  }

  void _clearExits() {
    final exits = _exits.toList();
    _exits.clear();
    for (final exit in exits) {
      exit.dispose();
    }
  }

  void _syncDisclosure({required bool restart}) {
    final target = widget.expanded ? 1.0 : 0.0;
    if (!_animate) {
      _rotation.value = target;
    } else {
      // Keep the default chevron in sync while a custom indicator is shown.
      _springTo(
        _rotation,
        widget.item.indicatorSpring ?? heroChevronSpring,
        target,
      );
    }
    _syncContent(restart: restart);
  }

  void _syncContent({required bool restart}) {
    final target = widget.expanded ? 1.0 : 0.0;
    _closing = null;
    if (!_animateContent) {
      _clearExits();
      _opacity.value = target;
      return;
    }
    if (restart && (widget.expanded || _opacity.isAnimating)) {
      // Each native entrance starts transparent and each exit starts opaque.
      _opacity.value = 1 - target;
    }
    final item = widget.item;
    final motion = _opacity.animateTo(
      target,
      duration: widget.expanded
          ? item.contentEnterDuration
          : item.contentExitDuration,
      curve: widget.expanded ? item.contentEnterCurve : item.contentExitCurve,
    );
    if (!widget.expanded) _closing = motion;
  }

  void _springTo(
    AnimationController controller,
    SpringDescription spring,
    double target,
  ) {
    if (controller.value == target && !controller.isAnimating) return;
    controller.animateWith(
      HeroNativeSpringSimulation(
        spring,
        controller.value,
        target,
        controller.velocity,
      ).withFrameStepLimit(),
    );
  }

  @override
  void dispose() {
    _clearExits();
    _opacity.dispose();
    _rotation.dispose();
    super.dispose();
  }

  void _onFocusChange(bool focused) => setState(() => _focused = focused);

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    final item = widget.item;
    final expanded = widget.expanded;
    final animateLayout = _animate && widget.animateLayout;
    final transition = !_animateContent
        ? null
        : expanded
        ? item.contentTransition
        : item.contentExitTransition ?? item.contentTransition;
    final onPressed = widget.onPressed;
    final inset = widget.horizontalPadding ?? (widget.surface ? 20.0 : 12.0);
    final indicator = item.indicatorBuilder?.call(context, expanded);
    final scaleTitle = widget.scaleTitleOnPress;
    final triggerStyle = ButtonStyle(
      alignment: AlignmentDirectional.centerStart,
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) ? t.muted : t.foreground,
      ),
      overlayColor: scaleTitle
          ? null
          : WidgetStatePropertyAll(widget.pressColor ?? Colors.transparent),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      side: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? BorderSide(color: t.accent, width: 2)
            : BorderSide.none,
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: scaleTitle
              ? BorderRadius.zero
              : BorderRadius.circular(12),
        ),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: inset, vertical: 16),
      ),
    );
    final triggerContent = Row(
      children: [
        Expanded(
          child: scaleTitle
              ? HeroPressableScale(child: item.title)
              : item.title,
        ),
        const SizedBox(width: 16),
        ExcludeSemantics(
          child:
              indicator ??
              AnimatedBuilder(
                animation: _rotation,
                builder: (_, child) => Transform.rotate(
                  angle: -math.pi * _rotation.value,
                  child: child,
                ),
                child: CustomPaint(
                  size: const Size.square(16),
                  painter: HeroChevronPainter(t.foreground),
                ),
              ),
        ),
      ],
    );
    final trigger = HeroPressableFeedback(
      focusNode: item.focusNode,
      onFocusChange: _onFocusChange,
      onPressed: onPressed,
      style: triggerStyle,
      feedback: scaleTitle ? HeroFeedback.highlight : HeroFeedback.none,
      pressColor: widget.pressColor,
      scaleAutomatically: false,
      child: triggerContent,
    );
    final content = Padding(
      padding: EdgeInsets.fromLTRB(inset, 0, inset, 16),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: t.foreground),
        child: item.content,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            expanded: expanded,
            enabled: onPressed != null,
            focusable: onPressed != null,
            focused: onPressed == null ? null : _focused,
            child: trigger,
          ),
        ),
        ClipRect(
          clipBehavior: animateLayout || !_animateContent
              ? Clip.hardEdge
              : Clip.none,
          child: SpringHeight(
            vsync: this,
            spring: widget.layoutSpring,
            expanded: expanded,
            animate: animateLayout,
            child: Stack(
              fit: StackFit.passthrough,
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  key: _contentKey,
                  child: _AccordionContentPresentation(
                    expanded: expanded,
                    opacity: _opacity,
                    transition: transition,
                    transitionBoundary: transition == null
                        ? null
                        : _transitionBoundary,
                    child: _AccordionPaintBoundary(
                      key: _panelBoundary,
                      child: content,
                    ),
                  ),
                ),
                for (final exit in _exits.reversed)
                  Positioned(
                    key: exit.key,
                    top: 0,
                    left: 0,
                    width: exit.size.width,
                    height: exit.size.height,
                    child: exit.snapshotFade == null
                        ? _AccordionContentPresentation(
                            expanded: false,
                            opacity: exit.opacity,
                            snapshot: true,
                            transitionBoundary: exit.transitionBoundary,
                            child: RawImage(
                              image: exit.image,
                              fit: BoxFit.fill,
                            ),
                          )
                        : IgnorePointer(
                            child: RawImage(
                              image: exit.image,
                              opacity: exit.snapshotFade,
                              fit: BoxFit.fill,
                            ),
                          ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AccordionContentPresentation extends StatefulWidget {
  const _AccordionContentPresentation({
    required this.expanded,
    required this.opacity,
    required this.child,
    this.transition,
    this.transitionBoundary,
    this.snapshot = false,
  });

  final bool expanded;
  final Animation<double> opacity;
  final Widget child;
  final HeroAccordionContentTransition? transition;
  final GlobalKey? transitionBoundary;
  final bool snapshot;

  @override
  State<_AccordionContentPresentation> createState() =>
      _AccordionContentPresentationState();
}

class _AccordionContentPresentationState
    extends State<_AccordionContentPresentation> {
  Widget? _presentation;

  @override
  Widget build(BuildContext context) {
    final opacity = widget.opacity;
    final expanded = widget.expanded;
    if (!widget.snapshot) {
      const slot = _AccordionContentSlot();
      _presentation =
          widget.transition?.call(context, opacity, slot) ??
          FadeTransition(opacity: opacity, child: slot);
    }
    final visual = AnimatedBuilder(
      animation: opacity,
      builder: (_, child) =>
          expanded || opacity.value > 0 ? child! : const SizedBox.shrink(),
      child: ExcludeSemantics(
        excluding: !expanded,
        child: ExcludeFocus(
          excluding: !expanded,
          child: IgnorePointer(
            ignoring: !expanded,
            // Keep the outgoing transition alive. Only its content changes
            // to an image so a reopened panel can reuse the original keys.
            child: _AccordionContentSource(
              content: widget.child,
              child: _presentation!,
            ),
          ),
        ),
      ),
    );
    final boundary = widget.transitionBoundary;
    return boundary == null
        ? visual
        : _AccordionPaintBoundary(key: boundary, child: visual);
  }
}

class _AccordionContentSource extends InheritedWidget {
  const _AccordionContentSource({required this.content, required super.child});

  final Widget content;

  @override
  bool updateShouldNotify(_AccordionContentSource oldWidget) =>
      content != oldWidget.content;
}

class _AccordionContentSlot extends StatelessWidget {
  const _AccordionContentSlot();

  @override
  Widget build(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_AccordionContentSource>()!
      .content;
}

class _AccordionPaintBoundary extends RepaintBoundary {
  const _AccordionPaintBoundary({required super.key, required super.child});

  @override
  _RenderAccordionPaintBoundary createRenderObject(BuildContext context) =>
      _RenderAccordionPaintBoundary();
}

class _RenderAccordionPaintBoundary extends RenderHeroPaintBoundary {
  double? get paintedOpacity {
    final paintLayer = layer;
    final child = paintLayer is OffsetLayer ? paintLayer.firstChild : null;
    final alpha = child is OpacityLayer ? child.alpha : null;
    return alpha == null || alpha == 0 ? null : alpha / 255;
  }
}

class _AccordionExit {
  _AccordionExit(
    this.key,
    this.image,
    this.size,
    this.opacity, {
    this.transitionBoundary,
    double? capturedOpacity,
  }) : snapshotFade = capturedOpacity == null
           ? null
           : opacity.drive(CurveTween(curve: Interval(0, capturedOpacity)));

  final Key key;
  final ui.Image image;
  final Size size;
  final AnimationController opacity;
  final GlobalKey? transitionBoundary;
  final Animation<double>? snapshotFade;

  void dispose() {
    opacity.dispose();
    image.dispose();
  }
}
