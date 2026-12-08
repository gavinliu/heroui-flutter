import 'package:flutter/widgets.dart';
import 'package:heroui/heroui.dart';

class HeroTypographyDemo extends StatelessWidget {
  const HeroTypographyDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeroTypography.heading('Page title'),
        SizedBox(height: 8),
        HeroTypography.heading('Section title', type: HeroTypographyType.h2),
        SizedBox(height: 8),
        HeroTypography.heading('Subsection', type: HeroTypographyType.h3),
        SizedBox(height: 8),
        HeroTypography.heading('Group title', type: HeroTypographyType.h4),
        SizedBox(height: 8),
        HeroTypography.heading('Label heading', type: HeroTypographyType.h5),
        SizedBox(height: 8),
        HeroTypography.heading('Small heading', type: HeroTypographyType.h6),
        SizedBox(height: 16),
        HeroTypography.paragraph(
          'Use body text for longer descriptions and reading at larger '
          'accessibility sizes.',
        ),
        SizedBox(height: 8),
        HeroTypography.paragraph(
          'Small body text works for captions and supporting details.',
          type: HeroTypographyType.bodySm,
        ),
        SizedBox(height: 8),
        HeroTypography.paragraph(
          'Extra-small body text for fine print.',
          type: HeroTypographyType.bodyXs,
          color: HeroTypographyColor.muted,
        ),
        SizedBox(height: 16),
        HeroTypography.code('flutter pub add heroui'),
        SizedBox(height: 8),
        HeroTypography.code('final greeting = "Hello, HeroUI!";'),
      ],
    );
  }
}
