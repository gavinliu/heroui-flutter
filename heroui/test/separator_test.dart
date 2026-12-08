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
              child: Center(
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
