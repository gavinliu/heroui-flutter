import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

bool _hasFlag(WidgetTester tester, String label, SemanticsFlag flag) => tester
    .getSemantics(find.bySemanticsLabel(label))
    .getSemanticsData()
    // ignore: deprecated_member_use
    .hasFlag(flag);

enum _Command { copy, delete, private, shared }

Widget _app(
  FocusNode triggerFocus,
  List<_Command> actions, {
  HeroPopoverPresentation presentation = HeroPopoverPresentation.anchored,
  List<HeroMenuEntry<_Command>>? entries,
  ValueChanged<_Command>? onAction,
}) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: HeroMenu<_Command>(
        focusNode: triggerFocus,
        presentation: presentation,
        semanticLabel: 'Workspace actions',
        triggerBuilder: (_, open, focus) => HeroButton(
          onPressed: open,
          focusNode: focus,
          child: const Text('Open actions'),
        ),
        entries:
            entries ??
            const [
              HeroMenuGroup(
                label: 'Commands',
                entries: [
                  HeroMenuItem(value: _Command.copy, label: 'Copy link'),
                  HeroMenuItem(
                    value: _Command.delete,
                    label: 'Delete',
                    enabled: false,
                  ),
                  HeroSubMenu(
                    label: 'Visibility',
                    entries: [
                      HeroMenuItem(
                        value: _Command.private,
                        label: 'Private',
                        selected: true,
                      ),
                      HeroMenuItem(
                        value: _Command.shared,
                        label: 'Shared',
                        selected: false,
                      ),
                    ],
                  ),
                ],
              ),
            ],
        onAction: onAction ?? actions.add,
      ),
    ),
  ),
);

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menu can reopen after its action callback throws', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final failure = StateError('action failure');
    final errors = <Object>[];
    await tester.pumpWidget(_app(focus, [], onAction: (_) => throw failure));
    await runZonedGuarded(() async {
      await tester.tap(find.text('Open actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy link'));
      await tester.pumpAndSettle();
    }, (error, _) => errors.add(error));
    expect(errors, [same(failure)]);
    expect(find.text('Copy link'), findsNothing);
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    expect(find.text('Copy link'), findsOneWidget);
  });

  testWidgets(
    'keyboard skips disabled command and dispatches a typed nested choice',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final actions = <_Command>[];
      await tester.pumpWidget(_app(focus, actions));
      focus.requestFocus();
      await tester.pump();
      await _press(tester, LogicalKeyboardKey.enter);
      expect(_hasFlag(tester, 'Copy link', SemanticsFlag.isFocused), isTrue);

      await _press(tester, LogicalKeyboardKey.arrowDown);
      expect(_hasFlag(tester, 'Visibility', SemanticsFlag.isFocused), isTrue);
      await _press(tester, LogicalKeyboardKey.arrowRight);
      expect(_hasFlag(tester, 'Private', SemanticsFlag.isFocused), isTrue);
      await _press(tester, LogicalKeyboardKey.arrowDown);
      await _press(tester, LogicalKeyboardKey.space);

      expect(actions, [_Command.shared]);
      expect(find.text('Visibility'), findsNothing);
      expect(focus.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets('sheet exposes disabled and selected states and supports touch', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    await tester.pumpWidget(
      _app(focus, actions, presentation: HeroPopoverPresentation.sheet),
    );
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();

    final disabled = tester
        .getSemantics(find.bySemanticsLabel('Delete'))
        .getSemanticsData();
    expect(_hasFlag(tester, 'Delete', SemanticsFlag.hasEnabledState), isTrue);
    expect(_hasFlag(tester, 'Delete', SemanticsFlag.isEnabled), isFalse);
    expect(disabled.hasAction(SemanticsAction.tap), isFalse);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(actions, isEmpty);
    expect(find.text('Visibility'), findsOneWidget);

    expect(_hasFlag(tester, 'Visibility', SemanticsFlag.isExpanded), isFalse);
    await tester.tap(find.text('Visibility'));
    await tester.pumpAndSettle();
    expect(_hasFlag(tester, 'Visibility', SemanticsFlag.isExpanded), isTrue);
    expect(_hasFlag(tester, 'Private', SemanticsFlag.isSelected), isTrue);
    expect(_hasFlag(tester, 'Shared', SemanticsFlag.isSelected), isFalse);
    await tester.tap(find.text('Shared'));
    await tester.pumpAndSettle();
    expect(actions, [_Command.shared]);
    expect(focus.hasPrimaryFocus, isTrue);
  });

  testWidgets('Home and End reveal focused commands in a clipped menu', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 320);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _app(
        focus,
        [],
        entries: [
          for (var i = 1; i <= 15; i++)
            HeroMenuItem(value: _Command.copy, label: 'Command $i'),
        ],
      ),
    );
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    expect(find.text('Command 1').hitTestable(), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.end);
    expect(find.text('Command 15').hitTestable(), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.home);
    expect(find.text('Command 1').hitTestable(), findsOneWidget);
  });

  for (final presentation in HeroPopoverPresentation.values) {
    testWidgets(
      '${presentation.name}: nested Escape returns to branch, then dismisses',
      (tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        final actions = <_Command>[];
        await tester.pumpWidget(
          _app(focus, actions, presentation: presentation),
        );
        focus.requestFocus();
        await tester.pump();
        await _press(tester, LogicalKeyboardKey.arrowUp);
        expect(_hasFlag(tester, 'Visibility', SemanticsFlag.isFocused), isTrue);
        await _press(tester, LogicalKeyboardKey.arrowRight);
        expect(find.text('Private'), findsOneWidget);
        await _press(tester, LogicalKeyboardKey.escape);
        expect(find.text('Private'), findsNothing);
        expect(_hasFlag(tester, 'Visibility', SemanticsFlag.isFocused), isTrue);
        await _press(tester, LogicalKeyboardKey.escape);
        expect(find.text('Visibility'), findsNothing);
        expect(actions, isEmpty);
        expect(focus.hasPrimaryFocus, isTrue);
      },
    );

    testWidgets('${presentation.name}: back and outside tap never dispatch', (
      tester,
    ) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final actions = <_Command>[];
      await tester.pumpWidget(_app(focus, actions, presentation: presentation));
      await tester.tap(find.text('Open actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Visibility'));
      await tester.pumpAndSettle();
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('Visibility'), findsNothing);
      expect(focus.hasPrimaryFocus, isTrue);
      await tester.tap(find.text('Open actions'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(700, 40));
      await tester.pumpAndSettle();
      expect(find.text('Visibility'), findsNothing);
      expect(actions, isEmpty);
      expect(focus.hasPrimaryFocus, isTrue);
    });
  }
}
