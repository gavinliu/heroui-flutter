import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart' show HeroTheme, HeroTokens;
import 'package:heroui/src/alert.dart';

void main() {
  testWidgets('persistent error exposes one accessible status message', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HeroAlert(
            status: HeroAlertStatus.error,
            title: 'Sync failed',
            description: 'Your changes are still on this device.',
          ),
        ),
      ),
    );

    expect(find.text('Sync failed'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Sync failed\nYour changes are still on this device.',
      ),
      findsOneWidget,
    );
    final node = tester.getSemantics(find.byType(HeroAlert));
    expect(node.getSemanticsData().role, ui.SemanticsRole.alert);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Sync failed'), findsOneWidget);
    semantics.dispose();
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets(
      'the five alert treatments match the native ${mode.name} palette',
      (tester) async {
        const titles = [
          'Update available',
          'Profile saved',
          'Scheduled maintenance',
          'Sync failed',
          'New features available',
        ];
        final expected = mode == ThemeMode.light
            ? [0xff086fcb, 0xff17944e, 0xffa87421, 0xffd13235, 0xff18181b]
            : [0xff369df8, 0xff5cd892, 0xfff9cf8c, 0xffe26264, 0xfffcfcfc];
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: HeroTheme(
              mode: mode,
              child: Scaffold(
                body: Column(
                  children: [
                    for (final (index, status)
                        in HeroAlertStatus.values.indexed)
                      HeroAlert(status: status, title: titles[index]),
                  ],
                ),
              ),
            ),
          ),
        );

        for (final (index, title) in titles.indexed) {
          expect(find.bySemanticsLabel(title), findsOneWidget);
          expect(
            _effectiveTextColor(tester, title).toARGB32(),
            expected[index],
          );
        }
        semantics.dispose();
      },
    );
  }

  testWidgets('a nested scope changes only its own alert palette', (
    tester,
  ) async {
    const customSurface = Color(0xff181c28);
    const customMuted = Color(0xffbbbfd0);
    await tester.pumpWidget(
      MaterialApp(
        home: HeroTheme(
          mode: ThemeMode.light,
          child: Scaffold(
            body: Column(
              children: [
                const HeroAlert(
                  title: 'Outside',
                  description: 'Outside details',
                ),
                HeroTheme(
                  mode: ThemeMode.dark,
                  dark: HeroTokens.dark.copyWith(
                    surface: customSurface,
                    muted: customMuted,
                  ),
                  child: const HeroAlert(
                    title: 'Inside',
                    description: 'Inside details',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(
      _effectiveTextColor(tester, 'Outside details'),
      HeroTokens.light.muted,
    );
    expect(_effectiveTextColor(tester, 'Inside details'), customMuted);
    final inside = find.ancestor(
      of: find.text('Inside details'),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == customSurface,
      ),
    );
    expect(inside, findsOneWidget);
    expect(
      _effectiveTextColor(tester, 'Inside'),
      isNot(_effectiveTextColor(tester, 'Outside')),
    );
  });
}

Color _effectiveTextColor(WidgetTester tester, String text) {
  return tester
      .widget<RichText>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      )
      .text
      .style!
      .color!;
}
