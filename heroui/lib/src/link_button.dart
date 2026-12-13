part of 'button.dart';

/// A compact, ghost-style button for inline navigation actions.
///
/// The application owns the destination and performs navigation in [onPressed].
/// Supply [semanticLabel] if [child] does not already provide an accessible
/// name.
class HeroLinkButton extends StatelessWidget {
  const HeroLinkButton({
    super.key,
    required this.child,
    this.onPressed,
    this.onLongPress,
    this.onPressIn,
    this.onPressOut,
    this.enabled,
    this.size = HeroSize.medium,
    this.icon,
    this.focusNode,
    this.semanticLabel,
    this.animate = true,
    this.scaleAnimation,
    this.background = defaultHeroThemeBackground,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final VoidCallback? onPressIn, onPressOut;

  /// Defaults to true when any press callback is set.
  /// Set this to true to show feedback without running an action.
  final bool? enabled;

  final HeroSize size;

  /// Optional leading icon, spaced according to [size].
  final Widget? icon;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final bool animate;

  /// Configures the scale transition while the link is pressed.
  final HeroPressScaleAnimation? scaleAnimation;
  final Widget? background;

  static void _ignorePress() {}

  @override
  Widget build(BuildContext context) {
    final hasPressCallback =
        onPressed != null ||
        onLongPress != null ||
        onPressIn != null ||
        onPressOut != null;
    final interactive = enabled ?? hasPressCallback;
    final action = hasPressCallback ? onPressed : _ignorePress;
    return HeroButton._link(
      onPressed: interactive ? action : null,
      onLongPress: interactive ? onLongPress : null,
      onPressIn: interactive ? onPressIn : null,
      onPressOut: interactive ? onPressOut : null,
      size: size,
      icon: icon,
      focusNode: focusNode,
      semanticLabel: semanticLabel,
      animate: animate,
      scaleAnimation: scaleAnimation,
      background: background,
      child: child,
    );
  }
}
