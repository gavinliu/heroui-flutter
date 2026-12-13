import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/radio.dart';

enum _Plan { basic, plus, archived }

Widget _choices(
  _Plan? value,
  ValueChanged<_Plan>? onChanged, {
  bool enabled = true,
  bool invalid = false,
}) => MaterialApp(
  home: Scaffold(
    body: HeroRadioGroup<_Plan>(
      value: value,
      onChanged: onChanged,
      enabled: enabled,
      invalid: invalid,
      child: const Column(
        children: [
          HeroRadio<_Plan>(
            value: _Plan.basic,
            child: Row(children: [HeroRadioIndicator(), Text('Basic')]),
          ),
          HeroRadio<_Plan>(
            value: _Plan.archived,
            enabled: false,
            child: Row(children: [HeroRadioIndicator(), Text('Archived')]),
          ),
          HeroRadio<_Plan>(
            value: _Plan.plus,
            invalid: false,
            child: Row(children: [Text('Plus'), HeroRadioIndicator()]),
          ),
        ],
      ),
    ),
  ),
);

bool _hasFlag(SemanticsNode node, SemanticsFlag flag) =>
    // ignore: deprecated_member_use
    node.hasFlag(flag);

double _thumbScale(WidgetTester tester, Finder indicator) => tester
    .widget<Transform>(
      find.descendant(of: indicator, matching: find.byType(Transform)),
    )
    .transform
    .entry(0, 0);

void main() {
  testWidgets('reducing motion settles a radio thumb already shrinking', (
    tester,
  ) async {
    Future<void> show(bool selected, {bool reduceMotion = false}) =>
        tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduceMotion),
                child: HeroRadioIndicator.standalone(selected: selected),
              ),
            ),
          ),
        );
    double scale() => _thumbScale(tester, find.byType(HeroRadioIndicator));

    await show(false);
    expect(scale(), 1.5);
    await show(true);
    await tester.pump(const Duration(milliseconds: 90));
    expect(scale(), inExclusiveRange(1, 1.5));
    await show(true, reduceMotion: true);
    expect(scale(), 1);
  });

  testWidgets('radio thumb timing and motion preferences use the same scope', (
    tester,
  ) async {
    const key = ValueKey('radio indicator');
    final indicator = find.byKey(key);
    final choices = <_Plan>[];
    var reduced = false;
    const radioIndicator = HeroRadioIndicator(
      key: key,
      style: HeroRadioIndicatorStyle(
        thumbMotion: HeroRadioThumbMotion(
          unselectedScale: 2,
          selectedScale: 1.2,
          duration: Duration(milliseconds: 400),
          curve: Curves.linear,
        ),
      ),
    );
    Future<void> show(
      _Plan? value, {
      bool animateGroup = true,
      bool animateRadio = true,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroRadioGroup<_Plan>(
            value: value,
            onChanged: choices.add,
            animate: animateGroup,
            child: HeroRadio<_Plan>(
              value: _Plan.basic,
              animate: animateRadio,
              child: Builder(
                builder: (context) {
                  reduced = MediaQuery.disableAnimationsOf(context);
                  return radioIndicator;
                },
              ),
            ),
          ),
        ),
      ),
    );
    double scale() => _thumbScale(tester, indicator);

    await show(null);
    final element = tester.element(indicator);
    expect(scale(), 2);
    expect(reduced, isFalse);
    await show(_Plan.basic);
    await tester.pump(const Duration(milliseconds: 150));
    expect(scale(), closeTo(1.7, .001));

    await show(_Plan.basic, animateGroup: false);
    expect(scale(), 1.2);
    expect(reduced, isTrue);
    expect(tester.element(indicator), same(element));

    await show(null, animateRadio: false);
    expect(scale(), 1.2);
    expect(reduced, isTrue);
    await tester.tap(indicator);
    expect(choices, [_Plan.basic]);
    expect(tester.element(indicator), same(element));

    await show(null);
    await tester.pumpAndSettle();
    expect(scale(), 2);
    expect(reduced, isFalse);
  });

  testWidgets('group validation and enabled state reach each radio', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final choices = <_Plan>[];
    final basic = find.bySemanticsLabel('Basic');
    final plus = find.bySemanticsLabel('Plus');

    await tester.pumpWidget(
      _choices(_Plan.basic, choices.add, enabled: false, invalid: true),
    );
    expect(
      tester.getSemantics(basic).getSemanticsData().validationResult,
      SemanticsValidationResult.invalid,
    );
    expect(
      tester.getSemantics(plus).getSemanticsData().validationResult,
      SemanticsValidationResult.none,
    );
    expect(
      _hasFlag(tester.getSemantics(basic), SemanticsFlag.isChecked),
      isTrue,
    );
    expect(
      _hasFlag(tester.getSemantics(plus), SemanticsFlag.isEnabled),
      isFalse,
    );
    await tester.tap(find.text('Plus'));
    expect(choices, isEmpty);

    await tester.pumpWidget(_choices(_Plan.basic, choices.add));
    expect(
      tester.getSemantics(basic).getSemanticsData().validationResult,
      SemanticsValidationResult.none,
    );
    await tester.tap(find.text('Plus'));
    expect(choices, [_Plan.plus]);
    semantics.dispose();
  });

  testWidgets('a tap requests a typed choice but only the caller commits it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final choices = <_Plan>[];
    await tester.pumpWidget(_choices(_Plan.basic, choices.add));
    final basic = find.bySemanticsLabel('Basic');
    final plus = find.bySemanticsLabel('Plus');
    expect(
      tester.getSemantics(basic),
      matchesSemantics(
        label: 'Basic',
        hasCheckedState: true,
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    await tester.tap(find.text('Plus'));
    await tester.pump();
    expect(choices, [_Plan.plus]);
    expect(
      _hasFlag(tester.getSemantics(basic), SemanticsFlag.isChecked),
      isTrue,
    );
    await tester.pumpWidget(_choices(_Plan.plus, choices.add));
    expect(
      _hasFlag(tester.getSemantics(plus), SemanticsFlag.isChecked),
      isTrue,
    );
    expect(
      _hasFlag(tester.getSemantics(basic), SemanticsFlag.isChecked),
      isFalse,
    );
    await tester.tap(find.text('Plus'));
    expect(choices, [_Plan.plus]);

    await tester.pumpWidget(_choices(_Plan.basic, choices.add));
    await tester.drag(find.text('Plus'), const Offset(45, 0));
    expect(choices, [_Plan.plus, _Plan.plus]);
    semantics.dispose();
  });
  testWidgets('keyboard focus skips disabled options and activates the row', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final choices = <_Plan>[];
    await tester.pumpWidget(_choices(null, choices.add));
    final basic = find.bySemanticsLabel('Basic');
    final plus = find.bySemanticsLabel('Plus');
    final archived = find.bySemanticsLabel('Archived');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      _hasFlag(tester.getSemantics(basic), SemanticsFlag.isFocused),
      isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(
      _hasFlag(tester.getSemantics(plus), SemanticsFlag.isFocused),
      isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.tap(find.text('Archived'));
    expect(choices, [_Plan.basic, _Plan.plus]);
    expect(
      tester.getSemantics(archived),
      matchesSemantics(
        label: 'Archived',
        hasCheckedState: true,
        hasEnabledState: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('arrow keys select and focus enabled members, wrapping at ends', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final choices = <_Plan>[];
    await tester.pumpWidget(_choices(_Plan.basic, choices.add));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(choices, [_Plan.plus]);
    expect(
      _hasFlag(
        tester.getSemantics(find.bySemanticsLabel('Plus')),
        SemanticsFlag.isFocused,
      ),
      isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(choices, [_Plan.plus]); // The caller still controls Basic.
    expect(
      _hasFlag(
        tester.getSemantics(find.bySemanticsLabel('Basic')),
        SemanticsFlag.isFocused,
      ),
      isTrue,
    );
    semantics.dispose();
  });
  testWidgets('a read-only group preserves the selected disabled state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_choices(_Plan.basic, null));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.tap(find.text('Plus'));
    await tester.pump();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Basic')),
      matchesSemantics(
        label: 'Basic',
        hasCheckedState: true,
        isChecked: true,
        hasEnabledState: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('replacing an option cancels its held press and clears focus', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final choices = <_Plan>[];
    Future<void> show(_Plan option) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroRadioGroup<_Plan>(
            value: _Plan.basic,
            onChanged: choices.add,
            child: HeroRadio<_Plan>(value: option, semanticLabel: option.name),
          ),
        ),
      ),
    );

    await show(_Plan.plus);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final plus = find.bySemanticsLabel('plus');
    expect(
      _hasFlag(tester.getSemantics(plus), SemanticsFlag.isFocused),
      isTrue,
    );
    final pointer = await tester.startGesture(tester.getCenter(plus));

    await show(_Plan.archived);
    await pointer.up();
    await tester.pump();
    final archived = find.bySemanticsLabel('archived');
    expect(choices, isEmpty);
    expect(
      _hasFlag(tester.getSemantics(archived), SemanticsFlag.isFocused),
      isFalse,
    );
    await tester.tap(archived);
    expect(choices, [_Plan.archived]);
    semantics.dispose();
  });

  testWidgets('keyed radios keep focus and selection when reordered', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final choices = <_Plan>[];
    Future<void> show(List<_Plan> order) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroRadioGroup<_Plan>(
            value: _Plan.basic,
            onChanged: choices.add,
            child: Column(
              children: [
                for (final option in order)
                  HeroRadio<_Plan>(
                    key: ValueKey(option),
                    value: option,
                    semanticLabel: option.name,
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    await show(_Plan.values);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await show([_Plan.plus, _Plan.basic, _Plan.archived]);
    final basic = tester.getSemantics(find.bySemanticsLabel('basic'));
    expect(_hasFlag(basic, SemanticsFlag.isFocused), isTrue);
    expect(_hasFlag(basic, SemanticsFlag.isChecked), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(choices, [_Plan.archived]);
    expect(
      _hasFlag(
        tester.getSemantics(find.bySemanticsLabel('archived')),
        SemanticsFlag.isFocused,
      ),
      isTrue,
    );
    semantics.dispose();
  });

  testWidgets('a standalone indicator uses one named validation and tap node', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var activations = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroRadio<Object>.standalone(
            selected: false,
            onSelected: () => activations++,
            semanticLabel: 'Default address',
            invalid: true,
            variant: HeroRadioVariant.secondary,
          ),
        ),
      ),
    );
    final option = find.bySemanticsLabel('Default address');
    expect(option, findsOneWidget);
    final data = tester.getSemantics(option).getSemanticsData();
    expect(data.validationResult, SemanticsValidationResult.invalid);
    await tester.tap(find.byType(HeroRadioIndicator));
    expect(activations, 1);
    semantics.dispose();
  });
}
