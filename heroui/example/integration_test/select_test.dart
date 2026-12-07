import 'package:flutter/foundation.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart' show GalleryApp;
import 'package:integration_test/integration_test.dart';

Finder selectLabeled(String label) => find.byWidgetPredicate(
  (widget) => widget is HeroSelect<String> && widget.label == label,
);

Finder visibleValue(Finder select, String value) =>
    find.descendant(of: select, matching: find.text(value));

Future<void> openSelectDemo(WidgetTester tester) async {
  await tester.pumpWidget(const GalleryApp());
  await tester.pumpAndSettle();
  final demo = find.byKey(const ValueKey('catalog-select'));
  await tester.ensureVisible(demo);
  await tester.tap(demo);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const expectedWidth = int.fromEnvironment('GALLERY_EXPECTED_WIDTH');
  final narrowTouchWeb = kIsWeb && expectedWidth > 0 && expectedWidth < 600;
  final touch =
      narrowTouchWeb ||
      (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS));

  testWidgets('touch chooses a role and dismisses its adaptive sheet', (
    tester,
  ) async {
    await openSelectDemo(tester);
    final adaptive = selectLabeled('Adaptive role');
    final close = find.byTooltip('Close options');

    await tester.tap(visibleValue(adaptive, 'Select an option'));
    await tester.pumpAndSettle();
    expect(close, findsOneWidget);

    await tester.tap(find.text('Unavailable'));
    await tester.pumpAndSettle();
    expect(close, findsOneWidget);
    expect(visibleValue(adaptive, 'Select an option'), findsOneWidget);

    await tester.tap(find.text('Engineer'));
    await tester.pumpAndSettle();
    expect(close, findsNothing);
    expect(visibleValue(adaptive, 'Engineer'), findsOneWidget);

    await tester.tap(visibleValue(adaptive, 'Engineer'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(close, findsNothing);
    expect(visibleValue(adaptive, 'Engineer'), findsOneWidget);

    final popover = selectLabeled('Always popover');
    await tester.tap(visibleValue(popover, 'Select an option'));
    await tester.pumpAndSettle();
    expect(find.text('Designer'), findsOneWidget);
    expect(close, findsNothing);
    await tester.tap(find.text('Designer'));
    await tester.pumpAndSettle();
    expect(visibleValue(popover, 'Designer'), findsOneWidget);
    expect(visibleValue(adaptive, 'Engineer'), findsOneWidget);
  }, skip: !touch);

  testWidgets('Tab, Escape and arrows operate the adaptive desktop popover', (
    tester,
  ) async {
    await openSelectDemo(tester);
    final adaptive = selectLabeled('Adaptive role');
    final trigger = find.descendant(
      of: adaptive,
      matching: find.byType(TextButton),
    );
    bool hasTriggerFocus() =>
        tester.widget<TextButton>(trigger).focusNode?.hasPrimaryFocus ?? false;
    for (var i = 0; i < 20 && !hasTriggerFocus(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(hasTriggerFocus(), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Engineer'), findsOneWidget);
    expect(find.byTooltip('Close options'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Engineer'), findsNothing);
    expect(visibleValue(adaptive, 'Select an option'), findsOneWidget);
    expect(hasTriggerFocus(), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(visibleValue(adaptive, 'Engineer'), findsOneWidget);
    expect(hasTriggerFocus(), isTrue);
  }, skip: touch);
}
