part of 'menu.dart';

const _subMenuSpring = SpringDescription(mass: 3, stiffness: 950, damping: 100);

class _FloatingSubMenu extends StatefulWidget {
  const _FloatingSubMenu({
    required super.key,
    required this.trigger,
    required this.content,
    required this.triggerFocus,
    required this.onPresented,
    required this.constrainToViewport,
    required this.background,
  });

  final Widget trigger;
  final Widget? content;
  final FocusNode? triggerFocus;
  final VoidCallback onPresented;
  final bool constrainToViewport;
  final Widget? background;

  @override
  State<_FloatingSubMenu> createState() => _FloatingSubMenuState();
}

class _FloatingSubMenuState extends State<_FloatingSubMenu>
    with TickerProviderStateMixin {
  final _link = LayerLink();
  final _anchorKey = GlobalKey();
  final _portal = OverlayPortalController();
  late final _extent = AnimationController.unbounded(vsync: this)
    ..addStatusListener(_finishCollapse);
  late final _indicator = AnimationController.unbounded(vsync: this);
  late final _opacity = AnimationController(vsync: this);
  late final _backgroundOpacity = AnimationController(vsync: this);
  Size _slot = Size.zero;
  Rect? _viewportAnchor;
  bool _followingViewport = false;
  bool _contentExpanded = false;
  Widget? _presentedContent;

  bool get _expanded => widget.content != null;

  @override
  void initState() {
    super.initState();
    if (_expanded) _schedulePresentation();
  }

  @override
  void didUpdateWidget(_FloatingSubMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_expanded) _presentedContent = widget.content;
    if ((oldWidget.content != null) == _expanded) return;
    if (_expanded) {
      _schedulePresentation();
    } else if (_portal.isShowing) {
      _animateTo(false);
    }
  }

  void _schedulePresentation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_expanded) return;
      setState(_present);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _expanded && _portal.isShowing) widget.onPresented();
      });
    });
  }

  void _present() {
    if (!_portal.isShowing) {
      final size = _link.leaderSize;
      if (size == null || size.isEmpty) return;
      _slot = size;
      if (widget.constrainToViewport) {
        _viewportAnchor = HeroPopover.anchorRectOf(_anchorKey.currentContext);
        if (!_followingViewport) {
          _followingViewport = true;
          _followViewportAnchor();
        }
      }
    }
    // An already mounted branch needs to move in front of collapsing siblings.
    _portal.show();
    _presentedContent = widget.content;
    _animateTo(true);
  }

  void _followViewportAnchor() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_portal.isShowing) {
        _followingViewport = false;
        return;
      }
      final anchor = HeroPopover.anchorRectOf(_anchorKey.currentContext);
      if (anchor != null && anchor != _viewportAnchor) {
        setState(() => _viewportAnchor = anchor);
      }
      _followViewportAnchor();
    });
  }

  void _animateTo(bool expanded) {
    _contentExpanded = expanded;
    final target = expanded ? 1.0 : 0.0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (target == 1 || reduceMotion) {
      _backgroundOpacity.value = target;
    } else {
      _backgroundOpacity.animateTo(
        target,
        duration: const Duration(milliseconds: 200),
        curve: heroNativeEaseInOutQuad,
      );
    }
    if (reduceMotion) {
      _extent.value = target;
      _indicator.value = target;
      _opacity.value = target;
      _finishCollapse(_extent.status);
      return;
    }
    _extent.animateWith(
      HeroNativeSpringSimulation(
        _subMenuSpring,
        _extent.value,
        target,
        _extent.velocity,
      ).withFrameStepLimit(),
    );
    _indicator.animateWith(
      HeroNativeSpringSimulation(
        heroChevronSpring,
        _indicator.value,
        target,
        _indicator.velocity,
      ).withFrameStepLimit(),
    );
    _opacity.animateTo(
      target,
      duration: const Duration(milliseconds: 150),
      curve: heroNativeEaseInOutQuad,
    );
  }

  void _finishCollapse(AnimationStatus status) {
    if (_expanded || _extent.isAnimating || _extent.value != 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _expanded || !_portal.isShowing) return;
      final restore = widget.triggerFocus?.hasPrimaryFocus == true;
      setState(() {
        _portal.hide();
        _presentedContent = null;
      });
      if (restore) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_expanded) widget.triggerFocus?.requestFocus();
        });
      }
    });
  }

  @override
  void dispose() {
    _backgroundOpacity.dispose();
    _extent.dispose();
    _indicator.dispose();
    _opacity.dispose();
    super.dispose();
  }

  Widget get _trigger =>
      _SubMenuIndicatorMotion(progress: _indicator, child: widget.trigger);

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _portal,
    overlayChildBuilder: _buildOverlay,
    child: CompositedTransformTarget(
      key: _anchorKey,
      link: _link,
      // Only the trigger's height contributes to the parent menu's layout.
      child: _portal.isShowing ? SizedBox(height: _slot.height) : _trigger,
    ),
  );

  Widget _buildOverlay(BuildContext context) {
    const contentTopPadding = 12.0;
    final tokens = HeroTheme.of(context);
    final closing = !_expanded;
    final background = identical(widget.background, defaultHeroThemeBackground)
        ? FadeTransition(
            opacity: _backgroundOpacity,
            child: ColoredBox(
              color: tokens.overlay,
              child: resolveHeroThemeBackground(
                context,
                widget.background,
                fallbackColor: tokens.overlay,
              ),
            ),
          )
        : widget.background;
    final entries = SpringHeight(
      vsync: this,
      spring: _subMenuSpring,
      expanded: _contentExpanded,
      animate: !MediaQuery.disableAnimationsOf(context),
      animateOnMount: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
        child: _presentedContent ?? const SizedBox.shrink(),
      ),
    );
    final body = ExcludeSemantics(
      excluding: closing,
      child: ExcludeFocus(
        excluding: closing,
        child: IgnorePointer(
          ignoring: closing,
          child: FadeTransition(
            opacity: _opacity,
            child: widget.constrainToViewport
                ? SingleChildScrollView(primary: false, child: entries)
                : entries,
          ),
        ),
      ),
    );
    final overlay = AnimatedBuilder(
      animation: _extent,
      builder: (_, _) {
        final progress = _extent.value.clamp(0.0, 1.0);
        final outset = 16 * progress;
        final triggerTopPadding = contentTopPadding * progress;
        final double width = _link.leaderSize?.width ?? _slot.width;
        final clipped = ClipRect(
          // The native content sits below a fixed inset from the surface's
          // top while the trigger's own padding and the clip animate.
          child: Transform.translate(
            offset: Offset(0, contentTopPadding - triggerTopPadding),
            child: body,
          ),
        );
        final surface = _SubMenuHitRegion(
          hitHeight: closing ? triggerTopPadding + _slot.height : null,
          child: Semantics(
            role: SemanticsRole.menu,
            container: true,
            explicitChildNodes: true,
            child: HeroPopoverSurface(
              outlineColor: closing
                  ? null
                  : tokens.border.withValues(alpha: .2),
              showShadow: !closing,
              background: background,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      6 * progress,
                      triggerTopPadding,
                      6 * progress,
                      0,
                    ),
                    child: _trigger,
                  ),
                  if (widget.constrainToViewport)
                    Flexible(child: clipped)
                  else
                    clipped,
                ],
              ),
            ),
          ),
        );
        final anchor = _viewportAnchor;
        if (widget.constrainToViewport && anchor != null) {
          final media = MediaQueryData.fromView(View.of(context));
          return CustomSingleChildLayout(
            delegate: _SheetSubMenuLayout(
              anchor: anchor,
              outset: outset,
              topInset: media.padding.top + media.viewInsets.top,
              // The surface may paint behind the home indicator below the
              // last label: 8 points of row padding plus 12 for the surface.
              bottomInset: math.max(
                media.viewInsets.bottom,
                media.viewPadding.bottom - 20,
              ),
            ),
            child: surface,
          );
        }
        return Align(
          alignment: Alignment.topLeft,
          child: CompositedTransformFollower(
            link: _link,
            showWhenUnlinked: false,
            offset: Offset(-outset, -outset),
            child: SizedBox(width: width + 2 * outset, child: surface),
          ),
        );
      },
    );
    return Opacity(opacity: HeroPopoverOpacity.of(context), child: overlay);
  }
}

/// Keeps the moving trigger tappable while the old commands are paint-only.
class _SubMenuHitRegion extends SingleChildRenderObjectWidget {
  const _SubMenuHitRegion({required this.hitHeight, required super.child});

  final double? hitHeight;

  @override
  _RenderSubMenuHitRegion createRenderObject(BuildContext context) =>
      _RenderSubMenuHitRegion(hitHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSubMenuHitRegion renderObject,
  ) {
    renderObject.hitHeight = hitHeight;
  }
}

class _RenderSubMenuHitRegion extends RenderProxyBox {
  _RenderSubMenuHitRegion(this.hitHeight);

  double? hitHeight;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (hitHeight case final height? when position.dy >= height) return false;
    return super.hitTest(result, position: position);
  }
}

/// Keeps a branch on screen even when its trigger is near a sheet's bottom.
class _SheetSubMenuLayout extends SingleChildLayoutDelegate {
  const _SheetSubMenuLayout({
    required this.anchor,
    required this.outset,
    required this.topInset,
    required this.bottomInset,
  });

  final Rect anchor;
  final double outset;
  final double topInset, bottomInset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        minWidth: anchor.width + 2 * outset,
        maxWidth: anchor.width + 2 * outset,
        maxHeight: math.max(0, constraints.maxHeight - topInset - bottomInset),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    anchor.left - outset,
    (anchor.top - outset).clamp(
      topInset,
      math.max(topInset, size.height - bottomInset - childSize.height),
    ),
  );

  @override
  bool shouldRelayout(_SheetSubMenuLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      outset != oldDelegate.outset ||
      topInset != oldDelegate.topInset ||
      bottomInset != oldDelegate.bottomInset;
}

class _MenuPanelScale extends StatefulWidget {
  const _MenuPanelScale({
    required this.recessed,
    required this.animate,
    required this.child,
  });

  final bool recessed;
  final bool animate;
  final Widget child;

  @override
  State<_MenuPanelScale> createState() => _MenuPanelScaleState();
}

class _MenuPanelScaleState extends State<_MenuPanelScale>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 4,
    stiffness: 900,
    damping: 120,
  );

  double get _target => widget.recessed ? .98 : 1;

  late final _scale = AnimationController.unbounded(
    vsync: this,
    value: _target,
  );

  @override
  void didUpdateWidget(_MenuPanelScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate) {
      _scale.value = _target;
    } else if (widget.recessed != oldWidget.recessed) {
      _scale.animateWith(
        HeroNativeSpringSimulation(
          _spring,
          _scale.value,
          _target,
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

class _SubMenuChevron extends StatelessWidget {
  const _SubMenuChevron({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final motion = context
        .dependOnInheritedWidgetOfExactType<_SubMenuIndicatorMotion>()!
        .progress;
    return RotationTransition(
      turns: motion.drive(Tween(begin: rtl ? .25 : -.25, end: 0.0)),
      child: CustomPaint(
        size: const Size.square(16),
        painter: HeroChevronPainter(color),
      ),
    );
  }
}

class _SubMenuIndicatorMotion extends InheritedWidget {
  const _SubMenuIndicatorMotion({required this.progress, required super.child});

  final Animation<double> progress;

  @override
  bool updateShouldNotify(_SubMenuIndicatorMotion oldWidget) =>
      progress != oldWidget.progress;
}
