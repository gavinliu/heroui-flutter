import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

Widget _host(Widget child, {ThemeMode mode = ThemeMode.light}) {
  return HeroTheme(
    mode: mode,
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  testWidgets('default editor height stays fixed at large text sizes', (
    tester,
  ) async {
    final controller = TextEditingController(
      text: List.generate(9, (i) => 'Line ${i + 1}').join('\n'),
    );
    final scroll = ScrollController();
    addTearDown(controller.dispose);
    addTearDown(scroll.dispose);
    Widget atScale(double scale) => _host(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: HeroTextArea(controller: controller, scrollController: scroll),
        ),
      ),
    );

    final field = find.byType(InputDecorator);
    await tester.pumpWidget(atScale(1));
    expect(tester.getSize(field).height, 128);
    final initialExtent = scroll.position.maxScrollExtent;
    expect(initialExtent, greaterThan(0));
    await tester.pumpWidget(atScale(1.5));
    await tester.pump();
    expect(tester.getSize(field).height, 128);
    expect(scroll.position.maxScrollExtent, greaterThan(initialExtent));
  });

  testWidgets('edits multiple lines through the caller controller', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Draft');
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    final edits = <String>[];
    await tester.pumpWidget(
      _host(
        HeroTextArea(
          controller: controller,
          focusNode: focus,
          onChanged: edits.add,
          semanticLabel: 'Message',
        ),
      ),
    );

    final editor = find.byType(EditableText);
    expect(tester.getSize(find.byType(InputDecorator)).height, 128);
    await tester.tap(editor);
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    expect(
      tester.testTextInput.setClientArgs?['inputAction'],
      'TextInputAction.newline',
    );
    expect(
      tester.testTextInput.setClientArgs?['inputType'],
      containsPair('name', 'TextInputType.multiline'),
    );
    await tester.enterText(editor, 'First line\nSecond line');
    await tester.pump();
    expect(controller.text, 'First line\nSecond line');
    expect(edits, ['First line\nSecond line']);

    controller.text = 'Changed\nby caller';
    await tester.pump();
    expect(find.text('Changed\nby caller'), findsOneWidget);
    expect(edits, ['First line\nSecond line']);
  });
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('validates and saves multiline values in ${mode.name}', (
      tester,
    ) async {
      final form = GlobalKey<FormState>();
      String? saved;
      await tester.pumpWidget(
        _host(
          Form(
            key: form,
            child: HeroTextArea(
              initialValue: 'One line',
              semanticLabel: 'Message',
              requiredField: true,
              validator: (text) => text != null && text.contains('\n')
                  ? null
                  : 'Add a second line',
              onSaved: (value) => saved = value,
            ),
          ),
          mode: mode,
        ),
      );

      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      final error = find.text('Add a second line');
      expect(error, findsOneWidget);
      expect(
        tester.widget<Text>(error).style?.color,
        mode == ThemeMode.light
            ? HeroTokens.light.danger
            : HeroTokens.dark.danger,
      );
      final editor = tester.getSemantics(find.bySemanticsLabel('Message'));
      expect(editor.getSemanticsData().hint, contains('Add a second line'));

      await tester.enterText(find.byType(EditableText), 'One line\nAnother');
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      await tester.pumpAndSettle();
      expect(error, findsNothing);
      expect(saved, 'One line\nAnother');
    });
  }

  testWidgets('read-only can take focus but disabled cannot', (tester) async {
    final readOnlyFocus = FocusNode();
    final disabledFocus = FocusNode();
    addTearDown(readOnlyFocus.dispose);
    addTearDown(disabledFocus.dispose);
    final edits = <String>[];
    await tester.pumpWidget(
      _host(
        Column(
          children: [
            HeroTextArea(
              initialValue: 'Read this\nsecond line',
              readOnly: true,
              focusNode: readOnlyFocus,
              onChanged: edits.add,
            ),
            HeroTextArea(
              initialValue: 'Not available',
              enabled: false,
              focusNode: disabledFocus,
              onChanged: edits.add,
            ),
          ],
        ),
      ),
    );
    final editors = find.byType(EditableText);
    await tester.tap(editors.first);
    await tester.pump();
    expect(readOnlyFocus.hasFocus, isTrue);
    expect(tester.testTextInput.hasAnyClients, isFalse);
    await tester.tapAt(tester.getCenter(editors.last));
    await tester.pump();
    expect(disabledFocus.hasFocus, isFalse);
    expect(find.text('Read this\nsecond line'), findsOneWidget);
    expect(edits, isEmpty);
  });
}
