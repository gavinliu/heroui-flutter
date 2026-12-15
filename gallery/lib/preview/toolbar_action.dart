part of '../main.dart';

enum _PreviewToolbarSlot { leading, trailing }

Widget _previewToolbarFlight({
  required _PreviewToolbarSlot slot,
  required bool enabled,
  required Widget child,
  _PreviewBackSwipeRoute? swipeRoute,
}) {
  if (!enabled) return child;
  Widget buildHero(Widget action, {bool retainOnSwipe = false}) => Hero(
    tag: slot,
    transitionOnUserGestures: true,
    // A cancelled swipe returns this toolbar to the original page.
    placeholderBuilder: retainOnSwipe
        ? (_, size, child) => SizedBox.fromSize(
            size: size,
            child: Offstage(child: TickerMode(enabled: false, child: child)),
          )
        : null,
    flightShuttleBuilder: (_, _, direction, from, to) {
      // The top page owns the back button until the pop finishes.
      final popping = direction == HeroFlightDirection.pop;
      final top = popping ? from : to;
      // Carry the destination's theme button into place so it retains its state.
      final owner = slot == _PreviewToolbarSlot.trailing ? to : top;
      final action = owner.widget as Hero;
      return InheritedTheme.captureAll(
        owner,
        GlassAccessibilityScope(
          reduceTransparency: GlassAccessibilityData.of(owner)
              .reduceTransparency,
          child: Material(type: MaterialType.transparency, child: action.child),
        ),
      );
    },
    child: action,
  );

  final navigator = swipeRoute?.navigator;
  if (swipeRoute == null || navigator == null) return buildHero(child);
  return ValueListenableBuilder<bool>(
    valueListenable: navigator.userGestureInProgressNotifier,
    child: child,
    builder: (_, swiping, action) =>
        buildHero(action!, retainOnSwipe: swiping && swipeRoute._ownsBackSwipe),
  );
}

class _PreviewThemeActionKey
    extends GlobalObjectKey<_PreviewToolbarActionState> {
  const _PreviewThemeActionKey(super.value);
}

class _PreviewToolbarAction extends StatefulWidget {
  const _PreviewToolbarAction({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.size,
    required this.onPressed,
    this.animateIcon = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Size size;
  final VoidCallback onPressed;
  final bool animateIcon;

  @override
  State<_PreviewToolbarAction> createState() => _PreviewToolbarActionState();
}

class _PreviewToolbarActionState extends State<_PreviewToolbarAction> {
  Widget _buildIcon(BuildContext context) {
    final icon = Icon(widget.icon, size: 20, color: widget.color);
    if (!widget.animateIcon || MediaQuery.disableAnimationsOf(context)) {
      return icon;
    }
    return _ThemeIconSwitcher(icon);
  }

  @override
  Widget build(BuildContext context) => Tooltip(
    message: widget.label,
    triggerMode: TooltipTriggerMode.manual,
    excludeFromSemantics: true,
    child: GlassButton.custom(
      label: widget.label,
      width: widget.size.width,
      height: widget.size.height,
      useOwnLayer: true,
      // Match GlassAppBar's quality hint outside the package's scaffold.
      quality: GlassQuality.premium,
      stretch: .15,
      persistPressOnDrag: false,
      onTap: widget.onPressed,
      child: _buildIcon(context),
    ),
  );
}

// Only animate a change of theme, never the initial glyph.
class _ThemeIconSwitcher extends StatefulWidget {
  const _ThemeIconSwitcher(this.icon);

  final Icon icon;

  @override
  State<_ThemeIconSwitcher> createState() => _ThemeIconSwitcherState();
}

class _ThemeIconSwitcherState extends State<_ThemeIconSwitcher> {
  bool _animateChange = false;

  @override
  void didUpdateWidget(_ThemeIconSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    _animateChange = oldWidget.icon.icon != widget.icon.icon;
  }

  @override
  Widget build(BuildContext context) {
    const duration = Duration(milliseconds: 300);
    return AnimatedSwitcher(
      duration: Duration.zero,
      reverseDuration: duration,
      switchOutCurve: heroNativeEaseInOutQuad,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(widget.icon.icon),
        tween: Tween(begin: _animateChange ? 0.0 : 1.0, end: 1),
        duration: duration,
        curve: heroNativeEaseInOutQuad,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: widget.icon,
      ),
    );
  }
}

Future<T?> _showPreviewToolbarMenu<T>(
  BuildContext context,
  List<PopupMenuEntry<T>> items, {
  T? initialValue,
}) {
  final anchor = context.findRenderObject()! as RenderBox;
  final overlay =
      Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
  final rect =
      anchor.localToGlobal(Offset.zero, ancestor: overlay) & anchor.size;
  return showMenu<T>(
    context: context,
    position: RelativeRect.fromRect(
      Rect.fromLTWH(rect.left, rect.bottom, rect.width, 0),
      Offset.zero & overlay.size,
    ),
    items: items,
    initialValue: initialValue,
    popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
  );
}
