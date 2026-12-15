import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart';

void main() {
  for (final page in ['Components', 'Themes']) {
    testWidgets('$page keeps its background on mouse hover', (tester) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: const GalleryApp(useNativePreview: true),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(page));
      await tester.pumpAndSettle();
      final target = page == 'Components'
          ? find.byKey(const ValueKey('catalog-accordion'))
          : find.widgetWithText(HeroPressableFeedback, 'Mint');
      final rect = tester.getRect(target);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      Future<int?> background() => tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final bytes = (await image.toByteData())!;
          return bytes.getUint32(
            (rect.center.dy.floor() * image.width + rect.left.floor() + 6) * 4,
          );
        } finally {
          image.dispose();
        }
      });
      final before = await background();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      await mouse.moveTo(rect.center);
      await tester.pumpAndSettle();
      expect(await background(), before);
    }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
  }
}
