// Flutter 3.32 lacks SemanticsData.flagsCollection.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:heroui/src/theme.dart';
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
    expect(find.text('Project summary'), findsNothing);
    expect(find.text('Recent activity'), findsOneWidget);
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
  });

  testWidgets('the underline appears only on the selected tab', (tester) async {
    Future<void> show(String value) => tester.pumpWidget(
      _host(
        HeroTabs(
          items: _items,
          value: value,
          onChanged: (_) {},
          variant: HeroTabsVariant.secondary,
        ),
      ),
    );
    final underline = find.byWidgetPredicate((widget) {
      if (widget is! DecoratedBox || widget.decoration is! BoxDecoration) {
        return false;
      }
      final border = (widget.decoration as BoxDecoration).border;
      return border is Border &&
          border.bottom.color == HeroTokens.light.accent &&
          border.bottom.width == 2 &&
          border.top == BorderSide.none;
    });

    await show('a');
    expect(
      find.ancestor(of: find.text('Overview'), matching: underline),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: find.text('Activity'), matching: underline),
      findsNothing,
    );
    await show('b');
    expect(
      find.ancestor(of: find.text('Activity'), matching: underline),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: find.text('Overview'), matching: underline),
      findsNothing,
    );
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
    Future<void> show(int value) async {
      await tester.pumpWidget(
        _host(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 240,
              child: HeroTabs(items: items, value: value, onChanged: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(0);
    expect(find.text('Section 1').hitTestable(), findsOneWidget);
    expect(find.text('Section 12').hitTestable(), findsNothing);
    await show(11);
    expect(find.text('Panel 12'), findsOneWidget);
    expect(find.text('Section 12').hitTestable(), findsOneWidget);
  });
}
