import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/theme.dart';
import 'package:heroui/src/typography.dart';

void main() {
  testWidgets('presets match the Native text hierarchy', (tester) async {
    const samples = [
      (HeroTypographyType.h1, 36.0, 40.0, FontWeight.w600),
      (HeroTypographyType.h2, 30.0, 36.0, FontWeight.w600),
      (HeroTypographyType.h3, 24.0, 32.0, FontWeight.w600),
      (HeroTypographyType.h4, 20.0, 28.0, FontWeight.w600),
      (HeroTypographyType.h5, 18.0, 28.0, FontWeight.w600),
      (HeroTypographyType.h6, 16.0, 24.0, FontWeight.w600),
      (HeroTypographyType.body, 16.0, 28.0, FontWeight.w400),
      (HeroTypographyType.bodySm, 14.0, 24.0, FontWeight.w400),
      (HeroTypographyType.bodyXs, 12.0, 20.0, FontWeight.w400),
      (HeroTypographyType.code, 14.0, 20.0, FontWeight.w400),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            for (final (type, _, _, _) in samples)
              HeroTypography(type.name, type: type),
          ],
        ),
      ),
    );
    for (final (type, size, lineHeight, weight) in samples) {
      final style = _paragraph(tester, type.name).text.style!;
      expect(style.fontSize, size, reason: type.name);
      expect(
        style.height! * size,
        closeTo(lineHeight, .001),
        reason: type.name,
      );
      expect(style.fontWeight, weight, reason: type.name);
    }
  });

  testWidgets('Android text rounds scaled sizes to physical pixels', (
    tester,
  ) async {
    const caption =
        'Message and data rates may apply.\nSecond line.\nThird line.';
    const density = 2.625;
    for (final (scale, fontPixels, linePixels) in [
      (1.0, 32, 53),
      (1.3, 41, 69),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              devicePixelRatio: density,
              textScaler: TextScaler.linear(scale),
            ),
            child: const Align(
              alignment: Alignment.topLeft,
              child: HeroTypography.paragraph(
                caption,
                type: HeroTypographyType.bodyXs,
              ),
            ),
          ),
        ),
      );
      final paragraph = _paragraph(tester, caption);
      final style = paragraph.text.style!;
      final paintScale = paragraph.getTransformTo(null).entry(0, 0);
      final size = paragraph.textScaler.scale(style.fontSize!) * paintScale;
      expect(size * density, closeTo(fontPixels, .01));
      expect(size * style.height! * density, closeTo(linePixels, .01));
      expect(
        tester.getRect(find.text(caption)).height * density,
        closeTo(3 * linePixels, .02),
      );
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS uses the native Dynamic Type ramp for each constructor', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(2400, 1800);
    tester.platformDispatcher.textScaleFactorTestValue = 28 / 17;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    const samples = [
      (HeroTypography.heading('Large title'), 137 / 3, 40 / 36),
      (
        HeroTypography.heading('Title 3', type: HeroTypographyType.h4),
        91 / 3,
        28 / 20,
      ),
      (HeroTypography.paragraph('Body'), 74 / 3, 28 / 16),
      (
        HeroTypography.paragraph('Footnote', type: HeroTypographyType.bodyXs),
        58 / 3,
        20 / 12,
      ),
      (
        HeroTypography('Title preset', type: HeroTypographyType.h1),
        36 * 1.786,
        40 / 36,
      ),
      (HeroTypography.code('Code'), 14 * 1.786, 20 / 14),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Wrap(children: [for (final (text, _, _) in samples) text]),
      ),
    );

    for (final (text, size, lineHeight) in samples) {
      final paragraph = _paragraph(tester, text.data);
      final style = paragraph.text.style!;
      final paintedSize = paragraph.textScaler.scale(style.fontSize!);
      expect(paintedSize, closeTo(size, .001), reason: text.data);
      expect(style.height, closeTo(lineHeight, .001), reason: text.data);
    }

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.25,
          child: const HeroTypography.heading('Clamped title'),
        ),
      ),
    );
    final title = _paragraph(tester, 'Clamped title');
    expect(title.textScaler.scale(title.text.style!.fontSize!), 45);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'headings expose levels while prose and code remain static text',
    (tester) async {
      final semantics = tester.ensureSemantics();
      const text = [
        HeroTypography.heading('Page title'),
        HeroTypography('Section title', type: HeroTypographyType.h2),
        HeroTypography.heading('Subsection', type: HeroTypographyType.h3),
        HeroTypography.heading('Group title', type: HeroTypographyType.h4),
        HeroTypography.heading('Label heading', type: HeroTypographyType.h5),
        HeroTypography.heading('Small heading', type: HeroTypographyType.h6),
        HeroTypography.paragraph('Body prose'),
        HeroTypography.code('const x = 42;'),
        HeroTypography.code('foo()', semanticsLabel: 'Call foo'),
      ];
      await tester.pumpWidget(const MaterialApp(home: Column(children: text)));

      for (final (index, item) in text.indexed) {
        final label = item.semanticsLabel ?? item.data;
        expect(find.bySemanticsLabel(label), findsOneWidget);
        final node = tester.getSemantics(find.text(item.data));
        expect(node.label, label);
        expect(node.getSemanticsData().headingLevel, index < 6 ? index + 1 : 0);
      }
      semantics.dispose();
    },
  );

  testWidgets(
    'scoped colors and style overrides keep readable code treatments',
    (tester) async {
      const customNeutral = Color(0xff414952);
      const customMuted = Color(0xffc1c5ca);
      const override = Color(0xfffef0ce);
      await tester.pumpWidget(
        MaterialApp(
          home: HeroTheme(
            mode: ThemeMode.light,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HeroTypography.code('Light code'),
                HeroTheme(
                  mode: ThemeMode.dark,
                  dark: HeroTokens.dark.copyWith(
                    neutral: customNeutral,
                    muted: customMuted,
                  ),
                  child: const Column(
                    children: [
                      HeroTypography.code('Dark code'),
                      HeroTypography.paragraph(
                        'Supporting details',
                        color: HeroTypographyColor.muted,
                      ),
                      HeroTypography.heading(
                        'Custom heading',
                        weight: FontWeight.w700,
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: override,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final light = _paragraph(tester, 'Light code').text.style!;
      final dark = _paragraph(tester, 'Dark code').text.style!;
      expect(light.color, HeroTokens.light.foreground);
      expect(dark.color, HeroTokens.dark.foreground);
      expect(
        light.fontFamily,
        anyOf('monospace', 'Menlo', 'Consolas', 'DejaVu Sans Mono'),
      );
      expect(
        _paragraph(tester, 'Supporting details').text.style!.color,
        customMuted,
      );
      final custom = _paragraph(tester, 'Custom heading').text.style!;
      expect(custom.color, override);
      expect(custom.fontStyle, FontStyle.italic);
      expect(custom.fontWeight, FontWeight.w700);
      expect(custom.fontSize, 36);

      for (final (sample, color) in [
        ('Light code', HeroTokens.light.neutral),
        ('Dark code', customNeutral),
      ]) {
        final chip = find.ancestor(
          of: find.text(sample),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).color == color,
          ),
        );
        expect(chip, findsOneWidget);
        expect(tester.getSize(chip).width, lessThan(400));
      }
    },
  );

  testWidgets('larger accessibility text wraps in a narrow scrollable layout', (
    tester,
  ) async {
    const title = 'Your account overview';
    const body = 'Take a moment to review your profile and preferences.';
    const code = 'const profile = readAccountPreferences();';
    const brief = 'This text opts into an ellipsis on one line.';
    const explicit =
        'An explicit number of lines takes precedence over truncate.';
    Future<void> pump(double scale) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: const SizedBox(
              width: 215,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HeroTypography.heading(title),
                    HeroTypography.paragraph(body),
                    HeroTypography.code(code),
                    HeroTypography(
                      brief,
                      truncate: true,
                      textAlign: TextAlign.end,
                    ),
                    HeroTypography(explicit, truncate: true, maxLines: 2),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await pump(1);
    final originalHeight = _paragraph(tester, title).size.height;
    await pump(2);
    expect(tester.takeException(), isNull);
    expect(_paragraph(tester, title).size.height, greaterThan(originalHeight));

    for (final (sample, lineHeight) in [(title, 80), (body, 56), (code, 40)]) {
      final render = _paragraph(tester, sample);
      expect(render.size.width, lessThanOrEqualTo(215));
      expect(render.size.height, greaterThan(lineHeight));
      expect(render.didExceedMaxLines, isFalse);
      final lastCharacter = render
          .getBoxesForSelection(
            TextSelection(
              baseOffset: sample.length - 1,
              extentOffset: sample.length,
            ),
          )
          .single;
      expect(lastCharacter.right, lessThanOrEqualTo(render.size.width));
    }
    final truncated = _paragraph(tester, brief);
    expect(truncated.maxLines, 1);
    expect(truncated.overflow, TextOverflow.ellipsis);
    expect(truncated.textAlign, TextAlign.end);
    expect(truncated.didExceedMaxLines, isTrue);
    expect(_paragraph(tester, explicit).maxLines, 2);
  });
}

RenderParagraph _paragraph(WidgetTester tester, String value) =>
    tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(value), matching: find.byType(RichText)),
    );
