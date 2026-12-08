import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('route content retains scoped RTL under an LTR Navigator', (
    tester,
  ) async {
    const content = Text('Route content');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => HeroDialog.show<void>(
                  context,
                  title: const Text('Dialog'),
                  body: content,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Route content'));
    expect(Directionality.of(context), TextDirection.rtl);
  });

  testWidgets(
    'opens a named modal, blocks background taps and returns a result',
    (tester) async {
      final semantics = tester.ensureSemantics();
      var backgroundTaps = 0;
      bool? result;
      await tester.pumpWidget(
        _host(
          (context) => Stack(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: HeroButton(
                  onPressed: () => backgroundTaps++,
                  child: const Text('Background action'),
                ),
              ),
              Center(
                child: HeroButton(
                  child: const Text('Open dialog'),
                  onPressed: () async {
                    result = await HeroDialog.show<bool>(
                      context,
                      title: const Text('Publish draft?'),
                      body: const Text(
                        'Readers will be able to see this draft.',
                      ),
                      dismissible: false,
                      footer: Builder(
                        builder: (context) => HeroButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Publish'),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
      final background = tester.getCenter(find.text('Background action'));
      await tester.tap(find.text('Open dialog'));
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Publish draft?').evaluate(), hasLength(1));
      expect(
        find.semantics
            .byPredicate(
              (node) => node.getSemanticsData().role == SemanticsRole.dialog,
            )
            .evaluate(),
        hasLength(1),
      );
      expect(
        find.text('Readers will be able to see this draft.'),
        findsOneWidget,
      );
      expect(find.semantics.byLabel('Background action').evaluate(), isEmpty);

      await tester.tapAt(background);
      await tester.pumpAndSettle();
      expect(backgroundTaps, 0);
      expect(find.text('Publish draft?'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Publish draft?'), findsOneWidget);
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(find.text('Publish draft?'), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets(
    'loops Tab inside, dismisses on Escape and restores trigger focus',
    (tester) async {
      final trigger = FocusNode();
      final lastAction = FocusNode();
      addTearDown(trigger.dispose);
      addTearDown(lastAction.dispose);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          (context) => Center(
            child: HeroButton(
              focusNode: trigger,
              onPressed: () => HeroDialog.show<void>(
                context,
                title: const Text('Review changes'),
                body: const Text('This is a focused task.'),
                closeLabel: 'Close review',
                // A focus request outside the modal must be ignored.
                initialFocus: trigger,
                footer: HeroButton(
                  focusNode: lastAction,
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ),
              child: const Text('Open review'),
            ),
          ),
        ),
      );
      trigger.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_focusedLabel('Close review'), isTrue);
      expect(trigger.hasFocus, isFalse);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(lastAction.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(_focusedLabel('Close review'), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Review changes'), findsNothing);
      expect(trigger.hasPrimaryFocus, isTrue);

      // The same live trigger can open a new dialog and use the close control.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Close review'));
      await tester.pumpAndSettle();
      expect(find.text('Review changes'), findsNothing);
      expect(trigger.hasPrimaryFocus, isTrue);
      semantics.dispose();
    },
  );

  testWidgets(
    'allows a dialog control to receive caller-selected initial focus',
    (tester) async {
      final fieldFocus = FocusNode();
      addTearDown(fieldFocus.dispose);
      await tester.pumpWidget(
        _host(
          (context) => HeroButton(
            onPressed: () => HeroDialog.show<void>(
              context,
              title: const Text('Rename'),
              body: TextField(focusNode: fieldFocus),
              initialFocus: fieldFocus,
            ),
            child: const Text('Open rename'),
          ),
        ),
      );
      await tester.tap(find.text('Open rename'));
      await tester.pumpAndSettle();
      expect(fieldFocus.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Rename'), findsNothing);
    },
  );

  testWidgets('uses the initiating light and dark theme outside its subtree', (
    tester,
  ) async {
    const customOverlay = Color(0xff123456);
    const customMuted = Color(0xff654321);
    await tester.pumpWidget(
      _host(
        (context) => Row(
          children: [
            const HeroTheme(
              mode: ThemeMode.light,
              child: _ThemeTrigger('Light'),
            ),
            HeroTheme(
              mode: ThemeMode.dark,
              dark: HeroTokens.dark.copyWith(
                overlay: customOverlay,
                muted: customMuted,
              ),
              child: const _ThemeTrigger('Dark'),
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(_panelFill(tester), const Color(0xffffffff));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Theme example'), findsNothing);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(_panelFill(tester), customOverlay);
    expect(
      DefaultTextStyle.of(tester.element(find.text('Scoped colors')))
          .style
          .color,
      customMuted,
    );
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('Theme example'), findsNothing);
  });
}

Widget _host(WidgetBuilder builder) => MaterialApp(
  home: Scaffold(body: Builder(builder: builder)),
);

bool _focusedLabel(String label) => find.semantics
    .byFlag(SemanticsFlag.isFocused)
    .evaluate()
    .any((node) => node.label == label);

Color? _panelFill(WidgetTester tester) => tester
    .widget<Material>(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.type == MaterialType.card,
        ),
      ),
    )
    .color;

class _ThemeTrigger extends StatelessWidget {
  const _ThemeTrigger(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => HeroButton(
    onPressed: () {
      final route = HeroDialog.route<void>(
        context,
        title: const Text('Theme example'),
        body: const Text('Scoped colors'),
      );
      Navigator.of(context).push(route);
    },
    child: Text(label),
  );
}
