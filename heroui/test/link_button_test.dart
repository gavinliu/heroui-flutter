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
    final button = tester.widget<TextButton>(
      find.descendant(of: link, matching: find.byType(TextButton)),
    );
    final shape = button.style!.shape!.resolve({})!;
    final bounds = Offset.zero & tester.getSize(link);
    expect(shape.getOuterPath(bounds).contains(const Offset(.5, .5)), isTrue);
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

  testWidgets('link scale and pointer callbacks cover the icon and label', (
    tester,
  ) async {
    const iconKey = Key('link icon');
    final events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: HeroLinkButton(
              icon: const Icon(Icons.info_outline, key: iconKey, size: 16),
              scaleAnimation: const HeroPressScaleAnimation(
                value: .8,
                duration: Duration(milliseconds: 120),
                curve: Curves.linear,
                adjustToWidth: false,
              ),
              onPressed: () => events.add('tap'),
              onLongPress: () => events.add('hold'),
              onPressIn: () => events.add('in'),
              onPressOut: () => events.add('out'),
              child: const Text('Details'),
            ),
          ),
        ),
      ),
    );
    final icon = find.byKey(iconKey);
    final label = find.text('Details');
    final width = tester.getRect(label).width;
    expect(tester.getRect(label).left - tester.getRect(icon).right, 8);

    final press = await tester.startGesture(tester.getCenter(icon));
    expect(events, ['in']);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getRect(label).width, closeTo(width * .9, .001));
    expect(tester.getRect(icon).width, closeTo(16 * .9, .001));

    await tester.pump(const Duration(milliseconds: 500));
    expect(events, ['in', 'hold']);
    expect(tester.getRect(label).width, closeTo(width * .8, .001));
    await press.up();
    await tester.pumpAndSettle();
    expect(events, ['in', 'hold', 'out']);
    expect(tester.getRect(label).width, width);
  });

  testWidgets('explicit enabled state controls press feedback and activation', (
    tester,
  ) async {
    var presses = 0, pointerEvents = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HeroLinkButton(enabled: true, child: Text('Enabled')),
                HeroLinkButton(
                  enabled: false,
                  onPressed: () => presses++,
                  onPressIn: () => pointerEvents++,
                  onPressOut: () => pointerEvents++,
                  child: const Text('Disabled'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final enabled = find.text('Enabled');
    final disabled = find.text('Disabled');
    final enabledWidth = tester.getRect(enabled).width;
    final disabledWidth = tester.getRect(disabled).width;

    final activePress = await tester.startGesture(tester.getCenter(enabled));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getRect(enabled).width, closeTo(enabledWidth - 4.5, .01));
    await activePress.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(enabled).width, enabledWidth);

    final disabledPress = await tester.startGesture(tester.getCenter(disabled));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getRect(disabled).width, disabledWidth);
    await disabledPress.up();
    expect(presses, 0);
    await tester.pumpAndSettle();
    expect(pointerEvents, 0);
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
