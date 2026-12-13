// Flutter 3.32 lacks SemanticsData.flagsCollection.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/tabs.dart';

const _items = [
  HeroTab(value: 'a', label: 'Overview', panel: Text('Project summary')),
  HeroTab(value: 'b', label: 'Activity', panel: Text('Recent activity')),
  HeroTab(
    value: 'c',
    label: 'Archive',
    panel: Text('Archived items'),
    enabled: false,
  ),
];

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('iOS tabs use Dynamic Type and honor a scoped text scale', (
    tester,
  ) async {
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearTextScaleFactorTestValue);
    final strip = find.byType(SingleChildScrollView);
    final label = find.text('Overview');

    await tester.pumpWidget(
      _host(HeroTabs(items: _items, value: 'a', onChanged: (_) {})),
    );
    expect(tester.getSize(strip).height, 42);

    platform.textScaleFactorTestValue = 28 / 17;
    await tester.pumpAndSettle();
    expect(tester.getSize(strip).height, closeTo(61, 1));
    expect(
      tester.widget<Text>(label).textScaler?.scale(16),
      closeTo(28.576, .01),
    );

    await tester.pumpWidget(
      _host(
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.25,
          child: HeroTabs(items: _items, value: 'a', onChanged: (_) {}),
        ),
      ),
    );
    expect(tester.getSize(strip).height, 48);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('semantics focus targets the tab without selecting it', (
    tester,
  ) async {
    final requests = <String>[];
    await tester.pumpWidget(
      _host(HeroTabs(items: _items, value: 'a', onChanged: requests.add)),
    );
    final activity = tester.getSemantics(find.bySemanticsLabel('Activity'));
    expect(
      activity.getSemanticsData().hasAction(SemanticsAction.focus),
      isTrue,
    );
    activity.owner!.performAction(activity.id, SemanticsAction.focus);
    await tester.pump();
    expect(
      activity.getSemanticsData().hasFlag(SemanticsFlag.isFocused),
      isTrue,
    );
    expect(requests, isEmpty);
    final disabled = tester.getSemantics(find.bySemanticsLabel('Archive'));
    expect(
      disabled.getSemanticsData().hasAction(SemanticsAction.focus),
      isFalse,
    );
  });

  testWidgets('tab activation requests a value without changing the panel', (
    tester,
  ) async {
    final requests = <String>[];
    Future<void> show(String value) => tester.pumpWidget(
      _host(HeroTabs(items: _items, value: value, onChanged: requests.add)),
    );

    await show('a');
    expect(find.text('Project summary'), findsOneWidget);
    expect(find.text('Recent activity'), findsNothing);

    await tester.tap(find.text('Activity'));
    await tester.pump();
    expect(requests, ['b']);
    expect(find.text('Project summary'), findsOneWidget);
    expect(find.text('Recent activity'), findsNothing);

    await show('b');
    await tester.pumpAndSettle();
    expect(find.text('Project summary'), findsNothing);
    expect(find.text('Recent activity'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(requests, ['b', 'b']);
    expect(find.text('Recent activity'), findsOneWidget);
  });

  testWidgets(
    'a mobile tap dismisses the soft keyboard before selecting a tab',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final requests = <String>[];
      await tester.pumpWidget(
        _host(
          HeroTabs(
            items: [
              HeroTab(
                value: 'a',
                label: 'Overview',
                panel: TextField(focusNode: focus),
              ),
              _items[1],
              _items[2],
            ],
            value: 'a',
            onChanged: requests.add,
          ),
        ),
      );
      final editor = find.byType(TextField);
      final activity = find.text('Activity');
      await tester.enterText(editor, 'A draft');
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);

      await tester.tap(activity);
      await tester.pump();
      expect(focus.hasFocus, isFalse);
      expect(requests, isEmpty);
      expect(find.text('A draft'), findsOneWidget);

      await tester.tap(activity);
      expect(requests, ['b']);

      await tester.showKeyboard(editor);
      await tester.pump();
      await tester.tap(find.text('Archive'));
      await tester.pump();
      expect(focus.hasFocus, isFalse);
      expect(requests, ['b']);

      tester.view.resetViewInsets();
      await tester.showKeyboard(editor);
      await tester.pump();
      await tester.tap(activity);
      expect(requests, ['b', 'b']);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('releasing near the original tab selects it, not its neighbor', (
    tester,
  ) async {
    final requests = <String>[];
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(HeroTabs(items: _items, value: 'a', onChanged: requests.add)),
    );

    final tab = tester.getRect(find.bySemanticsLabel('Activity'));
    semantics.dispose();
    final pointer = await tester.startGesture(tab.center);
    await pointer.moveTo(tab.centerRight + const Offset(12, 0));
    expect(requests, isEmpty);
    await pointer.up();
    expect(requests, ['b']);
  });

  testWidgets('dragging an overflowing tab strip scrolls without selecting', (
    tester,
  ) async {
    final requests = <String>[];
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 136,
          child: HeroTabs(items: _items, value: 'a', onChanged: requests.add),
        ),
      ),
    );
    await tester.dragFrom(
      tester.getCenter(find.text('Overview')),
      const Offset(-60, 0),
    );
    await tester.pumpAndSettle();
    expect(requests, isEmpty);
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.pixels, greaterThan(0));
  });

  testWidgets(
    'tab triggers retain their vertical padding as text grows',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        _host(HeroTabs(items: _items, value: 'a', onChanged: (_) {})),
      );
      await tester.pumpAndSettle();

      final text = find.text('Activity');
      final tab = tester.getRect(
        find.ancestor(
          of: text,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.role == SemanticsRole.tab,
          ),
        ),
      );
      final label = tester.getRect(text);
      expect(label.top - tab.top, closeTo(6, .01));
      expect(tab.bottom - label.bottom, closeTo(6, .01));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('reordering tabs preserves active indicator and focus identity', (
    tester,
  ) async {
    final requests = <String>[];
    Future<void> show(List<HeroTab<String>> items) => tester.pumpWidget(
      _host(
        HeroTabs(
          items: items,
          value: 'a',
          onChanged: requests.add,
          variant: HeroTabsVariant.secondary,
          indicatorColor: Colors.pink,
        ),
      ),
    );
    final indicator = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == Colors.pink,
    );

    await show(_items);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final initial = tester.getCenter(indicator).dx;
    await show([_items[1], _items[2], _items[0]]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final target = tester.getCenter(find.text('Overview')).dx;
    expect(tester.getCenter(indicator).dx, inExclusiveRange(initial, target));
    await tester.pumpAndSettle();
    expect(tester.getCenter(indicator).dx, target);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(requests, ['b']);
  });

  testWidgets('a removed trigger retains its last measured indicator bounds', (
    tester,
  ) async {
    Future<void> show(List<HeroTab<String>> items, String value) =>
        tester.pumpWidget(
          _host(
            HeroTabs(
              items: items,
              value: value,
              onChanged: (_) {},
              variant: HeroTabsVariant.secondary,
              scrollAlign: HeroTabsScrollAlign.none,
              indicatorColor: Colors.pink,
            ),
          ),
        );
    final indicator = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == Colors.pink,
    );

    await show(_items, 'b');
    await tester.pumpAndSettle();
    final initial = tester.getRect(indicator);
    await show([_items[0], _items[2]], 'b');
    await tester.pumpAndSettle();
    expect(find.text('Activity'), findsNothing);
    expect(tester.getRect(indicator), initial);

    await show([_items[0], _items[2]], 'a');
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(indicator).dx,
      tester.getCenter(find.text('Overview')).dx,
    );
    await show([_items[0], _items[2]], 'b');
    await tester.pumpAndSettle();
    expect(tester.getRect(indicator), initial);

    await show([_items[1], _items[0], _items[2]], 'b');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final target = tester.getCenter(find.text('Activity')).dx;
    expect(
      tester.getCenter(indicator).dx,
      inExclusiveRange(target, initial.center.dx),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(indicator).dx, target);
  });

  testWidgets('independent panels keep their state when triggers are removed', (
    tester,
  ) async {
    const editor = Key('input');
    final panels = <String, Widget>{'b': TextFormField(key: editor)};
    Future<void> show(List<HeroTab<String>> items, String value) =>
        tester.pumpWidget(
          _host(
            HeroTabs(
              items: items,
              value: value,
              onChanged: (_) {},
              expands: true,
              panels: panels,
              animatePanel: false,
            ),
          ),
        );

    await show(_items, 'b');
    await tester.enterText(find.byKey(editor), 'unsaved');
    final field = tester.state<FormFieldState<String>>(find.byKey(editor));

    await show([_items[0]], 'b');
    expect(find.text('Activity'), findsNothing);
    expect(
      tester.state<FormFieldState<String>>(find.byKey(editor)),
      same(field),
    );
    expect(field.value, 'unsaved');

    await show([], 'b');
    expect(
      tester.state<FormFieldState<String>>(find.byKey(editor)),
      same(field),
    );
    expect(field.value, 'unsaved');

    await show(_items, 'b');
    expect(
      tester.state<FormFieldState<String>>(find.byKey(editor)),
      same(field),
    );
    expect(field.value, 'unsaved');

    await show(_items, 'a');
    expect(find.byKey(editor), findsNothing);
    expect(find.text('Project summary'), findsNothing);
    expect(find.text('Overview'), findsOneWidget);
  });

  testWidgets('expanded tabs keep a gap between their touch targets', (
    tester,
  ) async {
    final requests = <String>[];
    final items = _items.take(2).toList();
    final strip = find.byType(SingleChildScrollView);
    Finder tab(String label) =>
        find.descendant(of: strip, matching: find.bySemanticsLabel(label));

    for (final showSeparators in [false, true]) {
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 260,
            child: HeroTabs(
              items: items,
              value: 'a',
              onChanged: requests.add,
              expands: true,
              listPadding: EdgeInsets.zero,
              showSeparators: showSeparators,
            ),
          ),
        ),
      );
      final bounds = tester.getRect(strip);
      final first = tester.getRect(tab('Overview'));
      final last = tester.getRect(tab('Activity'));
      await tester.tapAt(bounds.center);
      expect(requests, isEmpty);
      expect(first.left, bounds.left);
      expect(last.right, bounds.right);
      expect(last.left - first.right, showSeparators ? 9 : 4);

      await tester.tapAt(last.center);
      expect(requests, ['b']);
      requests.clear();
    }
  });

  testWidgets('tab separators have independent visibility and timing', (
    tester,
  ) async {
    const firstKey = ValueKey('first separator');
    const secondKey = ValueKey('second separator');
    const items = [
      HeroTab(
        value: 'a',
        label: 'Overview',
        panel: Text('Project summary'),
        separatorAfter: HeroTabsSeparator(
          hiddenFor: {'c'},
          hiddenOpacity: .2,
          visibleOpacity: .8,
          duration: Duration(milliseconds: 400),
          curve: Curves.linear,
          width: 3,
          height: 16,
          child: ColoredBox(key: firstKey, color: Colors.orange),
        ),
      ),
      HeroTab(
        value: 'b',
        label: 'Activity',
        panel: Text('Recent activity'),
        separatorAfter: HeroTabsSeparator(
          alwaysVisible: true,
          visibleOpacity: .5,
          width: 2,
          child: ColoredBox(key: secondKey, color: Colors.pink),
        ),
      ),
      HeroTab(value: 'c', label: 'Archive', panel: Text('Archived items')),
    ];
    final strip = find.byType(SingleChildScrollView);
    Finder tab(String label) =>
        find.descendant(of: strip, matching: find.bySemanticsLabel(label));
    double opacity(Key key) => tester
        .widget<FadeTransition>(
          find.byWidgetPredicate((widget) {
            final child = widget is FadeTransition ? widget.child : null;
            return child is SizedBox && child.child?.key == key;
          }),
        )
        .opacity
        .value;
    Future<void> show(String value, {bool animate = true}) => tester.pumpWidget(
      _host(
        SizedBox(
          width: 281,
          child: HeroTabs(
            items: items,
            value: value,
            onChanged: (_) {},
            expands: true,
            listPadding: EdgeInsets.zero,
            animate: animate,
          ),
        ),
      ),
    );

    await show('a');
    final first = tester.getRect(tab('Overview'));
    final middle = tester.getRect(tab('Activity'));
    final last = tester.getRect(tab('Archive'));
    expect(tester.getSize(find.byKey(firstKey)), const Size(3, 16));
    expect(middle.left - first.right, 11);
    expect(last.left - middle.right, 10);
    expect(last.right, tester.getRect(strip).right);
    expect(opacity(firstKey), .8);
    expect(opacity(secondKey), 1);

    await show('c');
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(firstKey), closeTo(.65, .001));
    expect(opacity(secondKey), 1);
    await show('a');
    expect(opacity(firstKey), closeTo(.65, .001));
    await tester.pump(const Duration(milliseconds: 200));
    expect(opacity(firstKey), closeTo(.725, .001));

    await show('c');
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(firstKey), inExclusiveRange(.2, .725));
    final child = tester.element(find.byKey(firstKey));
    await show('c', animate: false);
    expect(opacity(firstKey), .2);
    expect(opacity(secondKey), 1);
    expect(tester.element(find.byKey(firstKey)), same(child));
  });

  testWidgets('keyboard enters selected tab and skips disabled tabs', (
    tester,
  ) async {
    final requests = <String>[];
    final before = FocusNode();
    final after = FocusNode();
    addTearDown(before.dispose);
    addTearDown(after.dispose);
    var value = 'b';
    await tester.pumpWidget(
      _host(
        Column(
          children: [
            TextButton(
              focusNode: before,
              onPressed: () {},
              child: const Text('Before'),
            ),
            StatefulBuilder(
              builder: (context, setState) => HeroTabs(
                items: _items,
                value: value,
                onChanged: (next) => setState(() {
                  requests.add(next);
                  value = next;
                }),
              ),
            ),
            TextButton(
              focusNode: after,
              onPressed: () {},
              child: const Text('After'),
            ),
          ],
        ),
      ),
    );
    before.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(
      find.semantics.byPredicate((node) {
        final data = node.getSemanticsData();
        return data.role == SemanticsRole.tab &&
            data.label == 'Activity' &&
            data.hasFlag(SemanticsFlag.isFocused);
      }),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(requests, ['a']);
    expect(find.text('Project summary'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(requests, ['a', 'b']);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(after.hasPrimaryFocus, isTrue);
  });
  testWidgets('the selected tab controls the only labeled panel', (
    tester,
  ) async {
    final requests = <String>[];
    Future<void> show(String value) => tester.pumpWidget(
      _host(
        HeroTabs(
          items: _items,
          value: value,
          onChanged: requests.add,
          semanticLabel: 'Project sections',
        ),
      ),
    );

    SemanticsFinder node(String label, SemanticsRole role) =>
        find.semantics.byPredicate((node) {
          final data = node.getSemanticsData();
          return data.label == label && data.role == role;
        });
    SemanticsData tab(String label) =>
        node(label, SemanticsRole.tab).evaluate().single.getSemanticsData();
    SemanticsFinder panel(String label) => node(label, SemanticsRole.tabPanel);
    await show('a');
    expect(node('Project sections', SemanticsRole.tabBar), findsOneWidget);
    final overview = tab('Overview');
    expect(overview.hasFlag(SemanticsFlag.isSelected), isTrue);
    expect(overview.controlsNodes, {
      panel('Overview').evaluate().single.getSemanticsData().identifier,
    });
    expect(panel('Activity'), findsNothing);
    expect(tab('Archive').hasFlag(SemanticsFlag.isEnabled), isFalse);
    expect(tab('Archive').hasAction(SemanticsAction.tap), isFalse);
    await tester.tap(find.text('Archive'));
    expect(requests, isEmpty);

    await show('b');
    expect(tab('Activity').hasFlag(SemanticsFlag.isSelected), isTrue);
    expect(tab('Activity').controlsNodes, {
      panel('Activity').evaluate().single.getSemanticsData().identifier,
    });
    expect(tab('Overview').hasFlag(SemanticsFlag.isSelected), isFalse);
    expect(panel('Overview'), findsNothing);
    expect(find.text('Project summary'), findsOneWidget);
    expect(find.text('Project summary').hitTestable(), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Project summary'), findsNothing);
  });

  testWidgets('the underline slides and reverses toward the selected tab', (
    tester,
  ) async {
    Future<void> show(String value) => tester.pumpWidget(
      _host(
        HeroTabs(
          items: _items,
          value: value,
          onChanged: (_) {},
          variant: HeroTabsVariant.secondary,
          indicatorColor: Colors.pink,
        ),
      ),
    );
    final indicator = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == Colors.pink,
    );

    await show('a');
    await tester.pumpAndSettle();
    final start = tester.getCenter(indicator).dx;
    expect(start, tester.getCenter(find.text('Overview')).dx);
    await show('b');
    await tester.pump(const Duration(milliseconds: 50));
    final moving = tester.getCenter(indicator).dx;
    final target = tester.getCenter(find.text('Activity')).dx;
    expect(moving, greaterThan(start));
    expect(moving, lessThan(target));
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pump(const Duration(milliseconds: 13));
    expect(tester.getCenter(indicator).dx, greaterThan(target));
    await tester.pumpAndSettle();
    expect(tester.getCenter(indicator).dx, target);

    await show('a');
    await tester.pump(const Duration(milliseconds: 50));
    final interrupted = tester.getCenter(indicator).dx;
    expect(interrupted, lessThan(target));

    await show('b');
    expect(tester.getCenter(indicator).dx, closeTo(interrupted, .01));
    await tester.pump(const Duration(milliseconds: 8));
    expect(tester.getCenter(indicator).dx, greaterThan(interrupted));
    await tester.pumpAndSettle();
    expect(tester.getCenter(indicator).dx, target);
  });

  testWidgets('indicator retargets each measured property independently', (
    tester,
  ) async {
    const items = [
      HeroTab(value: 'a', label: 'First', panel: Text('First panel')),
      HeroTab(
        value: 'b',
        label: 'Second wider\nlabel',
        panel: Text('Second panel'),
      ),
    ];
    Future<void> show(String value, {bool animateIndicator = true}) =>
        tester.pumpWidget(
          _host(
            HeroTabs(
              items: items,
              value: value,
              onChanged: (_) {},
              indicatorColor: Colors.pink,
              scrollAlign: HeroTabsScrollAlign.none,
              indicatorAnimation: HeroTabsIndicatorAnimation(
                enabled: animateIndicator,
                width: const HeroTabsIndicatorMotion.timing(
                  duration: Duration(milliseconds: 100),
                  curve: Curves.linear,
                ),
                height: const HeroTabsIndicatorMotion.timing(
                  duration: Duration.zero,
                ),
                translateX: const HeroTabsIndicatorMotion.timing(
                  duration: Duration(milliseconds: 200),
                  curve: Curves.linear,
                ),
              ),
            ),
          ),
        );
    final indicator = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is ShapeDecoration &&
          (widget.decoration as ShapeDecoration).color == Colors.pink,
    );
    Rect bounds() => tester.getRect(indicator);

    await show('a');
    await tester.pumpAndSettle();
    final first = bounds();
    await show('b', animateIndicator: false);
    final second = bounds();
    expect(second.left, greaterThan(first.left));
    expect(second.width, greaterThan(first.width));
    expect(second.height, greaterThan(first.height));
    await show('a', animateIndicator: false);

    await show('b');
    expect(bounds().height, second.height);
    await tester.pump(const Duration(milliseconds: 50));
    final interrupted = bounds();
    expect(
      interrupted.left,
      closeTo(first.left + (second.left - first.left) / 4, .01),
    );
    expect(interrupted.width, closeTo((first.width + second.width) / 2, .01));
    expect(interrupted.height, second.height);

    await show('a');
    expect(bounds().left, closeTo(interrupted.left, .01));
    expect(bounds().width, closeTo(interrupted.width, .01));
    expect(bounds().height, first.height);
    await tester.pump(const Duration(milliseconds: 50));
    expect(bounds().left, inExclusiveRange(first.left, interrupted.left));
    expect(bounds().width, inExclusiveRange(first.width, interrupted.width));

    await show('a', animateIndicator: false);
    expect(bounds(), first);
    await tester.pumpAndSettle();
  });

  for (final variant in HeroTabsVariant.values) {
    testWidgets(
      'a ${variant.name} indicator grows back after an unavailable selection',
      (tester) async {
        const timing = HeroTabsIndicatorMotion.timing(
          duration: Duration(milliseconds: 200),
          curve: Curves.linear,
        );
        Future<void> show(String value) => tester.pumpWidget(
          _host(
            HeroTabs(
              items: _items,
              variant: variant,
              value: value,
              onChanged: (_) {},
              indicatorColor: Colors.pink,
              animatePanel: false,
              scrollAlign: HeroTabsScrollAlign.none,
              indicatorAnimation: const HeroTabsIndicatorAnimation(
                width: timing,
                height: timing,
                translateX: timing,
              ),
            ),
          ),
        );
        final indicator = find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              switch (widget.decoration) {
                ShapeDecoration(:final color) ||
                BoxDecoration(:final color) => color == Colors.pink,
                _ => false,
              },
        );

        await show('unavailable');
        expect(indicator, findsNothing);
        await show('a');
        expect(tester.getSize(indicator).height, greaterThan(0));
        expect(
          tester.getCenter(indicator).dx,
          tester.getCenter(find.text('Overview')).dx,
        );
        await show('unavailable');
        expect(indicator, findsNothing);

        await show('b');
        expect(tester.getSize(indicator), Size.zero);
        await tester.pump(const Duration(milliseconds: 60));
        final moving = tester.getRect(indicator);
        await tester.pumpAndSettle();
        final settled = tester.getRect(indicator);
        expect(moving.width, closeTo(settled.width * .3, .01));
        expect(moving.height, closeTo(settled.height * .3, .01));
        expect(moving.left, lessThan(settled.left));
        if (variant == HeroTabsVariant.secondary) {
          expect(moving.bottom, settled.bottom);
        }
        expect(settled.center.dx, tester.getCenter(find.text('Activity')).dx);
      },
    );
  }

  testWidgets(
    'the underline stays at the strip bottom with unequal tab heights',
    (tester) async {
      Future<void> show(String value, {required bool wrapped}) =>
          tester.pumpWidget(
            _host(
              HeroTabs(
                variant: HeroTabsVariant.secondary,
                items: [
                  const HeroTab(
                    value: 'a',
                    label: 'Overview',
                    panel: SizedBox.shrink(),
                  ),
                  HeroTab(
                    value: 'b',
                    label: wrapped ? 'Detailed\nActivity' : 'Detailed',
                    panel: const SizedBox.shrink(),
                  ),
                ],
                value: value,
                scrollAlign: HeroTabsScrollAlign.none,
                onChanged: (_) {},
                indicatorColor: Colors.pink,
                animatePanel: false,
              ),
            ),
          );
      final indicator = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == Colors.pink,
      );
      final strip = find.byType(SingleChildScrollView);

      await show('a', wrapped: false);
      await tester.pumpAndSettle();
      final compactBottom = tester.getRect(strip).bottom;
      expect(tester.getRect(indicator).bottom, compactBottom);

      await show('a', wrapped: true);
      await tester.pumpAndSettle();
      final tallBottom = tester.getRect(strip).bottom;
      expect(tallBottom, greaterThan(compactBottom));
      final start = tester.getRect(indicator);
      expect(start.bottom, tallBottom);

      await show('b', wrapped: true);
      await tester.pump(const Duration(milliseconds: 50));
      final moving = tester.getRect(indicator);
      expect(moving.left, greaterThan(start.left));
      expect(moving.bottom, tallBottom);
      await tester.pumpAndSettle();
      expect(tester.getRect(indicator).bottom, tallBottom);
    },
  );

  testWidgets('panel height follows Native easing and retargets in place', (
    tester,
  ) async {
    const frame = Key('panel frame');
    final items = [
      for (final (label, height) in [
        ('Short', 100.0),
        ('Tall', 300.0),
        ('Medium', 200.0),
      ])
        HeroTab(
          value: label,
          label: label,
          panel: SizedBox(height: height),
        ),
    ];

    Future<void> select(String value) => tester.pumpWidget(
      _host(
        HeroTabs(
          items: items,
          value: value,
          onChanged: (_) {},
          panelBuilder: (_, panel) => SizedBox(key: frame, child: panel),
        ),
      ),
    );
    double height() => tester.getSize(find.byKey(frame)).height;

    await select('Short');
    await tester.pumpAndSettle();
    expect(height(), 100);
    await select('Tall');
    await tester.pump(const Duration(milliseconds: 50));
    final growing = height();

    await select('Short');
    expect(height(), closeTo(growing, .01));
    await select('Medium');
    expect(height(), closeTo(growing, .01));
    expect(growing, closeTo(125, .01));
    await tester.pump(const Duration(milliseconds: 50));
    expect(height(), closeTo(134.375, .01));
    await tester.pumpAndSettle();
    expect(height(), 200);
  });

  testWidgets('an interrupted panel plays a full exit when a tab is reopened', (
    tester,
  ) async {
    final summary = GlobalKey();
    final items = [
      HeroTab(
        value: 'a',
        label: 'Overview',
        panel: Text('Summary', key: summary),
      ),
      const HeroTab(
        value: 'b',
        label: 'Activity',
        panel: Text('Activity feed'),
      ),
    ];
    Future<void> select(String value) => tester.pumpWidget(
      _host(HeroTabs(items: items, value: value, onChanged: (_) {})),
    );
    final feed = find.text('Activity feed', skipOffstage: false);
    double opacity() => tester
        .element(feed)
        .findAncestorWidgetOfExactType<FadeTransition>()!
        .opacity
        .value;

    await select('a');
    await tester.pumpAndSettle();
    await select('b');
    await tester.pump(const Duration(milliseconds: 80));
    expect(opacity(), closeTo(.32, .001));
    await select('a');
    expect(find.byKey(summary), findsOneWidget);
    expect(opacity(), 1);
    expect(feed.hitTestable(), findsNothing);

    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(), closeTo(.5, .001));
    await tester.pump(const Duration(milliseconds: 101));
    expect(feed, findsNothing);
    expect(find.byKey(summary), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('external selection reveals an offscreen active tab', (
    tester,
  ) async {
    final items = List.generate(
      12,
      (index) => HeroTab(
        value: index,
        label: 'Section ${index + 1}',
        panel: Text('Panel ${index + 1}'),
      ),
    );
    Future<void> show(
      int value, {
      HeroTabsScrollAlign alignment = HeroTabsScrollAlign.center,
    }) async {
      await tester.pumpWidget(
        _host(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 240,
              child: HeroTabs(
                items: items,
                value: value,
                scrollAlign: alignment,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
    }

    await show(0);
    await tester.pumpAndSettle();
    final scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;
    expect(find.text('Section 1').hitTestable(), findsOneWidget);
    expect(find.text('Section 12').hitTestable(), findsNothing);

    await show(11);
    await show(0);
    await tester.pump(const Duration(milliseconds: 60));
    expect(scroll.offset, 0);
    await tester.pumpAndSettle();

    await show(11);
    await tester.pump();
    expect(scroll.offset, 0);
    await tester.pump(const Duration(milliseconds: 60));
    final moving = scroll.offset;
    expect(moving, greaterThan(0));
    expect(moving, lessThan(scroll.position.maxScrollExtent));
    await tester.pumpAndSettle();
    expect(find.text('Panel 12'), findsOneWidget);
    expect(find.text('Section 12').hitTestable(), findsOneWidget);
    final revealed = scroll.offset;
    await show(0, alignment: HeroTabsScrollAlign.none);
    await tester.pumpAndSettle();
    expect(scroll.offset, revealed);
    expect(find.text('Panel 1'), findsOneWidget);
  });

  testWidgets('a visible tab can interrupt an animated Android reveal', (
    tester,
  ) async {
    final items = List.generate(
      12,
      (index) => HeroTab(
        value: index,
        label: 'Section ${index + 1}',
        panel: Text('Panel ${index + 1}'),
      ),
    );
    final changes = <int>[];
    var value = 0;
    late StateSetter update;
    await tester.pumpWidget(
      _host(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (_, setState) {
                update = setState;
                return HeroTabs(
                  items: items,
                  value: value,
                  onChanged: (next) {
                    changes.add(next);
                    setState(() => value = next);
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final strip = find.byType(SingleChildScrollView);
    final scroll = tester.widget<SingleChildScrollView>(strip).controller!;
    update(() => value = 11);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(scroll.offset, inExclusiveRange(0, scroll.position.maxScrollExtent));

    final target = find.text('Section 3');
    final center = tester.getCenter(target);
    expect(tester.getRect(strip).contains(center), isTrue);
    await tester.tapAt(center);
    await tester.pumpAndSettle();
    expect(changes, [2]);
    expect(find.text('Panel 3'), findsOneWidget);
    expect(target.hitTestable(), findsOneWidget);

    update(() => value = 11);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final beforeTouch = scroll.offset;
    final drag = await tester.startGesture(tester.getCenter(strip));
    await tester.pump(const Duration(milliseconds: 32));
    final beforeDrag = scroll.offset;
    expect(beforeDrag, greaterThan(beforeTouch));
    await drag.moveBy(const Offset(28, 0));
    await drag.moveBy(const Offset(30, 0));
    await tester.pump();
    expect(scroll.offset, lessThan(beforeDrag));
    await drag.up();
    await tester.pumpAndSettle();
    expect(scroll.offset, lessThan(scroll.position.maxScrollExtent));
    expect(changes, [2]);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('primary tabs center from inside the list inset', (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var value = 'a';
    await tester.pumpWidget(
      _host(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: StatefulBuilder(
            builder: (_, setState) => HeroTabs(
              items: _items,
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );
    final activity = find.text('Activity');
    await tester.tap(activity);
    await tester.pumpAndSettle();
    expect(find.text('Recent activity'), findsOneWidget);
    expect(tester.getCenter(activity).dx, closeTo(224, .1));
  });
}
