// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart';

void main() {
  testWidgets(
    'Surface gallery paints four standalone layers and a local override',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final capture = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(key: capture, child: const GalleryApp()),
      );
      await tester.tap(find.byKey(const ValueKey('catalog-surface')));
      await tester.pumpAndSettle();

      const labels = [
        'Default surface',
        'Secondary surface',
        'Tertiary surface',
        'Transparent surface',
        'Local secondary Surface',
        'Local secondary Card',
      ];
      final specimens = labels.map(find.text).toList();
      for (final specimen in specimens.take(4)) {
        expect(specimen, findsOneWidget);
        expect(
          find.ancestor(of: specimen, matching: find.byType(HeroCard)),
          findsNothing,
        );
      }
      for (final (appearance, fills, foreground, localForeground) in [
        (
          'Light',
          [
            0xffffffff,
            0xefeff0ff,
            0xeaeaebff,
            0xf5f5f5ff,
            0xede2ffff,
            0xede2ffff,
          ],
          const Color(0xff18181b),
          const Color(0xff3b1f5b),
        ),
        (
          'Dark',
          [
            0x18181bff,
            0x232325ff,
            0x262728ff,
            0x060607ff,
            0x36234fff,
            0x36234fff,
          ],
          const Color(0xfffcfcfc),
          const Color(0xfff2e7ff),
        ),
      ]) {
        await tester.tap(find.byTooltip('Appearance'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(appearance));
        await tester.pumpAndSettle();

        final points = <Offset>[];
        for (var i = 0; i < specimens.length; i++) {
          final specimen = specimens[i];
          expect(specimen, findsOneWidget);
          expect(
            DefaultTextStyle.of(tester.element(specimen)).style.color,
            i < 4 ? foreground : localForeground,
            reason: '${labels[i]} foreground in $appearance',
          );
          final surface = find.ancestor(
            of: specimen,
            matching: find.byType(HeroSurface),
          );
          final bounds = tester.getRect(surface);
          // Sample solid padding away from the text, rounded corners and shadow.
          points.add(Offset(bounds.right - 12, bounds.center.dy));
        }

        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(capture),
        );
        final pixels = await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            final data = (await image.toByteData())!;
            return [
              for (final point in points)
                data.getUint32(
                  (point.dy.floor() * image.width + point.dx.floor()) * 4,
                ),
            ];
          } finally {
            image.dispose();
          }
        });
        expect(pixels, fills, reason: 'Painted layers in $appearance');
      }
    },
  );
}
