import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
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

bool _hasFlag(SemanticsData data, SemanticsFlag flag) =>
    // ignore: deprecated_member_use
    data.hasFlag(flag);

// An unchanged caller from the original single-select API can still use an
// exhaustive switch expression without a default case.
String _legacyPresentationName(HeroSelectPresentation mode) => switch (mode) {
  HeroSelectPresentation.adaptive => 'adaptive',
  HeroSelectPresentation.popover => 'popover',
  HeroSelectPresentation.bottomSheet => 'bottom sheet',
};

void main() {
  for (final closeButton in [true, false]) {
    testWidgets(
      'anchored Select preserves the surrounding dialog action (close button: $closeButton)',
      (tester) async {
        String? result;
        var completed = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: TextButton(
                    onPressed: () async {
                      result = await HeroDialog.show<String>(
                        context,
                        title: const Text('Edit document'),
                        body: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Builder(
                              builder: (context) => TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop<String>('saved'),
                                child: const Text('Save document'),
                              ),
                            ),
                            HeroSelect<int>(
                              label: 'Status',
                              options: const [HeroSelectOption(1, 'Published')],
                              value: null,
                              onChanged: (_) {},
                              presentation: HeroSelectPresentation.popover,
                            ),
                          ],
                        ),
                      );
                      completed = true;
                    },
                    child: const Text('Open dialog'),
                  ),
                );
              },
            ),
          ),
        );
        await tester.tap(
          find.text('Open dialog'),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text('Select an option'),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(find.text('Published'), findsOneWidget);
        await tester.tap(
          closeButton
              ? find.byType(HeroCloseButton)
              : find.text('Save document'),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(completed, isTrue);
        expect(result, closeButton ? null : 'saved');
      },
    );
  }

  testWidgets(
    'outside click keeps focus on an editor outside the Select focus scope',
    (tester) async {
      final editorFocus = FocusNode();
      addTearDown(editorFocus.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TextField(
                  focusNode: editorFocus,
                  decoration: const InputDecoration(labelText: 'Draft editor'),
                ),
                FocusScope(
                  child: HeroSelect<int>(
                    label: 'Status',
                    options: const [HeroSelectOption(1, 'Published')],
                    value: null,
                    onChanged: (_) {},
                    presentation: HeroSelectPresentation.popover,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(
        find.text('Select an option'),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text('Published'), findsOneWidget);
      await tester.tap(
        find.byType(EditableText),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text('Published'), findsNothing);
      expect(editorFocus.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets('Select can reopen after its change callback throws', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final failure = StateError('change failure');
    final errors = <Object>[];
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          options: _options,
          value: null,
          focusNode: focus,
          useDialog: true,
          onChanged: (_) => throw failure,
        ),
      ),
    );
    await runZonedGuarded(() async {
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Square'));
      await tester.pumpAndSettle();
    }, (error, _) => errors.add(error));
    expect(errors, [same(failure)]);
    expect(find.text('Square'), findsNothing);
    expect(focus.hasPrimaryFocus, isTrue);
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsOneWidget);
  });

  test('the original Select presentation switch remains exhaustive', () {
    expect(HeroSelectPresentation.values.map(_legacyPresentationName), [
      'adaptive',
      'popover',
      'bottom sheet',
    ]);
  });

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
              useDialog: true,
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

  testWidgets(
    'adaptive single-select presents for the platform and returns the typed choice',
    (tester) async {
      final updates = <_Shape>[];
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _host(
          HeroSelect<_Shape>(
            label: 'Shape',
            options: _options,
            value: null,
            focusNode: focus,
            onChanged: updates.add,
          ),
        ),
      );
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();

      final mobile =
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      expect(
        find.bySemanticsLabel('Resize sheet'),
        mobile ? findsOneWidget : findsNothing,
      );
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.text('Square'));
      await tester.pumpAndSettle();

      expect(updates, [_Shape.square]);
      expect(find.text('Square'), findsNothing);
      expect(focus.hasFocus, isTrue);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('one outside click switches between anchored Selects', (
    tester,
  ) async {
    final right = FocusNode();
    final outside = FocusNode();
    addTearDown(right.dispose);
    addTearDown(outside.dispose);
    var clicks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 240,
                child: HeroSelect<_Shape>(
                  label: 'First',
                  options: _options,
                  value: _Shape.circle,
                  presentation: HeroSelectPresentation.popover,
                  onChanged: (_) {},
                ),
              ),
              SizedBox(
                width: 240,
                child: HeroSelect<int>(
                  label: 'Second',
                  options: const [
                    HeroSelectOption(1, 'One'),
                    HeroSelectOption(2, 'Two'),
                  ],
                  value: 1,
                  focusNode: right,
                  presentation: HeroSelectPresentation.popover,
                  onChanged: (_) {},
                ),
              ),
              TextButton(
                focusNode: outside,
                onPressed: () {
                  clicks++;
                  outside.requestFocus();
                },
                child: const Text('Outside action'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Circle'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsOneWidget);

    await tester.tap(find.text('One'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsNothing);
    expect(find.text('Two'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Two'), findsNothing);
    expect(right.hasPrimaryFocus, isTrue);

    await tester.tap(find.text('One'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Outside action'),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(clicks, 1);
    expect(outside.hasPrimaryFocus, isTrue);
    expect(find.text('Two'), findsNothing);
  });

  testWidgets('popover arrow navigation skips a disabled option', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final updates = <_Shape>[];
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          options: _options,
          value: null,
          focusNode: focus,
          presentation: HeroSelectPresentation.popover,
          onChanged: updates.add,
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(updates, [_Shape.square]);
    expect(find.text('Square'), findsNothing);
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('adaptive Select uses a sheet for narrow Web touch', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          options: _options,
          value: null,
          focusNode: focus,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.tap(
      find.text('Select an option'),
      kind: PointerDeviceKind.touch,
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Resize sheet'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsNothing);
    expect(focus.hasFocus, isTrue);
  }, skip: !kIsWeb);

  testWidgets('explicit dialog belongs to the root navigator', (tester) async {
    final root = GlobalKey<NavigatorState>();
    final nested = GlobalKey<NavigatorState>();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: root,
        home: Navigator(
          key: nested,
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (_) => Scaffold(
              body: HeroSelect<_Shape>(
                label: 'Shape',
                options: _options,
                value: null,
                useDialog: true,
                focusNode: focus,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    expect(root.currentState!.canPop(), isTrue);
    expect(nested.currentState!.canPop(), isFalse);
    root.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsNothing);
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('sheet Select exposes the shared resize action', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroSelect<_Shape>(
            label: 'Shape',
            options: _options,
            value: null,
            presentation: HeroSelectPresentation.bottomSheet,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    final resize = find.bySemanticsLabel('Resize sheet');
    final before = tester.getTopLeft(resize).dy;
    await tester.drag(resize, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(resize).dy, lessThan(before));
  });

  testWidgets('removing Select under a newer route leaves that route intact', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    final updates = <_Shape>[];
    var visible = true;
    late VoidCallback removeTrigger;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              removeTrigger = () => setState(() => visible = false);
              return visible
                  ? HeroSelect<_Shape>(
                      label: 'Shape',
                      options: _options,
                      value: null,
                      presentation: HeroSelectPresentation.popover,
                      onChanged: updates.add,
                    )
                  : const Text('Home');
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    final observer = navigator.currentState!;
    observer.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('New page'))),
    );
    await tester.pumpAndSettle();
    removeTrigger();
    await tester.pumpAndSettle();
    expect(find.text('New page'), findsOneWidget);
    observer.pop();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Square'), findsNothing);
    expect(updates, isEmpty);
  });

  for (final (name, presentation, useDialog) in [
    ('dialog', HeroSelectPresentation.adaptive, true),
    ('bottom sheet', HeroSelectPresentation.bottomSheet, false),
    ('popover', HeroSelectPresentation.popover, false),
  ]) {
    testWidgets('removing the trigger retires its $name', (tester) async {
      final focus = FocusNode();
      final fallback = FocusNode();
      addTearDown(focus.dispose);
      addTearDown(fallback.dispose);
      final updates = <Set<_Shape>>[];
      late VoidCallback remove;
      var visible = true;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setVisible) {
              remove = () => setVisible(() => visible = false);
              return Column(
                children: [
                  TextButton(
                    autofocus: true,
                    focusNode: fallback,
                    onPressed: () {},
                    child: const Text('Other action'),
                  ),
                  if (visible)
                    HeroSelect<_Shape>.multiple(
                      label: 'Shapes',
                      options: _options,
                      values: const {},
                      focusNode: focus,
                      presentation: presentation,
                      useDialog: useDialog,
                      onChangedMultiple: updates.add,
                    ),
                ],
              );
            },
          ),
        ),
      );
      final overlay = find.text('Square');
      await tester.tap(find.text('Select options'));
      await tester.pumpAndSettle();
      expect(overlay, findsOneWidget);

      // Remove the trigger while the modal still owns keyboard focus. Until
      // its route is gone, a stale option must not deliver a change.
      remove();
      await tester.pump();
      final staleOption = find.text('Square').hitTestable();
      if (staleOption.evaluate().isNotEmpty) {
        await tester.tap(staleOption);
      }
      await tester.pumpAndSettle();

      expect(updates, isEmpty);
      expect(overlay, findsNothing);
      expect(focus.hasFocus, isFalse);
      await tester.tap(find.text('Other action'));
      await tester.pumpAndSettle();
      expect(fallback.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (name, presentation, useDialog) in [
    ('dialog', HeroSelectPresentation.adaptive, true),
    ('bottom sheet', HeroSelectPresentation.bottomSheet, false),
    ('popover', HeroSelectPresentation.popover, false),
  ]) {
    testWidgets(
      'multiple $name exposes option state and restores the placeholder after clearing the last selection',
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
                useDialog: useDialog,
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
          // Read the option's merged semantic node rather than matching a
          // label globally: the trigger can repeat the selected choice.
          final data = tester.getSemantics(option(label)).getSemanticsData();
          expect(data.label, label);
          expect(_hasFlag(data, SemanticsFlag.hasSelectedState), isTrue);
          expect(_hasFlag(data, SemanticsFlag.hasEnabledState), isTrue);
          expect(_hasFlag(data, SemanticsFlag.isSelected), selected);
          expect(_hasFlag(data, SemanticsFlag.isEnabled), enabled);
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
        expect(() => updates.single.add(_Shape.square), throwsUnsupportedError);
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
