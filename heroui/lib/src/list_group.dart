import 'package:flutter/material.dart';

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
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// A single full-width action or non-interactive row.
///
/// Leading and trailing widgets are part of the row, not separate actions.
/// Titles and descriptions can wrap rather than forcing a fixed row height.
class HeroListGroupItem extends StatelessWidget {
  const HeroListGroupItem({
    super.key,
    required this.title,
    this.description,
    this.leading,
    this.trailing,
    this.onPressed,
    this.isDisabled = false,
    this.focusNode,
    this.semanticLabel,
  });

  final Widget title;
  final Widget? description;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onPressed;
  final bool isDisabled;
  final FocusNode? focusNode;

  /// Replaces the row's spoken name. By default the visible text is announced.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    const padding = EdgeInsets.all(16);
    final content = Opacity(
      opacity: isDisabled ? .55 : 1,
      child: IconTheme.merge(
        data: IconThemeData(color: tokens.foreground),
        child: Row(
          children: [
            if (leading case final leading?) ...[
              leading,
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DefaultTextStyle.merge(
                    style: TextStyle(
                      color: tokens.foreground,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                    ),
                    child: title,
                  ),
                  if (description case final description?)
                    DefaultTextStyle.merge(
                      style: TextStyle(
                        color: tokens.muted,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                      ),
                      child: description,
                    ),
                ],
              ),
            ),
            if (trailing case final trailing?) ...[
              const SizedBox(width: 12),
              trailing,
            ],
          ],
        ),
      ),
    );

    if (onPressed == null && !isDisabled) {
      return Padding(
        padding: padding,
        child: semanticLabel == null
            ? content
            : Semantics(
                label: semanticLabel,
                excludeSemantics: true,
                child: content,
              ),
      );
    }

    return HeroPressableFeedback(
      onPressed: isDisabled ? null : onPressed,
      focusNode: focusNode,
      semanticLabel: semanticLabel,
      feedback: HeroFeedback.none,
      style: ButtonStyle(
        padding: const WidgetStatePropertyAll(padding),
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.surfaceRadius),
          ),
        ),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return tokens.foreground.withValues(alpha: .12);
          }
          if (states.contains(WidgetState.hovered)) {
            return tokens.foreground.withValues(alpha: .08);
          }
          return Colors.transparent;
        }),
      ),
      child: content,
    );
  }
}

/// The optional trailing affordance used by the Native ListGroup.
class HeroListGroupChevron extends StatelessWidget {
  const HeroListGroupChevron({super.key, this.size = 16, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Icon(
    Directionality.of(context) == TextDirection.ltr
        ? Icons.chevron_right
        : Icons.chevron_left,
    size: size,
    color: color ?? HeroTheme.of(context).muted,
  );
}
