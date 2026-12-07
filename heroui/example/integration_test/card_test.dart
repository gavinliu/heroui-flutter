// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart' show GalleryApp;
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Card gallery fits its detail pane and follows appearance', (
    tester,
  ) async {
    await tester.pumpWidget(const GalleryApp());
    await tester.pumpAndSettle();

    final catalogCard = find.byKey(const ValueKey('catalog-card'));
    final back = find.byTooltip('Back to catalog');
    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    const expectedWidth = int.fromEnvironment('GALLERY_EXPECTED_WIDTH');
    if (expectedWidth > 0) expect(width, expectedWidth);
    final wide = width >= 780;
    await tester.tap(catalogCard);
    await tester.pumpAndSettle();
    expect(back, wide ? findsNothing : findsOneWidget);
    expect(catalogCard, wide ? findsOneWidget : findsNothing);

    if (!wide) {
      await tester.tap(back);
      await tester.pumpAndSettle();
      await tester.tap(catalogCard);
      await tester.pumpAndSettle();
    }

    final detail = find.byKey(const ValueKey('detail-scroll'));
    const content = [
      ('Default', 'Manage your name, email, and role.'),
      ('Secondary', 'The Design workspace has three active projects.'),
      ('Tertiary', 'Your workspace is private until you invite a teammate.'),
      ('Transparent', 'Profile changes apply to this workspace only.'),
    ];
    const appearances = [
      ('Light', Color(0xff18181b)),
      ('Dark', Color(0xfffafafa)),
    ];
    for (final (appearance, foreground) in appearances) {
      await tester.tap(find.byTooltip('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(appearance));
      await tester.pumpAndSettle();

      final pane = tester.getRect(detail);
      for (final (title, text) in content) {
        final body = find.text(text);
        expect(body, findsOneWidget);
        final card = find.ancestor(of: body, matching: find.byType(HeroCard));
        expect(
          find.descendant(of: card, matching: find.text(title)),
          findsOneWidget,
        );
        await tester.ensureVisible(body);
        await tester.pumpAndSettle();
        final bounds = tester.getRect(body);
        expect(bounds.left, greaterThan(pane.left));
        expect(bounds.right, lessThan(pane.right));
        expect(bounds.top, greaterThanOrEqualTo(pane.top));
        expect(bounds.bottom, lessThanOrEqualTo(pane.bottom));
        expect(
          DefaultTextStyle.of(tester.element(body)).style.color,
          foreground,
        );
      }
    }

    final action = find.text('Open profile form');
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Save profile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
