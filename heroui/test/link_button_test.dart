import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('link uses the compact themed ghost treatment', (tester) async {
    const scopedForeground = Color(0xff4867aa);
    final tokens = HeroTokens.light.copyWith(foreground: scopedForeground);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroTheme(
            mode: ThemeMode.light,
            light: tokens,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HeroLinkButton(onPressed: () {}, child: const Text('Learn')),
                  HeroButton(
                    key: const Key('ghost button'),
                    onPressed: () {},
                    variant: HeroButtonVariant.ghost,
                    child: const Text('Learn'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final link = find.byType(HeroLinkButton);
    final label = find.descendant(of: link, matching: find.text('Learn'));
    expect(tester.getSize(link), tester.getSize(label));
    final richText = find.descendant(
      of: label,
      matching: find.byType(RichText),
    );
    final resolved = tester.widget<RichText>(richText).text.style!;
    expect(resolved.color, scopedForeground);
    expect(resolved.fontSize, 16);
    expect(resolved.decoration, isNot(TextDecoration.underline));
    expect(tester.getSize(find.byKey(const Key('ghost button'))).height, 48);
  });

  testWidgets('touch, pointer, and focused keyboard invoke the action once', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: HeroLinkButton(
              focusNode: focus,
              onPressed: () => presses++,
              child: const Text('Open documentation'),
            ),
          ),
        ),
      ),
    );

    final link = find.byType(HeroLinkButton);
    await tester.tap(link, kind: PointerDeviceKind.touch);
    await tester.pumpAndSettle();
    expect(presses, 1);
    await tester.tap(link, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(presses, 2);

    focus.unfocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(focus.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(presses, 3);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(presses, 4);
  });

  testWidgets('semantics name the action and disable unavailable links', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              HeroLinkButton(
                semanticLabel: 'Read privacy policy',
                onPressed: () => presses++,
                child: const Icon(Icons.policy),
              ),
              const HeroLinkButton(child: Text('Unavailable')),
            ],
          ),
        ),
      ),
    );
    final active = tester.getSemantics(
      find.bySemanticsLabel('Read privacy policy'),
    );
    expect(
      active,
      matchesSemantics(
        label: 'Read privacy policy',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    active.owner!.performAction(active.id, SemanticsAction.tap);
    expect(presses, 1);

    final disabled = tester.getSemantics(find.bySemanticsLabel('Unavailable'));
    expect(
      disabled,
      matchesSemantics(
        label: 'Unavailable',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    await tester.tap(find.text('Unavailable'), warnIfMissed: false);
    expect(presses, 1);
  });
}
