import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart' show GalleryApp;
import 'package:integration_test/integration_test.dart';

import 'gallery_navigation.dart';
import 'software_keyboard.dart';

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _select(WidgetTester tester, String name) async {
  await tester.pumpWidget(const GalleryApp());
  await tester.pumpAndSettle();
  await _tap(tester, await revealCatalogEntry(tester, name));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Popover near the edge stays on screen and dismisses', (
    tester,
  ) async {
    await _select(tester, 'popover');
    final title = find.text('Workspace notes');
    final anchor = find.byKey(const ValueKey('catalog-popover-anchored-open'));
    await _tap(tester, anchor);
    expect(title.hitTestable(), findsOneWidget);
    final panelText = tester.getRect(title);
    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(panelText.left, greaterThanOrEqualTo(0));
    expect(panelText.right, lessThanOrEqualTo(width));
    if (isNativeMobile) {
      await _tap(tester, find.byTooltip('Close'));
    } else {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
    expect(title, findsNothing);
    await _tap(
      tester,
      find.byKey(const ValueKey('catalog-popover-sheet-open')),
    );
    expect(title.hitTestable(), findsOneWidget);
    await _tap(tester, find.byTooltip('Close'));
    expect(title, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Menu opens nested actions and keeps disabled items inert', (
    tester,
  ) async {
    await _select(tester, 'menu');
    final density = find.text('Display density');
    await _tap(
      tester,
      find.byKey(const ValueKey('catalog-menu-anchored-open')),
    );
    expect(find.byType(HeroSeparator), findsWidgets);
    await _tap(tester, find.text('Archive'));
    expect(density, findsOneWidget);
    await _tap(tester, density);
    await _tap(tester, find.text('Compact'));
    expect(density, findsNothing);
    expect(find.text('Display density: Compact'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('catalog-menu-sheet-open')));
    await _tap(tester, find.text('Copy link'));
    expect(density, findsNothing);
    expect(find.text('Last action: Copy link'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ControlField row resolves the validation error', (tester) async {
    await _select(tester, 'controlField');
    final terms = find.byWidgetPredicate(
      (widget) =>
          widget is HeroControlField && widget.label == 'Accept the terms',
    );
    final error = find.text('Acceptance is required to continue.');
    expect(error, findsOneWidget);
    await _tap(tester, terms);
    expect(error, findsNothing);
    await _tap(tester, terms);
    expect(error, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TextArea corrects validation with a multiline value', (
    tester,
  ) async {
    await _select(tester, 'textArea');
    await _tap(tester, find.text('Check notes'));
    final error = find.text('Write at least two non-empty lines.');
    expect(error, findsOneWidget);
    final editor = find.byType(EditableText).first;
    await _tap(tester, editor);
    tester.testTextInput.enterText('First line\nSecond line');
    await tester.pumpAndSettle();
    expect(find.text('First line\nSecond line'), findsOneWidget);
    expect(error, findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Code completion shows a usable Toast above both modal routes', (
    tester,
  ) async {
    await _select(tester, 'toast');
    final input = find.byKey(const ValueKey('verification-code-editor'));
    final editor = find.descendant(
      of: input,
      matching: find.byType(EditableText),
    );
    final toast = find.text('Verification code accepted');
    final dismiss = find.byTooltip('Dismiss verification notification');

    for (final (open, close, title) in [
      (
        'Open verification sheet',
        find.text('Close verification sheet'),
        'Verify in sheet',
      ),
      (
        'Open verification dialog',
        find.byTooltip('Close verification dialog'),
        'Verify in dialog',
      ),
    ]) {
      await _tap(tester, find.text(open));
      await _tap(tester, editor);
      if (isNativeMobile) await expectSoftwareKeyboard(tester);
      tester.testTextInput.enterText('123-456');
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(editor).controller.text, '123456');
      expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);
      expect(toast.hitTestable(), findsOneWidget);
      expect(find.text(title), findsOneWidget);
      expect(dismiss.hitTestable(), findsOneWidget);
      await _tap(tester, dismiss);
      expect(toast, findsNothing);
      expect(find.text(title), findsOneWidget);
      await _tap(tester, close);
      expect(find.text(title), findsNothing);
      expect(find.text(open), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
