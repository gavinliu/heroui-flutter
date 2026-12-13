part of 'toast.dart';

const _toastCoverExtension = 2.0;

class _ToastStack extends StatefulWidget {
  const _ToastStack({
    required this.entries,
    required this.fadingEntry,
    required this.revision,
    required this.maxVisible,
    required this.placementOf,
    required this.layoutLane,
    required this.reduceMotion,
    required this.buildCard,
  });

  final List<_ToastEntry> entries;
  final _ToastEntry? fadingEntry;
  final int revision;
  final int maxVisible;
  final HeroToastPlacement Function(_ToastEntry) placementOf;
  final Widget Function(HeroToastPlacement, Widget) layoutLane;
  final bool reduceMotion;
  final Widget Function(_ToastEntry, ValueChanged<bool>) buildCard;

  @override
  State<_ToastStack> createState() => _ToastStackState();
}

class _ToastStackState extends State<_ToastStack> {
  final _departing =
      <
        _ToastEntry,
        ({int depth, double? height, HeroToastStackMotion motion})
      >{};
  final _heights = <_ToastEntry, double>{};
  int? _draggingId;
  double? _lastFrontHeight;

  _ToastEntry? get _front => widget.entries.lastOrNull;

  @override
  void didUpdateWidget(_ToastStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.entries;
    final oldFront = previous.lastOrNull;
    final front = _front;
    final oldHeight = _heights[oldFront] ?? _lastFrontHeight;
    if (widget.reduceMotion ||
        front?.stackMotion.enabled == false ||
        front?.swipeable == false ||
        widget.revision != oldWidget.revision ||
        !identical(oldFront, front) ||
        previous.length != widget.entries.length ||
        !identical(oldWidget.fadingEntry, widget.fadingEntry)) {
      _draggingId = null;
    }
    if (widget.reduceMotion) {
      _departing.clear();
    } else {
      for (final (index, entry) in previous.indexed) {
        final motion = entry.stackMotion;
        final exit = motion._exiting(widget.placementOf(entry));
        if (widget.entries.contains(entry) ||
            entry.timingEnabled ||
            !motion.enabled ||
            (exit != null && exit.duration <= Duration.zero)) {
          continue;
        }
        final depth = previous.length - 1 - index;
        _departing[entry] = (
          depth: depth,
          height: depth == 0 ? null : oldHeight,
          motion: motion,
        );
      }
    }
    _heights.removeWhere((entry, _) => !_isMountedInStack(entry));
  }

  bool _isMountedInStack(_ToastEntry entry) =>
      identical(widget.fadingEntry, entry) || widget.entries.contains(entry);

  void _recordHeight(_ToastEntry entry, double height) {
    if (!_isMountedInStack(entry) || _heights[entry] == height) return;
    _heights[entry] = height;
    if (identical(_front, entry)) {
      setState(() => _lastFrontHeight = height);
    }
  }

  void _changeDrag(_ToastEntry entry, bool dragging) {
    if (!identical(_front, entry)) return;
    final id = dragging ? entry.id : null;
    if (_draggingId != id) setState(() => _draggingId = id);
  }

  @override
  Widget build(BuildContext context) {
    final front = _front;
    final fading = widget.fadingEntry;
    final entries = widget.entries;
    final depthByEntry = {
      for (final (index, entry) in entries.indexed)
        entry: entries.length - 1 - index,
      // Keep only the entry directly beyond the visible stack alive. This
      // lets it fade in either direction while its timeout continues to run.
      ?fading: math.max(1, entries.length),
      for (final item in _departing.entries) item.key: item.value.depth,
    };
    final ordered = depthByEntry.keys.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    final frontEdge = ordered.isEmpty
        ? HeroToastPlacement.top
        : widget.placementOf(front ?? ordered.last);
    final backEdge = frontEdge == HeroToastPlacement.top
        ? HeroToastPlacement.bottom
        : HeroToastPlacement.top;
    return Stack(
      children: [
        for (final placement in [backEdge, frontEdge])
          Positioned.fill(
            key: ValueKey((_ToastStack, placement)),
            child: widget.layoutLane(
              placement,
              _buildLane(placement, ordered, depthByEntry),
            ),
          ),
      ],
    );
  }

  Widget _buildLane(
    HeroToastPlacement placement,
    List<_ToastEntry> ordered,
    Map<_ToastEntry, int> depthByEntry,
  ) {
    final entries = ordered
        .where((entry) => widget.placementOf(entry) == placement)
        .toList();
    if (entries.isEmpty) return const SizedBox.shrink();
    final layoutEntry =
        entries.where((entry) => widget.entries.contains(entry)).lastOrNull ??
        entries.last;
    final front = _front;
    final top = placement == HeroToastPlacement.top;
    final direction = top ? -1.0 : 1.0;
    final maximumOffset = entries
        .map(
          (entry) =>
              -direction *
              (_departing[entry]?.motion ?? entry.stackMotion)._translation(
                depthByEntry[entry]!,
                direction,
              ),
        )
        .reduce(math.max);
    final frontHeight = _heights[front] ?? _lastFrontHeight;
    return Stack(
      alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        for (final entry in entries)
          Positioned(
            key: ValueKey(entry.id),
            left: identical(entry, layoutEntry) ? null : 0,
            right: identical(entry, layoutEntry) ? null : 0,
            top: identical(entry, layoutEntry) || !top ? null : 0,
            bottom: identical(entry, layoutEntry) || top ? null : 0,
            child: _ToastStackLayer(
              entry: entry,
              motion: _departing[entry]?.motion ?? entry.stackMotion,
              placement: placement,
              depth: depthByEntry[entry]!,
              maxVisible: widget.maxVisible,
              stackInset: identical(entry, layoutEntry) && maximumOffset > 0
                  ? maximumOffset + _toastCoverExtension
                  : 0,
              stackHeight: _departing.containsKey(entry)
                  ? _departing[entry]!.height
                  : identical(front, entry)
                  ? null
                  : frontHeight,
              departing: _departing.containsKey(entry),
              fading: identical(widget.fadingEntry, entry),
              reveal: _draggingId != null,
              reduceMotion:
                  widget.reduceMotion ||
                  !(_departing[entry]?.motion ?? entry.stackMotion).enabled,
              onHeight: (height) => _recordHeight(entry, height),
              onDeparted: () => setState(() => _departing.remove(entry)),
              child: widget.buildCard(
                entry,
                (dragging) => _changeDrag(entry, dragging),
              ),
            ),
          ),
      ],
    );
  }
}

class _ToastStackLayer extends StatefulWidget {
  const _ToastStackLayer({
    required this.entry,
    required this.motion,
    required this.placement,
    required this.depth,
    required this.maxVisible,
    required this.stackInset,
    required this.stackHeight,
    required this.departing,
    required this.fading,
    required this.reveal,
    required this.reduceMotion,
    required this.onHeight,
    required this.onDeparted,
    required this.child,
  });

  final _ToastEntry entry;
  final HeroToastStackMotion motion;
  final HeroToastPlacement placement;
  final int depth, maxVisible;
  final double stackInset;
  final double? stackHeight;
  final bool departing, fading, reveal, reduceMotion;
  final ValueChanged<double> onHeight;
  final VoidCallback onDeparted;
  final Widget child;

  bool get behind => depth > 0;
  bool get covered => behind && !reveal;
  double get edgeDirection => placement == HeroToastPlacement.top ? -1 : 1;

  double get translation => motion._translation(depth, edgeDirection);
  double get scale => motion.scale._at(depth);
  double get opacity =>
      motion.opacity._at(depth - maxVisible + 1).clamp(0, 1).toDouble();

  @override
  State<_ToastStackLayer> createState() => _ToastStackLayerState();
}

typedef _ToastPose = ({Offset offset, double scale, double opacity});

_ToastPose _interpolateToastPose(_ToastPose from, _ToastPose to, double t) => (
  offset: Offset.lerp(from.offset, to.offset, t)!,
  scale: from.scale + (to.scale - from.scale) * t,
  opacity: from.opacity + (to.opacity - from.opacity) * t,
);

class _ToastStackLayerState extends State<_ToastStackLayer>
    with TickerProviderStateMixin {
  static const _arrivalSpring = SpringDescription(
    mass: 3,
    stiffness: 900,
    damping: 120,
  );
  static const _restingPose = (offset: Offset.zero, scale: 1.0, opacity: 1.0);
  static const _coverTiming = Duration(milliseconds: 150);

  late final AnimationController _presence;
  late final AnimationController _cover;
  late final AnimationController _visibility;
  late final _translation = AnimationController.unbounded(
    vsync: this,
    value: widget.translation,
  );
  late final _scale = AnimationController.unbounded(
    vsync: this,
    value: widget.scale,
  );
  late final _edgeCover = AnimationController(
    vsync: this,
    value: widget.behind ? 1 : 0,
  );
  late final _layerMotion = Listenable.merge([
    _presence,
    _visibility,
    _translation,
    _scale,
  ]);
  late final _coverMotion = Listenable.merge([_cover, _visibility, _edgeCover]);
  late _ToastPose _departureOrigin;

  HeroToastTransition get _exit =>
      widget.motion._exiting(widget.placement) ??
      HeroToastTransition(
        duration: const Duration(milliseconds: 150),
        curve: const Cubic(.4, 0, 1, 1),
        offset: Offset(0, 100 * widget.edgeDirection),
        scale: .97,
        opacity: .5,
      );

  _ToastPose get _arrivalPose {
    final enter = widget.motion._entering(widget.placement);
    return _interpolateToastPose(
      (
        offset: enter?.offset ?? Offset(0, 100 * widget.edgeDirection),
        scale: enter?.scale ?? 1,
        opacity: enter?.opacity ?? 1,
      ),
      _restingPose,
      _presence.value,
    );
  }

  _ToastPose get _pose {
    if (!widget.departing) return _arrivalPose;
    final exit = _exit;
    return _interpolateToastPose(_departureOrigin, (
      offset: exit.offset,
      scale: exit.scale,
      opacity: exit.opacity,
    ), _presence.value);
  }

  @override
  void initState() {
    super.initState();
    // Every newly mounted visible card enters. Mounted cards only change depth.
    final enter = widget.motion._entering(widget.placement);
    final enters =
        !widget.fading &&
        !widget.departing &&
        !widget.reduceMotion &&
        (enter == null || enter.duration > Duration.zero);
    _presence = AnimationController(vsync: this, value: enters ? 0 : 1)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && widget.departing) {
          widget.onDeparted();
        }
      });
    _cover = AnimationController(vsync: this, value: widget.covered ? 1 : 0);
    _visibility = AnimationController(vsync: this, value: widget.opacity);
    if (widget.departing) {
      _startDeparture();
    } else if (enters && enter == null) {
      _presence.animateWith(
        HeroNativeSpringSimulation(
          _arrivalSpring,
          0,
          1,
          0,
        ).withFrameStepLimit(),
      );
    } else if (enters) {
      _presence.animateTo(1, duration: enter!.duration, curve: enter.curve);
    }
  }

  void _startDeparture() {
    final exit = _exit;
    // The stock keyframe starts at the settled pose, even during entry.
    _departureOrigin = exit.startFromCurrent ? _arrivalPose : _restingPose;
    _presence.value = 0;
    _presence.animateTo(1, duration: exit.duration, curve: exit.curve);
  }

  void _updateDepthValue(
    AnimationController controller,
    double previous,
    double target,
    HeroToastStackValue settings,
  ) {
    if (previous != target) settings._animateTo(controller, target);
  }

  @override
  void didUpdateWidget(_ToastStackLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _presence.value = 1;
      _visibility.value = widget.opacity;
      _cover.value = widget.covered ? 1 : 0;
      _translation.value = widget.translation;
      _scale.value = widget.scale;
      _edgeCover.value = widget.behind ? 1 : 0;
      return;
    }
    if (widget.departing && !oldWidget.departing) _startDeparture();
    _updateDepthValue(
      _visibility,
      oldWidget.opacity,
      widget.opacity,
      widget.motion.opacity,
    );
    _updateDepthValue(
      _translation,
      oldWidget.translation,
      widget.translation,
      widget.motion.offset,
    );
    _updateDepthValue(
      _scale,
      oldWidget.scale,
      widget.scale,
      widget.motion.scale,
    );
    if (widget.covered != oldWidget.covered) {
      _cover.animateTo(
        widget.covered ? 1 : 0,
        duration: _coverTiming,
        curve: heroNativeEaseInOutQuad,
      );
    }
    if (widget.behind != oldWidget.behind) {
      _edgeCover.animateTo(
        widget.behind ? 1 : 0,
        duration: _coverTiming,
        curve: heroNativeEaseInOutQuad,
      );
    }
  }

  @override
  void dispose() {
    _presence.dispose();
    _cover.dispose();
    _visibility.dispose();
    _translation.dispose();
    _scale.dispose();
    _edgeCover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.entry.theme;
    final dark = theme.brightnessOf(context) == Brightness.dark;
    final tokens = dark ? theme.dark : theme.light;
    final radius = Radius.circular(tokens.surfaceRadius);
    final corners = BorderRadius.all(radius);
    final surface = theme.coverColor(tokens);
    final insetShadow = dark && widget.entry.contentBuilder == null
        ? HeroOverlayInsetShadowPainter(
            RoundedRectangleBorder(borderRadius: corners),
          )
        : null;
    final inactive = widget.behind || widget.departing || widget.fading;
    final top = widget.edgeDirection < 0;
    final card = AnimatedBuilder(
      animation: _coverMotion,
      child: _ToastMeasure(onHeight: widget.onHeight, child: widget.child),
      builder: (_, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: corners,
          boxShadow: widget.behind && !dark ? heroOverlayShadows : null,
        ),
        child: _ToastAnimatedSize(
          vsync: this,
          animate: !widget.reduceMotion,
          pinned: widget.stackHeight != null,
          appearance: (
            radius: radius,
            surface: surface,
            fillsSurface: widget.entry.contentBuilder == null,
            behind: widget.behind,
            cover: _cover.value,
            edgeCover: _edgeCover.value,
            insetShadow: insetShadow,
          ),
          child: SizedBox(
            width: double.infinity,
            height: widget.stackHeight,
            child: OverflowBox(
              alignment: Alignment.topCenter,
              fit: OverflowBoxFit.deferToChild,
              minHeight: 0,
              maxHeight: double.infinity,
              child: Offstage(
                offstage:
                    widget.behind &&
                    (_cover.value == 1 ||
                        (widget.fading && _visibility.value == 0)),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _layerMotion,
      builder: (_, child) {
        final pose = _pose;
        return Transform.translate(
          offset: pose.offset + Offset(0, _translation.value * pose.scale),
          child: Transform.scale(
            origin: Offset(0, widget.edgeDirection * widget.stackInset / 2),
            scale: _scale.value * pose.scale,
            child: Opacity(
              opacity: (_visibility.value * pose.opacity)
                  .clamp(0, 1)
                  .toDouble(),
              child: child,
            ),
          ),
        );
      },
      child: Padding(
        // The Stack needs room to hit test the translated cards behind this one.
        padding: EdgeInsets.only(
          top: top ? 0 : widget.stackInset,
          bottom: top ? widget.stackInset : 0,
        ),
        child: IgnorePointer(
          ignoring: widget.departing || widget.fading,
          child: AbsorbPointer(
            absorbing: widget.behind,
            child: ExcludeFocus(
              excluding: inactive,
              child: ExcludeSemantics(excluding: inactive, child: card),
            ),
          ),
        ),
      ),
    );
  }
}

typedef _ToastSurfaceAppearance = ({
  Radius radius,
  Color surface,
  bool fillsSurface,
  bool behind,
  double cover,
  double edgeCover,
  HeroOverlayInsetShadowPainter? insetShadow,
});

/// Clips the card as its size changes and paints the covers over that shape.
class _ToastAnimatedSize extends SingleChildRenderObjectWidget {
  const _ToastAnimatedSize({
    required this.vsync,
    required this.animate,
    required this.pinned,
    required this.appearance,
    super.child,
  });

  final TickerProvider vsync;
  final bool animate, pinned;
  final _ToastSurfaceAppearance appearance;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderToastSize(
    vsync: vsync,
    animate: animate,
    pinned: pinned,
    appearance: appearance,
  );

  @override
  void updateRenderObject(BuildContext context, _RenderToastSize renderObject) {
    renderObject
      ..animate = animate
      ..pinned = pinned
      ..appearance = appearance;
  }
}

class _RenderToastSize extends RenderAligningShiftedBox {
  _RenderToastSize({
    required TickerProvider vsync,
    required bool animate,
    required bool pinned,
    required _ToastSurfaceAppearance appearance,
  }) : _appearance = appearance,
       _animate = animate,
       _pinned = pinned,
       super(alignment: Alignment.topCenter, textDirection: null) {
    _height = AnimationController.unbounded(vsync: vsync)
      ..addListener(() {
        if (_height.value != _laidOutHeight) markNeedsLayout();
      });
  }

  static const _spring = SpringDescription(
    mass: 3,
    stiffness: 1200,
    damping: 100,
  );

  _ToastSurfaceAppearance _appearance;
  final _clipLayer = LayerHandle<ClipRRectLayer>();
  late final AnimationController _height;
  bool _animate, _pinned;
  bool _wasPinned = false;
  double? _targetHeight;
  double _laidOutHeight = 0;
  double _laidOutWidth = 0;

  bool get _usesAnimatedHeight =>
      _animate && (_pinned || _wasPinned || _height.isAnimating);

  set animate(bool value) {
    if (value == _animate) return;
    _animate = value;
    markNeedsLayout();
  }

  set pinned(bool value) {
    if (value == _pinned) return;
    _pinned = value;
    markNeedsLayout();
  }

  set appearance(_ToastSurfaceAppearance appearance) {
    if (_appearance == appearance) return;
    _appearance = appearance;
    markNeedsPaint();
  }

  void _animateHeightTo(double target) {
    _targetHeight = target;
    _height.animateWith(
      HeroNativeSpringSimulation(
        _spring,
        _height.value,
        target,
        _height.velocity,
      ).withFrameStepLimit(),
    );
  }

  @override
  void performLayout() {
    child?.layout(constraints, parentUsesSize: true);
    final target = child?.size ?? constraints.smallest;
    // A promoted card springs back to its own height before returning to
    // natural layout. An already-free front card follows its content directly.
    if (_targetHeight == null ||
        constraints.hasTightHeight ||
        !_usesAnimatedHeight) {
      _laidOutHeight = _targetHeight = target.height;
      if (_height.value != target.height || _height.isAnimating) {
        _height.value = target.height;
      }
    } else if (target.height != _targetHeight) {
      _animateHeightTo(target.height);
    }
    _wasPinned = _pinned;
    _laidOutHeight = _height.value;
    _laidOutWidth = target.width;
    size = constraints.constrain(Size(_laidOutWidth, _laidOutHeight));
    if (child != null) alignChild();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    if (_targetHeight != null &&
        !constraints.hasTightHeight &&
        _usesAnimatedHeight) {
      return constraints.constrain(Size(_laidOutWidth, _height.value));
    }
    return child?.getDryLayout(constraints) ?? constraints.smallest;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (_targetHeight case final target?
        when _animate && _height.value != target) {
      _animateHeightTo(target);
    }
  }

  @override
  void detach() {
    _height.stop();
    super.detach();
  }

  @override
  Rect get paintBounds => _appearance.cover > 0 || _appearance.edgeCover > 0
      ? Rect.fromLTWH(0, 0, size.width, size.height + _toastCoverExtension)
      : super.paintBounds;

  @override
  void paint(PaintingContext context, Offset offset) {
    final content = child?.size;
    final overflow =
        content != null &&
        (content.height > size.height || content.width > size.width);
    final appearance = _appearance;
    final extensionTop =
        appearance.fillsSurface &&
            content != null &&
            content.height < size.height
        ? content.height
        : null;
    if (!overflow &&
        extensionTop == null &&
        !appearance.behind &&
        appearance.cover == 0 &&
        appearance.edgeCover == 0) {
      _clipLayer.layer = null;
      _paintSurface(context, offset);
      return;
    }

    final bounds = Offset.zero & size;
    _clipLayer.layer = context.pushClipRRect(
      needsCompositing,
      offset,
      bounds,
      RRect.fromRectAndRadius(bounds, appearance.radius),
      (context, offset) =>
          _paintSurface(context, offset, extensionTop: extensionTop),
      oldLayer: _clipLayer.layer,
    );
    _paintCovers(context.canvas, offset & size);
  }

  void _paintSurface(
    PaintingContext context,
    Offset offset, {
    double? extensionTop,
  }) {
    final appearance = _appearance;
    final bounds = offset & size;
    if (appearance.behind) {
      context.canvas.drawRect(bounds, Paint()..color = appearance.surface);
    }
    super.paint(context, offset);
    if (extensionTop != null) {
      // The shrunken child still casts a shadow at its natural bottom.
      // Paint the remaining surface over that shadow inside the moving clip.
      context.canvas.drawRect(
        Rect.fromLTRB(
          bounds.left,
          bounds.top + extensionTop,
          bounds.right,
          bounds.bottom,
        ),
        Paint()..color = appearance.surface,
      );
    }
    if (appearance.insetShadow case final inset? when appearance.cover < 1) {
      final canvas = context.canvas;
      canvas
        ..save()
        ..translate(offset.dx, offset.dy);
      inset.paint(canvas, size);
      canvas.restore();
    }
  }

  void _paintCovers(Canvas canvas, Rect bounds) {
    final appearance = _appearance;
    final bottom = bounds.bottom + _toastCoverExtension;
    if (appearance.cover > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(bounds.left, bounds.top, bounds.right, bottom),
          appearance.radius,
        ),
        Paint()..color = appearance.surface.withValues(alpha: appearance.cover),
      );
    }
    if (appearance.edgeCover > 0) {
      final top = math.max(bounds.top, bounds.bottom - appearance.radius.y);
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          bounds.left,
          top,
          bounds.right,
          bottom,
          bottomLeft: appearance.radius,
          bottomRight: appearance.radius,
        ),
        Paint()
          ..color = appearance.surface.withValues(alpha: appearance.edgeCover),
      );
    }
  }

  @override
  void dispose() {
    _clipLayer.layer = null;
    _height.dispose();
    super.dispose();
  }
}

class _ToastMeasure extends SingleChildRenderObjectWidget {
  const _ToastMeasure({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _ToastMeasureBox(onHeight);

  @override
  void updateRenderObject(BuildContext context, _ToastMeasureBox renderObject) {
    renderObject.onHeight = onHeight;
  }
}

class _ToastMeasureBox extends RenderProxyBox {
  _ToastMeasureBox(this.onHeight);

  ValueChanged<double> onHeight;
  double? _lastHeight;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _lastHeight) return;
    _lastHeight = height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached && _lastHeight == height) onHeight(height);
    });
  }
}
