import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
                onPressed: () => HeroBottomSheet.show<void>(
                  context,
                  builder: (_, _) => content,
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

  testWidgets('sheet composes slots and returns a selected result', (
    tester,
  ) async {
    final trigger = FocusNode();
    addTearDown(trigger.dispose);
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                focusNode: trigger,
                onPressed: () async {
                  result = await HeroBottomSheet.show<String>(
                    context,
                    header: const Text('Filters'),
                    footer: Builder(
                      builder: (context) => TextButton(
                        onPressed: () => Navigator.pop(context, 'confirmed'),
                        child: const Text('Apply'),
                      ),
                    ),
                    builder: (_, controller) => ListView(
                      controller: controller,
                      children: const [Text('Recent')],
                    ),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );
    trigger.requestFocus();
    await tester.pump();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);
    expect(trigger.hasFocus, isFalse);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsNothing);
    expect(trigger.hasFocus, isTrue);
    expect(result, 'confirmed');
  });

  testWidgets(
    'touch body drag expands, then scrolls; handle collapses and dismisses',
    (tester) async {
      _viewport(tester);
      final semantics = tester.ensureSemantics();
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [0.5, 0.8],
          header: const Text('Sticky header'),
          footer: const Text('Sticky footer'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemExtent: 48,
            itemCount: 50,
            itemBuilder: (_, index) => Text('Row $index'),
          ),
        ),
      );

      final header = find.text('Sticky header');
      final footer = find.text('Sticky footer');
      final initialTop = tester.getTopLeft(header).dy;
      final footerTop = tester.getTopLeft(footer).dy;
      expect(initialTop, closeTo(344, 1));

      await tester.drag(find.byType(ListView), const Offset(0, -125));
      await tester.pumpAndSettle();
      final expandedTop = tester.getTopLeft(header).dy;
      expect(expandedTop, closeTo(initialTop - 180, 1));
      expect(tester.getTopLeft(footer).dy, closeTo(footerTop, 1));

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('Row 10').hitTestable(), findsOneWidget);
      expect(tester.getTopLeft(header).dy, closeTo(expandedTop, 1));
      expect(tester.getTopLeft(footer).dy, closeTo(footerTop, 1));

      final handle = find.bySemanticsLabel('Resize sheet');
      await tester.drag(handle, const Offset(0, 155));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(initialTop, 1));
      await tester.drag(handle, const Offset(0, 100));
      await tester.pumpAndSettle();
      expect(header, findsNothing);
      semantics.dispose();
    },
  );

  testWidgets('keyboard adjusts detents from the focused handle', (
    tester,
  ) async {
    _viewport(tester);
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [0.5, 0.75],
        header: const Text('Keyboard sheet'),
        builder: (_, controller) => ListView(controller: controller),
      ),
    );
    final header = find.text('Keyboard sheet');
    final initialTop = tester.getTopLeft(header).dy;
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header).dy, closeTo(initialTop - 150, 1));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header).dy, closeTo(initialTop, 1));
  });

  testWidgets('a focused editor and sticky action remain above the keyboard', (
    tester,
  ) async {
    _viewport(tester);
    final editor = FocusNode();
    addTearDown(editor.dispose);
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        initialDetent: 0.9,
        footer: const Text('Sticky action'),
        builder: (_, controller) => ListView(
          controller: controller,
          children: [TextField(focusNode: editor)],
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'typed in sheet');
    expect(editor.hasFocus, isTrue);
    expect(
      tester.getBottomRight(find.text('Sticky action')).dy,
      closeTo(600, 1),
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 290);
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(find.byType(EditableText)).dy, lessThan(310));
    expect(
      tester.getBottomRight(find.text('Sticky action')).dy,
      closeTo(310, 1),
    );
    expect(editor.hasFocus, isTrue);
    expect(find.text('typed in sheet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'sheet uses the trigger theme and Escape restores trigger focus',
    (tester) async {
      _viewport(tester);
      final trigger = FocusNode();
      final inside = FocusNode();
      addTearDown(trigger.dispose);
      addTearDown(inside.dispose);
      const overlay = Color(0xff193256);
      Brightness? brightness;
      await _openSheet(
        tester,
        trigger: trigger,
        scope: (child) => HeroTheme(
          mode: ThemeMode.dark,
          dark: HeroTokens.dark.copyWith(overlay: overlay),
          child: child,
        ),
        (context) => HeroBottomSheet.show<void>(
          context,
          semanticLabel: 'Themed sheet',
          builder: (context, controller) {
            brightness = HeroTheme.brightnessOf(context);
            return ListView(
              controller: controller,
              children: [
                TextButton(
                  autofocus: true,
                  focusNode: inside,
                  onPressed: () {},
                  child: const Text('Inside'),
                ),
              ],
            );
          },
        ),
      );
      expect(brightness, Brightness.dark);
      expect(
        find.ancestor(
          of: find.text('Inside'),
          matching: find.byWidgetPredicate(
            (widget) => widget is Material && widget.color == overlay,
          ),
        ),
        findsOneWidget,
      );
      expect(inside.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(trigger.hasFocus, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Inside'), findsNothing);
      expect(trigger.hasFocus, isTrue);
    },
  );

  testWidgets(
    'barrier dismisses by default and platform back works with a protected barrier',
    (tester) async {
      _viewport(tester);
      var dismissible = true;
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          isDismissible: dismissible,
          builder: (_, controller) => ListView(
            controller: controller,
            children: const [Text('Modal content')],
          ),
        ),
      );
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Modal content'), findsNothing);

      dismissible = false;
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Modal content'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Modal content'), findsNothing);
    },
  );

  testWidgets('a caller can remove its sheet without popping a newer route', (
    tester,
  ) async {
    PopupRoute<void>? sheet;
    final navigator = GlobalKey<NavigatorState>();
    await _openSheet(tester, navigator: navigator, (context) {
      sheet = HeroBottomSheet.route<void>(
        context,
        builder: (_, controller) => ListView(
          controller: controller,
          children: const [Text('Owned modal')],
        ),
      );
      return navigator.currentState!.push(sheet!);
    });
    navigator.currentState!.push<void>(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: Text('Newer page')),
      ),
    );
    await tester.pumpAndSettle();
    sheet!.navigator!.removeRoute(sheet!);
    await tester.pumpAndSettle();
    expect(find.text('Newer page'), findsOneWidget);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Owned modal'), findsNothing);
    expect(find.text('Open'), findsOneWidget);
  });
}

void _viewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 600);
  addTearDown(tester.view.reset);
}

Future<void> _openSheet(
  WidgetTester tester,
  Future<void> Function(BuildContext) open, {
  FocusNode? trigger,
  Widget Function(Widget)? scope,
  GlobalKey<NavigatorState>? navigator,
}) async {
  final entry = Builder(
    builder: (context) => TextButton(
      autofocus: true,
      focusNode: trigger,
      onPressed: () => open(context),
      child: const Text('Open'),
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      home: Scaffold(body: scope?.call(entry) ?? entry),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}
