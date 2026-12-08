import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Thickness presets for [HeroSeparator]: one device pixel or six logical pixels.
enum HeroSeparatorVariant { thin, thick }

/// A decorative line that separates adjacent sections.
///
/// The line fills the available width when horizontal and the available
/// height when vertical. Give it a bounded length with the parent layout,
/// for example a [SizedBox] with a height around a vertical separator in a row.
/// When the length is unbounded, the line does not paint.
class HeroSeparator extends StatelessWidget {
  const HeroSeparator({
    super.key,
    this.orientation = Axis.horizontal,
    this.variant = HeroSeparatorVariant.thin,
    this.thickness,
  }) : assert(
         thickness == null || (thickness >= 0 && thickness < double.infinity),
       );

  final Axis orientation;
  final HeroSeparatorVariant variant;

  /// Overrides the variant's thickness, in logical pixels.
  final double? thickness;

  @override
  Widget build(BuildContext context) {
    final size =
        thickness ??
        switch (variant) {
          HeroSeparatorVariant.thin =>
            1 / MediaQuery.devicePixelRatioOf(context),
          HeroSeparatorVariant.thick => 6.0,
        };
    final horizontal = orientation == Axis.horizontal;
    return Align(
      widthFactor: 1,
      heightFactor: 1,
      child: LimitedBox(
        maxWidth: horizontal ? 0 : double.infinity,
        maxHeight: horizontal ? double.infinity : 0,
        child: SizedBox(
          width: horizontal ? double.infinity : size,
          height: horizontal ? size : double.infinity,
          child: IgnorePointer(
            child: ColoredBox(color: HeroTheme.of(context).separator),
          ),
        ),
      ),
    );
  }
}
