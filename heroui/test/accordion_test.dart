import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/accordion.dart';
import 'package:heroui/src/theme.dart';

const _items = [
  HeroAccordionItem(value: 'a', title: Text('Alpha'), content: Text('A body')),
  HeroAccordionItem(value: 'b', title: Text('Beta'), content: Text('B body')),
  HeroAccordionItem(
    value: 'c',
    title: Text('Gamma'),
    content: Text('C body'),
    disabled: true,
  ),
];

Widget _host(
  Set<String> expanded,
  ValueChanged<Set<String>> onChanged, {
  HeroAccordionSelectionMode mode = HeroAccordionSelectionMode.single,
}) => MaterialApp(
  home: Scaffold(
    body: HeroAccordion<String>(
      items: _items,
      expandedValues: expanded,
      onChanged: onChanged,
      selectionMode: mode,
    ),
  ),
);

// Flutter 3.32 does not yet expose flagsCollection.
bool _hasFlag(SemanticsNode node, SemanticsFlag flag) =>
    // ignore: deprecated_member_use
    node.hasFlag(flag);

void main() {
  testWidgets(
    'touch requests a single replacement without changing owner state',
    (tester) async {
      Set<String>? proposed;
      await tester.pumpWidget(_host({'a'}, (value) => proposed = value));
      await tester.tap(find.text('Beta'));
      await tester.pumpAndSettle();
      expect(proposed, {'b'});
      expect(find.text('A body'), findsOneWidget);
      expect(find.text('B body'), findsNothing);

      await tester.pumpWidget(_host(proposed!, (value) => proposed = value));
      await tester.pumpAndSettle();
      expect(find.text('A body'), findsNothing);
      expect(find.text('B body'), findsOneWidget);
      await tester.tap(find.text('Beta'));
      expect(proposed, isEmpty);
    },
  );

  testWidgets(
    'keyboard preserves another open section and skips disabled triggers',
    (tester) async {
      final semantics = tester.ensureSemantics();
      var expanded = <String>{'a'};
      Widget host() => _host(
        expanded,
        (value) => expanded = value,
        mode: HeroAccordionSelectionMode.multiple,
      );
      final alpha = find.bySemanticsLabel('Alpha');
      final beta = find.bySemanticsLabel('Beta');
      final gamma = find.bySemanticsLabel('Gamma');
      await tester.pumpWidget(host());

      expect(
        _hasFlag(tester.getSemantics(alpha), SemanticsFlag.isExpanded),
        isTrue,
      );
      expect(
        _hasFlag(tester.getSemantics(beta), SemanticsFlag.hasExpandedState),
        isTrue,
      );
      expect(
        _hasFlag(tester.getSemantics(beta), SemanticsFlag.isExpanded),
        isFalse,
      );
      expect(
        _hasFlag(tester.getSemantics(gamma), SemanticsFlag.hasEnabledState),
        isTrue,
      );
      expect(
        _hasFlag(tester.getSemantics(gamma), SemanticsFlag.isEnabled),
        isFalse,
      );
      await tester.tap(find.text('Gamma'));
      expect(expanded, {'a'});

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(
        _hasFlag(tester.getSemantics(alpha), SemanticsFlag.isFocused),
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(
        _hasFlag(tester.getSemantics(beta), SemanticsFlag.isFocused),
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(expanded, {'a', 'b'});
      await tester.pumpWidget(host());
      await tester.pumpAndSettle();
      expect(
        _hasFlag(tester.getSemantics(beta), SemanticsFlag.isExpanded),
        isTrue,
      );
      expect(find.text('A body'), findsOneWidget);
      expect(find.text('B body'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(expanded, {'a'});
      await tester.pumpWidget(host());
      await tester.pumpAndSettle();
      expect(find.text('B body'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(
        _hasFlag(tester.getSemantics(gamma), SemanticsFlag.isFocused),
        isFalse,
      );
      semantics.dispose();
    },
  );

  testWidgets('a non-collapsible surface follows both scoped themes', (
    tester,
  ) async {
    final changes = <Set<String>>[];
    for (final (mode, tokens) in [
      (ThemeMode.light, HeroTokens.light),
      (ThemeMode.dark, HeroTokens.dark),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: HeroTheme(
            mode: mode,
            child: Scaffold(
              body: HeroAccordion<String>(
                items: _items,
                expandedValues: const {'a'},
                onChanged: changes.add,
                variant: HeroAccordionVariant.surface,
                collapsible: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text('Alpha');
      expect(
        DefaultTextStyle.of(tester.element(title)).style.color,
        tokens.foreground,
      );
      expect(
        find.ancestor(
          of: title,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).color == tokens.surface,
          ),
        ),
        findsWidgets,
      );
      await tester.tap(title);
      expect(changes, isEmpty);
      expect(find.text('A body'), findsOneWidget);
    }
    await tester.tap(find.text('Beta'));
    expect(changes, [
      {'b'},
    ]);
  });
}
