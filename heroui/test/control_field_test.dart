import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/checkbox.dart';
import 'package:heroui/src/control_field.dart';
import 'package:heroui/src/radio.dart';
import 'package:heroui/src/switch.dart';

Widget _app(Widget field) => MaterialApp(home: Scaffold(body: field));

void main() {
  for (final kind in [
    HeroControlFieldIndicatorKind.checkbox,
    HeroControlFieldIndicatorKind.switchControl,
  ]) {
    testWidgets('${kind.name} indicator scales when pressing the field label', (
      tester,
    ) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        _app(
          HeroControlField(
            label: 'Enable',
            value: false,
            indicator: kind,
            onChanged: changes.add,
          ),
        ),
      );
      final visual = kind == HeroControlFieldIndicatorKind.checkbox
          ? find.byType(HeroCheckboxIndicator)
          : find
                .descendant(
                  of: find.byType(HeroSwitchIndicator),
                  matching: find.byType(ClipRRect),
                )
                .first;
      final restingWidth = tester.getRect(visual).width;
      final press = await tester.startGesture(
        tester.getCenter(find.text('Enable')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getRect(visual).width, closeTo(restingWidth * .96, .001));
      await press.cancel();
      await tester.pumpAndSettle();
      expect(tester.getRect(visual).width, restingWidth);
      expect(changes, isEmpty);
    });
  }

  testWidgets(
    'checkbox label and indicator each toggle the same controlled row',
    (tester) async {
      final choices = <bool>[];
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          HeroControlField(
            label: 'Accept terms',
            value: false,
            onChanged: choices.add,
            indicator: HeroControlFieldIndicatorKind.checkbox,
          ),
        ),
      );
      await tester.tap(find.text('Accept terms'));
      await tester.tap(find.byType(HeroCheckboxIndicator));
      expect(choices, [true, true]);
      final node = tester.getSemantics(find.bySemanticsLabel('Accept terms'));
      expect(
        node,
        matchesSemantics(
          label: 'Accept terms',
          hasCheckedState: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasFocusAction: true,
          hasTapAction: true,
        ),
      );
      expect(node.childrenCount, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(choices, [true, true, true]);
      semantics.dispose();
    },
  );

  testWidgets(
    'switch has one focusable node with current state and field copy',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final calls = <bool>[];
      final focus = FocusNode();
      addTearDown(focus.dispose);

      Future<void> show(bool value, {required bool invalid}) =>
          tester.pumpWidget(
            _app(
              HeroControlField(
                label: 'Notifications',
                description: 'Get account alerts',
                errorText: 'Choose a preference',
                requiredField: true,
                value: value,
                invalid: invalid,
                onChanged: calls.add,
                focusNode: focus,
              ),
            ),
          );

      await show(false, invalid: true);
      final row = find.bySemanticsLabel('Notifications');
      expect(row, findsOneWidget);
      expect(find.byType(HeroSwitchIndicator), findsOneWidget);
      expect(find.text('Choose a preference'), findsOneWidget);
      expect(
        tester.getSemantics(row),
        matchesSemantics(
          label: 'Notifications',
          hint: 'Get account alerts\nChoose a preference',
          hasToggledState: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasFocusAction: true,
          hasTapAction: true,
          hasRequiredState: true,
          isRequired: true,
          validationResult: SemanticsValidationResult.invalid,
        ),
      );
      final node = tester.getSemantics(row);
      expect(node.childrenCount, 0);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pump();
      expect(calls, [true]);
      await tester.tap(find.byType(HeroSwitchIndicator));
      await tester.tap(find.text('Get account alerts'));
      expect(calls, [true, true, true]);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focus.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(calls, [true, true, true, true, true]);

      await show(true, invalid: false);
      expect(
        tester.getSemantics(row),
        matchesSemantics(
          label: 'Notifications',
          hint: 'Get account alerts',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          isFocused: true,
          hasFocusAction: true,
          hasTapAction: true,
          hasRequiredState: true,
          isRequired: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Choose a preference'), findsNothing);

      semantics.dispose();
    },
  );

  testWidgets('standalone radio toggles and disables both parts of the row', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final choices = <bool>[];
    final focus = FocusNode();
    addTearDown(focus.dispose);
    const label = 'Use existing address';
    final row = find.bySemanticsLabel(label);
    final indicator = find.byType(HeroRadioIndicator);

    Future<void> show(bool value, {required bool enabled}) => tester.pumpWidget(
      _app(
        HeroControlField(
          label: label,
          value: value,
          onChanged: enabled ? choices.add : null,
          indicator: HeroControlFieldIndicatorKind.radio,
          invalid: true,
          focusNode: focus,
        ),
      ),
    );

    await show(false, enabled: true);
    expect(
      tester.getSemantics(row),
      matchesSemantics(
        label: label,
        hasCheckedState: true,
        hasEnabledState: true,
        isEnabled: true,
        isInMutuallyExclusiveGroup: true,
        isFocusable: true,
        hasFocusAction: true,
        hasTapAction: true,
        validationResult: SemanticsValidationResult.invalid,
      ),
    );
    expect(tester.getSemantics(row).childrenCount, 0);
    await tester.tap(indicator);
    await tester.tap(find.text(label));
    expect(choices, [true, true]);

    await show(true, enabled: true);
    expect(tester.widget<HeroRadioIndicator>(indicator).selected, isTrue);
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(choices, [true, true, false]);

    await show(true, enabled: false);
    await tester.pump();
    expect(
      tester.getSemantics(row),
      matchesSemantics(
        label: label,
        hasCheckedState: true,
        isChecked: true,
        hasEnabledState: true,
        isInMutuallyExclusiveGroup: true,
        validationResult: SemanticsValidationResult.invalid,
      ),
    );
    expect(tester.widget<HeroRadioIndicator>(indicator).enabled, isFalse);
    expect(tester.widget<HeroRadioIndicator>(indicator).invalid, isTrue);
    await tester.tap(find.text(label), warnIfMissed: false);
    await tester.tap(indicator, warnIfMissed: false);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(focus.hasPrimaryFocus, isFalse);
    expect(choices, [true, true, false]);
    semantics.dispose();
  });
}
