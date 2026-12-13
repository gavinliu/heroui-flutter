import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart' show HeroInput, HeroPressableFeedback;
import 'package:heroui/src/input_group.dart';

void main() {
  testWidgets('showing and hiding an accessory keeps the uncontrolled draft', (
    tester,
  ) async {
    final accessoryShown = ValueNotifier(false);
    final focus = FocusNode();
    addTearDown(accessoryShown.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: accessoryShown,
            builder: (context, showAccessory, child) => HeroInputGroup(
              focusNode: focus,
              trailing: showAccessory ? const Icon(Icons.info_outline) : null,
            ),
          ),
        ),
      ),
    );

    final editor = find.byType(EditableText);
    final accessory = find.byIcon(Icons.info_outline);
    await tester.enterText(editor, 'Draft text');
    const selection = TextSelection(baseOffset: 1, extentOffset: 4);
    final originalController = tester.widget<EditableText>(editor).controller;
    originalController.selection = selection;
    await tester.pump();
    for (final shown in [true, false]) {
      accessoryShown.value = shown;
      await tester.pumpAndSettle();
      expect(accessory, shown ? findsOneWidget : findsNothing);
      final current = tester.widget<EditableText>(editor);
      expect(current.controller.text, 'Draft text');
      expect(current.controller.selection, selection);
      expect(current.controller, same(originalController));
      expect(focus.hasFocus, isTrue);
    }
  });

  testWidgets(
    'decorative leading content and a trailing action share an editor',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final changes = <String>[];
      final submissions = <String>[];
      var actionCount = 0;
      final editor = find.byType(EditableText);
      final action = find.bySemanticsLabel('Show password');
      final decoration = find.byIcon(Icons.lock_outline);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: HeroInputGroup(
                semanticLabel: 'Password',
                leading: const Icon(Icons.lock_outline, semanticLabel: 'Lock'),
                leadingDecorative: true,
                trailing: HeroPressableFeedback(
                  semanticLabel: 'Show password',
                  onPressed: () => actionCount++,
                  child: const Icon(Icons.visibility),
                ),
                focusNode: focus,
                onChanged: changes.add,
                onSubmitted: submissions.add,
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getRect(decoration).right,
        lessThan(tester.getRect(editor).left),
      );
      expect(
        tester.getRect(editor).right,
        lessThanOrEqualTo(tester.getRect(action).left),
      );
      expect(find.bySemanticsLabel('Lock'), findsNothing);
      await tester.tapAt(tester.getCenter(decoration));
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      await tester.enterText(editor, 'abc');
      expect(changes, ['abc']);
      await tester.tap(action, kind: PointerDeviceKind.mouse);
      expect(actionCount, 1);
      expect(submissions, isEmpty);
      expect(focus.hasFocus, isTrue);
      expect(
        tester.getSemantics(action).getSemanticsData().label,
        'Show password',
      );
    },
  );

  testWidgets('slots use measured insets in both text directions', (
    tester,
  ) async {
    const leading = Key('leading');
    const trailing = Key('trailing');
    const group = Key('group');
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: const SizedBox(
                key: group,
                width: 270,
                child: HeroInputGroup(
                  leading: Icon(Icons.link, key: leading),
                  trailing: SizedBox(key: trailing, width: 74, height: 24),
                ),
              ),
            ),
          ),
        ),
      );

      final input = tester.getRect(find.byKey(group));
      final editor = tester.getRect(find.byType(EditableText));
      final prefix = tester.getRect(find.byKey(leading));
      final suffix = tester.getRect(find.byKey(trailing));
      if (direction == TextDirection.ltr) {
        expect(prefix.left - input.left, 12);
        expect(editor.left - prefix.right, 12);
        expect(suffix.left - editor.right, 12);
        expect(input.right - suffix.right, 12);
      } else {
        expect(input.right - prefix.right, 12);
        expect(prefix.left - editor.right, 12);
        expect(editor.left - suffix.right, 12);
        expect(suffix.left - input.left, 12);
      }
    }
  });

  testWidgets(
    'standalone Input still supports initial value, edit, validation and save',
    (tester) async {
      final form = GlobalKey<FormState>();
      final changes = <String>[];
      final saves = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: HeroInput(
                initialValue: 'Draft',
                onChanged: changes.add,
                validator: (value) => value == 'Valid' ? null : 'Try again',
                onSaved: (value) => saves.add(value!),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Draft'), findsOneWidget);
      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'Valid');
      expect(changes, ['Valid']);
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      expect(saves, ['Valid']);
    },
  );

  testWidgets(
    'disabled groups remove embedded actions from touch and traversal',
    (tester) async {
      final editFocus = FocusNode();
      final actionFocus = FocusNode();
      addTearDown(editFocus.dispose);
      addTearDown(actionFocus.dispose);
      var actions = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeroInputGroup(
              enabled: false,
              focusNode: editFocus,
              trailing: HeroPressableFeedback(
                semanticLabel: 'Run action',
                focusNode: actionFocus,
                onPressed: () => actions++,
                child: const Icon(Icons.bolt),
              ),
            ),
          ),
        ),
      );

      await tester.tapAt(tester.getCenter(find.byIcon(Icons.bolt)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(actions, 0);
      expect(editFocus.hasFocus, isFalse);
      expect(actionFocus.hasFocus, isFalse);
      expect(find.bySemanticsLabel('Run action'), findsNothing);
    },
  );
}
