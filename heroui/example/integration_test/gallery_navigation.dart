import 'package:flutter/foundation.dart';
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
