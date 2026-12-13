import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:heroui/heroui.dart';
import 'package:heroui/src/chevron_mark.dart';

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
    final pointerEvents = <String>[];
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
              onPressIn: () => pointerEvents.add('in'),
              onPressOut: () => pointerEvents.add('out'),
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
    expect(pointerEvents, isEmpty);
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

  testWidgets('a ripple row scales its content without scaling the row', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(
      host(
        HeroListGroup(
          children: [
            HeroListGroupItem(
              title: const Text('Notifications'),
              trailing: const HeroListGroupChevron(),
              feedback: HeroFeedback.ripple,
              onPressed: () => activations++,
            ),
          ],
        ),
      ),
    );

    final button = find.byType(TextButton);
    final title = find.text('Notifications');
    expect(
      tester.widget<HeroSurface>(find.byType(HeroSurface)).clipBehavior,
      Clip.antiAlias,
    );
    final buttonRect = tester.getRect(button);
    final titleWidth = tester.getRect(title).width;
    final press = await tester.startGesture(tester.getCenter(title));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getRect(button), buttonRect);
    expect(tester.getRect(title).width, lessThan(titleWidth));

    await press.up();
    await tester.pumpAndSettle();
    expect(activations, 1);
    expect(tester.getRect(title).width, closeTo(titleWidth, .001));
  });

  testWidgets('row press callbacks survive changes to visual feedback', (
    tester,
  ) async {
    final events = <String>[];
    Widget row({
      HeroFeedback feedback = HeroFeedback.none,
      bool animate = true,
      bool disabled = false,
    }) => host(
      HeroListGroup(
        children: [
          HeroListGroupItem(
            title: const Text('Appearance'),
            onPressIn: () => events.add('in'),
            onPressOut: () => events.add('out'),
            onPressed: () => events.add('tap'),
            onLongPress: () => events.add('hold'),
            isDisabled: disabled,
            feedback: feedback,
            animate: animate,
          ),
        ],
      ),
    );

    await tester.pumpWidget(row());
    final target = find.bySubtype<TextButton>();
    final style = tester.widget<TextButton>(target).style!;
    expect(
      style.overlayColor!.resolve({WidgetState.pressed}),
      Colors.transparent,
    );
    final position = tester.getCenter(target);
    final brief = await tester.startGesture(position);
    expect(events, ['in']);
    await tester.pump(const Duration(milliseconds: 40));
    await brief.up();
    expect(events, ['in', 'tap']);
    await tester.pump(const Duration(milliseconds: 90));
    expect(events, ['in', 'tap', 'out']);

    events.clear();
    await tester.pumpWidget(row(feedback: HeroFeedback.ripple));
    final hold = await tester.startGesture(position);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(row(feedback: HeroFeedback.ripple, animate: false));
    await tester.pump(const Duration(milliseconds: 300));
    expect(events, ['in', 'hold']);
    await hold.up();
    expect(events, ['in', 'hold', 'out']);

    events.clear();
    await tester.pumpWidget(row(disabled: true));
    await tester.longPressAt(position);
    await tester.pumpAndSettle();
    expect(events, isEmpty);
  });

  testWidgets('a row with press callbacks tracks the pointer without a tap', (
    tester,
  ) async {
    final events = <String>[];
    Widget row({bool disabled = false}) => host(
      HeroListGroup(
        children: [
          HeroListGroupItem(
            title: const Text('Appearance'),
            onPressIn: () => events.add('in'),
            onPressOut: () => events.add('out'),
            isDisabled: disabled,
            trailing: HeroButton(
              onPressed: () => events.add('trailing'),
              child: const Text('Change'),
            ),
          ),
        ],
      ),
    );

    await tester.pumpWidget(row());
    final label = find.text('Appearance');
    expect(
      tester
          .getSemantics(label)
          .getSemanticsData()
          .hasAction(ui.SemanticsAction.tap),
      isFalse,
    );
    final center = tester.getCenter(label);
    final press = await tester.startGesture(center);
    expect(events, ['in']);
    await tester.pump(const Duration(milliseconds: 140));
    await press.moveTo(const Offset(350, 150));
    expect(events, ['in', 'out']);
    await press.moveTo(center);
    expect(events, ['in', 'out', 'in']);
    await press.up();
    await tester.pump(const Duration(milliseconds: 140));
    expect(events, ['in', 'out', 'in', 'out']);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(events, ['in', 'out', 'in', 'out', 'trailing']);

    events.clear();
    await tester.pumpWidget(row(disabled: true));
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(events, isEmpty);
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
      final rotation = find.descendant(
        of: find.byKey(trailing),
        matching: find.byType(RotatedBox),
      );
      expect(tester.widget<RotatedBox>(rotation).quarterTurns, 1);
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
    final chevron = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(HeroListGroupChevron),
        matching: find.byType(CustomPaint),
      ),
    );
    expect((chevron.painter! as HeroChevronPainter).color, local.muted);
    expect(find.byType(HeroSeparator), paints..rect(color: local.separator));
  });
}
