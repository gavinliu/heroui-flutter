// Keep SemanticsNode.hasFlag for compatibility with Flutter 3.32.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('required name and supporting text describe the actual editor', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HeroTextField(
            label: 'Name',
            requiredField: true,
            description: 'Shown to classmates',
          ),
        ),
      ),
    );

    final editor = tester.getSemantics(find.bySemanticsLabel('Name *'));
    expect(editor.hasFlag(SemanticsFlag.isTextField), isTrue);
    expect(editor.hasFlag(SemanticsFlag.isRequired), isTrue);
    expect(editor.getSemanticsData().hint, contains('Shown to classmates'));
  });

  testWidgets(
    'validation error is discoverable on editor refocus until corrected',
    (tester) async {
      final form = GlobalKey<FormState>();
      final focus = FocusNode();
      final controller = TextEditingController();
      addTearDown(focus.dispose);
      addTearDown(controller.dispose);
      var lastChange = '';
      String? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: HeroTextField(
                label: 'Email',
                requiredField: true,
                focusNode: focus,
                controller: controller,
                description: 'Used for account notices',
                onChanged: (value) => lastChange = value,
                onSaved: (value) => saved = value,
                validator: (value) =>
                    value == 'alex@example.com' ? null : 'Enter a valid email',
              ),
            ),
          ),
        ),
      );

      final label = find.bySemanticsLabel('Email *');
      final error = find.bySemanticsLabel('Enter a valid email');
      await tester.tap(find.text('Email *'));
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(label).getSemanticsData().validationResult,
        SemanticsValidationResult.invalid,
      );
      expect(
        tester.getSemantics(error).hasFlag(SemanticsFlag.isLiveRegion),
        isTrue,
      );

      focus.unfocus();
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(label).hasFlag(SemanticsFlag.isFocused),
        isFalse,
      );
      await tester.tap(find.text('Email *'));
      await tester.pumpAndSettle();
      final focusedEditor = tester.getSemantics(label);
      expect(focusedEditor.hasFlag(SemanticsFlag.isTextField), isTrue);
      expect(focusedEditor.hasFlag(SemanticsFlag.isFocused), isTrue);
      expect(
        focusedEditor.getSemanticsData().hint,
        contains('Used for account notices'),
      );
      expect(
        focusedEditor.getSemanticsData().hint,
        contains('Enter a valid email'),
      );
      expect(find.text('Enter a valid email').hitTestable(), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'alex@example.com');
      expect(lastChange, 'alex@example.com');
      expect(controller.text, 'alex@example.com');
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      await tester.pumpAndSettle();
      expect(saved, 'alex@example.com');
      expect(error, findsNothing);
      expect(find.text('Enter a valid email'), findsNothing);
      expect(
        tester.getSemantics(label).getSemanticsData().hint,
        'Used for account notices',
      );
      expect(
        tester.getSemantics(label).getSemanticsData().validationResult,
        SemanticsValidationResult.valid,
      );
    },
  );

  testWidgets('a read-only text field exposes its value but cannot be edited', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HeroTextField(
            label: 'Account',
            readOnly: true,
            initialValue: 'A12',
          ),
        ),
      ),
    );
    final field = find.bySemanticsLabel('Account');
    await tester.tap(field);
    await tester.pump();
    final editor = tester.getSemantics(field);
    expect(editor.hasFlag(SemanticsFlag.isTextField), isTrue);
    expect(editor.hasFlag(SemanticsFlag.isReadOnly), isTrue);
    expect(editor.hasFlag(SemanticsFlag.isRequired), isFalse);
    expect(editor.getSemanticsData().value, 'A12');
    expect(
      editor.getSemanticsData().hasAction(SemanticsAction.setText),
      isFalse,
    );
  });
}
