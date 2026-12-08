import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/search_field.dart';

void main() {
  testWidgets('submits with the search IME action and by tapping the button', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final changes = <String>[];
    final submissions = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroSearchField(
            focusNode: focus,
            onChanged: changes.add,
            onSubmitted: submissions.add,
          ),
        ),
      ),
    );
    final editor = find.byType(EditableText);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    final decorator = tester.widget<InputDecorator>(
      find.byType(InputDecorator),
    );
    expect(decorator.isFocused, isTrue);
    expect(decorator.decoration.focusedBorder!.borderSide.width, 2);

    await tester.enterText(editor, 'spring');
    expect(changes, ['spring']);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(submissions, ['spring']);
    await tester.tap(find.bySemanticsLabel('Submit search'));
    expect(submissions, ['spring', 'spring']);
  });

  testWidgets(
    'clear reserves layout, emits once, and returns focus to the editor',
    (tester) async {
      final controller = TextEditingController();
      final focus = FocusNode();
      final changes = <String>[];
      final submissions = <String>[];
      addTearDown(focus.dispose);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeroSearchField(
              controller: controller,
              focusNode: focus,
              onChanged: changes.add,
              onSubmitted: submissions.add,
            ),
          ),
        ),
      );
      final editor = find.byType(EditableText);
      final clear = find.bySemanticsLabel('Clear search');
      final emptyRect = tester.getRect(editor);
      expect(clear, findsNothing);

      controller.text = 'through controller';
      await tester.pumpAndSettle();
      expect(tester.getRect(editor), emptyRect);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(changes, ['']);
      expect(controller.text, isEmpty);
      expect(focus.hasFocus, isTrue);
      expect(clear, findsNothing);

      await tester.enterText(editor, 'by keyboard');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(changes, ['', 'by keyboard', '']);
      expect(submissions, isEmpty);
      expect(controller.text, isEmpty);
      expect(focus.hasFocus, isTrue);
    },
  );

  testWidgets('disabled query cannot be focused, submitted or cleared', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Stored term');
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    final calls = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroSearchField(
            controller: controller,
            focusNode: focus,
            enabled: false,
            onChanged: calls.add,
            onSubmitted: calls.add,
          ),
        ),
      ),
    );

    expect(find.text('Stored term'), findsOneWidget);
    expect(find.bySemanticsLabel('Clear search'), findsNothing);
    await tester.tapAt(tester.getCenter(find.byType(EditableText)));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
    expect(calls, isEmpty);
    expect(controller.text, 'Stored term');
  });
}
