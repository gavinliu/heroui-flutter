part of 'button.dart';

/// A compact, ghost-style button for inline navigation actions.
///
/// The application owns the destination and performs navigation in [onPressed].
/// A null callback disables the button. Supply [semanticLabel] if [child] does
/// not already provide an accessible name.
class HeroLinkButton extends StatelessWidget {
  const HeroLinkButton({
    super.key,
    required this.child,
    this.onPressed,
    this.size = HeroSize.medium,
    this.focusNode,
    this.semanticLabel,
    this.animate = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final HeroSize size;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final bool animate;

  @override
  Widget build(BuildContext context) => HeroButton._link(
    onPressed: onPressed,
    size: size,
    focusNode: focusNode,
    semanticLabel: semanticLabel,
    animate: animate,
    child: child,
  );
}
