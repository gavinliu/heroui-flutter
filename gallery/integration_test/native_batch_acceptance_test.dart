import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart' show Demo, GalleryApp;
import 'package:integration_test/integration_test.dart';

import 'gallery_navigation.dart';
import 'select_test_helpers.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder option(String name) => find.ancestor(
  of: find.text(name),
  matching: find.byWidgetPredicate(
    (widget) => widget is MenuItemButton || widget is ListTile,
  ),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Native preview: a reopened Accordion retains its outgoing paint',
    (tester) async {
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Components'));
      await tap(tester, await revealCatalogEntry(tester, 'accordion'));
      await tap(tester, find.byTooltip('Show variants'));
      await tap(tester, find.text('Custom entering animation').hitTestable());

      final order = find.text('How do I place an order?');
      await tester.tap(order);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 88));
      await tester.tap(order);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 56));
      await tester.tap(order);
      await tester.pump();

      final snapshot = find.descendant(
        of: find.byType(HeroAccordion<int>),
        matching: find.byWidgetPredicate(
          (widget) => widget is RawImage && widget.opacity != null,
        ),
      );
      expect(snapshot, findsOneWidget);
      expect(find.textContaining('Add items to your cart'), findsOneWidget);
      final image = tester.widget<RawImage>(snapshot).image!.clone();
      try {
        final pixels = (await image.toByteData())!;
        var hasVisiblePixels = false;
        for (var alpha = 3; alpha < pixels.lengthInBytes; alpha += 4) {
          if (pixels.getUint8(alpha) > 0) {
            hasVisiblePixels = true;
            break;
          }
        }
        expect(hasVisiblePixels, isTrue);
      } finally {
        image.dispose();
      }

      await tester.pumpAndSettle();
      expect(snapshot, findsNothing);
    },
  );

  testWidgets('Native batch: all eight building-block demos render', (
    tester,
  ) async {
    await tester.pumpWidget(const GalleryApp());
    await tester.pumpAndSettle();
    for (final (demo, type) in [
      (Demo.pressable, HeroPressableFeedback),
      (Demo.spinner, HeroSpinner),
      (Demo.closeButton, HeroCloseButton),
      (Demo.surface, HeroSurface),
      (Demo.label, HeroLabel),
      (Demo.input, HeroInput),
      (Demo.description, HeroDescription),
      (Demo.fieldError, HeroFieldError),
    ]) {
      final entry = find.byKey(ValueKey('catalog-${demo.name}'));
      for (
        var attempt = 0;
        entry.evaluate().isEmpty && attempt < 12;
        attempt++
      ) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -140));
        await tester.pump(const Duration(milliseconds: 320));
      }
      await tester.ensureVisible(entry);
      await tester.pump(const Duration(milliseconds: 320));
      await tester.tap(entry);
      await tester.pump(const Duration(milliseconds: 320));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('detail-scroll')),
          matching: find.byType(type),
        ),
        findsWidgets,
        reason: demo.name,
      );
      if (demo == Demo.surface) {
        for (final (label, variant) in [
          ('Default surface', HeroSurfaceVariant.defaultSurface),
          ('Secondary surface', HeroSurfaceVariant.secondary),
          ('Tertiary surface', HeroSurfaceVariant.tertiary),
          ('Transparent surface', HeroSurfaceVariant.transparent),
        ]) {
          final sample = find.ancestor(
            of: find.text(label),
            matching: find.byType(HeroSurface),
          );
          expect(tester.widget<HeroSurface>(sample).variant, variant);
        }
      }
      if (!expectDemoNavigation(tester, demo)) {
        await tester.tap(find.byTooltip('Back to catalog'));
        await tester.pump(const Duration(milliseconds: 320));
      }
    }
  });

  testWidgets('Native batch: adaptive and dialog multi-select keep toggles', (
    tester,
  ) async {
    await openSelectDemo(tester);
    final usesSheet =
        isNativeMobile || (kIsWeb && galleryLogicalWidth(tester) < 600);
    for (final label in ['Adaptive interests', 'Dialog interests']) {
      final control = selectLabeled(label);
      var trigger = visibleValue(control, 'Select options');
      await tap(tester, trigger);
      final close = find.byTooltip('Close options');
      final dialog = label == 'Dialog interests';
      expect(find.byType(Dialog), dialog ? findsOneWidget : findsNothing);
      expect(close, dialog || usesSheet ? findsOneWidget : findsNothing);
      expect(find.text('Design'), findsOneWidget);
      expect(find.text('Transitions and timing'), findsOneWidget);
      await tap(tester, option('Labs'));
      expect(visibleValue(control, 'Select options'), findsOneWidget);
      await tap(tester, option('Motion'));
      expect(find.text('Design'), findsOneWidget);
      await tap(tester, option('Color'));
      expect(visibleValue(control, 'Motion and Color'), findsOneWidget);
      await tap(tester, option('Motion'));
      expect(visibleValue(control, 'Color'), findsOneWidget);
      expect(find.text('Design'), findsOneWidget);
      if (dialog || usesSheet) {
        await tap(tester, close);
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
      expect(find.text('Design'), findsNothing);
      trigger = visibleValue(control, 'Color');
      expect(trigger, findsOneWidget);
      final button = selectTrigger(control);
      expect(
        tester.widget<TextButton>(button).focusNode?.hasPrimaryFocus,
        isTrue,
      );
      await tap(tester, trigger);
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tap(tester, option('Color'));
      expect(visibleValue(control, 'Select options'), findsOneWidget);
      if (dialog || usesSheet) {
        await tap(tester, close);
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('Native batch: explicit dialog also supports single-select', (
    tester,
  ) async {
    await openSelectDemo(tester);
    final control = selectLabeled('Always dialog');
    await tap(tester, visibleValue(control, 'Select an option'));
    expect(find.byType(Dialog), findsOneWidget);
    await tap(tester, option('Engineer'));
    expect(find.byType(Dialog), findsNothing);
    expect(visibleValue(control, 'Engineer'), findsOneWidget);
  });
}
