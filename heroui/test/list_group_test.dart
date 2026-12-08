import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heroui/heroui.dart';

Widget host(Widget child, {double width = 300}) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: width, child: child),
    ),
  ),
);

void main() {
  testWidgets('named row and its trailing button expose independent actions', (
    tester,
  ) async {
    var rowPresses = 0, archives = 0;
    final archiveFocus = FocusNode();
    addTearDown(archiveFocus.dispose);
    await tester.pumpWidget(
      host(
        HeroListGroup(
          children: [
            HeroListGroupItem(
              title: const Text('Visible draft title'),
              semanticLabel: 'Open draft',
              onPressed: () => rowPresses++,
              trailing: HeroButton(
                semanticLabel: 'Archive draft',
                focusNode: archiveFocus,
                child: const Icon(Icons.archive),
                onPressed: () => archives++,
              ),
            ),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Visible draft title'), findsNothing);
    for (final label in ['Open draft', 'Archive draft']) {
      final finder = find.bySemanticsLabel(label);
      expect(finder, findsOneWidget);
      final node = tester.getSemantics(finder);
      expect(node.getSemanticsData().hasAction(ui.SemanticsAction.tap), isTrue);
      node.owner!.performAction(node.id, ui.SemanticsAction.tap);
      await tester.pump();
    }
    expect(rowPresses, 1);
    expect(archives, 1);
    await tester.tap(find.bySemanticsLabel('Archive draft'));
    expect(rowPresses, 1);
    expect(archives, 2);
    archiveFocus.requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(rowPresses, 1);
    expect(archives, 3);
  });

  testWidgets('an actionable row responds to touch, Enter and Space', (
    tester,
  ) async {
    var activations = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      host(
        HeroListGroup(
          children: [
            HeroListGroupItem(
              focusNode: focus,
              title: const Text('Profile'),
              description: const Text('Contact details'),
              onPressed: () => activations++,
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Profile'));
    expect(activations, 1);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(activations, 3);
  });

  testWidgets(
    'exposes one named action and skips disabled rows in keyboard navigation',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final disabledFocus = FocusNode();
        final enabledFocus = FocusNode();
        addTearDown(disabledFocus.dispose);
        addTearDown(enabledFocus.dispose);
        var disabledCalls = 0;
        await tester.pumpWidget(
          host(
            HeroListGroup(
              children: [
                HeroListGroupItem(
                  title: const Text('Unavailable'),
                  focusNode: disabledFocus,
                  isDisabled: true,
                  onPressed: () => disabledCalls++,
                ),
                HeroListGroupItem(
                  title: const Text('Notifications'),
                  description: const Text('Alerts and badges'),
                  trailing: const HeroListGroupChevron(),
                  focusNode: enabledFocus,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        );

        final disabled = tester
            .getSemantics(find.bySemanticsLabel('Unavailable'))
            .getSemanticsData();
        final enabled = tester
            .getSemantics(find.bySemanticsLabel(RegExp('^Notifications')))
            .getSemanticsData();
        // ignore: deprecated_member_use (required by the Flutter 3.32 floor)
        expect(disabled.hasFlag(ui.SemanticsFlag.isEnabled), isFalse);
        expect(disabled.hasAction(ui.SemanticsAction.tap), isFalse);
        // ignore: deprecated_member_use (required by the Flutter 3.32 floor)
        expect(enabled.hasFlag(ui.SemanticsFlag.isButton), isTrue);
        expect(enabled.hasAction(ui.SemanticsAction.tap), isTrue);
        expect(enabled.label, contains('Notifications'));
        expect(enabled.label, contains('Alerts and badges'));
        await tester.tap(find.text('Unavailable'));
        expect(disabledCalls, 0);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(disabledFocus.hasFocus, isFalse);
        expect(enabledFocus.hasFocus, isTrue);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'keeps leading and trailing slots around wrapping text as width changes',
    (tester) async {
      const leading = ValueKey('leading');
      const trailing = ValueKey('trailing');
      const title = 'Profile';
      const description = 'Name, email address and account preferences';
      const row = HeroListGroup(
        children: [
          HeroListGroupItem(
            title: Text(title),
            description: Text(description),
            leading: Icon(Icons.person, key: leading),
            trailing: HeroListGroupChevron(key: trailing),
          ),
        ],
      );

      await tester.pumpWidget(host(row, width: 440));
      final wideHeight = tester.getSize(find.byType(HeroListGroupItem)).height;
      await tester.pumpWidget(host(row, width: 232));
      final main = tester.getRect(find.text(description));
      expect(tester.getRect(find.byKey(leading)).right, lessThan(main.left));
      expect(
        tester.getRect(find.byKey(trailing)).left,
        greaterThan(main.right),
      );
      expect(
        tester.getSize(find.byType(HeroListGroupItem)).height,
        greaterThan(wideHeight),
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        host(
          const Directionality(textDirection: TextDirection.rtl, child: row),
          width: 232,
        ),
      );
      final rtlMain = tester.getRect(find.text(description));
      expect(
        tester.getRect(find.byKey(leading)).left,
        greaterThan(rtlMain.right),
      );
      expect(
        tester.getRect(find.byKey(trailing)).right,
        lessThan(rtlMain.left),
      );
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    },
  );

  testWidgets('shows the scoped surface, text and divider colors', (
    tester,
  ) async {
    final local = HeroTokens.dark.copyWith(
      surfaceSecondary: const Color(0xff29344a),
      foreground: const Color(0xffe7f0ff),
      muted: const Color(0xffaab8d0),
      separator: const Color(0xff445270),
    );
    const group = HeroListGroup(
      variant: HeroSurfaceVariant.secondary,
      children: [
        HeroListGroupItem(
          title: Text('Account'),
          description: Text('Settings'),
        ),
        HeroSeparator(),
        HeroListGroupItem(
          title: Text('Billing'),
          trailing: HeroListGroupChevron(),
        ),
      ],
    );
    await tester.pumpWidget(
      host(HeroTheme(mode: ThemeMode.dark, dark: local, child: group)),
    );
    final box = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(HeroSurface),
            matching: find.byType(DecoratedBox),
          ),
        )
        .where(
          (widget) =>
              (widget.decoration as BoxDecoration).color ==
              local.surfaceSecondary,
        );
    expect(box, hasLength(1));
    expect(
      DefaultTextStyle.of(tester.element(find.text('Account'))).style.color,
      local.foreground,
    );
    expect(
      DefaultTextStyle.of(tester.element(find.text('Settings'))).style.color,
      local.muted,
    );
    expect(
      tester.widget<Icon>(find.byIcon(Icons.chevron_right)).color,
      local.muted,
    );
    final divider = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(HeroSeparator),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(divider.color, local.separator);
  });
}
