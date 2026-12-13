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
        theme: ThemeData(platform: TargetPlatform.android),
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
    expect(decorator.decoration.focusedBorder!.borderSide.width, 1.5);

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

  testWidgets('clearing can leave keyboard visibility alone', (tester) async {
    final controller = TextEditingController(text: 'Stored term');
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroSearchField(
            controller: controller,
            focusNode: focus,
            refocusOnClear: false,
          ),
        ),
      ),
    );

    final clear = find.bySemanticsLabel('Clear search');
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(controller.text, isEmpty);
    expect(focus.hasFocus, isFalse);

    await tester.enterText(find.byType(EditableText), 'studio');
    await tester.pump();
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(controller.text, isEmpty);
    expect(focus.hasFocus, isTrue);
  });

  testWidgets(
    'controlled edits and clears follow the value supplied by the caller',
    (tester) async {
      final query = ValueNotifier('garden');
      addTearDown(query.dispose);
      final events = <String>[];
      var acceptChanges = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: query,
              builder: (context, value, child) => HeroSearchField(
                value: value,
                clearIcon: const Icon(Icons.remove_circle_outline),
                onChanged: (next) {
                  events.add('change:$next');
                  if (acceptChanges) query.value = next;
                },
                onClear: () => events.add('clear'),
              ),
            ),
          ),
        ),
      );
      final editor = find.byType(EditableText);
      final controller = tester.widget<EditableText>(editor).controller;
      final clear = find.bySemanticsLabel('Clear search');
      final editorSize = tester.getSize(editor);

      expect(controller.text, 'garden');
      expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);
      await tester.enterText(editor, '');
      await tester.pumpAndSettle();
      expect(controller.text, 'garden');
      expect(events, ['change:']);
      expect(clear, findsOneWidget);

      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(controller.text, 'garden');
      expect(clear, findsOneWidget);
      expect(events, ['change:', 'change:', 'clear']);

      acceptChanges = true;
      await tester.enterText(editor, 'tree');
      await tester.pumpAndSettle();
      expect(query.value, 'tree');
      expect(controller.text, 'tree');
      expect(controller.selection, const TextSelection.collapsed(offset: 4));

      query.value = 'fig';
      await tester.pumpAndSettle();
      expect(controller.text, 'fig');
      expect(controller.selection, const TextSelection.collapsed(offset: 3));

      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(query.value, isEmpty);
      expect(controller.text, isEmpty);
      expect(clear, findsNothing);
      expect(tester.getSize(editor), editorSize);
      expect(events, [
        'change:',
        'change:',
        'clear',
        'change:tree',
        'change:',
        'clear',
      ]);
    },
  );

  testWidgets('holding Clear search clears once when the finger lifts', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'garden');
    final focus = FocusNode();
    final changes = <String>[];
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroSearchField(
            controller: controller,
            focusNode: focus,
            refocusOnClear: false,
            onChanged: changes.add,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(EditableText));
    await tester.pumpAndSettle();

    final clear = find.bySemanticsLabel('Clear search');
    expect(tester.getSemantics(clear).rect.size, const Size.square(24));
    final gesture = await tester.startGesture(
      tester.getCenter(clear) + const Offset(18, 0),
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(controller.text, 'garden');
    expect(changes, isEmpty);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.text, isEmpty);
    expect(changes, ['']);
    expect(focus.hasFocus, isTrue);
    expect(clear, findsNothing);
  });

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
