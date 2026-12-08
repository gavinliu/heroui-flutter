import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('route content retains scoped RTL under an LTR Navigator', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: Align(
              child: HeroPopover(
                triggerBuilder: (_, open, focus) => HeroButton(
                  focusNode: focus,
                  onPressed: open,
                  child: const Text('Open'),
                ),
                builder: (_, _) => const Text('Route content'),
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

  testWidgets('Escape closes a scoped popover and returns focus', (
    tester,
  ) async {
    final trigger = FocusNode();
    addTearDown(trigger.dispose);
    final actionFocus = FocusNode();
    addTearDown(actionFocus.dispose);
    const scopedColor = Color(0xffd63579);
    var actions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroTheme(
            light: HeroTokens.light.copyWith(accent: scopedColor),
            child: Align(
              child: HeroPopover(
                focusNode: trigger,
                semanticLabel: 'Actions',
                triggerBuilder: (context, open, focusNode) => HeroButton(
                  focusNode: focusNode,
                  onPressed: open,
                  child: const Text('Open panel'),
                ),
                builder: (context, controller) => TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: HeroTheme.of(context).accent,
                  ),
                  autofocus: true,
                  focusNode: actionFocus,
                  onPressed: () => actions++,
                  child: const Text('Panel action'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    trigger.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    final action = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Panel action'),
    );
    expect(action.style!.foregroundColor!.resolve({}), scopedColor);
    expect(trigger.hasFocus, isFalse);
    expect(actionFocus.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(actionFocus.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Panel action'), findsNothing);
    expect(trigger.hasPrimaryFocus, isTrue);
    expect(actions, 0);
  });
  testWidgets('edge placement flips and scroll/resize keeps focused content', (
    tester,
  ) async {
    final scroll = ScrollController(initialScrollOffset: 50);
    final editFocus = FocusNode();
    addTearDown(scroll.dispose);
    addTearDown(editFocus.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 400);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const panel = ValueKey('edge panel');
    const trigger = ValueKey('edge trigger');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            controller: scroll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const SizedBox(height: 390),
                HeroPopover(
                  triggerBuilder: (context, open, focus) => HeroButton(
                    key: trigger,
                    focusNode: focus,
                    onPressed: open,
                    child: const Text('Open near edge'),
                  ),
                  builder: (_, _) => SizedBox(
                    key: panel,
                    width: 320,
                    height: 120,
                    child: TextField(focusNode: editFocus, autofocus: true),
                  ),
                ),
                const SizedBox(height: 320),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(trigger));
    await tester.pumpAndSettle();
    final original = tester.getRect(find.byKey(panel));
    expect(
      original.bottom,
      lessThan(tester.getTopLeft(find.byKey(trigger)).dy),
    );
    expect(original.right, lessThanOrEqualTo(472));
    expect(editFocus.hasPrimaryFocus, isTrue);
    await tester.enterText(find.byType(TextField), 'Retain this');
    scroll.jumpTo(100);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(panel)).top,
      closeTo(original.top - 50, 1),
    );

    tester.view.physicalSize = const Size(280, 310);
    tester.view.viewInsets = const FakeViewPadding(bottom: 70);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final resized = tester.getRect(find.byKey(panel));
    expect(resized.left, greaterThanOrEqualTo(8));
    expect(resized.right, lessThanOrEqualTo(272));
    expect(resized.bottom, lessThanOrEqualTo(232));
    expect(editFocus.hasPrimaryFocus, isTrue);
    expect(find.text('Retain this'), findsOneWidget);
  });

  testWidgets(
    'sheet receives shared controller and barrier never activates background',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      var backgroundActions = 0;
      ScrollController? sheetController;
      const sheetColor = Color(0xff402538);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => backgroundActions++,
                  child: const Text('Background'),
                ),
                HeroTheme(
                  light: HeroTokens.light.copyWith(overlay: sheetColor),
                  child: HeroPopover(
                    semanticLabel: 'Sheet details',
                    presentation: HeroPopoverPresentation.sheet,
                    detents: const [0.5, 0.8],
                    focusNode: focus,
                    triggerBuilder: (context, open, focus) => HeroButton(
                      focusNode: focus,
                      onPressed: open,
                      child: const Text('Launch sheet'),
                    ),
                    builder: (context, controller) {
                      sheetController = controller;
                      return ListView(
                        controller: controller,
                        children: [
                          Text(
                            'Shared content: ${HeroTheme.of(context).overlay == sheetColor}',
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('Launch sheet'));
      await tester.pumpAndSettle();
      expect(sheetController, isNotNull);
      expect(find.byType(DraggableScrollableSheet), findsOneWidget);
      expect(find.text('Shared content: true'), findsOneWidget);
      await tester.tapAt(tester.getCenter(find.text('Background')));
      await tester.pumpAndSettle();
      expect(find.text('Shared content: true'), findsNothing);
      expect(backgroundActions, 0);
      expect(focus.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets('standalone anchored Popover still consumes outside clicks', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    var backgroundActions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TextButton(
                onPressed: () => backgroundActions++,
                child: const Text('Background action'),
              ),
              HeroPopover(
                focusNode: focus,
                triggerBuilder: (context, open, node) => HeroButton(
                  focusNode: node,
                  onPressed: open,
                  child: const Text('Open anchored panel'),
                ),
                builder: (_, _) => const Text('Anchored details'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open anchored panel'));
    await tester.pumpAndSettle();
    expect(find.text('Anchored details'), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.text('Background action')));
    await tester.pumpAndSettle();
    expect(backgroundActions, 0);
    expect(find.text('Anchored details'), findsNothing);
    expect(focus.hasPrimaryFocus, isTrue);
  });

  testWidgets('route owner can remove only its covered popover', (
    tester,
  ) async {
    final navigation = GlobalKey<NavigatorState>();
    late BuildContext origin;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigation,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              origin = context;
              return const Text('Origin screen');
            },
          ),
        ),
      ),
    );
    final route = HeroPopover.route<String>(
      origin,
      presentation: HeroPopoverPresentation.anchored,
      builder: (_, _) => const Text('Owned popover'),
    );
    final result = navigation.currentState!.push(route);
    await tester.pumpAndSettle();
    expect(find.text('Owned popover'), findsOneWidget);
    navigation.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Newer page')),
      ),
    );
    await tester.pumpAndSettle();
    route.navigator!.removeRoute(route);
    await tester.pumpAndSettle();
    expect(await result, isNull);
    expect(find.text('Newer page'), findsOneWidget);
    navigation.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Origin screen'), findsOneWidget);
    expect(find.text('Owned popover'), findsNothing);
  });
}
