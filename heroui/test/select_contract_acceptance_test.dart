import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

enum _Shape { circle, triangle, square }

const _options = [
  HeroSelectOption(_Shape.circle, 'Circle'),
  HeroSelectOption(_Shape.triangle, 'Triangle', enabled: false),
  HeroSelectOption(_Shape.square, 'Square'),
];

Widget _host(Widget field) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.topCenter,
      child: SizedBox(width: 320, child: field),
    ),
  ),
);

void main() {
  testWidgets(
    'single dialog ignores disabled and repeated choices, emits a new typed choice, and restores focus',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final updates = <_Shape>[];
      var value = _Shape.circle;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => HeroSelect<_Shape>(
              label: 'Shape',
              options: _options,
              value: value,
              focusNode: focus,
              presentation: HeroSelectPresentation.dialog,
              onChanged: (next) => setState(() {
                updates.add(next);
                value = next;
              }),
            ),
          ),
        ),
      );
      final dialog = find.byType(Dialog);
      Finder option(String label) =>
          find.descendant(of: dialog, matching: find.text(label));

      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      await tester.tap(option('Triangle'));
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
      expect(updates, isEmpty);

      await tester.tap(find.bySemanticsLabel('Close options'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(find.text('Circle'), findsOneWidget);
      expect(updates, isEmpty);
      expect(focus.hasFocus, isTrue);

      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      await tester.tap(option('Circle'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(updates, isEmpty);
      expect(focus.hasFocus, isTrue);

      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      await tester.tap(option('Square'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(updates, [_Shape.square]);
      expect(find.text('Square'), findsOneWidget);
      expect(focus.hasFocus, isTrue);
    },
  );

  for (final presentation in [
    HeroSelectPresentation.dialog,
    HeroSelectPresentation.bottomSheet,
    HeroSelectPresentation.popover,
  ]) {
    testWidgets(
      'multiple ${presentation.name} exposes option state and restores the placeholder after clearing the last selection',
      (tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        var values = {_Shape.circle};
        final updates = <Set<_Shape>>[];
        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (_, setState) => HeroSelect<_Shape>.multiple(
                label: 'Shapes',
                options: _options,
                values: values,
                focusNode: focus,
                presentation: presentation,
                onChangedMultiple: (next) => setState(() {
                  updates.add(next);
                  values = next;
                }),
              ),
            ),
          ),
        );

        Finder option(String label) => find.text(label).last;
        void expectOption(
          String label, {
          required bool selected,
          bool enabled = true,
        }) {
          // The trigger repeats the current option label but has no selected
          // state; the option itself must expose that state to assistive tech.
          final options = find.semantics.byPredicate(
            (node) =>
                node.label == label &&
                node
                        .getSemanticsData()
                        .flagsCollection
                        .isSelected
                        .toBoolOrNull() !=
                    null,
            describeMatch: (_) => 'selectable option "$label"',
          );
          expect(options, findsOne);
          final data = options.evaluate().single.getSemanticsData();
          expect(data.flagsCollection.isSelected.toBoolOrNull(), selected);
          expect(data.flagsCollection.isEnabled.toBoolOrNull(), enabled);
          expect(data.hasAction(SemanticsAction.tap), enabled);
        }

        await tester.tap(find.text('Circle'));
        await tester.pumpAndSettle();
        expectOption('Circle', selected: true);
        expectOption('Square', selected: false);
        expectOption('Triangle', selected: false, enabled: false);

        await tester.tap(option('Circle'));
        await tester.pumpAndSettle();
        expect(updates, [<_Shape>{}]);
        expectOption('Circle', selected: false);

        Future<void> dismiss() async {
          if (presentation == HeroSelectPresentation.popover) {
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          } else {
            await tester.tap(find.bySemanticsLabel('Close options'));
          }
          await tester.pumpAndSettle();
        }

        await dismiss();
        expect(find.text('Square'), findsNothing);
        expect(find.text('Select options'), findsOneWidget);
        expect(focus.hasFocus, isTrue);

        await tester.tap(find.text('Select options'));
        await tester.pumpAndSettle();
        expectOption('Circle', selected: false);
        expectOption('Square', selected: false);
        expectOption('Triangle', selected: false, enabled: false);
        expect(updates, [<_Shape>{}]);

        await tester.tap(option('Square'));
        await tester.pumpAndSettle();
        expect(updates, [
          <_Shape>{},
          {_Shape.square},
        ]);
        await dismiss();
        expect(find.text('Square'), findsOneWidget);
        expect(focus.hasFocus, isTrue);

        await tester.tap(find.text('Square'));
        await tester.pumpAndSettle();
        expectOption('Square', selected: true);
        expectOption('Circle', selected: false);
        expect(updates, [
          <_Shape>{},
          {_Shape.square},
        ]);
      },
    );
  }
}
