import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

Widget _host(Widget child, {bool reduceMotion = false}) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Center(child: child),
      ),
    ),
  ),
);

void main() {
  testWidgets('CloseButton announces its caller-provided action name', (
    tester,
  ) async {
    var closes = 0;
    const label = 'Dismiss settings';
    await tester.pumpWidget(
      _host(HeroCloseButton(semanticLabel: label, onPressed: () => closes++)),
    );

    final close = find.bySemanticsLabel(label);
    expect(close, findsOneWidget);
    final data = tester.getSemantics(close).getSemanticsData();
    expect(data.label, label);
    // Flutter 3.32 uses SemanticsFlag rather than flagsCollection.
    // ignore: deprecated_member_use
    expect(data.hasFlag(ui.SemanticsFlag.isButton), isTrue);
    expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
    expect(find.bySemanticsLabel('Close'), findsNothing);
    await tester.tap(close);
    expect(closes, 1);
  });

  testWidgets('standalone Spinner announces the work in progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroSpinner(),
            HeroSpinner(semanticLabel: 'Syncing drafts'),
          ],
        ),
      ),
    );

    for (final label in ['Loading', 'Syncing drafts']) {
      final progress = find.bySemanticsLabel(label);
      expect(progress, findsOneWidget);
      expect(tester.getSemantics(progress), matchesSemantics(label: label));
    }
  });

  for (final (
        name,
        feedback,
        animate,
        reduceMotion,
        scales,
        highlights,
        ripples,
      )
      in [
        ('default', null, true, false, true, true, false),
        ('scale only', HeroFeedback.scale, true, false, true, false, false),
        (
          'scale and ripple',
          HeroFeedback.ripple,
          true,
          false,
          true,
          false,
          true,
        ),
        ('highlight opt-out', null, false, false, false, false, false),
        (
          'ripple opt-out',
          HeroFeedback.ripple,
          false,
          false,
          false,
          false,
          false,
        ),
        ('reduced motion', HeroFeedback.ripple, true, true, false, true, false),
        (
          'no press effect',
          HeroFeedback.none,
          true,
          false,
          false,
          false,
          false,
        ),
      ]) {
    testWidgets('PressableFeedback: $name preserves activation', (
      tester,
    ) async {
      const foreground = Color(0xff7f1d54);
      final tokens = HeroTokens.light.copyWith(foreground: foreground);
      var presses = 0;
      final child = const SizedBox(width: 24, height: 24, key: Key('content'));
      final control = feedback == null
          ? HeroPressableFeedback(
              animate: animate,
              onPressed: () => presses++,
              child: child,
            )
          : HeroPressableFeedback(
              feedback: feedback,
              animate: animate,
              onPressed: () => presses++,
              child: child,
            );
      await tester.pumpWidget(
        _host(
          HeroTheme(mode: ThemeMode.light, light: tokens, child: control),
          reduceMotion: reduceMotion,
        ),
      );

      final content = find.byKey(const Key('content'));
      final target = find.byType(HeroPressableFeedback);
      final restingWidth = tester.getRect(content).width;
      bool isPressPaint(Object? argument) {
        if (argument is! Paint) return false;
        final color = argument.color;
        return color.withAlpha(255) == foreground &&
            color.a > 0 &&
            color.a < .25;
      }

      final paintsHighlight = paints
        ..something(
          (call, arguments) =>
              (call == #drawRect || call == #drawRRect) &&
              arguments.any(isPressPaint),
        );
      final paintsRipple = paints
        ..something(
          (call, arguments) =>
              call == #drawCircle && arguments.any(isPressPaint),
        );
      expect(target, isNot(paintsHighlight));
      expect(target, isNot(paintsRipple));
      final pointer = await tester.startGesture(tester.getCenter(content));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        tester.getRect(content).width,
        scales ? lessThan(restingWidth) : restingWidth,
      );
      expect(target, highlights ? paintsHighlight : isNot(paintsHighlight));
      expect(target, ripples ? paintsRipple : isNot(paintsRipple));
      expect(presses, 0);

      await pointer.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(content).width, restingWidth);
      expect(target, isNot(paintsHighlight));
      expect(target, isNot(paintsRipple));
      expect(presses, 1);
    });
  }
}
