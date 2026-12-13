import 'package:flutter/cupertino.dart'
    show CupertinoApp, CupertinoPageScaffold;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

const options = [
  HeroSelectOption(1, 'Motion', group: 'Design', description: 'Timing'),
  HeroSelectOption(2, 'Color', group: 'Design'),
  HeroSelectOption(3, 'Unavailable', group: 'Other', enabled: false),
];

final _selectionMarks = find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.selected == true,
  ),
  matching: find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.size == const Size.square(16),
  ),
);

void main() {
  for (final (name, mode, useDialog) in [
    ('popover', HeroSelectPresentation.popover, false),
    ('bottom sheet', HeroSelectPresentation.bottomSheet, false),
    ('dialog', HeroSelectPresentation.adaptive, true),
  ]) {
    testWidgets(
      'multiple selection is controlled and stays open while toggling in $name',
      (tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        Set<int> values = {};
        final updates = <Set<int>>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 320,
                  child: StatefulBuilder(
                    builder: (_, setState) => HeroSelect<int>.multiple(
                      label: 'Tags',
                      options: options,
                      values: values,
                      focusNode: focus,
                      presentation: mode,
                      useDialog: useDialog,
                      onChangedMultiple: (next) => setState(() {
                        updates.add(next);
                        values = next;
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Select options'));
        await tester.pumpAndSettle();
        expect(find.text('Design'), findsOneWidget);
        expect(find.text('Timing'), findsOneWidget);
        expect(find.text('Other'), findsOneWidget);
        await tester.tap(find.text('Unavailable'));
        await tester.pumpAndSettle();
        expect(updates, isEmpty);
        await tester.tap(find.text('Motion').last);
        await tester.pumpAndSettle();
        expect(updates, [
          {1},
        ]);
        expect(find.text('Timing'), findsOneWidget);
        expect(_selectionMarks, findsOneWidget);
        await tester.tap(find.text('Color').last);
        await tester.pumpAndSettle();
        expect(updates, [
          {1},
          {1, 2},
        ]);
        expect(
          find.text('Motion and Color', skipOffstage: false),
          findsOneWidget,
        );
        expect(_selectionMarks, findsNWidgets(2));
        await tester.tap(find.text('Motion').last);
        await tester.pumpAndSettle();
        expect(values, {2});
        if (mode == HeroSelectPresentation.popover) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        } else {
          await tester.tap(find.byType(HeroCloseButton));
        }
        await tester.pumpAndSettle();
        expect(focus.hasFocus, isTrue);
        expect(find.text('Timing'), findsNothing);
        expect(find.text('Color'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('keyboard multi-select toggles twice and Escape returns focus', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    Set<int> values = {};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 320,
              child: StatefulBuilder(
                builder: (_, setState) => HeroSelect<int>.multiple(
                  label: 'Tags',
                  options: options,
                  values: values,
                  focusNode: focus,
                  presentation: HeroSelectPresentation.popover,
                  onChangedMultiple: (next) => setState(() => values = next),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Timing'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(values, {1});
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(values, {1, 2});
    expect(_selectionMarks, findsNWidgets(2));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    expect(find.text('Motion and Color'), findsOneWidget);
  });

  testWidgets('standalone controls honor theme and work in Cupertino', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    final scoped = HeroTokens.dark.copyWith(surfaceSecondary: Colors.teal);
    var pressed = 0;
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: HeroTheme(
            mode: ThemeMode.dark,
            dark: scoped,
            child: Center(
              child: SizedBox(
                width: 330,
                child: HeroSurface(
                  variant: HeroSurfaceVariant.secondary,
                  child: Form(
                    key: form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const HeroLabel(label: 'Name', requiredField: true),
                        const HeroDescription('Share a display name'),
                        HeroInput(
                          semanticLabel: 'Display name',
                          validator: (s) =>
                              s?.isNotEmpty == true ? null : 'Name required',
                        ),
                        HeroPressableFeedback(
                          feedback: HeroFeedback.ripple,
                          onPressed: () => pressed++,
                          child: const Text('Activate'),
                        ),
                        HeroCloseButton(onPressed: () => pressed++),
                        HeroButton(
                          isIconOnly: true,
                          semanticLabel: 'Add task',
                          onPressed: () => pressed++,
                          child: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(HeroSurface), paints..rrect(color: Colors.teal));
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    expect(find.bySemanticsLabel('Add task'), findsOneWidget);
    expect(find.bySemanticsLabel('Display name'), findsOneWidget);
    expect(form.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.byType(HeroFieldError), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Alex');
    expect(form.currentState!.validate(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Name required'), findsNothing);
    await tester.tap(find.text('Activate'));
    await tester.tap(find.byType(HeroCloseButton));
    await tester.tap(find.byIcon(Icons.add));
    expect(pressed, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('icon button is square and a busy action has a shared spinner', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: HeroButton(
            isIconOnly: true,
            isLoading: true,
            size: HeroSize.medium,
            semanticLabel: 'Save',
            onPressed: () => presses++,
            child: const Icon(Icons.save),
          ),
        ),
      ),
    );
    final button = find.byType(HeroPressableFeedback);
    final size = tester.getSize(button);
    expect(size.width, size.height);
    expect(size.width, 48);
    expect(find.byType(HeroSpinner), findsOneWidget);
    await tester.tap(button);
    await tester.pump();
    expect(presses, 0);
  });
}
