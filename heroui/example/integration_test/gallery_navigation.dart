import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_example/main.dart' show Demo;

const expectedGalleryWidth = int.fromEnvironment('GALLERY_EXPECTED_WIDTH');

bool get isNativeMobile =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

double galleryLogicalWidth(WidgetTester tester) {
  final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
  if (expectedGalleryWidth > 0) expect(width, expectedGalleryWidth);
  return width;
}

bool expectDemoNavigation(WidgetTester tester, Demo demo) {
  final width = galleryLogicalWidth(tester);
  final sidebar = kIsWeb
      ? width >= 780
      : defaultTargetPlatform == TargetPlatform.macOS;
  expect(
    find.byKey(ValueKey('catalog-${demo.name}')),
    sidebar ? findsOneWidget : findsNothing,
  );
  expect(
    find.byTooltip('Back to catalog'),
    sidebar ? findsNothing : findsOneWidget,
  );
  return sidebar;
}

/// Catalog rows beyond the visible list may not be mounted yet.
Future<Finder> revealCatalogEntry(WidgetTester tester, String name) async {
  final entry = find.byKey(ValueKey('catalog-$name'));
  final list = find.byKey(const ValueKey('gallery-catalog'));
  final scrollable = find.descendant(
    of: list,
    matching: find.byType(Scrollable),
  );
  if (entry.evaluate().isEmpty) {
    final position = tester.state<ScrollableState>(scrollable).position;
    position.jumpTo(position.minScrollExtent);
    await tester.pumpAndSettle();
    if (entry.evaluate().isEmpty) {
      await tester.scrollUntilVisible(entry, 140, scrollable: scrollable);
    }
  }
  await tester.ensureVisible(entry);
  await tester.pumpAndSettle();
  return entry;
}
