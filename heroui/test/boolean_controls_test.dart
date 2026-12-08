import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/checkbox.dart';
import 'package:heroui/src/switch.dart';
import 'package:heroui/src/theme.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets(
    'boolean semantic focus reaches attached nodes only when enabled',
    (tester) async {
      final checkbox = FocusNode(), toggle = FocusNode();
      addTearDown(checkbox.dispose);
      addTearDown(toggle.dispose);
      await tester.pumpWidget(
        _host(
          Column(
            children: [
              HeroCheckbox(
                value: false,
                semanticLabel: 'Approval',
                focusNode: checkbox,
                onChanged: (_) {},
              ),
              HeroSwitch(
                value: true,
                semanticLabel: 'Updates',
                focusNode: toggle,
                onChanged: (_) {},
              ),
              const HeroCheckbox(
                value: false,
                onChanged: null,
                semanticLabel: 'Unavailable',
              ),
            ],
          ),
        ),
      );
      for (final (label, focus) in [
        ('Approval', checkbox),
        ('Updates', toggle),
      ]) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(
          node.getSemanticsData().hasAction(ui.SemanticsAction.focus),
          isTrue,
        );
        node.owner!.performAction(node.id, ui.SemanticsAction.focus);
        await tester.pump();
        expect(focus.hasPrimaryFocus, isTrue);
      }
      final disabled = tester.getSemantics(
        find.bySemanticsLabel('Unavailable'),
      );
      expect(
        disabled.getSemanticsData().hasAction(ui.SemanticsAction.focus),
        isFalse,
      );
    },
  );

  testWidgets('checkbox requests the opposite value without owning state', (
    tester,
  ) async {
    final changes = <bool>[];
    const label = 'Accept terms';
    final control = find.bySemanticsLabel(label);

    Future<void> show(bool value) => tester.pumpWidget(
      _host(
        HeroCheckbox(
          value: value,
          onChanged: changes.add,
          semanticLabel: label,
        ),
      ),
    );

    await show(false);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    expect(
      tester.getSemantics(control),
      matchesSemantics(
        label: label,
        hasCheckedState: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
        textDirection: TextDirection.ltr,
      ),
    );

    await show(true);
    expect(
      tester.getSemantics(control),
      matchesSemantics(
        label: label,
        hasCheckedState: true,
        isChecked: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
        textDirection: TextDirection.ltr,
      ),
    );
    await tester.tap(control);
    expect(changes, [true, false]);
  });

  testWidgets('switch toggles by keyboard and parent owns the value', (
    tester,
  ) async {
    final changes = <bool>[];
    var value = false;
    const label = 'Sync drafts';
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => HeroSwitch(
            value: value,
            semanticLabel: label,
            onChanged: (next) {
              changes.add(next);
              setState(() => value = next);
            },
          ),
        ),
      ),
    );
    final control = find.bySemanticsLabel(label);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    expect(
      tester.getSemantics(control),
      matchesSemantics(
        label: label,
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
        isFocused: true,
        textDirection: TextDirection.ltr,
      ),
    );
    await tester.tap(control);
    expect(changes, [true, false]);
  });

  testWidgets('unavailable controls have no input actions or focus', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroCheckbox(
              value: false,
              invalid: true,
              onChanged: null,
              semanticLabel: 'Read-only consent',
            ),
            HeroSwitch(
              value: true,
              onChanged: null,
              semanticLabel: 'Managed sync',
            ),
          ],
        ),
      ),
    );
    final checkbox = find.bySemanticsLabel('Read-only consent');
    final toggle = find.bySemanticsLabel('Managed sync');
    await tester.tap(checkbox);
    await tester.tap(toggle);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(checkbox),
      matchesSemantics(
        label: 'Read-only consent',
        hasCheckedState: true,
        hasEnabledState: true,
        textDirection: TextDirection.ltr,
        validationResult: SemanticsValidationResult.invalid,
      ),
    );
    expect(
      tester.getSemantics(toggle),
      matchesSemantics(
        label: 'Managed sync',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        textDirection: TextDirection.ltr,
      ),
    );
  });

  for (final (mode, expected) in [
    (ThemeMode.light, HeroTokens.light),
    (ThemeMode.dark, HeroTokens.dark),
  ]) {
    testWidgets('scoped ${mode.name} resolves choice fills from tokens', (
      tester,
    ) async {
      const normalAccent = Color(0xff1964bd);
      const customDanger = Color(0xffd24133);
      final tokens = expected.copyWith(
        accent: normalAccent,
        danger: customDanger,
      );
      final keys = List.generate(6, (_) => GlobalKey());
      void noop(bool _) {}
      final controls = <Widget>[
        HeroCheckbox(value: false, onChanged: noop),
        HeroCheckbox(
          value: false,
          onChanged: noop,
          variant: HeroCheckboxVariant.secondary,
        ),
        HeroCheckbox(value: true, onChanged: noop),
        HeroCheckbox(value: true, onChanged: noop, invalid: true),
        HeroSwitch(value: false, onChanged: noop),
        HeroSwitch(value: true, onChanged: noop),
      ];
      await tester.pumpWidget(
        _host(
          HeroTheme(
            mode: mode,
            light: mode == ThemeMode.light ? tokens : null,
            dark: mode == ThemeMode.dark ? tokens : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < controls.length; i++)
                  RepaintBoundary(key: keys[i], child: controls[i]),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final actual = await tester.runAsync(
        () async => [
          for (var i = 0; i < 6; i++)
            // Checkbox near the edge, outside the check mark; Switch on the
            // opposite side of its thumb, clear of the thumb's shadow.
            await _pixel(
              keys[i],
              i == 4
                  ? 43
                  : i == 5
                  ? 14
                  : 16,
              24,
            ),
        ],
      );
      expect(actual, [
        expected.field,
        expected.neutral,
        normalAccent,
        customDanger,
        expected.neutral,
        normalAccent,
      ]);
    });
  }
}

Future<Color> _pixel(GlobalKey key, int x, int y) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage();
  try {
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final i = (y * image.width + x) * 4;
    return Color.fromARGB(
      bytes.getUint8(i + 3),
      bytes.getUint8(i),
      bytes.getUint8(i + 1),
      bytes.getUint8(i + 2),
    );
  } finally {
    image.dispose();
  }
}
