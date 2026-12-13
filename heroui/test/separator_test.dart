import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('the default line fills the section width in one device pixel', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 160,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [Text('Above'), HeroSeparator(), Text('Below')],
            ),
          ),
        ),
      ),
    );

    final separator = tester.getRect(find.byType(HeroSeparator));
    expect(separator.size, const Size(160, 0.5));
    expect(separator.top, tester.getRect(find.text('Above')).bottom);
    expect(separator.bottom, tester.getRect(find.text('Below')).top);
  });

  testWidgets('thin separators keep their full color at fractional positions', (
    tester,
  ) async {
    const density = 3.0;
    const canvas = ValueKey('fractional-separators');
    const color = Color(0xff445270);
    tester.view.devicePixelRatio = density;
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: canvas,
            child: ColoredBox(
              color: Colors.white,
              child: SizedBox.square(
                dimension: 12,
                child: Stack(
                  children: [
                    Positioned(
                      left: 2,
                      right: 2,
                      top: 7.5 / density,
                      child: HeroSeparator(color: color),
                    ),
                    Positioned(
                      left: 25.5 / density,
                      top: 5,
                      bottom: 2,
                      child: HeroSeparator(
                        orientation: Axis.vertical,
                        color: color,
                      ),
                    ),
                  ],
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
    final samples = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: density);
      final bytes = (await image.toByteData())!;
      final width = image.width;
      image.dispose();
      int pixel(int x, int y) => bytes.getUint32((y * width + x) * 4);
      return (
        [for (var y = 6; y <= 9; y++) pixel(18, y)],
        [for (var x = 24; x <= 27; x++) pixel(x, 21)],
      );
    });

    const hairline = [0xffffffff, 0xffffffff, 0x445270ff, 0xffffffff];
    expect(samples?.$1, hairline);
    expect(samples?.$2, hairline);
  });

  testWidgets('explicit thickness snaps both edges to the device pixel grid', (
    tester,
  ) async {
    const density = 2.625;
    const canvas = ValueKey('fractional-thickness');
    const color = Color(0xff445270);
    tester.view.devicePixelRatio = density;
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: canvas,
            child: ColoredBox(
              color: Colors.white,
              child: SizedBox.square(
                dimension: 20,
                child: Stack(
                  children: [
                    Positioned(
                      top: 10.75 / density,
                      left: 2,
                      width: 12,
                      child: HeroSeparator(color: color, thickness: 1),
                    ),
                    Positioned(
                      left: 26.25 / density,
                      top: 6,
                      height: 10,
                      child: HeroSeparator(
                        orientation: Axis.vertical,
                        color: color,
                        thickness: 2,
                      ),
                    ),
                  ],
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
    final samples = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: density);
      final bytes = (await image.toByteData())!;
      final width = image.width;
      image.dispose();
      int pixel(int x, int y) => bytes.getUint32((y * width + x) * 4);
      return (
        [for (var y = 10; y <= 13; y++) pixel(16, y)],
        [for (var x = 25; x <= 32; x++) pixel(x, 25)],
      );
    });

    const white = 0xffffffff;
    const line = 0x445270ff;
    expect(samples?.$1, [white, line, line, white]);
    expect(samples?.$2, [white, line, line, line, line, line, line, white]);
  });

  testWidgets('Android scaled hairlines shade the pixels they cover', (
    tester,
  ) async {
    const density = 3.0;
    const canvas = ValueKey('scaled-hairlines');
    tester.view.devicePixelRatio = density;
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: canvas,
            child: ColoredBox(
              color: Colors.white,
              child: SizedBox.square(
                dimension: 20,
                child: Stack(
                  children: [
                    Positioned(
                      top: 10.65 / density,
                      left: 2,
                      width: 12,
                      child: Transform.scale(
                        scale: .9,
                        alignment: Alignment.topLeft,
                        child: const HeroSeparator(color: Colors.black),
                      ),
                    ),
                    Positioned(
                      left: 16.65 / density,
                      top: 6,
                      height: 10,
                      child: Transform.scale(
                        scale: .9,
                        alignment: Alignment.topLeft,
                        child: const HeroSeparator(
                          color: Colors.black,
                          orientation: Axis.vertical,
                        ),
                      ),
                    ),
                  ],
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
    final samples = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: density);
      final bytes = (await image.toByteData())!;
      final width = image.width;
      image.dispose();
      int red(int x, int y) => bytes.getUint8((y * width + x) * 4);
      return (
        [for (var y = 9; y <= 12; y++) red(22, y)],
        [for (var x = 15; x <= 18; x++) red(x, 25)],
      );
    });

    final coverage = [255, closeTo(166, 1), closeTo(115, 1), 255];
    expect(samples?.$1, coverage);
    expect(samples?.$2, coverage);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'a vertical separator follows row height and its thickness variant',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: IntrinsicHeight(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(width: 40, height: 30),
                  HeroSeparator(
                    key: ValueKey('thick'),
                    orientation: Axis.vertical,
                    variant: HeroSeparatorVariant.thick,
                  ),
                  SizedBox(width: 16),
                  HeroSeparator(
                    key: ValueKey('custom'),
                    orientation: Axis.vertical,
                    variant: HeroSeparatorVariant.thick,
                    thickness: 3,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSize(find.byKey(const ValueKey('thick'))),
        const Size(6, 30),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('custom'))),
        const Size(3, 30),
      );
    },
  );

  testWidgets(
    'the line paints the Native palette and a nested token override',
    (tester) async {
      const canvas = ValueKey('separator-samples');
      const custom = Color(0xff2468ac);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final (mode, expected) in [
        (ThemeMode.light, 0xaaaaadff),
        (ThemeMode.dark, 0x47474bff),
      ]) {
        final tokens = mode == ThemeMode.light
            ? HeroTokens.light
            : HeroTokens.dark;
        await tester.pumpWidget(
          MaterialApp(
            home: HeroTheme(
              mode: mode,
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 60,
                  child: RepaintBoundary(
                    key: canvas,
                    child: ColoredBox(
                      color: Colors.white,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 8),
                          const HeroSeparator(
                            variant: HeroSeparatorVariant.thick,
                          ),
                          const SizedBox(height: 8),
                          HeroTheme(
                            light: tokens.copyWith(separator: custom),
                            dark: tokens.copyWith(separator: custom),
                            child: const HeroSeparator(thickness: 3),
                          ),
                          const SizedBox(height: 8),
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
          find.byKey(canvas),
        );
        final image = (await tester.runAsync(boundary.toImage))!;
        final rgba = (await tester.runAsync(
          () => image.toByteData(format: ui.ImageByteFormat.rawStraightRgba),
        ))!;
        final width = image.width;
        image.dispose();
        int sample(int x, int y) => rgba.getUint32((y * width + x) * 4);

        expect(sample(0, 7), 0xffffffff);
        expect(sample(0, 8), expected);
        expect(sample(59, 13), expected);
        expect(sample(59, 14), 0xffffffff);
        expect(sample(30, 22), 0x2468acff);
        expect(sample(30, 24), 0x2468acff);
        expect(sample(30, 25), 0xffffffff);
      }
    },
  );
}
