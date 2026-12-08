import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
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
        paints..rrect(color: color.withValues(alpha: .15)),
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
}
