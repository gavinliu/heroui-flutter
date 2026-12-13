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
  List<HeroAccordionItem<String>> items = _items,
  HeroAccordionSelectionMode mode = HeroAccordionSelectionMode.single,
  bool scaleTitleOnPress = false,
  bool animateLayout = true,
}) => MaterialApp(
  home: Scaffold(
    body: HeroAccordion<String>(
      items: items,
      expandedValues: expanded,
      onChanged: onChanged,
      selectionMode: mode,
      scaleTitleOnPress: scaleTitleOnPress,
      animateLayout: animateLayout,
    ),
  ),
);

// Flutter 3.32 does not yet expose flagsCollection.
bool _hasFlag(SemanticsNode node, SemanticsFlag flag) =>
    // ignore: deprecated_member_use
    node.hasFlag(flag);

void main() {
  testWidgets('an uncontrolled accordion owns its expansion across rebuilds', (
    tester,
  ) async {
    final changes = <Set<String>>[];
    Future<void> pump({
      Set<String> initial = const {'a'},
      Set<String>? controlled,
      bool enabled = true,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroAccordion<String>(
            items: _items,
            expandedValues: controlled,
            defaultExpandedValues: initial,
            onChanged: changes.add,
            enabled: enabled,
            animate: false,
          ),
        ),
      ),
    );

    await pump();
    expect(find.text('A body'), findsOneWidget);
    expect(changes, isEmpty);

    await tester.tap(find.text('Beta'));
    await tester.pump();
    expect(find.text('A body'), findsNothing);
    expect(find.text('B body'), findsOneWidget);
    expect(changes, [
      {'b'},
    ]);

    await pump(initial: {'c'}, enabled: false);
    await tester.tap(find.text('Alpha'));
    await tester.pump();
    expect(find.text('B body'), findsOneWidget);
    expect(changes, hasLength(1));

    await pump(controlled: {'a'});
    expect(find.text('A body'), findsOneWidget);
    await pump();
    expect(find.text('A body'), findsNothing);
    expect(find.text('B body'), findsNothing);
    expect(changes, hasLength(1));
  });

  testWidgets('uncontrolled multiple expansion does not require a callback', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HeroAccordion<String>(
            items: _items,
            defaultExpandedValues: {'a'},
            selectionMode: HeroAccordionSelectionMode.multiple,
            collapsible: false,
            animate: false,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Beta'));
    await tester.tap(find.text('Alpha'));
    await tester.tap(find.text('Gamma'));
    await tester.pump();
    expect(find.text('A body'), findsOneWidget);
    expect(find.text('B body'), findsOneWidget);
    expect(find.text('C body'), findsNothing);
  });

  testWidgets('dragging within a trigger toggles it on release', (
    tester,
  ) async {
    final requests = <Set<String>>[];
    await tester.pumpWidget(_host({}, requests.add));
    final pointer = await tester.startGesture(
      tester.getCenter(find.text('Alpha')),
    );
    await pointer.moveBy(const Offset(64, 0));
    expect(requests, isEmpty);
    await pointer.up();
    expect(requests, [
      {'a'},
    ]);
  });

  testWidgets('layout reverses immediately when a disclosure closes', (
    tester,
  ) async {
    const items = [
      HeroAccordionItem(
        value: 'a',
        title: Text('Alpha'),
        content: SizedBox(height: 80),
      ),
      HeroAccordionItem(
        value: 'b',
        title: Text('Beta'),
        content: Text('B body'),
      ),
    ];
    Widget host(bool expanded, {bool animate = true}) => MaterialApp(
      home: Scaffold(
        body: HeroAccordion<String>(
          items: items,
          expandedValues: expanded ? const {'a'} : const {},
          animate: animate,
          onChanged: (_) {},
        ),
      ),
    );
    double followingRow() => tester.getTopLeft(find.text('Beta')).dy;

    await tester.pumpWidget(host(false));
    final closed = followingRow();
    await tester.pumpWidget(host(true));
    await tester.pump(const Duration(milliseconds: 50));
    final running = followingRow();
    expect(running - closed, inInclusiveRange(24, 30));

    await tester.pumpWidget(
      host(false),
      duration: const Duration(milliseconds: 16),
    );
    expect(followingRow(), closeTo(running, .1));
    await tester.pump(const Duration(milliseconds: 8));
    expect(followingRow(), lessThan(running));

    await tester.pumpWidget(host(false, animate: false));
    expect(followingRow(), closeTo(closed, .1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('open content size changes retarget the layout spring', (
    tester,
  ) async {
    Widget host(double height) => MaterialApp(
      home: Scaffold(
        body: HeroAccordion<String>(
          items: [
            HeroAccordionItem(
              value: 'a',
              title: const Text('Alpha'),
              content: SizedBox(height: height),
            ),
            _items[1],
          ],
          expandedValues: const {'a'},
          onChanged: (_) {},
        ),
      ),
    );
    double followingRow() => tester.getTopLeft(find.text('Beta')).dy;

    await tester.pumpWidget(host(40));
    final initial = followingRow();

    await tester.pumpWidget(host(120));
    expect(followingRow(), initial);
    await tester.pump(const Duration(milliseconds: 50));
    final growing = followingRow();
    expect(growing - initial, inInclusiveRange(20, 25));

    await tester.pumpWidget(host(20));
    expect(followingRow(), growing);
    await tester.pump(const Duration(milliseconds: 8));
    expect(followingRow(), lessThan(growing));
    await tester.pumpAndSettle();
    expect(followingRow(), closeTo(initial - 20, .1));
  });

  testWidgets('interrupted panels fade out and then replay their entrance', (
    tester,
  ) async {
    final contentKey = GlobalKey();
    Widget host(bool expanded) => _host(
      expanded ? const {'a'} : const {},
      (_) {},
      items: [
        HeroAccordionItem(
          value: 'a',
          title: const Text('Alpha'),
          content: Text('A body', key: contentKey),
        ),
        ..._items.skip(1),
      ],
    );
    double opacity() {
      final fades = find.ancestor(
        of: find.text('A body'),
        matching: find.byType(FadeTransition),
      );
      return tester.widget<FadeTransition>(fades.first).opacity.value;
    }

    await tester.pumpWidget(host(false));
    await tester.pumpWidget(host(true));
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(), inExclusiveRange(0, 1));

    await tester.pumpWidget(host(false));
    expect(opacity(), 1);
    await tester.pump(const Duration(milliseconds: 90));
    expect(opacity(), inExclusiveRange(0, 1));

    await tester.pumpWidget(host(true));
    expect(opacity(), 0);
    final snapshots = find.byType(RawImage);
    final snapshot = tester.widget<FadeTransition>(
      find.ancestor(of: snapshots, matching: find.byType(FadeTransition)).first,
    );
    final exitingOpacity = snapshot.opacity.value;
    expect(exitingOpacity, greaterThan(0));
    expect(find.byKey(contentKey), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 35));
    expect(opacity(), greaterThan(0));
    expect(exitingOpacity - snapshot.opacity.value, greaterThan(0));
    expect(snapshot.opacity.value, greaterThan(0));

    await tester.pumpWidget(host(false));
    await tester.pump(const Duration(milliseconds: 35));
    await tester.pumpWidget(host(true));
    expect(snapshots, findsNWidgets(2));
    expect(find.byKey(contentKey), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 55));
    expect(snapshots, findsOneWidget);
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    expect(snapshots, findsNothing);
  });

  testWidgets('reopening can reuse a key in the transition wrapper', (
    tester,
  ) async {
    final transitionKey = GlobalKey();
    Widget host(bool expanded) => _host(
      expanded ? const {'a'} : const {},
      (_) {},
      items: [
        HeroAccordionItem(
          value: 'a',
          title: const Text('Alpha'),
          content: const Text('A body'),
          contentTransition: (_, opacity, child) => FadeTransition(
            key: transitionKey,
            opacity: opacity,
            child: child,
          ),
        ),
      ],
    );

    await tester.pumpWidget(host(true));
    await tester.pumpAndSettle();
    await tester.pumpWidget(host(false));
    await tester.pump(const Duration(milliseconds: 70));
    await tester.pumpWidget(host(true));

    expect(find.byKey(transitionKey), findsOneWidget);
    expect(find.byType(RawImage), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.byType(RawImage), findsNothing);
    expect(find.text('A body'), findsOneWidget);
  });

  testWidgets('a custom exit keeps its timing during a new entrance', (
    tester,
  ) async {
    const enter = ValueKey('custom entrance');
    const exit = ValueKey('custom exit');
    final body = GlobalKey();
    Future<void> show(bool expanded, {bool animateContent = true}) =>
        tester.pumpWidget(
          _host(
            expanded ? {'a'} : {},
            (_) {},
            items: [
              HeroAccordionItem(
                value: 'a',
                title: const Text('Alpha'),
                content: Text('A body', key: body),
                animateContent: animateContent,
                contentEnterCurve: Curves.linear,
                contentExitCurve: Curves.linear,
                contentExitDuration: const Duration(milliseconds: 400),
                contentTransition: (_, opacity, child) =>
                    FadeTransition(key: enter, opacity: opacity, child: child),
                contentExitTransition: (_, opacity, child) =>
                    FadeTransition(key: exit, opacity: opacity, child: child),
              ),
            ],
          ),
        );
    double opacity(Key key) =>
        tester.widget<FadeTransition>(find.byKey(key)).opacity.value;

    await show(false);
    await show(true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(enter), .5);

    await show(false);
    expect(find.byKey(enter), findsNothing);
    expect(opacity(exit), 1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(exit), .75);

    await show(true);
    expect(opacity(enter), 0);
    expect(opacity(exit), .75);
    expect(find.byType(RawImage), findsOneWidget);
    expect(find.byKey(body), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(enter), .5);
    expect(opacity(exit), .5);

    await show(true, animateContent: false);
    expect(find.byType(RawImage), findsNothing);
    expect(find.byKey(enter), findsNothing);
    expect(find.byKey(body).hitTestable(), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets(
    'the default chevron follows motion while a custom icon is shown',
    (tester) async {
      Future<void> show({required bool expanded, required bool custom}) =>
          tester.pumpWidget(
            _host(
              expanded ? {'a'} : {},
              (_) {},
              items: [
                HeroAccordionItem(
                  value: 'a',
                  title: const Text('Alpha'),
                  content: const Text('A body'),
                  indicatorBuilder: custom
                      ? (_, _) => const SizedBox.square(dimension: 16)
                      : null,
                ),
                _items[1],
              ],
            ),
          );
      final following = find.text('Beta');
      final chevron = find.descendant(
        of: find
            .ancestor(of: find.text('Alpha'), matching: find.byType(Row))
            .first,
        matching: find.byType(Transform),
      );
      double rotation() =>
          tester.widget<Transform>(chevron).transform.entry(0, 0);

      await show(expanded: false, custom: true);
      await tester.pumpAndSettle();
      await show(expanded: true, custom: true);
      await tester.pump(const Duration(milliseconds: 80));
      final inFlight = tester.getTopLeft(following);

      await show(expanded: true, custom: false);
      expect(rotation(), inExclusiveRange(-1, 1));
      expect(tester.getTopLeft(following), inFlight);
      await tester.pumpAndSettle();
      expect(rotation(), closeTo(-1, .001));
      expect(find.text('A body'), findsOneWidget);
    },
  );

  testWidgets('layout can snap while content fades and the chevron springs', (
    tester,
  ) async {
    Future<void> show(bool expanded) => tester.pumpWidget(
      _host(
        expanded ? {'a'} : {},
        (_) {},
        items: _items.take(2).toList(),
        animateLayout: false,
      ),
    );
    final body = find.text('A body');
    final following = find.text('Beta');
    double followingTop() => tester.getTopLeft(following).dy;
    double opacity() => tester
        .widget<FadeTransition>(
          find.ancestor(of: body, matching: find.byType(FadeTransition)).first,
        )
        .opacity
        .value;
    double rotation() {
      final chevron = find.descendant(
        of: find
            .ancestor(of: find.text('Alpha'), matching: find.byType(Row))
            .first,
        matching: find.byType(Transform),
      );
      return tester.widget<Transform>(chevron).transform.entry(0, 0);
    }

    await show(false);
    final resting = followingTop();
    expect(rotation(), 1);
    await show(true);
    expect(followingTop(), greaterThan(resting));
    final expanded = followingTop();
    expect(opacity(), 0);
    expect(rotation(), 1);
    await tester.pump(const Duration(milliseconds: 80));
    expect(opacity(), inExclusiveRange(0, 1));
    expect(rotation(), inExclusiveRange(-1, 1));
    expect(followingTop(), expanded);
    await tester.pumpAndSettle();

    await show(false);
    expect(followingTop(), resting);
    expect(opacity(), 1);
    await tester.pump(const Duration(milliseconds: 80));
    expect(opacity(), inExclusiveRange(0, 1));
    expect(followingTop(), resting);
    await tester.pumpAndSettle();
    expect(body, findsNothing);
  });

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

  final titlePressVariants = ValueVariant<bool>({false, true});
  testWidgets(
    'keyboard preserves another open section and skips disabled triggers',
    (tester) async {
      final semantics = tester.ensureSemantics();
      var expanded = <String>{'a'};
      Widget host() => _host(
        expanded,
        (value) => expanded = value,
        mode: HeroAccordionSelectionMode.multiple,
        scaleTitleOnPress: titlePressVariants.currentValue!,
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
    variant: titlePressVariants,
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
