import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

class _AccessibilityTextScaler extends TextScaler {
  const _AccessibilityTextScaler();

  @override
  double scale(double fontSize) =>
      fontSize <= 14 ? fontSize * 1.45 : 20.3 + (fontSize - 14) * (4.7 / 6);

  @override
  double get textScaleFactor => 1.45;
}

void main() {
  testWidgets('Android chips use native text metrics at large scales', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: MediaQuery(
            data: MediaQueryData(
              devicePixelRatio: 2.625,
              textScaler: _AccessibilityTextScaler(),
            ),
            child: SizedBox(
              width: 137.75,
              child: Wrap(
                spacing: 8,
                children: [
                  HeroChip(label: 'Go'),
                  HeroChip(label: 'Up'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final go = find.widgetWithText(HeroChip, 'Go');
    final up = find.widgetWithText(HeroChip, 'Up');
    expect(tester.getSize(go).height, closeTo(8 + 66 / 2.625, .65));
    expect(tester.getTopLeft(up).dy, greaterThan(tester.getTopLeft(go).dy));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('an actionable chip keeps its size and exposes one action', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    var opens = 0;
    const display = ValueKey('display');
    const button = ValueKey('button');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const HeroChip(key: display, label: 'Documentation'),
              HeroChip(
                key: button,
                label: 'Documentation',
                focusNode: focus,
                onPressed: () => opens++,
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(button)),
      tester.getSize(find.byKey(display)),
    );
    final label = find.descendant(
      of: find.byKey(button),
      matching: find.bySemanticsLabel('Documentation'),
    );
    expect(label, findsOneWidget);
    final node = tester.getSemantics(label);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(opens, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(opens, 2);
    await tester.tap(find.byKey(button));
    expect(opens, 3);
  });

  testWidgets('status text stays readable in a compact non-button layout', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 135,
            child: HeroChip(
              key: Key('chip'),
              label: 'Available for preview',
              leading: Icon(Icons.check, semanticLabel: 'Check'),
            ),
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Available for preview'), findsOneWidget);
    expect(find.bySemanticsLabel('Check'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Available for preview')),
      matchesSemantics(
        label: 'Available for preview',
        textDirection: TextDirection.ltr,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('all display treatments use their local HeroTheme colors', (
    tester,
  ) async {
    final light = HeroTokens.light.copyWith(
      accent: const Color(0xff006040),
      accentForeground: Colors.yellow,
    );
    final dark = HeroTokens.dark.copyWith(
      accent: const Color(0xffaabbcc),
      accentForeground: Colors.black,
    );
    Widget set(ThemeMode mode) => HeroTheme(
      mode: mode,
      light: light,
      dark: dark,
      child: Wrap(
        children: [
          for (final variant in HeroChipVariant.values)
            HeroChip(
              key: ValueKey((mode, variant)),
              label: variant.name,
              variant: variant,
            ),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Column(children: [set(ThemeMode.light), set(ThemeMode.dark)]),
      ),
    );
    for (final (mode, color) in [
      (ThemeMode.light, light.accent),
      (ThemeMode.dark, dark.accent),
    ]) {
      Finder chip(HeroChipVariant v) => find.byKey(ValueKey((mode, v)));
      expect(chip(HeroChipVariant.primary), paints..rrect(color: color));
      expect(
        chip(HeroChipVariant.secondary),
        paints..rrect(
          color: mode == ThemeMode.light ? light.neutral : dark.neutral,
        ),
      );
      expect(
        chip(HeroChipVariant.tertiary),
        paints..rrect(color: Colors.transparent),
      );
      expect(
        chip(HeroChipVariant.soft),
        paints..rrect(color: color.withAlpha(38)),
      );
    }
  });

  testWidgets('a long chip label wraps at large accessibility text sizes', (
    tester,
  ) async {
    const label = 'Awaiting design review';
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: const SizedBox(
              width: 130,
              child: HeroChip(
                label: label,
                size: HeroSize.large,
                leading: Icon(Icons.pending_outlined),
                trailing: Icon(Icons.star),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.text(label)).height, greaterThan(48));
    expect(find.bySemanticsLabel(label), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('status colors use the local fill and foreground tokens', (
    tester,
  ) async {
    final tokens = HeroTokens.light.copyWith(
      success: Colors.teal,
      successForeground: Colors.white,
      warning: Colors.amber,
      warningForeground: Colors.black,
      dangerForeground: Colors.black,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HeroTheme(
          mode: ThemeMode.light,
          light: tokens,
          child: Wrap(
            children: [
              for (final color in [
                HeroChipColor.success,
                HeroChipColor.warning,
                HeroChipColor.danger,
              ])
                HeroChip(key: ValueKey(color), label: color.name, color: color),
            ],
          ),
        ),
      ),
    );

    for (final (color, fill, foreground) in [
      (HeroChipColor.success, tokens.success, tokens.successForeground),
      (HeroChipColor.warning, tokens.warning, tokens.warningForeground),
      (HeroChipColor.danger, tokens.danger, tokens.dangerForeground),
    ]) {
      expect(find.byKey(ValueKey(color)), paints..rrect(color: fill));
      final label = tester.widget<Text>(find.text(color.name));
      expect(label.style?.color, foreground);
      expect(label.style?.letterSpacing, 0);
    }
  });

  testWidgets('a background fills the chip without changing its layout', (
    tester,
  ) async {
    const plain = ValueKey('plain');
    const custom = ValueKey('custom');
    const background = ValueKey('background');
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroChip(key: plain, label: 'Example'),
              HeroChip(
                key: custom,
                label: 'Example',
                background: SizedBox(key: background, width: 450, height: 450),
              ),
            ],
          ),
        ),
      ),
    );

    final plainSize = tester.getSize(find.byKey(plain));
    expect(tester.getSize(find.byKey(custom)), plainSize);
    expect(tester.getSize(find.byKey(background)), plainSize);
  });

  testWidgets('success and warning shades match the native light palette', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HeroTheme(
          mode: ThemeMode.light,
          child: Wrap(
            children: [
              HeroChip(
                label: 'Success',
                variant: HeroChipVariant.secondary,
                color: HeroChipColor.success,
              ),
              HeroChip(
                label: 'Warning',
                variant: HeroChipVariant.secondary,
                color: HeroChipColor.warning,
              ),
            ],
          ),
        ),
      ),
    );

    for (final (label, expected) in [
      ('Success', const Color(0xff17944e)),
      ('Warning', const Color(0xffa87421)),
    ]) {
      expect(
        tester.widget<Text>(find.text(label)).style?.color?.toARGB32(),
        expected.toARGB32(),
      );
    }
  });
}
