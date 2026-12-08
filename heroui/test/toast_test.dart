import 'dart:ui' show PointerDeviceKind, SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/toast.dart';

void main() {
  testWidgets('rapid notifications respect the cap and promote FIFO', (
    tester,
  ) async {
    late HeroToastController toast;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) =>
            HeroToastHost(maxVisible: 2, child: child!),
        home: Builder(
          builder: (context) {
            toast = HeroToastHost.of(context);
            return const Scaffold();
          },
        ),
      ),
    );

    final first = toast.show('First', duration: null);
    toast.show('Second', duration: null);
    toast.show('Third', duration: null);
    toast.show('Fourth', duration: null);
    await tester.pump();

    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsOneWidget);
    expect(find.text('Third'), findsNothing);
    expect(find.text('Fourth'), findsNothing);

    toast.dismiss(first);
    await tester.pump();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
    expect(find.text('Third'), findsOneWidget);
    expect(find.text('Fourth'), findsNothing);
  });

  testWidgets('queue overflow retains the newest waiting message', (
    tester,
  ) async {
    final toast = await _host(tester, maxVisible: 1, maxQueued: 1);
    final first = toast.show('First', duration: null);
    final second = toast.show('Second', duration: null);
    toast.show('Third', duration: null);
    toast.dismiss(second); // Safe after overflow.
    await tester.pump();
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsNothing);
    expect(find.text('Third'), findsNothing);
    toast.dismiss(first);
    await tester.pump();
    expect(find.text('Third'), findsOneWidget);
  });

  testWidgets('waiting time does not consume timeout', (tester) async {
    final toast = await _host(tester, maxVisible: 1);
    final first = toast.show('Persistent', duration: null);
    toast.show('Timed', duration: const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Timed'), findsNothing);
    toast.dismiss(first);
    await tester.pump();
    expect(find.text('Timed'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 999));
    expect(find.text('Timed'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('Timed'), findsNothing);
  });

  testWidgets('hover pauses and resumes timeout', (tester) async {
    final toast = await _host(tester);
    toast.show('Hover to pause', duration: const Duration(seconds: 1));
    await tester.pump();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(
      location: tester.getCenter(find.text('Hover to pause')),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Hover to pause'), findsOneWidget);
    await mouse.moveTo(const Offset(2, 500));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Hover to pause'), findsNothing);
    await mouse.removePointer();
  });

  testWidgets(
    'toasts announce status and expose independent action and close',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final toast = await _host(tester);
      var undo = 0;
      toast.show(
        'Removed',
        description: 'Draft moved to trash',
        variant: HeroToastVariant.success,
        actionLabel: 'Undo',
        onAction: () => undo++,
        duration: null,
      );
      toast.show(
        'Another notification',
        duration: null,
        dismissLabel: 'Dismiss other',
      );
      await tester.pump();

      final status = tester.getSemantics(
        find.bySemanticsLabel('Removed\nDraft moved to trash'),
      );
      expect(
        // ignore: deprecated_member_use
        status.getSemanticsData().hasFlag(SemanticsFlag.isLiveRegion),
        isTrue,
      );
      expect(find.bySemanticsLabel('Dismiss other'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Dismiss other'));
      await tester.pump();
      expect(find.text('Another notification'), findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(undo, 1);
      expect(find.text('Removed'), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets(
    'touch swipe dismisses without blocking the page outside the card',
    (tester) async {
      int pageTaps = 0;
      final toast = await _host(
        tester,
        screen: Center(
          child: TextButton(
            onPressed: () => pageTaps++,
            child: const Text('Page action'),
          ),
        ),
      );
      toast.show('Swipe me', duration: null);
      await tester.pump();
      await tester.tap(find.text('Page action'));
      expect(pageTaps, 1);
      await tester.drag(find.text('Swipe me'), const Offset(140, 0));
      await tester.pump();
      expect(find.text('Swipe me'), findsNothing);
    },
  );

  testWidgets('showing feedback does not request focus', (tester) async {
    final input = FocusNode();
    addTearDown(input.dispose);
    final toast = await _host(
      tester,
      screen: TextField(focusNode: input, autofocus: true),
    );
    await tester.pumpAndSettle();
    expect(input.hasPrimaryFocus, isTrue);
    toast.show('No focus interruption', duration: null);
    await tester.pump();
    expect(input.hasPrimaryFocus, isTrue);
  });

  testWidgets('bottom stack stays within safe bounds on a narrow screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 460);
    tester.view.padding = const FakeViewPadding(bottom: 30);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    final toast = await _host(tester, placement: HeroToastPlacement.bottom);
    toast.show(
      'A longer title that wraps on a narrow screen',
      description: 'This longer description should still leave room for Undo.',
      duration: null,
      actionLabel: 'Undo',
      onAction: () {},
    );
    await tester.pump();
    final action = tester.getRect(find.text('Undo'));
    expect(action.left, greaterThan(0));
    expect(action.right, lessThan(320));
    expect(action.top, greaterThan(230));
    expect(action.bottom, lessThan(430));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('unmount drops entries and cancels pending timers', (
    tester,
  ) async {
    final toast = await _host(tester, maxVisible: 1);
    toast.show('Displayed', duration: const Duration(hours: 1));
    toast.show('Queued');
    await tester.pump();
    expect(find.text('Displayed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    // Flutter's widget-test invariant checks for outstanding timers at teardown.
    expect(() => toast.show('Unbound'), throwsStateError);
    expect(find.text('Displayed'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Future<HeroToastController> _host(
  WidgetTester tester, {
  int maxVisible = 3,
  int maxQueued = 24,
  Widget? screen,
  HeroToastPlacement placement = HeroToastPlacement.top,
}) async {
  late HeroToastController toast;
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => HeroToastHost(
        maxVisible: maxVisible,
        maxQueued: maxQueued,
        placement: placement,
        child: child!,
      ),
      home: Builder(
        builder: (context) {
          toast = HeroToastHost.of(context);
          return Scaffold(body: screen);
        },
      ),
    ),
  );
  return toast;
}
