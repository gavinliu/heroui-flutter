import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/radio.dart';

enum _Plan { basic, plus, archived }

Widget _choices(_Plan? value, ValueChanged<_Plan>? onChanged) => MaterialApp(
  home: Scaffold(
    body: HeroRadioGroup<_Plan>(
      value: value,
      onChanged: onChanged,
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

void main() {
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
