import 'dart:ui' show Tristate;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_example/main.dart' show Demo, GalleryApp;
import 'package:integration_test/integration_test.dart';

import 'gallery_navigation.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Button catalog shows variants, feedback and unavailable actions',
    (tester) async {
      final captureKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(key: captureKey, child: const GalleryApp()),
      );
      await tester.pumpAndSettle();

      final card = find.byKey(const ValueKey('catalog-card'));
      final back = find.byTooltip('Back to catalog');
      await tester.tap(find.byKey(const ValueKey('catalog-button')));
      await _frame(tester);
      final usesSidebar = expectDemoNavigation(tester, Demo.button);

      for (final label in [
        'primary',
        'secondary',
        'tertiary',
        'outline',
        'ghost',
        'danger',
        'dangerSoft',
        'Small',
        'Large',
      ]) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }

      final primary = find.text('primary');
      RenderRepaintBoundary? focusBoundary;
      Offset? focusEdge;
      int? restingEdge;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer();
        addTearDown(mouse.removePointer);
        final text = tester.getRect(primary);
        final point = text.centerLeft - const Offset(7, 0);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(captureKey),
        );
        final resting = await _readPixel(boundary, point);
        await mouse.moveTo(text.center);
        await _frame(tester);
        expect(await _readPixel(boundary, point), isNot(resting));
        await mouse.moveTo(Offset.zero);
        await _frame(tester);
        expect(await _readPixel(boundary, point), resting);

        final button = tester.getRect(
          find.ancestor(of: primary, matching: find.byType(TextButton)).first,
        );
        focusBoundary = boundary;
        focusEdge = button.topCenter + const Offset(0, 1);
        restingEdge = await _readPixel(boundary, focusEdge);
      }

      if (usesSidebar) {
        for (var step = 0; step < 20 && !_isFocused(tester, primary); step++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await _frame(tester);
        }
        expect(_isFocused(tester, primary), isTrue);
        if (focusBoundary != null) {
          expect(
            await _readPixel(focusBoundary, focusEdge!),
            isNot(restingEdge),
            reason: 'Keyboard focus visibly changes the button outline.',
          );
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      } else {
        await tester.tap(primary);
      }
      await _frame(tester);
      final status = find.text('Pressed: primary');
      expect(status.hitTestable(), findsOneWidget);

      for (final label in ['Disabled', 'Saving']) {
        final button = find.text(label);
        final flags = tester
            .getSemantics(button)
            .getSemanticsData()
            .flagsCollection;
        expect(flags.isEnabled, Tristate.isFalse);
        await tester.tap(button);
        await _frame(tester);
        expect(status, findsOneWidget);
      }

      for (final (mode, foreground) in [
        ('Dark', const Color(0xfffcfcfc)),
        ('Light', const Color(0xff18181b)),
      ]) {
        await tester.tap(find.byTooltip('Appearance'));
        await _frame(tester);
        await tester.tap(find.text(mode));
        await _frame(tester);
        expect(
          DefaultTextStyle.of(tester.element(status)).style.color,
          foreground,
        );
      }
      await tester.tap(find.byTooltip('Appearance'));
      await _frame(tester);
      await tester.tap(find.text('System'));
      await _frame(tester);
      expect(find.byIcon(Icons.brightness_auto_outlined), findsOneWidget);
      expect(status, findsOneWidget);

      await tester.tap(usesSidebar ? card : back);
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(status, findsNothing);
    },
  );
}

bool _isFocused(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder).getSemanticsData().flagsCollection.isFocused ==
    Tristate.isTrue;

// The loading Button keeps a spinner animating on this page.
Future<void> _frame(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

Future<int> _readPixel(RenderRepaintBoundary boundary, Offset point) async {
  final position = boundary.globalToLocal(point);
  final image = await boundary.toImage();
  try {
    final data = (await image.toByteData())!;
    return data.getUint32(
      (position.dy.floor() * image.width + position.dx.floor()) * 4,
    );
  } finally {
    image.dispose();
  }
}
