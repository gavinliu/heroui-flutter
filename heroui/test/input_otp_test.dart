import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('typed digits are displayed in separate slots and complete', (
    tester,
  ) async {
    final changes = <String>[];
    final completions = <String>[];
    await tester.pumpWidget(
      host(
        HeroInputOtp(
          length: 4,
          onChanged: changes.add,
          onComplete: completions.add,
        ),
      ),
    );
    final editor = find.byType(EditableText);
    await tester.enterText(editor, '1');
    await tester.pump();
    expect(
      find.byWidgetPredicate((widget) => widget is Text && widget.data == '1'),
      findsOneWidget,
    );
    expect(completions, isEmpty);

    tester.testTextInput.enterText('1234');
    await tester.pump();
    expect(find.text('4', findRichText: false), findsOneWidget);
    expect(changes, ['1', '1234']);
    expect(completions, ['1234']);
  });

  testWidgets('clipboard paste filters and limits the code before completion', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final completions = <String>[];
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        if (call.method == 'Clipboard.getData') {
          return {'text': 'a01-2 3♥45'};
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      host(
        HeroInputOtp(
          length: 4,
          controller: controller,
          onComplete: completions.add,
        ),
      ),
    );
    final editor = find.byType(EditableText);
    await tester.tap(editor);
    await tester.pump();
    await tester
        .state<EditableTextState>(editor)
        .pasteText(SelectionChangedCause.toolbar);
    await tester.pump();
    expect(controller.text, '0123');
    expect(find.text('0'), findsOneWidget);
    expect(find.text('4'), findsNothing);
    expect(completions, ['0123']);

    controller.selection = const TextSelection(baseOffset: 0, extentOffset: 4);
    await tester.pump();
    tester
        .state<EditableTextState>(editor)
        .copySelection(SelectionChangedCause.keyboard);
    expect(copied, '0123');
    expect(completions, ['0123']);

    tester.testTextInput.enterText('0123x');
    await tester.pump();
    expect(completions, ['0123']);

    tester.testTextInput.enterText('012');
    await tester.pump();
    expect(controller.text, '012');
    expect(find.text('3'), findsNothing);
    expect(completions, ['0123']);

    tester.testTextInput.enterText('0129');
    await tester.pump();
    expect(controller.text, '0129');
    expect(completions, ['0123', '0129']);
  });

  testWidgets('keyboard can tab into one named editor and then move past it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final focus = FocusNode();
    final previous = FocusNode();
    final next = FocusNode();
    addTearDown(focus.dispose);
    addTearDown(previous.dispose);
    addTearDown(next.dispose);
    await tester.pumpWidget(
      host(
        Column(
          children: [
            TextButton(
              focusNode: previous,
              onPressed: () {},
              child: const Text('Before'),
            ),
            HeroInputOtp(
              focusNode: focus,
              length: 4,
              semanticLabel: 'Sign-in code',
            ),
            TextButton(
              focusNode: next,
              onPressed: () {},
              child: const Text('After'),
            ),
          ],
        ),
      ),
    );
    previous.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    expect(find.byType(EditableText), findsOneWidget);
    final label = find.bySemanticsLabel('Sign-in code');
    expect(label, findsOneWidget);
    final data = tester.getSemantics(label).getSemanticsData();
    expect(data.hint, '4 characters');
    expect(data.hasAction(SemanticsAction.setText), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(next.hasFocus, isTrue);
    expect(focus.hasFocus, isFalse);
    semantics.dispose();
  });
}
