import 'package:flutter/material.dart';

import 'chevron_mark.dart';
import 'pressable_feedback.dart';
import 'surface.dart';
import 'theme.dart';

/// Related rows on a shared [HeroSurface].
///
/// Give the group a bounded width. Insert a HeroSeparator between items where
/// a visual divider is wanted.
class HeroListGroup extends StatelessWidget {
  const HeroListGroup({
    super.key,
    required this.children,
    this.variant = HeroSurfaceVariant.defaultSurface,
  });

  final List<Widget> children;
  final HeroSurfaceVariant variant;

  @override
  Widget build(BuildContext context) => HeroSurface(
    padding: EdgeInsets.zero,
    variant: variant,
    clipBehavior: Clip.antiAlias,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// A single full-width action or non-interactive row.
///
/// Leading and trailing widgets may provide independent actions.
/// Titles and descriptions can wrap rather than forcing a fixed row height.
class HeroListGroupItem extends StatelessWidget {
  const HeroListGroupItem({
    super.key,
    required this.title,
    this.description,
    this.leading,
    this.trailing,
    this.onPressed,
    this.onLongPress,
    this.onPressIn,
    this.onPressOut,
    this.isDisabled = false,
    this.focusNode,
    this.semanticLabel,
    this.feedback = HeroFeedback.none,
    this.animate = true,
  });

  final Widget title;
  final Widget? description;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;

  /// Pointer feedback for the row, including leave and re-entry.
  final VoidCallback? onPressIn, onPressOut;
  final bool isDisabled;
  final FocusNode? focusNode;
  final HeroFeedback feedback;

  /// Runs the selected feedback separately from the row's actions.
  final bool animate;

  /// Replaces the row's spoken name. By default the visible text is announced.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    const padding = EdgeInsets.all(16);
    final mainContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DefaultTextStyle.merge(
          style: TextStyle(
            color: tokens.foreground,
            fontSize: 16,
            fontWeight: Theme.of(context).platform == TargetPlatform.android
                ? FontWeight.w400
                : FontWeight.w500,
            height: 1.5,
            letterSpacing: 0,
          ),
          child: title,
        ),
        if (description case final description?)
          DefaultTextStyle.merge(
            style: TextStyle(
              color: tokens.muted,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 20 / 14,
              letterSpacing: 0,
            ),
            child: description,
          ),
      ],
    );
    final content = IconTheme.merge(
      data: IconThemeData(color: tokens.foreground),
      child: Row(
        children: [
          if (leading case final leading?) ...[
            leading,
            const SizedBox(width: 12),
          ],
          Expanded(
            child: semanticLabel == null
                ? mainContent
                : Semantics(
                    label: semanticLabel,
                    excludeSemantics: true,
                    child: mainContent,
                  ),
          ),
          if (trailing case final trailing?) ...[
            const SizedBox(width: 12),
            trailing,
          ],
        ],
      ),
    );

    if (onPressed == null &&
        onLongPress == null &&
        onPressIn == null &&
        onPressOut == null &&
        !isDisabled) {
      return Padding(padding: padding, child: content);
    }

    final ripple = feedback == HeroFeedback.ripple;
    return HeroPressableFeedback(
      onPressed: isDisabled ? null : onPressed,
      onLongPress: isDisabled ? null : onLongPress,
      onPressIn: isDisabled ? null : onPressIn,
      onPressOut: isDisabled ? null : onPressOut,
      focusNode: focusNode,
      feedback: feedback,
      animate: animate,
      foregroundFeedback: ripple,
      scaleContentOnly: ripple,
      style: ButtonStyle(
        padding: WidgetStatePropertyAll(ripple ? EdgeInsets.zero : padding),
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: WidgetStatePropertyAll(
          ripple
              ? const RoundedRectangleBorder()
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.surfaceRadius),
                ),
        ),
      ),
      child: ripple ? Padding(padding: padding, child: content) : content,
    );
  }
}

/// The optional trailing affordance used by the Native ListGroup.
class HeroListGroupChevron extends StatelessWidget {
  const HeroListGroupChevron({super.key, this.size = 16, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => RotatedBox(
    quarterTurns: Directionality.of(context) == TextDirection.ltr ? 3 : 1,
    child: CustomPaint(
      size: Size.square(size),
      painter: HeroChevronPainter(color ?? HeroTheme.of(context).muted),
    ),
  );
}
