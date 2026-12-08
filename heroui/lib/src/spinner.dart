import 'package:flutter/material.dart';

import 'size.dart';
import 'theme.dart';

class HeroSpinner extends StatelessWidget {
  const HeroSpinner({
    super.key,
    this.size = HeroSize.medium,
    this.color,
    this.semanticLabel = 'Loading',
  });
  final HeroSize size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final d = switch (size) {
      HeroSize.small => 16.0,
      HeroSize.medium => 24.0,
      HeroSize.large => 32.0,
    };
    return SizedBox.square(
      dimension: d,
      child: CircularProgressIndicator(
        strokeWidth: d / 8,
        color: color ?? HeroTheme.of(context).accent,
        semanticsLabel: semanticLabel,
      ),
    );
  }
}
