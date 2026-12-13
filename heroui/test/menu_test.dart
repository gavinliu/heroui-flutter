import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui/src/chevron_mark.dart';
import 'package:heroui/src/popover_panel.dart';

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
  bool closeOnSelect = true,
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
        closeOnSelect: closeOnSelect,
      ),
    ),
  ),
);

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an uncontrolled menu can start open and report its dismissal', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final events = <Object>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: HeroMenu<_Command>(
              focusNode: focus,
              isDefaultOpen: true,
              onOpenChange: events.add,
              triggerBuilder: (_, open, node) => HeroButton(
                focusNode: node,
                onPressed: open,
                child: const Text('Open menu'),
              ),
              entries: const [
                HeroMenuItem(value: _Command.copy, label: 'Copy'),
              ],
              onAction: events.add,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    expect(events, isEmpty);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(events, [_Command.copy, false]);
    expect(find.text('Copy'), findsNothing);
    expect(focus.hasPrimaryFocus, isTrue);

    await tester.tap(find.text('Open menu'));
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    expect(events, [_Command.copy, false, true]);
  });

  testWidgets('a controlled menu dispatches actions and requests dismissal', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final events = <Object>[];
    late StateSetter updateOwner;
    var open = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (_, update) {
                updateOwner = update;
                return HeroMenu<_Command>(
                  focusNode: focus,
                  isOpen: open,
                  isDefaultOpen: true,
                  onOpenChange: events.add,
                  triggerBuilder: (_, open, node) => HeroButton(
                    focusNode: node,
                    onPressed: open,
                    child: const Text('Open menu'),
                  ),
                  entries: const [
                    HeroMenuItem(value: _Command.copy, label: 'Copy'),
                    HeroMenuItem(
                      value: _Command.shared,
                      label: 'Share',
                      closeOnSelect: false,
                    ),
                  ],
                  onAction: events.add,
                );
              },
            ),
          ),
        ),
      ),
    );
    final copy = find.text('Copy');
    focus.requestFocus();
    await tester.pump();
    await _press(tester, LogicalKeyboardKey.arrowUp);
    expect(events, [true]);
    expect(copy, findsNothing);

    updateOwner(() => open = true);
    await tester.pumpAndSettle();
    await _press(tester, LogicalKeyboardKey.enter);
    expect(events, [true, _Command.shared]);
    final panel = tester.element(copy);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(events, [true, _Command.shared, _Command.copy, false]);
    expect(tester.element(copy), same(panel));

    await tester.tapAt(const Offset(16, 16));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(events, [true, _Command.shared, _Command.copy, false, false, false]);
    expect(tester.element(copy), same(panel));

    updateOwner(() => open = false);
    await tester.pumpAndSettle();
    expect(copy, findsNothing);
    expect(events, [true, _Command.shared, _Command.copy, false, false, false]);
  });

  testWidgets('a controlled menu sheet reports barrier dismissal after exit', (
    tester,
  ) async {
    final events = <Object>[];
    late StateSetter updateOwner;
    var open = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, update) {
              updateOwner = update;
              return HeroMenu<_Command>(
                isOpen: open,
                presentation: HeroPopoverPresentation.sheet,
                onOpenChange: events.add,
                triggerBuilder: (_, open, focus) => HeroButton(
                  focusNode: focus,
                  onPressed: open,
                  child: const Text('Open menu'),
                ),
                entries: const [
                  HeroMenuItem(value: _Command.copy, label: 'Copy'),
                ],
                onAction: events.add,
              );
            },
          ),
        ),
      ),
    );
    final copy = find.text('Copy');
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(events, [_Command.copy, false]);
    expect(copy, findsOneWidget);

    await tester.tapAt(const Offset(16, 16));
    await tester.pump();
    expect(events, [_Command.copy, false]);
    await tester.pumpAndSettle();
    expect(events, [_Command.copy, false, false]);
    expect(copy, findsNothing);

    updateOwner(() => open = false);
    await tester.pumpAndSettle();
    updateOwner(() => open = true);
    await tester.pumpAndSettle();
    expect(copy, findsOneWidget);
    expect(events, [_Command.copy, false, false]);
  });

  testWidgets('a menu keeps its width when its chosen edge is crowded', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(380, 320);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const trigger = ValueKey('edge trigger');
    const header = ValueKey('menu header');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 24),
              child: HeroMenu<_Command>(
                placement: HeroPopoverPlacement.right,
                width: 300,
                triggerBuilder: (_, open, focus) => HeroButton(
                  key: trigger,
                  onPressed: open,
                  focusNode: focus,
                  child: const Text('Open'),
                ),
                entries: const [
                  HeroMenuHeader(child: SizedBox(key: header, height: 16)),
                  HeroMenuItem(value: _Command.copy, label: 'Copy'),
                ],
                onAction: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(trigger));
    await tester.pumpAndSettle();
    final entry = tester.getRect(find.byKey(header));
    expect(entry.width, 288);
    expect(entry.right, 362);
    expect(entry.right, greaterThan(tester.getTopLeft(find.byKey(trigger)).dx));
    expect(entry.top, 132);
    expect(find.text('Copy').hitTestable(), findsOneWidget);
  });

  testWidgets('an open menu reflects selection without dismissing', (
    tester,
  ) async {
    final trigger = FocusNode();
    addTearDown(trigger.dispose);
    final actions = <_Command>[];
    Widget menu(bool selected) => _app(
      trigger,
      actions,
      closeOnSelect: false,
      entries: [
        HeroMenuItem(
          value: _Command.shared,
          label: 'Shared',
          selected: selected,
        ),
      ],
    );

    await tester.pumpWidget(menu(false));
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shared'));
    await tester.pumpWidget(menu(true));
    await tester.pumpAndSettle();
    expect(actions, [_Command.shared]);
    expect(find.text('Shared').hitTestable(), findsOneWidget);
    expect(_hasFlag(tester, 'Shared', SemanticsFlag.isSelected), isTrue);
    await _press(tester, LogicalKeyboardKey.escape);
    expect(find.text('Shared'), findsNothing);
    expect(actions, [_Command.shared]);
  });

  testWidgets(
    'a multi-select group keeps its choices while the submenu closes',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final actions = <_Command>[];
      final changes = <Set<_Command>>[];
      await tester.pumpWidget(
        _app(
          focus,
          actions,
          entries: [
            HeroSubMenu(
              label: 'Access',
              entries: [
                HeroMenuGroup(
                  selectionMode: HeroMenuSelectionMode.multiple,
                  defaultSelectedValues: const {_Command.copy},
                  disabledValues: const {_Command.delete},
                  onSelectionChanged: changes.add,
                  entries: const [
                    HeroMenuItem(value: _Command.copy, label: 'Copy'),
                    HeroMenuItem(value: _Command.delete, label: 'Delete'),
                    HeroMenuItem(value: _Command.shared, label: 'Shared'),
                  ],
                ),
              ],
            ),
          ],
        ),
      );

      Future<void> tap(String label) async {
        await tester.tap(find.text(label).hitTestable());
        await tester.pumpAndSettle();
      }

      await tap('Open actions');
      await tap('Access');
      expect(_hasFlag(tester, 'Copy', SemanticsFlag.isSelected), isTrue);
      await tap('Delete');
      expect(actions, isEmpty);
      expect(changes, isEmpty);

      await tap('Shared');
      expect(actions, [_Command.shared]);
      expect(changes, [
        {_Command.copy, _Command.shared},
      ]);
      expect(_hasFlag(tester, 'Shared', SemanticsFlag.isSelected), isTrue);
      await tap('Copy');
      expect(_hasFlag(tester, 'Copy', SemanticsFlag.isSelected), isFalse);
      expect(changes.last, {_Command.shared});

      await _press(tester, LogicalKeyboardKey.escape);
      expect(find.text('Shared'), findsNothing);
      await tap('Access');
      expect(_hasFlag(tester, 'Shared', SemanticsFlag.isSelected), isTrue);
      await _press(tester, LogicalKeyboardKey.escape);
      await _press(tester, LogicalKeyboardKey.escape);
      await tap('Open actions');
      await tap('Access');
      expect(_hasFlag(tester, 'Copy', SemanticsFlag.isSelected), isTrue);
      expect(_hasFlag(tester, 'Shared', SemanticsFlag.isSelected), isFalse);
    },
  );

  testWidgets('a single-select group can clear or close on individual items', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    final changes = <Set<_Command>>[];
    await tester.pumpWidget(
      _app(
        focus,
        actions,
        presentation: HeroPopoverPresentation.sheet,
        entries: [
          HeroMenuGroup(
            selectionMode: HeroMenuSelectionMode.single,
            defaultSelectedValues: const {_Command.private},
            onSelectionChanged: changes.add,
            closeOnSelect: false,
            entries: const [
              HeroMenuItem(value: _Command.private, label: 'Private'),
              HeroMenuItem(
                value: _Command.shared,
                label: 'Shared',
                closeOnSelect: true,
              ),
            ],
          ),
        ],
      ),
    );

    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Private'));
    await tester.pumpAndSettle();
    expect(changes, [<_Command>{}]);
    expect(_hasFlag(tester, 'Private', SemanticsFlag.isSelected), isFalse);
    await tester.tap(find.text('Shared'));
    await tester.pumpAndSettle();
    expect(changes.last, {_Command.shared});
    expect(actions, [_Command.private, _Command.shared]);
    expect(find.text('Shared'), findsNothing);
  });

  testWidgets('disabled commands and branches dim all their content', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    await tester.pumpWidget(
      _app(
        focus,
        actions,
        entries: const [
          HeroMenuItem(
            value: _Command.delete,
            label: 'Delete',
            description: 'Move to trash',
            destructive: true,
            enabled: false,
          ),
          HeroSubMenu(
            label: 'Visibility',
            enabled: false,
            entries: [HeroMenuItem(value: _Command.private, label: 'Private')],
          ),
        ],
      ),
    );
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();

    for (final label in ['Delete', 'Move to trash', 'Visibility']) {
      final ancestors = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate(
          (widget) => widget is Opacity && widget.opacity == .5,
        ),
      );
      expect(ancestors, findsOneWidget, reason: label);
    }
    final delete = find.text('Delete');
    final visibility = find.text('Visibility');
    final tokens = HeroTheme.of(tester.element(delete));
    expect(tester.widget<Text>(delete).style!.color, tokens.danger);
    expect(tester.widget<Text>(visibility).style!.color, tokens.foreground);

    await tester.tap(delete, warnIfMissed: false);
    await tester.tap(visibility, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(actions, isEmpty);
    expect(find.text('Private'), findsNothing);
  });

  testWidgets('changing a held menu command can cancel the press', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    Widget menu(List<HeroMenuEntry<_Command>> entries) =>
        _app(focus, actions, entries: entries);
    const copy = HeroMenuItem(value: _Command.copy, label: 'Copy link');
    const shared = HeroMenuItem(value: _Command.shared, label: 'Shared');
    const private = HeroMenuItem(value: _Command.private, label: 'Private');
    await tester.pumpWidget(menu([copy, shared]));
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();

    final disabled = await tester.startGesture(
      tester.getCenter(find.text('Copy link')),
    );
    await tester.pumpWidget(
      menu([
        const HeroMenuItem(
          value: _Command.copy,
          label: 'Copy link',
          enabled: false,
        ),
        shared,
      ]),
    );
    // Release before the popup paints the disabled state.
    await disabled.up();
    await tester.pumpAndSettle();
    expect(actions, isEmpty);

    await tester.pumpWidget(menu([copy, shared]));
    await tester.pumpAndSettle();
    final press = await tester.startGesture(
      tester.getCenter(find.text('Copy link')),
    );
    await tester.pumpWidget(menu([shared, private]));
    await tester.pumpAndSettle();
    await press.up();
    await tester.pumpAndSettle();
    expect(actions, isEmpty);
    expect(find.text('Shared').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Shared'));
    await tester.pumpAndSettle();
    expect(actions, [_Command.shared]);
  });

  testWidgets('an open submenu follows its trigger when entries move', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    const copy = HeroMenuItem(value: _Command.copy, label: 'Copy link');
    const visibility = HeroSubMenu(
      label: 'Visibility',
      entries: [HeroMenuItem(value: _Command.private, label: 'Private')],
    );
    const header = HeroMenuHeader<_Command>(child: Text('Commands'));
    Widget menu(List<HeroMenuEntry<_Command>> entries) =>
        _app(focus, actions, entries: entries);
    await tester.pumpWidget(menu([copy, visibility]));
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Visibility'));
    await tester.pumpAndSettle();
    expect(find.text('Private').hitTestable(), findsOneWidget);

    await tester.pumpWidget(menu([header, copy, visibility]));
    await tester.pumpAndSettle();
    expect(find.text('Private').hitTestable(), findsOneWidget);
    expect(_hasFlag(tester, 'Copy link', SemanticsFlag.isEnabled), isFalse);

    await tester.pumpWidget(menu([header, copy]));
    await tester.pumpAndSettle();
    expect(find.text('Private'), findsNothing);
    expect(_hasFlag(tester, 'Copy link', SemanticsFlag.isEnabled), isTrue);
    await _press(tester, LogicalKeyboardKey.escape);
    expect(find.text('Copy link'), findsNothing);
    expect(actions, isEmpty);
  });

  for (final presentation in HeroPopoverPresentation.values) {
    testWidgets(
      '${presentation.name}: an open submenu springs to the height of its new entries',
      (tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        final actions = <_Command>[];
        const first = HeroMenuItem(value: _Command.private, label: 'Private');
        const second = HeroMenuItem(value: _Command.shared, label: 'Shared');
        Widget menu(List<HeroMenuEntry<_Command>> entries) => _app(
          focus,
          actions,
          presentation: presentation,
          entries: [HeroSubMenu(label: 'Visibility', entries: entries)],
        );

        await tester.pumpWidget(menu([first]));
        await tester.tap(find.text('Open actions'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Visibility'));
        await tester.pumpAndSettle();
        final private = find.text('Private');
        final shared = find.text('Shared');
        final surface = find
            .ancestor(of: private, matching: find.byType(HeroPopoverSurface))
            .first;
        final privateElement = tester.element(private);
        double height() => tester.getSize(surface).height;
        final short = height();

        await tester.pumpWidget(menu([first, second]));
        await tester.pump();
        expect(height(), short);
        expect(shared.hitTestable(), findsNothing);
        await tester.pump(const Duration(milliseconds: 64));
        final growing = height();
        expect(growing, greaterThan(short));
        await tester.pumpAndSettle();
        final tall = height();
        expect(growing, closeTo(short + (tall - short) * .325465, .01));
        expect(shared.hitTestable(), findsOneWidget);
        expect(tester.element(private), same(privateElement));

        await tester.pumpWidget(menu([first]));
        await tester.pump();
        expect(height(), tall);
        expect(shared, findsNothing);
        await tester.pump(const Duration(milliseconds: 64));
        final shrinking = height();
        expect(shrinking, inExclusiveRange(short, tall));
        await tester.pumpWidget(menu([first, second]));
        await tester.pump();
        expect(height(), closeTo(shrinking, .01));
        await tester.pumpAndSettle();
        expect(height(), closeTo(tall, .01));
        await tester.tap(shared);
        await tester.pumpAndSettle();
        expect(actions, [_Command.shared]);
      },
    );
  }

  testWidgets('closing a submenu cancels its held commands', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    await tester.pumpWidget(_app(focus, actions));
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    final trigger = find.text('Visibility').hitTestable();
    await tester.tap(trigger);
    await tester.pumpAndSettle();

    final press = await tester.startGesture(
      tester.getCenter(find.text('Private').hitTestable()),
    );
    await tester.tap(trigger);
    await tester.pump();
    await press.up();
    await tester.pumpAndSettle();
    expect(actions, isEmpty);
    expect(find.text('Private'), findsNothing);
    expect(trigger, findsOneWidget);
  });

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

  testWidgets('an anchored branch covers its siblings without moving them', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    await tester.pumpWidget(
      _app(
        focus,
        actions,
        entries: const [
          HeroMenuItem(value: _Command.copy, label: 'Copy link'),
          HeroSubMenu(
            label: 'Visibility',
            entries: [
              HeroMenuItem(value: _Command.private, label: 'Private'),
              HeroMenuItem(value: _Command.shared, label: 'Shared'),
            ],
          ),
          HeroMenuItem(value: _Command.delete, label: 'Delete'),
        ],
      ),
    );
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    final delete = find.text('Delete');
    final row = tester.getCenter(delete);
    await tester.tap(find.text('Visibility'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(delete).dy, closeTo(row.dy, 3));
    expect(tester.getCenter(find.text('Shared')).dy, greaterThan(row.dy));
    expect(_hasFlag(tester, 'Copy link', SemanticsFlag.isEnabled), isFalse);

    final copy = find.text('Copy link');
    await tester.tapAt(tester.getCenter(copy));
    await tester.pumpAndSettle();
    expect(actions, isEmpty);
    expect(find.text('Private'), findsNothing);
    expect(_hasFlag(tester, 'Copy link', SemanticsFlag.isEnabled), isTrue);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(actions, [_Command.copy]);
  });

  testWidgets('another submenu can open through a collapsing branch', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    await tester.pumpWidget(
      _app(
        focus,
        actions,
        entries: const [
          HeroSubMenu(
            label: 'Share',
            entries: [
              HeroMenuItem(value: _Command.copy, label: 'Email'),
              HeroMenuItem(value: _Command.shared, label: 'Copy link'),
            ],
          ),
          HeroSubMenu(
            label: 'Export',
            entries: [HeroMenuItem(value: _Command.private, label: 'PDF')],
          ),
        ],
      ),
    );
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    final share = find.text('Share').hitTestable();
    final export = tester.getCenter(find.text('Export'));
    await tester.tap(share);
    await tester.pumpAndSettle();
    expect(find.text('Email').hitTestable(), findsOneWidget);

    await tester.tap(share);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    expect(find.text('Email'), findsOneWidget);
    await tester.tapAt(export);
    await tester.pumpAndSettle();

    expect(find.text('PDF').hitTestable(), findsOneWidget);
    expect(find.text('Email'), findsNothing);
    expect(actions, isEmpty);
  });

  testWidgets('a reopened submenu is above the branch still collapsing', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    await tester.pumpWidget(
      _app(
        focus,
        actions,
        entries: const [
          HeroSubMenu(
            label: 'Share',
            entries: [
              HeroMenuItem(value: _Command.copy, label: 'Email'),
              HeroMenuItem(value: _Command.shared, label: 'Copy link'),
            ],
          ),
          HeroSubMenu(
            label: 'Export',
            entries: [HeroMenuItem(value: _Command.private, label: 'PDF')],
          ),
        ],
      ),
    );
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    final share = tester.getCenter(find.text('Share'));
    final export = tester.getCenter(find.text('Export'));
    await tester.tapAt(share);
    await tester.pumpAndSettle();

    await tester.tapAt(share);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
    await tester.tapAt(export);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
    await tester.tapAt(export);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    await tester.tapAt(share);
    await tester.pump();
    await tester.pump();
    for (var frame = 0; frame < 7; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    final email = find.text('Email');
    expect(find.text('PDF'), findsOneWidget);
    await tester.tapAt(tester.getCenter(email));
    await tester.pumpAndSettle();
    expect(actions, [_Command.copy]);
    expect(email, findsNothing);
  });

  testWidgets('an anchored branch keeps the native content inset in motion', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(_app(focus, []));
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();

    final disclosure = find.text('Visibility');
    final firstItem = find.text('Private');
    double itemDistance() =>
        tester.getCenter(firstItem).dy - tester.getCenter(disclosure).dy;

    await tester.tap(disclosure);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 65));
    final openingDistance = itemDistance();
    await tester.pumpAndSettle();
    final openDistance = itemDistance();
    expect(openingDistance, greaterThan(openDistance + 5));

    await tester.tap(disclosure);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 65));
    expect(itemDistance(), greaterThan(openDistance + 2));
    expect(firstItem.hitTestable(), findsNothing);
    await tester.pumpAndSettle();
    expect(firstItem, findsNothing);
  });

  testWidgets('submenu springs share the native frame limit when reversed', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(_app(focus, []));
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));

    final trigger = find.text('Visibility');
    final sibling = find.text('Copy link');
    final surfaces = find.byType(HeroPopoverSurface);
    final chevron = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is HeroChevronPainter,
    );
    final baseWidth = tester.getSize(surfaces).width;
    final siblingWidth = tester.getRect(sibling).width;

    double panelScale() => tester.getRect(sibling).width / siblingWidth;
    double submenuExtent() {
      final surface = find
          .ancestor(of: find.text('Private'), matching: surfaces)
          .first;
      // The submenu grows 16 logical pixels on each side of its trigger.
      return (tester.getSize(surface).width - (baseWidth - 12)) / 32;
    }

    double chevronProgress() {
      final axis = tester.getTopRight(chevron) - tester.getTopLeft(chevron);
      return 1 + math.atan2(axis.dy, axis.dx) / (math.pi / 2);
    }

    await tester.tap(trigger);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // A single late frame advances each spring by 64 ms, with its own damping.
    expect(panelScale(), closeTo(1 - .02 * .249530, .00003));
    expect(submenuExtent(), closeTo(.325465, .0001));
    expect(chevronProgress(), closeTo(.268629, .0001));

    await tester.tap(trigger);
    await tester.pump();
    expect(panelScale(), closeTo(1 - .02 * .249530, .00003));
    expect(submenuExtent(), closeTo(.325465, .0001));
    expect(chevronProgress(), closeTo(.268629, .0001));
    await tester.pump(const Duration(milliseconds: 48));

    expect(panelScale(), closeTo(1 - .02 * .208910, .00003));
    expect(submenuExtent(), closeTo(.254992, .0001));
    expect(chevronProgress(), closeTo(.221208, .0001));
    await tester.pumpAndSettle();
    expect(find.text('Private'), findsNothing);
    expect(panelScale(), closeTo(1, .00003));
    expect(chevronProgress(), closeTo(0, .0001));
  });

  testWidgets('an open submenu and its parent fade in place on dismissal', (
    tester,
  ) async {
    const capture = ValueKey('menu paint');
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    await tester.pumpWidget(
      RepaintBoundary(key: capture, child: _app(focus, actions)),
    );
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Visibility'));
    await tester.pumpAndSettle();

    final branch = find.text('Visibility');
    final parent = find.text('Copy link');
    final regions = [tester.getRect(branch), tester.getRect(parent)];
    Future<List<int>> ink(List<Rect> areas) async =>
        (await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(capture),
          );
          final image = await boundary.toImage();
          try {
            final pixels = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            return areas.map((area) {
              var darkness = 0;
              for (var y = area.top.ceil(); y < area.bottom.floor(); y++) {
                for (var x = area.left.ceil(); x < area.right.floor(); x++) {
                  darkness = math.max(
                    darkness,
                    255 - pixels.getUint8((y * image.width + x) * 4),
                  );
                }
              }
              return darkness;
            }).toList();
          } finally {
            image.dispose();
          }
        }))!;

    final before = await ink(regions);
    expect(before, everyElement(greaterThan(45)));
    await tester.tap(find.text('Private'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    final middle = [tester.getRect(branch), tester.getRect(parent)];
    final faded = await ink(middle);
    expect(faded[0] / before[0], closeTo(.5, .12));
    expect(faded[1] / before[1], closeTo(.5, .12));
    expect(middle, regions);
    expect(actions, [_Command.private]);

    await tester.pumpAndSettle();
    expect(branch, findsNothing);
    expect(parent, findsNothing);
  });

  testWidgets('submenu content and background fade on separate clocks', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      HeroTheme(appearance: HeroThemeAppearance.glass, child: _app(focus, [])),
    );
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Visibility'));
    await tester.pumpAndSettle();

    final item = find.text('Private');
    final contentFade = find.ancestor(
      of: item,
      matching: find.byType(FadeTransition),
    );
    final backgroundFade = find.ancestor(
      of: find.byType(HeroThemeBackground),
      matching: find.byType(FadeTransition),
    );
    double opacity(Finder finder) =>
        tester.widget<FadeTransition>(finder).opacity.value;
    expect(opacity(contentFade), 1);
    expect(opacity(backgroundFade), 1);

    await tester.tap(find.text('Visibility'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(contentFade), closeTo(7 / 9, .0001));
    expect(opacity(backgroundFade), closeTo(.875, .0001));
    expect(item.hitTestable(), findsNothing);

    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(contentFade), 0);
    expect(opacity(backgroundFade), closeTo(.125, .0001));

    await tester.tap(find.text('Visibility').hitTestable());
    await tester.pump();
    await tester.pump();
    expect(opacity(backgroundFade), 1);
    await tester.pumpAndSettle();
    expect(opacity(contentFade), 1);
    expect(item.hitTestable(), findsOneWidget);
  });

  testWidgets('a held command uses the native scale and recovers on cancel', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final actions = <_Command>[];
    await tester.pumpWidget(_app(focus, actions));
    await tester.tap(find.text('Open actions'));
    await tester.pumpAndSettle();

    Finder fill(Finder row, Color color) => find.ancestor(
      of: row,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == color,
      ),
    );

    final copy = find.text('Copy link');
    final width = tester.getSize(copy).width;
    final press = await tester.startGesture(tester.getCenter(copy));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(tester.getRect(copy).width, closeTo(width * .99, .5));
    await tester.pump(const Duration(milliseconds: 75));
    expect(tester.getRect(copy).width, closeTo(width * .98, .5));
    expect(fill(copy, HeroTokens.light.neutral), findsOneWidget);
    expect(actions, isEmpty);

    await press.cancel();
    await tester.pumpAndSettle();
    expect(tester.getRect(copy).width, closeTo(width, .5));
    expect(fill(copy, HeroTokens.light.neutral), findsNothing);
    expect(actions, isEmpty);

    await tester.tap(find.text('Visibility'));
    await tester.pumpAndSettle();
    final choice = find.text('Private');
    final choiceWidth = tester.getRect(choice).width;
    final nestedPress = await tester.startGesture(tester.getCenter(choice));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getRect(choice).width, closeTo(choiceWidth, .5));
    expect(fill(choice, HeroTokens.light.neutral), findsOneWidget);
    await nestedPress.cancel();
    await tester.pumpAndSettle();
    expect(actions, isEmpty);
  });

  testWidgets(
    'a menu item controls its press scale and highlight independently',
    (tester) async {
      const tint = Color(0xff9b2f4d);
      const enterKey = ValueKey('menu custom entrance');
      const overlayKey = ValueKey('menu overlay');
      final animate = ValueNotifier(true);
      addTearDown(animate.dispose);
      final actions = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: animate,
              builder: (_, enabled, _) => Center(
                child: HeroMenu<String>(
                  closeOnSelect: false,
                  overlay: const ColoredBox(
                    key: overlayKey,
                    color: Colors.black12,
                  ),
                  motion: HeroPopoverMotion(
                    enter: HeroPopoverTransition(
                      duration: const Duration(milliseconds: 40),
                      builder: (_, progress, child) => Opacity(
                        key: enterKey,
                        opacity: progress,
                        child: child,
                      ),
                    ),
                  ),
                  triggerBuilder: (_, open, focus) => TextButton(
                    onPressed: open,
                    focusNode: focus,
                    child: const Text('Open'),
                  ),
                  onAction: actions.add,
                  entries: [
                    HeroMenuItem(
                      value: 'archive',
                      label: 'Archive message',
                      motion: HeroMenuItemMotion(
                        enabled: enabled,
                        scale: .9,
                        scaleDuration: const Duration(milliseconds: 80),
                        scaleCurve: Curves.linear,
                        highlightColor: tint,
                        highlightDuration: const Duration(milliseconds: 200),
                        highlightCurve: Curves.linear,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byKey(overlayKey), findsOneWidget);
      expect(tester.widget<Opacity>(find.byKey(enterKey)).opacity, 1);
      final item = find.text('Archive message');
      final width = tester.getRect(item).width;
      double tintOpacity() => tester
          .widgetList<DecoratedBox>(
            find.ancestor(of: item, matching: find.byType(DecoratedBox)),
          )
          .map((box) => (box.decoration as BoxDecoration).color)
          .whereType<Color>()
          .firstWhere((color) => color.withValues(alpha: 1) == tint)
          .a;

      final press = await tester.startGesture(tester.getCenter(item));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getRect(item).width, closeTo(width * .95, .01));
      expect(tintOpacity(), closeTo(.2, .001));
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getRect(item).width, closeTo(width * .9, .01));
      expect(tintOpacity(), closeTo(.4, .001));
      expect(actions, isEmpty);

      animate.value = false;
      await tester.pumpAndSettle();
      expect(tester.getRect(item).width, closeTo(width, .01));
      expect(tintOpacity(), 1);
      await press.up();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tintOpacity(), 0);
      expect(actions, ['archive']);
    },
  );

  testWidgets(
    'menu rows retain a moving press within the native press region',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final actions = <_Command>[];
      await tester.pumpWidget(_app(focus, actions, closeOnSelect: false));
      await tester.tap(find.text('Open actions'));
      await tester.pumpAndSettle();

      final copy = tester.getRect(
        find.ancestor(
          of: find.text('Copy link'),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.role == SemanticsRole.menuItem,
          ),
        ),
      );
      final outside = Offset(copy.right + 48, copy.center.dy);
      final canceled = await tester.startGesture(copy.center);
      await canceled.moveTo(outside);
      await canceled.up();
      await tester.pumpAndSettle();
      expect(actions, isEmpty);

      final retained = await tester.startGesture(copy.center);
      await retained.moveTo(outside);
      await retained.moveTo(Offset(copy.right + 12, copy.center.dy));
      await retained.up();
      await tester.pumpAndSettle();
      expect(actions, [_Command.copy]);

      final branch = tester.getCenter(find.text('Visibility'));
      final trigger = await tester.startGesture(branch);
      await trigger.moveBy(const Offset(48, 0));
      await trigger.up();
      await tester.pumpAndSettle();
      final choice = find.text('Shared');
      expect(choice, findsOneWidget);

      final nested = await tester.startGesture(tester.getCenter(choice));
      await nested.moveBy(const Offset(48, 0));
      await nested.up();
      await tester.pumpAndSettle();
      expect(actions, [_Command.copy, _Command.shared]);
    },
  );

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
    final firstRow = tester.getCenter(find.text('Copy link'));
    await tester.tap(find.text('Visibility'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Copy link')), firstRow);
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
    final actions = <_Command>[];
    await tester.pumpWidget(
      _app(
        focus,
        actions,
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

    await tester.drag(find.text('Command 3'), const Offset(0, -110));
    await tester.pumpAndSettle();
    expect(find.text('Command 1').hitTestable(), findsNothing);
    expect(actions, isEmpty);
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
