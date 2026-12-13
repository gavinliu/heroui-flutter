import 'dart:ui' as ui;

// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui/src/field_shadow.dart';

void main() {
  testWidgets('Card keeps the editor mounted as its theme changes', (
    tester,
  ) async {
    Future<void> showCard(
      ThemeMode mode,
      HeroThemeAppearance appearance,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HeroTheme(
            mode: mode,
            appearance: appearance,
            child: const Scaffold(
              body: HeroCard(child: HeroTextField(label: 'Profile name')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await showCard(ThemeMode.light, HeroThemeAppearance.standard);
    final editor = find.byType(EditableText);
    await tester.enterText(editor, 'Morgan Lee');
    final controller = tester.widget<EditableText>(editor).controller;

    await showCard(ThemeMode.dark, HeroThemeAppearance.standard);
    expect(tester.widget<EditableText>(editor).controller, same(controller));
    expect(controller.text, 'Morgan Lee');

    await showCard(ThemeMode.dark, HeroThemeAppearance.glass);
    expect(tester.widget<EditableText>(editor).controller, same(controller));
    expect(controller.text, 'Morgan Lee');
  });

  testWidgets('Surface clips overflowing content by default', (tester) async {
    const canvas = ValueKey('surface-clip');
    const backdrop = Color(0xff20252b);
    const content = Color(0xfffda436);
    for (final clip in [null, Clip.none]) {
      final sample = const OverflowBox(
        minWidth: 80,
        maxWidth: 80,
        minHeight: 80,
        maxHeight: 80,
        child: ColoredBox(color: content),
      );
      const variant = HeroSurfaceVariant.transparent;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: canvas,
              child: ColoredBox(
                color: backdrop,
                child: SizedBox.square(
                  dimension: 120,
                  child: Center(
                    child: SizedBox.square(
                      dimension: 60,
                      child: clip == null
                          ? HeroSurface(
                              padding: EdgeInsets.zero,
                              variant: variant,
                              child: sample,
                            )
                          : HeroSurface(
                              padding: EdgeInsets.zero,
                              variant: variant,
                              clipBehavior: clip,
                              child: sample,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(canvas),
      );
      final pixels = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final rgba = (await image.toByteData())!;
        final width = image.width;
        image.dispose();
        int pixel(int x, int y) => rgba.getUint32((y * width + x) * 4);
        return (pixel(60, 60), pixel(24, 60), pixel(30, 30));
      });
      const fill = 0xfda436ff;
      const background = 0x20252bff;
      expect(
        pixels,
        clip == null ? (fill, background, background) : (fill, fill, fill),
      );
    }
  });

  testWidgets(
    'the light Surface shadow uses the Native CSS blur on both platforms',
    (tester) async {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            home: HeroTheme(
              mode: mode,
              child: const Center(
                child: HeroCard(child: SizedBox(width: 120, height: 80)),
              ),
            ),
          ),
        );
        final shadow = find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is HeroExteriorShadow,
        );
        if (mode == ThemeMode.dark) {
          expect(shadow, findsNothing);
          continue;
        }
        final painter =
            tester.widget<CustomPaint>(shadow).painter! as HeroExteriorShadow;
        final shadows = painter.shadows;
        expect(shadows.map((shadow) => shadow.blurSigma), [2.0, 1.0, 0.5]);
        expect(shadows.map((shadow) => shadow.offset.dy), [2.0, 1.0, 0.0]);
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Surface shadows stay outside a translucent Card fill',
    (tester) async {
      const capture = ValueKey('translucent-card-capture');
      const backdrop = Color(0xffffeed3);
      const fill = Color(0x6604a3ff);

      await tester.pumpWidget(
        MaterialApp(
          home: HeroTheme(
            mode: ThemeMode.light,
            light: HeroTokens.light.copyWith(surface: fill),
            child: const Center(
              child: RepaintBoundary(
                key: capture,
                child: ColoredBox(
                  color: backdrop,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 32,
                      children: [
                        SizedBox(
                          width: 112,
                          height: 90,
                          child: HeroCard(
                            padding: EdgeInsets.zero,
                            child: SizedBox.expand(),
                          ),
                        ),
                        ColoredBox(
                          color: fill,
                          child: SizedBox(width: 112, height: 90),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(capture),
      );
      final pixels = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = (await image.toByteData())!;
        final width = image.width;
        image.dispose();
        int sample(int x, int y) => bytes.getUint32((y * width + x) * 4);
        return (sample(72, 61), sample(216, 61), sample(72, 106));
      });

      final (surface, control, belowSurface) = pixels!;
      expect(surface, control);
      expect(belowSurface, isNot(0xffeed3ff));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Card variants paint themed surfaces and transparent blends in', (
    tester,
  ) async {
    // The secondary and tertiary colors follow the pinned HeroUI theme.
    const variants = [
      HeroCardVariant.defaultSurface,
      HeroCardVariant.secondary,
      HeroCardVariant.tertiary,
      HeroCardVariant.transparent,
    ];
    const hostColor = Color(0xffab96d8);
    final capture = find.byKey(const ValueKey('card-paint'));
    const modes = [
      (ThemeMode.light, [0xffffffff, 0xefeff0ff, 0xeaeaebff, 0xab96d8ff]),
      (ThemeMode.dark, [0x18181bff, 0x232325ff, 0x262728ff, 0xab96d8ff]),
    ];
    for (final (mode, colors) in modes) {
      await tester.pumpWidget(
        MaterialApp(
          home: HeroTheme(
            mode: mode,
            child: Center(
              child: SizedBox(
                width: 240,
                child: RepaintBoundary(
                  key: const ValueKey('card-paint'),
                  child: ColoredBox(
                    color: hostColor,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final variant in variants)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: HeroCard(
                              key: ValueKey(variant),
                              variant: variant,
                              child: const SizedBox(height: 20),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final boundary = tester.renderObject<RenderRepaintBoundary>(capture);
      final image = (await tester.runAsync(boundary.toImage))!;
      addTearDown(image.dispose);
      final rgba = (await tester.runAsync(
        () => image.toByteData(format: ui.ImageByteFormat.rawStraightRgba),
      ))!;
      int pixel(Finder card, Offset sample) {
        final position =
            tester.getTopLeft(card) - tester.getTopLeft(capture) + sample;
        final offset =
            (position.dy.round() * image.width + position.dx.round()) * 4;
        return rgba.getUint32(offset);
      }

      for (final (index, variant) in variants.indexed) {
        final card = find.byKey(ValueKey(variant));
        expect(
          pixel(card, const Offset(60, 8)),
          colors[index],
          reason: '$mode $variant',
        );
      }
      final transparent = find.byKey(
        const ValueKey(HeroCardVariant.transparent),
      );
      expect(pixel(transparent, const Offset(60, 0)), 0xab96d8ff);
      expect(
        pixel(transparent, Offset(60, tester.getSize(transparent).height + 1)),
        0xab96d8ff,
      );
    }
  });

  testWidgets('Resting fields separate their fills inside the default Card', (
    tester,
  ) async {
    const editor = ValueKey('card-editor');
    const picker = ValueKey('card-picker');
    const paint = ValueKey('field-paint');
    final capture = find.byKey(paint);
    const scopedBorder = Color(0xffa678be);
    for (final (
          mode,
          light,
          expectedBorder,
          expectedSurface,
          expectedInputFill,
          expectedInputEdge,
        )
        in [
          (
            ThemeMode.light,
            null,
            0xdedee0ff,
            0xffffffff,
            0xebebecff,
            0xebebecff,
          ),
          (
            ThemeMode.dark,
            null,
            0x28282cff,
            0x18181bff,
            0x27272aff,
            0x27272aff,
          ),
          (
            ThemeMode.light,
            HeroTokens.light.copyWith(fieldBorder: scopedBorder),
            0xa678beff,
            0xffffffff,
            0xebebecff,
            0xa678beff,
          ),
        ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeroTheme(
              mode: mode,
              light: light,
              child: Center(
                child: SizedBox(
                  width: 280,
                  child: RepaintBoundary(
                    key: paint,
                    child: HeroCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 12,
                        children: [
                          const HeroTextField(key: editor, label: 'Name'),
                          HeroSelect<String>(
                            key: picker,
                            label: 'Role',
                            value: null,
                            options: const [
                              HeroSelectOption('engineer', 'Engineer'),
                            ],
                            onChanged: (_) {},
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final topLeft = tester.getTopLeft(capture);
      final edges = [
        for (final key in [editor, picker])
          tester.getRect(find.byKey(key)).bottomCenter - topLeft,
      ];
      final boundary = tester.renderObject<RenderRepaintBoundary>(capture);
      final samples = await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final rgba = (await image.toByteData(
            format: ui.ImageByteFormat.rawStraightRgba,
          ))!;
          int pixel(Offset point) => rgba.getUint32(
            (point.dy.floor() * image.width + point.dx.floor()) * 4,
          );
          return [
            for (final edge in edges)
              (
                pixel(edge + const Offset(0, -4)),
                pixel(edge + const Offset(0, -1)),
                pixel(edge + const Offset(0, 2)),
              ),
          ];
        } finally {
          image.dispose();
        }
      });
      expect(samples, [
        (expectedInputFill, expectedInputEdge, expectedSurface),
        (expectedSurface, expectedBorder, expectedSurface),
      ], reason: 'Each control separates its fill from the $mode Card surface');
    }
  });

  testWidgets('Card composes slots with scoped colors and caller padding', (
    tester,
  ) async {
    const surface = Color(0xff402864);
    const foreground = Color(0xffdabaff);
    final dark = HeroTokens.dark
        .copyWith(surfaceTertiary: surface, foreground: foreground)
        .copyWith(controlRadius: 18);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroTheme(
            mode: ThemeMode.light,
            child: HeroTheme(
              mode: ThemeMode.dark,
              dark: dark,
              child: const HeroCard(
                variant: HeroCardVariant.tertiary,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                header: Text('Workspace'),
                footer: Text('Three projects'),
                child: Text('Design team'),
              ),
            ),
          ),
        ),
      ),
    );

    final card = find.byType(HeroCard);
    final header = find.text('Workspace');
    final body = find.text('Design team');
    final footer = find.text('Three projects');
    expect(card, paints..rrect(color: surface));
    expect(
      tester.getTopLeft(header) - tester.getTopLeft(card),
      const Offset(24, 8),
    );
    expect(tester.getRect(header).bottom, lessThan(tester.getRect(body).top));
    expect(tester.getRect(body).bottom, lessThan(tester.getRect(footer).top));
    expect(tester.getRect(card).bottom - tester.getRect(footer).bottom, 8);
    for (final slot in [header, body, footer]) {
      expect(DefaultTextStyle.of(tester.element(slot)).style.color, foreground);
    }
  });

  testWidgets('Card aligns a fixed-size header with the leading edge', (
    tester,
  ) async {
    const card = ValueKey('card');
    const header = ValueKey('header');
    const body = ValueKey('body');
    const footer = ValueKey('footer');
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: const Center(
              child: SizedBox(
                width: 180,
                child: HeroCard(
                  key: card,
                  header: SizedBox.square(key: header, dimension: 24),
                  footer: SizedBox(key: footer, height: 20),
                  child: SizedBox(key: body, height: 30),
                ),
              ),
            ),
          ),
        ),
      );
      final cardBounds = tester.getRect(find.byKey(card));
      final headerBounds = tester.getRect(find.byKey(header));
      final bodyBounds = tester.getRect(find.byKey(body));
      final footerBounds = tester.getRect(find.byKey(footer));
      expect(headerBounds.size, const Size.square(24));
      expect(
        direction == TextDirection.ltr
            ? headerBounds.left - cardBounds.left
            : cardBounds.right - headerBounds.right,
        16,
      );
      expect(bodyBounds.top - headerBounds.bottom, 12);
      expect(footerBounds.top - bodyBounds.bottom, 12);
    }
  });

  testWidgets(
    'Card title and description share the native text styles',
    (tester) async {
      const density = 2.625;
      tester.view.devicePixelRatio = density;
      addTearDown(tester.view.resetDevicePixelRatio);
      const ink = Color(0xff382775);
      const muted = Color(0xff574b68);
      await tester.pumpWidget(
        MaterialApp(
          home: HeroTheme(
            mode: ThemeMode.light,
            light: HeroTokens.light.copyWith(foreground: ink, muted: muted),
            child: const Directionality(
              textDirection: TextDirection.rtl,
              child: Center(
                child: SizedBox(
                  width: 280,
                  child: HeroCard(
                    title: 'Workspace',
                    description: 'First description',
                    child: HeroCardDescription(
                      'One line of text',
                      style: TextStyle(fontSize: 14, height: 20 / 14),
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final title = tester.widget<Text>(find.text('Workspace'));
      final description = tester.widget<Text>(find.text('First description'));
      final custom = tester.widget<Text>(find.text('One line of text'));
      final android =
          Theme.of(tester.element(find.text('Workspace'))).platform ==
          TargetPlatform.android;
      double renderedPixels(double size) =>
          android ? (size * density).ceil() / density : size;
      expect(title.style!.color, ink);
      expect(title.style!.fontWeight, FontWeight.w500);
      expect(title.style!.fontSize, renderedPixels(18));
      expect(
        title.style!.height! * title.style!.fontSize!,
        closeTo(renderedPixels(28), .001),
      );
      expect(title.textAlign, TextAlign.start);
      expect(description.style!.color, muted);
      expect(description.style!.fontSize, renderedPixels(16));
      expect(custom.style!.color, muted);
      expect(custom.style!.fontSize, renderedPixels(14));
      expect(custom.maxLines, 1);
      expect(custom.overflow, TextOverflow.ellipsis);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'A bounded Card lays out flexible content over a clipped background',
    (tester) async {
      const decoration = ValueKey('background');
      const body = ValueKey('body');
      const red = Color(0xffff0000);
      var backgroundPresses = 0;
      var actionPresses = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 240,
                height: 200,
                child: HeroCard(
                  header: const Text('Photo'),
                  background: GestureDetector(
                    onTap: () => backgroundPresses++,
                    child: const ColoredBox(key: decoration, color: red),
                  ),
                  footer: TextButton(
                    onPressed: () => actionPresses++,
                    child: const Text('Open'),
                  ),
                  child: const Column(
                    key: body,
                    children: [
                      Text('City at dusk'),
                      Spacer(),
                      Text('Taken yesterday'),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final card = find.byType(HeroCard);
      final bounds = tester.getRect(card);
      expect(tester.getRect(find.byKey(decoration)), bounds);
      expect(
        tester.getRect(find.text('Taken yesterday')).bottom,
        tester.getRect(find.byKey(body)).bottom,
      );
      final footer = find.byType(TextButton);
      expect(bounds.bottom - tester.getRect(footer).bottom, 16);
      expect(
        card,
        paints
          ..clipPath()
          ..rect(color: red),
      );
      await tester.tapAt(bounds.topCenter + const Offset(0, 4));
      expect(backgroundPresses, 0);
      await tester.tap(footer);
      expect(actionPresses, 1);
    },
  );
}
