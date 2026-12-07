import 'dart:ui' as ui;

// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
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
      (ThemeMode.dark, [0x202023ff, 0x232325ff, 0x262728ff, 0xab96d8ff]),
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

  testWidgets('Resting fields have visible outlines inside the default Card', (
    tester,
  ) async {
    const editor = ValueKey('card-editor');
    const picker = ValueKey('card-picker');
    const paint = ValueKey('field-paint');
    final capture = find.byKey(paint);
    const scopedBorder = Color(0xffa678be);
    for (final (mode, light, expectedBorder, expectedSurface) in [
      (ThemeMode.light, null, 0xdedee3ff, 0xffffffff),
      (ThemeMode.dark, null, 0x3a3a41ff, 0x202023ff),
      (
        ThemeMode.light,
        HeroTokens.light.copyWith(border: scopedBorder),
        0xa678beff,
        0xffffffff,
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
      expect(
        samples,
        everyElement((expectedSurface, expectedBorder, expectedSurface)),
        reason: 'Each control separates its fill from the $mode Card surface',
      );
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
}
