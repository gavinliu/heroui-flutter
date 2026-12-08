import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_example/main.dart' show GalleryApp;
import 'package:integration_test/integration_test.dart';

import 'gallery_navigation.dart';
import 'software_keyboard.dart';

Future<void> _openDemo(WidgetTester tester, String route) async {
  await tester.pumpWidget(const GalleryApp());
  await tester.pumpAndSettle();
  final entry = find.byKey(ValueKey('catalog-$route'));
  for (var step = 0; entry.evaluate().isEmpty && step < 18; step++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -140));
    await tester.pumpAndSettle();
  }
  await _tap(tester, entry);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('BottomSheet keeps its footer available during editing', (
    tester,
  ) async {
    await _openDemo(tester, 'bottomSheet');
    final open = find.byKey(const ValueKey('catalog-sheet-open'));
    final close = find.byKey(const ValueKey('catalog-sheet-close'));
    await _tap(tester, open);
    expect(find.text('Edit playlist'), findsOneWidget);

    final editor = find.byType(EditableText);
    await _tap(tester, editor);
    if (isNativeMobile) await expectSoftwareKeyboard(tester);
    tester.testTextInput.enterText('Catalog QA');
    await tester.pumpAndSettle();
    expect(find.text('Catalog QA'), findsOneWidget);
    expect(find.text('Save playlist').hitTestable(), findsOneWidget);

    await _tap(tester, close);
    expect(find.text('Edit playlist'), findsNothing);
    expect(open.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dialog dismisses without an action and then returns a result', (
    tester,
  ) async {
    await _openDemo(tester, 'dialog');
    final open = find.byKey(const ValueKey('catalog-dialog-open'));
    final title = find.text('Publish draft?');
    await _tap(tester, open);
    expect(title, findsOneWidget);
    if (isNativeMobile) {
      await _tap(tester, find.byTooltip('Close publish dialog'));
    } else {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
    expect(title, findsNothing);
    expect(find.text('Draft published'), findsNothing);
    await _tap(tester, open);
    await _tap(tester, find.text('Publish'));
    expect(title, findsNothing);
    expect(find.text('Draft published'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
