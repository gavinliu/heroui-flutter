import 'dart:async';
import 'dart:math' as math;
import 'dart:ui'
    show GestureSettings, ImageByteFormat, PointerDeviceKind, SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

const _heightOnlyMotion = HeroToastStackMotion(
  offset: HeroToastStackValue(0, 0),
  scale: HeroToastStackValue(1, 1),
  enterTop: HeroToastTransition(duration: Duration.zero),
  exitTop: HeroToastTransition(duration: Duration.zero),
);

Finder _stackCard(int id) => find.byWidgetPredicate(
  (widget) => widget is Positioned && widget.key == ValueKey(id),
);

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

  testWidgets('a stacked toast starts timing after its show callback', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    final events = <String>[];
    toast.show(
      'Outer',
      duration: Duration.zero,
      onShow: () {
        events.add('show outer');
        toast.show(
          'Inner',
          duration: Duration.zero,
          onShow: () => events.add('show inner'),
          onHide: () => events.add('hide inner'),
        );
      },
      onHide: () => events.add('hide outer'),
    );

    expect(events, ['show outer', 'show inner']);
    await tester.pump(const Duration(milliseconds: 1));
    expect(events, ['show outer', 'show inner', 'hide inner', 'hide outer']);
  });

  testWidgets('identified toasts are reused until they are hidden', (
    tester,
  ) async {
    final toast = await _host(
      tester,
      maxVisible: 1,
      maxQueued: 0,
      stacked: true,
    );
    final shown = <String>[];
    final hidden = <String>[];
    final first = toast.show(
      'First',
      id: 'sample',
      duration: null,
      onShow: () => shown.add('first'),
      onHide: () => hidden.add('first'),
    );
    expect(
      toast.show(
        'Duplicate',
        id: 'sample',
        onShow: () => shown.add('duplicate'),
        onHide: () => hidden.add('duplicate'),
      ),
      first,
    );
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Duplicate'), findsNothing);
    expect(shown, ['first']);
    expect(hidden, isEmpty);

    final second = toast.show(
      'Second',
      duration: const Duration(seconds: 1),
      onShow: () {
        expect(hidden, ['first']);
        shown.add('second');
      },
      onHide: () => hidden.add('second'),
    );
    expect(hidden, ['first']);
    expect(shown, ['first', 'second']);
    await tester.pump(const Duration(seconds: 1));
    expect(hidden, ['first', 'second']);
    toast.dismiss(first);
    toast.dismiss(second);

    final third = toast.show(
      'Third',
      id: 'sample',
      duration: null,
      onHide: () => hidden.add('third'),
    );
    expect(third, isNot(first));
    toast.dismissAll();
    toast.dismissAll();
    expect(hidden, ['first', 'second', 'third']);
  });

  testWidgets('batch dismissal removes all targets before calling onHide', (
    tester,
  ) async {
    final toast = await _host(tester, maxVisible: 1);
    final hidden = <String>[];
    late int replacement;
    final first = toast.show(
      'First',
      onHide: () {
        hidden.add('first');
        replacement = toast.show(
          'Replacement',
          id: 'waiting',
          duration: null,
          onHide: () => hidden.add('replacement'),
        );
      },
    );
    final second = toast.show(
      'Waiting',
      id: 'waiting',
      onHide: () => hidden.add('waiting'),
    );
    toast.show('Survivor', duration: null);
    await tester.pump();
    expect(find.text('First'), findsOneWidget);

    toast.dismissMany([second, first, second, -1]);
    expect(hidden, ['first', 'waiting']);
    expect(replacement, isNot(second));
    await tester.pump();
    expect(find.text('Survivor'), findsOneWidget);
    expect(find.text('Waiting'), findsNothing);

    toast.dismiss();
    await tester.pump(const Duration(seconds: 5));
    expect(hidden, ['first', 'waiting', 'replacement']);
    expect(find.text('Survivor'), findsOneWidget);
  });

  testWidgets('stacked toasts show the newest and time hidden entries', (
    tester,
  ) async {
    final toast = await _host(tester, maxVisible: 1, stacked: true);
    toast.show('Previous', duration: null);
    toast.show(
      'Expires behind the stack',
      duration: const Duration(seconds: 1),
    );
    final front = toast.show('Newest', duration: null);
    await tester.pumpAndSettle();
    expect(find.text('Newest'), findsOneWidget);
    expect(find.text('Previous'), findsNothing);
    expect(find.text('Expires behind the stack'), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    toast.dismiss(front);
    await tester.pumpAndSettle();
    expect(find.text('Previous'), findsOneWidget);
    expect(find.text('Expires behind the stack'), findsNothing);
  });

  testWidgets('stack capacity is measured independently of visible depth', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    var oldestDismissals = 0;
    toast.show('Oldest', duration: null, onHide: () => oldestDismissals++);
    final others = [
      for (var i = 0; i < 32; i++) toast.show('Later $i', duration: null),
    ];
    await tester.pumpAndSettle();
    expect(find.text('Later 31'), findsOneWidget);
    expect(oldestDismissals, 0);
    toast.dismissMany(others);
    await tester.pumpAndSettle();
    expect(find.text('Oldest'), findsOneWidget);
    expect(oldestDismissals, 0);

    await tester.pumpWidget(const SizedBox());
    final initial = await _host(tester, stacked: true);
    final events = <String>[];
    initial.show('Previous', duration: null, onHide: () => events.add('hide'));
    initial.show(
      'Second',
      duration: null,
      onHide: () => events.add('hide second'),
    );
    final third = initial.show('Third', duration: null);
    await tester.pumpAndSettle();

    final replacement = await _host(tester, stacked: true, maxToasts: 1);
    expect(events, isEmpty);
    replacement.dismiss(third);
    expect(events, isEmpty);
    replacement.show(
      'Newest',
      duration: null,
      onShow: () => events.add('show'),
    );
    expect(events, ['hide', 'hide second', 'show']);
    await tester.pumpAndSettle();
    expect(find.text('Newest'), findsOneWidget);
    replacement.dismiss();
    await tester.pumpAndSettle();
    expect(find.text('Previous'), findsNothing);
  });

  testWidgets('Android toast adopts the breaks for its most recent width', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2.625;
    tester.view.physicalSize = const Size(1080, 2424);
    addTearDown(tester.view.reset);
    const channel = MethodChannel('dev.heroui/paragraph_layout');
    final messenger = tester.binding.defaultBinaryMessenger;
    final requests = <MethodCall>[];
    final replies = <Completer<List<String>>>[];
    const description = 'Files are available on this device and in the cloud.';
    messenger.setMockMethodCallHandler(channel, (call) {
      requests.add(call);
      final reply = Completer<List<String>>();
      replies.add(reply);
      return reply.future;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    late HeroToastController toast;
    await _host(
      tester,
      stacked: true,
      reduceMotion: true,
      screen: Builder(
        builder: (context) {
          toast = HeroToastHost.of(context);
          return const SizedBox.shrink();
        },
      ),
    );
    toast.show('Backup', duration: null, description: description);
    await tester.pump();
    await tester.pump();
    expect(requests, hasLength(1));
    final args = requests.single.arguments as Map;
    expect(requests.single.method, 'wrap');
    expect(args['paragraphs'], [description]);
    expect(args['fontSize'], 37);
    expect(args['rtl'], isFalse);
    expect(find.text(description), findsOneWidget);
    tester.view.physicalSize = const Size(840, 2424);
    await tester.pump();
    expect(requests, hasLength(2));
    final resized = requests.last.arguments as Map;
    expect((args['width'] as int) - (resized['width'] as int), closeTo(240, 1));

    const current = 'Files are available on this\ndevice and in the cloud.';
    replies.last.complete([current]);
    await tester.pumpAndSettle();
    final wrapped = tester.widget<Text>(find.text(current));
    expect(wrapped.softWrap, isFalse);
    expect(wrapped.semanticsLabel, description);
    replies.first.complete([
      'Files are available on this device\nand in the cloud.',
    ]);
    await tester.pumpAndSettle();
    expect(find.text(current), findsOneWidget);
    expect(find.bySemanticsLabel('Backup\n$description'), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('only the first toast past the visible limit stays mounted', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    const oldestLabel = Key('oldest toast content');
    var hides = 0;
    toast.show(
      'Oldest',
      duration: null,
      onHide: () => hides++,
      contentBuilder: (_, _) => const SizedBox(
        width: double.infinity,
        height: 68,
        child: Text('Oldest', key: oldestLabel),
      ),
    );
    await tester.pumpAndSettle();
    final oldest = find.byKey(oldestLabel, skipOffstage: false);
    final original = tester.element(oldest);
    double opacity() {
      double? value;
      tester.element(oldest).visitAncestorElements((element) {
        if (element.widget case Opacity(:final opacity)) {
          value = opacity;
          return false;
        }
        return true;
      });
      return value!;
    }

    toast.show('Second', duration: null);
    toast.show('Third', duration: null);
    await tester.pumpAndSettle();
    final front = toast.show('Fourth', duration: null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.element(oldest), same(original));
    expect(opacity(), closeTo(.5, .03));
    expect(find.byKey(oldestLabel).hitTestable(), findsNothing);
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    expect(hides, 0);

    toast.dismiss(front);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.element(oldest), same(original));
    expect(opacity(), closeTo(.5, .03));
    await tester.pumpAndSettle();
    expect(opacity(), 1);

    toast.show('Fourth again', duration: null);
    toast.show('Fifth', duration: null);
    await tester.pumpAndSettle();
    expect(oldest, findsNothing);
    expect(hides, 0);
  });

  testWidgets('stacked swipe resists inward travel and returns after release', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    toast.show('Swipe me', duration: null);
    await tester.pumpAndSettle();
    final label = find.text('Swipe me');
    final rest = tester.getCenter(label);
    final height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;

    final pull = await tester.startGesture(rest);
    await pull.moveBy(const Offset(0, 12));
    await pull.moveBy(const Offset(0, 175));
    await tester.pumpAndSettle();
    final held = tester.getCenter(label);
    expect(held.dy - rest.dy, closeTo(40 * 175 / height, .3));

    await pull.up();
    await tester.pump();
    expect(tester.getCenter(label), held);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(label).dy, inExclusiveRange(rest.dy, held.dy));
    await tester.pumpAndSettle();
    expect(tester.getCenter(label), rest);
  });

  testWidgets('a released toast uses its configured offset and scale timing', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    const key = ValueKey('toast swipe timing');
    toast.show(
      'Swipe timing',
      duration: null,
      stackMotion: const HeroToastStackMotion(
        offset: HeroToastStackValue(
          0,
          10,
          duration: Duration(milliseconds: 160),
          curve: Curves.linear,
        ),
        scale: HeroToastStackValue(
          1,
          .97,
          duration: Duration(milliseconds: 400),
          curve: Curves.linear,
        ),
      ),
      contentBuilder: (_, _) => const SizedBox(
        key: key,
        width: double.infinity,
        height: 72,
        child: ColoredBox(color: Colors.white),
      ),
    );
    await tester.pumpAndSettle();
    final card = find.byKey(key);
    final rest = tester.getRect(card);
    final drag = await tester.startGesture(rest.center);
    await drag.moveBy(const Offset(0, 14));
    await drag.moveBy(const Offset(0, 160));
    await tester.pumpAndSettle();
    final held = tester.getRect(card);
    expect(held.center.dy, greaterThan(rest.center.dy));
    expect(held.width, closeTo(rest.width * .995, .001));

    await drag.up();
    await tester.pump();
    expect(tester.getRect(card), held);
    await tester.pump(const Duration(milliseconds: 80));
    final returning = tester.getRect(card);
    expect(
      returning.center.dy,
      closeTo((held.center.dy + rest.center.dy) / 2, .01),
    );
    expect(
      returning.width,
      closeTo(held.width + .2 * (rest.width - held.width), .01),
    );

    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getCenter(card), rest.center);
    expect(tester.getRect(card).width, lessThan(rest.width));
    await tester.pumpAndSettle();
    expect(tester.getRect(card), rest);
  });

  testWidgets('stacked toast text keeps the font from the presenting route', (
    tester,
  ) async {
    await _host(
      tester,
      stacked: true,
      screen: DefaultTextStyle(
        style: const TextStyle(fontFamily: 'Route font'),
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () => HeroToastHost.of(context).show(
              'Title',
              description: 'Description',
              actionLabel: 'Action',
              onAction: () {},
              duration: null,
            ),
            child: const Text('Show'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    final title = tester.widget<Text>(find.text('Title'));
    final description = tester.widget<Text>(find.text('Description'));
    final action = tester.widget<Text>(find.text('Action'));
    for (final text in [title, description, action]) {
      expect(text.style?.fontFamily, 'Route font');
    }
    expect(title.style?.letterSpacing, 0);
    expect(description.style?.letterSpacing, 0);
    expect(description.style?.height, closeTo(20 / 14, .001));
  });

  testWidgets('stacked toasts show only supplied icons and dismiss actions', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    var actions = 0;
    final id = toast.show(
      'Payment successful',
      variant: HeroToastVariant.success,
      duration: null,
      actionLabel: 'View receipt',
      onAction: () => actions++,
    );
    await tester.pumpAndSettle();

    final title = find.text('Payment successful');
    expect(find.byIcon(Icons.check_circle_outline), findsNothing);
    expect(find.byIcon(Icons.close), findsNothing);
    expect(
      tester.widget<Text>(title).style?.color,
      HeroTokens.light.successSoftForeground,
    );
    await tester.tap(find.text('View receipt'));
    await tester.pumpAndSettle();
    expect(actions, 1);
    expect(title, findsOneWidget);

    toast.dismiss(id);
    toast.show(
      'Invoice saved',
      duration: null,
      leading: const Icon(Icons.receipt_outlined),
      showCloseButton: true,
      actionLabel: 'Done',
      onAction: () => actions++,
      dismissOnAction: true,
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.receipt_outlined), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(actions, 2);
    expect(find.text('Invoice saved'), findsNothing);
  });

  testWidgets('stacked toast enters from either edge with the native spring', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    final frequency = math.sqrt(900 / 3);
    // The native layout entry uses withSpring, which caps each step at 64 ms.
    final phase = frequency * .064;
    final remainingTravel = 100 * (1 + phase) * math.exp(-phase);

    for (final placement in HeroToastPlacement.values) {
      final id = toast.show('Arriving', placement: placement, duration: null);
      await tester.pump();
      final title = find.text('Arriving');
      final start = tester.getCenter(title).dy;
      await tester.pump(const Duration(milliseconds: 150));
      final during = tester.getCenter(title).dy;
      await tester.pumpAndSettle();
      final rest = tester.getCenter(title).dy;
      final sign = placement == HeroToastPlacement.top ? -1 : 1;
      expect(start - rest, closeTo(sign * 100, .01));
      expect(during - rest, closeTo(sign * remainingTravel, .1));
      toast.dismiss(id);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the stock exit starts at rest when entry is interrupted', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    final title = find.text('Interrupted');
    final shown = toast.show('Interrupted', duration: null);
    await tester.pumpAndSettle();
    final rest = tester.getRect(title);
    toast.dismiss(shown);
    await tester.pumpAndSettle();

    final newToast = toast.show('Interrupted', duration: null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.getRect(title).top, lessThan(rest.top));
    toast.dismiss(newToast);
    await tester.pump();
    expect(tester.getRect(title), rest);
    await tester.pump(const Duration(milliseconds: 75));
    expect(tester.getRect(title).top, lessThan(rest.top));
    expect(tester.getRect(title).width, lessThan(rest.width));
    await tester.pumpAndSettle(const Duration(milliseconds: 16));
    expect(title, findsNothing);
  });

  testWidgets('toast transitions follow the edge and can continue an entry', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    const mark = Key('transition content');
    const motion = HeroToastStackMotion(
      enterTop: HeroToastTransition(
        duration: Duration(milliseconds: 200),
        curve: Curves.linear,
        offset: Offset(-32, -24),
        scale: .6,
        opacity: .2,
      ),
      enterBottom: HeroToastTransition(
        duration: Duration(milliseconds: 400),
        curve: Curves.linear,
        offset: Offset(40, 36),
        scale: .8,
        opacity: .4,
      ),
      exitTop: HeroToastTransition(
        duration: Duration(milliseconds: 300),
        curve: Curves.linear,
        offset: Offset(60, -80),
        scale: .9,
        opacity: 0,
        startFromCurrent: true,
      ),
      exitBottom: HeroToastTransition(
        duration: Duration(milliseconds: 100),
        curve: Curves.linear,
        offset: Offset(-50, 62),
        scale: .75,
        opacity: .2,
        startFromCurrent: true,
      ),
    );
    final content = find.byKey(mark);
    double opacity() => tester
        .widget<Opacity>(
          find.ancestor(of: content, matching: find.byType(Opacity)).first,
        )
        .opacity;
    void expectCenter(Offset expected) =>
        expect((tester.getCenter(content) - expected).distance, lessThan(.001));

    for (final placement in HeroToastPlacement.values) {
      final top = placement == HeroToastPlacement.top;
      final enter = top ? motion.enterTop! : motion.enterBottom!;
      final exit = top ? motion.exitTop! : motion.exitBottom!;
      int show(HeroToastStackMotion motion) => toast.show(
        'Notice',
        placement: placement,
        duration: null,
        stackMotion: motion,
        contentBuilder: (_, _) =>
            const SizedBox(key: mark, width: double.infinity, height: 72),
      );

      show(
        const HeroToastStackMotion(
          enterTop: HeroToastTransition(duration: Duration.zero),
          enterBottom: HeroToastTransition(duration: Duration.zero),
          exitTop: HeroToastTransition(duration: Duration.zero),
          exitBottom: HeroToastTransition(duration: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();
      final rest = tester.getRect(content);
      expect(tester.hasRunningAnimations, isFalse);
      toast.dismiss();
      await tester.pump();
      expect(content, findsNothing);

      final id = show(motion);
      await tester.pump();
      expectCenter(rest.center + enter.offset);
      expect(opacity(), closeTo(enter.opacity, .001));
      final halfwayIn = enter.duration ~/ 2;
      await tester.pump(halfwayIn);
      final entering = tester.getRect(content);
      final enteringOpacity = (1 + enter.opacity) / 2;
      expectCenter(rest.center + enter.offset / 2);
      expect(entering.width, closeTo(rest.width * (1 + enter.scale) / 2, .001));
      expect(opacity(), closeTo(enteringOpacity, .001));

      toast.dismiss(id);
      await tester.pump();
      expect(tester.getRect(content), entering);
      expect(opacity(), closeTo(enteringOpacity, .001));
      final halfwayOut = exit.duration ~/ 2;
      await tester.pump(halfwayOut);
      final exiting = tester.getRect(content);
      expectCenter(
        Offset.lerp(entering.center, rest.center + exit.offset, .5)!,
      );
      expect(
        exiting.width,
        closeTo((entering.width + rest.width * exit.scale) / 2, .001),
      );
      expect(opacity(), closeTo((enteringOpacity + exit.opacity) / 2, .001));
      await tester.pumpAndSettle(const Duration(milliseconds: 16));
      expect(content, findsNothing);
    }
  });

  testWidgets('every visible toast added in the same frame springs in', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    const rear = Key('batched rear toast');
    const front = Key('batched front toast');
    for (final (title, key) in [('Rear', rear), ('Front', front)]) {
      toast.show(
        title,
        duration: null,
        contentBuilder: (_, _) => SizedBox(
          key: key,
          height: 70,
          width: double.infinity,
          child: Center(child: Text(title)),
        ),
      );
    }
    await tester.pump();
    final cards = [find.byKey(rear, skipOffstage: false), find.byKey(front)];
    final starts = [for (final card in cards) tester.getTopLeft(card).dy];
    await tester.pumpAndSettle();

    for (final (index, card) in cards.indexed) {
      expect(tester.getTopLeft(card).dy - starts[index], closeTo(100, 1.5));
    }
  });

  testWidgets(
    'toast depth animates opacity, vertical offset and scale independently',
    (tester) async {
      final toast = await _host(tester, stacked: true, maxVisible: 1);
      const rearKey = Key('rear card');
      final rear = find.byKey(rearKey, skipOffstage: false);
      const motion = HeroToastStackMotion(
        opacity: HeroToastStackValue(
          1,
          .2,
          duration: Duration(milliseconds: 200),
          curve: Curves.linear,
        ),
        offset: HeroToastStackValue(
          0,
          26,
          duration: Duration(milliseconds: 100),
          curve: Curves.linear,
        ),
        scale: HeroToastStackValue(
          1,
          .8,
          duration: Duration(milliseconds: 400),
          curve: Curves.linear,
        ),
      );
      toast.show(
        'Rear',
        duration: null,
        stackMotion: motion,
        contentBuilder: (_, _) {
          return const SizedBox(
            key: rearKey,
            width: double.infinity,
            height: 72,
          );
        },
      );
      await tester.pumpAndSettle();
      final resting = tester.getRect(rear);
      double opacity() => tester
          .widget<Opacity>(
            find.ancestor(of: rear, matching: find.byType(Opacity)).first,
          )
          .opacity;
      final front = toast.show(
        'Front',
        duration: null,
        stackMotion: const HeroToastStackMotion(enabled: false),
        contentBuilder: (_, _) => const SizedBox(
          width: double.infinity,
          height: 72,
          child: Text('Front content'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacity(), closeTo(.6, .001));
      expect(tester.getCenter(rear).dy - resting.center.dy, closeTo(26, .001));
      expect(tester.getRect(rear).width, closeTo(resting.width * .95, .001));
      await tester.pumpAndSettle();
      expect(opacity(), closeTo(.2, .001));
      expect(tester.getRect(rear).width, closeTo(resting.width * .8, .001));

      toast.dismiss(front);
      await tester.pump();
      expect(find.text('Front content'), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacity(), closeTo(.6, .001));
      expect(tester.getCenter(rear).dy, closeTo(resting.center.dy, 1));
      expect(tester.getRect(rear).width, closeTo(resting.width * .85, .001));
      await tester.pumpAndSettle();
      expect(tester.getRect(rear), resting);
    },
  );

  testWidgets(
    'reducing motion settles live toasts without remounting content',
    (tester) async {
      final reduceMotion = ValueNotifier(true);
      addTearDown(reduceMotion.dispose);
      late HeroToastController toast;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => ValueListenableBuilder(
            valueListenable: reduceMotion,
            child: HeroToastHost(stacked: true, child: child!),
            builder: (context, reduce, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
              child: child!,
            ),
          ),
          home: Builder(
            builder: (context) {
              toast = HeroToastHost.of(context);
              return const Scaffold();
            },
          ),
        ),
      );
      const content = ValueKey('toast content');
      void show() => toast.show(
        'Notice',
        duration: null,
        contentBuilder: (_, _) => const SizedBox(
          key: content,
          height: 70,
          width: double.infinity,
          child: Center(child: Text('Notice')),
        ),
      );

      show();
      await tester.pumpAndSettle();
      final card = find.byKey(content);
      final restingPosition = tester.getTopLeft(card);
      toast.dismissAll();
      await tester.pumpAndSettle();

      reduceMotion.value = false;
      show();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getTopLeft(card).dy, lessThan(restingPosition.dy));
      final mountedContent = tester.element(card);

      reduceMotion.value = true;
      await tester.pump();
      expect(tester.getTopLeft(card), restingPosition);
      expect(tester.element(card), same(mountedContent));
      reduceMotion.value = false;
      await tester.pump();
      expect(tester.getTopLeft(card), restingPosition);
      expect(tester.element(card), same(mountedContent));
    },
  );

  testWidgets('an outward swipe over 50 points dismisses a stacked toast', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    var hidden = 0;
    toast.show('Swipe me', duration: null, onHide: () => hidden++);
    await tester.pumpAndSettle();

    final pull = await tester.startGesture(
      tester.getCenter(find.text('Swipe me')),
    );
    await pull.moveBy(const Offset(0, -12));
    await pull.moveBy(const Offset(0, -54));
    await tester.pump(const Duration(milliseconds: 350));
    await pull.up();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(hidden, 1);
    expect(find.text('Swipe me'), findsNothing);
  });

  testWidgets('a stacked toast follows a pan that starts horizontally', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    toast.show('Behind', duration: null);
    toast.show('Front', duration: null);
    await tester.pumpAndSettle();
    final front = find.text('Front');
    final behind = find.text('Behind');
    final rest = tester.getCenter(front);
    expect(behind, findsNothing);

    final pull = await tester.startGesture(rest);
    await pull.moveBy(const Offset(60, 0));
    await pull.moveBy(const Offset(0, -8));
    await tester.pumpAndSettle();
    final held = tester.getCenter(front);
    expect(held.dy, closeTo(rest.dy - 8, .4));
    expect(held.dx, closeTo(rest.dx, 2));
    expect(behind, findsOneWidget);

    await pull.moveBy(const Offset(0, -49));
    await tester.pump(const Duration(milliseconds: 440));
    await pull.up();
    await tester.pumpAndSettle();
    expect(front, findsNothing);
    expect(behind.hitTestable(), findsOneWidget);
  });

  testWidgets(
    'a stacked toast uses Android touch slop before tracking the drag',
    (tester) async {
      tester.view
        ..devicePixelRatio = 2.625
        ..gestureSettings = const GestureSettings(physicalTouchSlop: 21);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetGestureSettings);
      final toast = await _host(tester, stacked: true);
      toast.show('Behind', duration: null);
      toast.show('Front', duration: null);
      await tester.pumpAndSettle();

      final front = find.text('Front');
      final behind = find.text('Behind');
      final rest = tester.getCenter(front);
      final pull = await tester.startGesture(rest);
      await pull.moveBy(const Offset(0, -25 / 2.625));
      await tester.pumpAndSettle();
      expect(behind, findsOneWidget);
      expect(tester.getCenter(front).dy, closeTo(rest.dy, .4));

      await pull.moveBy(const Offset(0, -28 / 2.625));
      await pull.moveBy(const Offset(0, -92 / 2.625));
      await tester.pumpAndSettle();
      expect(tester.getCenter(front).dy, closeTo(rest.dy - 120 / 2.625, .4));
      await pull.cancel();
      await tester.pumpAndSettle();

      final jitter = await tester.startGesture(rest);
      await jitter.moveBy(const Offset(0, -6));
      await jitter.moveBy(const Offset(0, 6));
      await jitter.moveBy(const Offset(0, -6));
      await tester.pumpAndSettle();
      expect(behind, findsNothing);
      await jitter.cancel();
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'a stacked toast starts an iOS pan when either axis clears ten points',
    (tester) async {
      final toast = await _host(tester, stacked: true);
      toast.show('Behind', duration: null);
      toast.show('Front', duration: null);
      await tester.pumpAndSettle();
      final front = find.text('Front');
      final behind = find.text('Behind');
      final rest = tester.getCenter(front);
      final diagonal = await tester.startGesture(rest);

      await diagonal.moveBy(const Offset(9, -5.7));
      await tester.pumpAndSettle();
      expect(behind, findsNothing);

      await diagonal.moveBy(const Offset(3.3, -2));
      await tester.pumpAndSettle();
      expect(behind, findsOneWidget);
      expect(tester.getCenter(front).dy, closeTo(rest.dy, .4));

      await diagonal.moveBy(const Offset(77.7, -49.3));
      await tester.pump(const Duration(milliseconds: 570));
      expect(tester.getCenter(front).dy, closeTo(rest.dy - 49.3, .4));
      await diagonal.up();
      await tester.pumpAndSettle();
      expect(tester.getCenter(front), rest);

      final vertical = await tester.startGesture(rest);
      await vertical.moveBy(const Offset(0, -63));
      await tester.pump(const Duration(milliseconds: 570));
      expect(tester.getCenter(front).dy, closeTo(rest.dy - 53, .4));
      await vertical.up();
      await tester.pumpAndSettle();
      expect(front, findsNothing);
      expect(behind.hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('a stacked toast reveals its real content before promotion', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    const previous = Key('previous toast content');
    toast.show(
      'Previous',
      duration: null,
      contentBuilder: (_, _) => const SizedBox(
        height: 94,
        child: Align(
          alignment: Alignment.topLeft,
          child: Text('Previous content', key: previous),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final back = find.byKey(previous, skipOffstage: false);
    final originalElement = tester.element(back);

    final frontId = toast.show('Front', duration: null);
    await tester.pumpAndSettle();
    final front = find.text('Front');
    final rest = tester.getCenter(front);
    expect(find.byKey(previous), findsNothing);
    expect(tester.element(back), same(originalElement));

    final pull = await tester.startGesture(rest);
    await tester.pump(const Duration(milliseconds: 160));
    expect(find.byKey(previous), findsNothing);
    await pull.moveBy(const Offset(0, -12));
    await pull.moveBy(const Offset(0, -30));
    await tester.pumpAndSettle();
    expect(find.byKey(previous), findsOneWidget);
    expect(find.byKey(previous).hitTestable(), findsNothing);
    expect(tester.element(back), same(originalElement));
    await pull.cancel();
    await tester.pumpAndSettle();
    expect(find.byKey(previous), findsNothing);

    toast.dismiss(frontId);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    final promoted = tester.getTopLeft(find.byKey(previous));
    await tester.pumpAndSettle();
    expect(promoted.dy, greaterThanOrEqualTo(0));
    expect(tester.element(back), same(originalElement));
    expect(find.byKey(previous).hitTestable(), findsOneWidget);
  });

  testWidgets('the stack covers a revealed toast when a hidden toast expires', (
    tester,
  ) async {
    final toast = await _host(tester, maxVisible: 2, stacked: true);
    var oldestExpired = false;
    toast.show(
      'Oldest',
      duration: const Duration(seconds: 30),
      onHide: () => oldestExpired = true,
    );
    toast.show('Fading', duration: null);
    toast.show('Behind', duration: null);
    toast.show('Front', duration: null);
    await tester.pumpAndSettle();

    final behind = find.text('Behind');
    final front = find.text('Front');
    expect(behind, findsNothing);
    final pull = await tester.startGesture(tester.getCenter(front));
    await pull.moveBy(const Offset(0, -12));
    await pull.moveBy(const Offset(0, -30));
    await tester.pumpAndSettle();
    expect(behind, findsOneWidget);
    expect(oldestExpired, isFalse);

    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(oldestExpired, isTrue);
    expect(front, findsOneWidget);
    expect(behind, findsNothing);
    await pull.cancel();
    await tester.pumpAndSettle();
  });

  for (final placement in HeroToastPlacement.values) {
    testWidgets('the visible $placement stack catches drags on its back edge', (
      tester,
    ) async {
      var pageDrags = 0;
      final toast = await _host(
        tester,
        stacked: true,
        placement: placement,
        screen: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (_) => pageDrags++,
          child: const SizedBox.expand(),
        ),
      );
      const front = Key('front toast');
      toast.show('Behind', duration: null);
      toast.show(
        'Front',
        duration: null,
        contentBuilder: (_, _) => const SizedBox(
          key: front,
          width: double.infinity,
          height: 72,
          child: Center(child: Text('Front')),
        ),
      );
      await tester.pumpAndSettle();
      final card = tester.getRect(find.byKey(front));
      final top = placement == HeroToastPlacement.top;
      final edge = top ? card.bottomCenter : card.topCenter;
      final towardStack = Offset(0, top ? -1 : 1);

      await tester.dragFrom(edge - towardStack * 5, towardStack * 90);
      await tester.pumpAndSettle();
      expect(pageDrags, 0);
      expect(find.text('Front'), findsOneWidget);
      expect(find.text('Behind'), findsNothing);

      await tester.dragFrom(edge - towardStack * 20, towardStack * 90);
      await tester.pumpAndSettle();
      expect(pageDrags, 1);

      await tester.dragFrom(card.center, towardStack * 90);
      await tester.pumpAndSettle();
      expect(find.text('Front'), findsNothing);
      expect(find.text('Behind').hitTestable(), findsOneWidget);
    });
  }

  testWidgets(
    'a visible toast follows the host mode with its caller palettes',
    (tester) async {
      final mode = ValueNotifier(ThemeMode.light);
      addTearDown(mode.dispose);
      final light = HeroTokens.light.copyWith(overlay: const Color(0xffe9e4f1));
      final dark = HeroTokens.dark.copyWith(overlay: const Color(0xff282036));
      late HeroToastController ambient;
      late HeroToastController fixed;
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => ValueListenableBuilder<ThemeMode>(
            valueListenable: mode,
            child: HeroToastHost(stacked: true, child: child!),
            builder: (_, mode, child) => HeroTheme(mode: mode, child: child!),
          ),
          home: HeroTheme(
            light: light,
            dark: dark,
            child: Builder(
              builder: (context) {
                ambient = HeroToastHost.of(context);
                return HeroTheme(
                  mode: ThemeMode.light,
                  child: Builder(
                    builder: (context) {
                      fixed = HeroToastHost.of(context);
                      return const Scaffold();
                    },
                  ),
                );
              },
            ),
          ),
        ),
      );

      Finder cardWithColor(String title, Color color) => find.ancestor(
        of: find.text(title),
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.color == color,
        ),
      );

      final toast = ambient.show('Inherited mode', duration: null);
      await tester.pumpAndSettle();
      expect(cardWithColor('Inherited mode', light.overlay), findsOneWidget);
      mode.value = ThemeMode.dark;
      await tester.pumpAndSettle();
      expect(cardWithColor('Inherited mode', dark.overlay), findsOneWidget);

      ambient.dismiss(toast);
      mode.value = ThemeMode.light;
      await tester.pumpAndSettle();
      fixed.show('Explicit light mode', duration: null);
      await tester.pumpAndSettle();
      mode.value = ThemeMode.dark;
      await tester.pumpAndSettle();
      expect(
        cardWithColor('Explicit light mode', light.overlay),
        findsOneWidget,
      );
    },
  );

  testWidgets('a dark toast shows its inset edge above the stack cover', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 600);
    addTearDown(tester.view.reset);
    const capture = ValueKey('dark toast paint');
    late HeroToastController toast;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        builder: (_, child) => RepaintBoundary(
          key: capture,
          child: HeroTheme(
            mode: ThemeMode.dark,
            child: HeroToastHost(stacked: true, child: child!),
          ),
        ),
        home: Builder(
          builder: (context) {
            toast = HeroToastHost.of(context);
            return Scaffold(backgroundColor: HeroTokens.dark.background);
          },
        ),
      ),
    );
    toast.show('Earlier toast', duration: null);
    await tester.pumpAndSettle();
    toast.show('Latest toast', duration: null);
    await tester.pumpAndSettle();

    final surface = find.ancestor(
      of: find.text('Latest toast'),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Material && widget.color == HeroTokens.dark.overlay,
      ),
    );
    final bounds = tester.getRect(surface);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(capture),
    );
    const ratio = 3.0;
    final behindBottom = bounds.bottom + 10 - .015 * bounds.height;
    final samples = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: ratio);
      try {
        final bytes = (await image.toByteData(
          format: ImageByteFormat.rawRgba,
        ))!;
        final centerX = (bounds.center.dx * ratio).round();
        int redAt(int y) => bytes.getUint8(4 * (y * image.width + centerX));
        final top = (bounds.top * ratio).round();
        return (
          edge: redAt(top),
          inner: redAt(top + 1),
          cover: redAt(((behindBottom + 1) * ratio).round()),
          outside: redAt(((behindBottom + 3) * ratio).round()),
        );
      } finally {
        image.dispose();
      }
    });
    final overlay = (HeroTokens.dark.overlay.r * 255).round();
    expect(samples!.edge, greaterThan(samples.inner));
    expect(samples.inner, greaterThan(overlay));
    expect(samples.cover, overlay);
    expect(samples.outside, (HeroTokens.dark.background.r * 255).round());
  });

  testWidgets('a growing toast keeps its rounded bottom during promotion', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    late HeroToastController toast;
    const capture = Key('toast pixels');
    const backdrop = Color(0xff35254a);
    const toastFill = Color(0xff43a4ec);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        builder: (_, child) => RepaintBoundary(
          key: capture,
          child: HeroToastHost(stacked: true, child: child!),
        ),
        home: Builder(
          builder: (context) {
            toast = HeroToastHost.of(context);
            return const Scaffold(backgroundColor: backdrop);
          },
        ),
      ),
    );
    toast.show(
      'Tall toast',
      duration: null,
      contentBuilder: (_, _) => const ClipRRect(
        borderRadius: BorderRadius.all(Radius.circular(24)),
        child: ColoredBox(
          color: toastFill,
          child: SizedBox(width: double.infinity, height: 120),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final front = toast.show(
      'Short toast',
      duration: null,
      contentBuilder: (_, _) => const ColoredBox(
        color: Color(0xff9450a3),
        child: SizedBox(width: double.infinity, height: 64),
      ),
    );
    await tester.pumpAndSettle();
    final drag = await tester.startGesture(const Offset(200, 34));
    await drag.moveBy(const Offset(0, -12));
    await drag.moveBy(const Offset(0, -30));
    await tester.pumpAndSettle();
    toast.dismiss(front);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 35));

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(capture),
    );
    final image = boundary.toImageSync();
    final bytes = (await tester.runAsync(
      () => image.toByteData(format: ImageByteFormat.rawRgba),
    ))!;
    int rgb(int x, int y) => bytes.getUint32((y * image.width + x) * 4) >> 8;
    bool showsToast(int y) => ((rgb(200, y) >> 8) & 0xff) > 105;
    final bottom = List.generate(
      128,
      (y) => y,
    ).lastWhere(showsToast, orElse: () => -1);
    expect(bottom, inExclusiveRange(64, 119));
    expect(rgb(21, bottom - 3), backdrop.toARGB32() & 0xffffff);
    image.dispose();
    await drag.cancel();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'toast height springs retarget before promotion releases layout',
    (tester) async {
      final toast = await _host(tester, stacked: true);
      final naturalHeight = ValueNotifier(64.0);
      addTearDown(naturalHeight.dispose);
      final back = toast.show(
        'First',
        duration: null,
        stackMotion: _heightOnlyMotion,
        contentBuilder: (_, _) => ValueListenableBuilder(
          valueListenable: naturalHeight,
          builder: (_, height, _) => SizedBox(height: height),
        ),
      );
      int show(String title, double height) => toast.show(
        title,
        duration: null,
        stackMotion: _heightOnlyMotion,
        contentBuilder: (_, _) => SizedBox(height: height),
      );
      double backHeight() => tester.getSize(_stackCard(back)).height;
      await tester.pumpAndSettle();
      expect(backHeight(), 64);

      naturalHeight.value = 72;
      await tester.pump();
      expect(backHeight(), 72);

      final tall = show('Tall', 152);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      // Reanimated limits a physical spring to 64 ms per frame.
      final peak = 72 + 80 * .401232;
      expect(backHeight(), closeTo(peak, .01));

      final short = show('Short', 40);
      await tester.pump();
      await tester.pump();
      expect(backHeight(), closeTo(peak, .01));
      await tester.pump(const Duration(milliseconds: 48));
      final returning = peak + (40 - peak) * .269637;
      expect(backHeight(), closeTo(returning, .01));

      toast.dismiss(short);
      await tester.pumpAndSettle();
      expect(backHeight(), 152);

      toast.dismiss(tall);
      await tester.pump();
      expect(backHeight(), 152);
      await tester.pump(const Duration(milliseconds: 150));
      expect(backHeight(), closeTo(152 - 80 * .401232, .01));
      await tester.pumpAndSettle();
      expect(backHeight(), 72);

      naturalHeight.value = 60;
      await tester.pump();
      expect(backHeight(), 60);
    },
  );

  testWidgets('a shrinking promoted toast still paints its full surface', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    late HeroToastController toast;
    const capture = Key('shrinking toast pixels');
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        builder: (_, child) => RepaintBoundary(
          key: capture,
          child: HeroToastHost(stacked: true, child: child!),
        ),
        home: Builder(
          builder: (context) {
            toast = HeroToastHost.of(context);
            return const Scaffold(backgroundColor: Color(0xff35254a));
          },
        ),
      ),
    );
    final small = toast.show(
      'Small',
      duration: null,
      stackMotion: _heightOnlyMotion,
    );
    await tester.pumpAndSettle();
    final smallHeight = tester.getSize(_stackCard(small)).height;
    final large = toast.show(
      'Large',
      duration: null,
      stackMotion: _heightOnlyMotion,
      contentBuilder: (_, _) => const SizedBox(height: 240),
    );
    await tester.pumpAndSettle();
    toast.dismiss(large);
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }

    final bounds = tester.getRect(_stackCard(small));
    expect(bounds.height, greaterThan(smallHeight + 8));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(capture),
    );
    final image = boundary.toImageSync();
    final bytes = (await tester.runAsync(
      () => image.toByteData(format: ImageByteFormat.rawRgba),
    ))!;
    final y = (bounds.bottom - 5).floor();
    final x = bounds.center.dx.floor();
    final pixel = bytes.getUint32((y * image.width + x) * 4);
    expect(
      Color(((pixel & 0xff) << 24) | (pixel >> 8)),
      HeroTokens.light.overlay,
    );
    image.dispose();
    await tester.pumpAndSettle();
    expect(tester.getSize(_stackCard(small)).height, smallHeight);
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

  for (final (label, reduceMotion, swipeable, staysOnHold) in [
    ('an enabled swipe', false, true, true),
    ('reduced motion', true, true, false),
    ('an unswipeable toast', false, false, false),
  ]) {
    testWidgets('a stacked toast times out correctly during $label', (
      tester,
    ) async {
      final toast = await _host(
        tester,
        stacked: true,
        reduceMotion: reduceMotion,
      );
      var hidden = 0;
      toast.show(
        'Notice',
        duration: const Duration(seconds: 1),
        swipeable: swipeable,
        onHide: () => hidden++,
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 16));

      final finger = await tester.startGesture(
        tester.getCenter(find.text('Notice')),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(hidden, staysOnHold ? 0 : 1);

      await finger.up();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(hidden, 1);
      expect(find.text('Notice'), findsNothing);
    });
  }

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

  testWidgets('queued notifications keep each caller theme and direction', (
    tester,
  ) async {
    late HeroToastController lightToast, darkToast;
    const lightForeground = Color(0xff123456);
    const darkForeground = Color(0xffabcdef);
    const lightOverlay = Color(0xffced2d4);
    const darkOverlay = Color(0xff193856);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) =>
            HeroToastHost(maxVisible: 1, child: child!),
        home: Scaffold(
          body: Column(
            children: [
              HeroTheme(
                mode: ThemeMode.light,
                light: HeroTokens.light.copyWith(
                  foreground: lightForeground,
                  overlay: lightOverlay,
                ),
                child: Builder(
                  builder: (context) {
                    lightToast = HeroToastHost.of(context);
                    return const SizedBox();
                  },
                ),
              ),
              HeroTheme(
                mode: ThemeMode.dark,
                dark: HeroTokens.dark.copyWith(
                  foreground: darkForeground,
                  overlay: darkOverlay,
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Builder(
                    builder: (context) {
                      darkToast = HeroToastHost.of(context);
                      return const SizedBox();
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final first = lightToast.show('Light scope', duration: null);
    darkToast.show(
      'Dark scope',
      duration: null,
      variant: HeroToastVariant.success,
    );
    await tester.pump();
    expect(
      tester.widget<Text>(find.text('Light scope')).style?.color,
      lightForeground,
    );
    expect(find.text('Dark scope'), findsNothing);
    expect(
      Directionality.of(tester.element(find.text('Light scope'))),
      TextDirection.ltr,
    );
    expect(
      find.byWidgetPredicate((w) => w is Material && w.color == lightOverlay),
      findsOneWidget,
    );

    darkToast.dismiss(first); // Both callers share the same queue.
    await tester.pump();
    expect(
      tester.widget<Text>(find.text('Dark scope')).style?.color,
      darkForeground,
    );
    expect(
      Directionality.of(tester.element(find.text('Dark scope'))),
      TextDirection.rtl,
    );
    expect(
      find.byWidgetPredicate((w) => w is Material && w.color == darkOverlay),
      findsOneWidget,
    );
    expect(
      tester.widget<Icon>(find.byIcon(Icons.check_circle_outline)).color,
      const Color(0xff74df94),
    );
  });

  for (final sheet in [false, true]) {
    testWidgets(
      'toast keyboard commands preserve focus in the ${sheet ? 'sheet' : 'dialog'}',
      (tester) async {
        final input = FocusNode();
        addTearDown(input.dispose);
        var undo = 0;
        var pageActions = 0;
        final toast = await _host(
          tester,
          screen: Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => pageActions++,
                  child: const Text('Background action'),
                ),
                TextButton(
                  onPressed: () {
                    final editor = TextField(focusNode: input, autofocus: true);
                    if (sheet) {
                      HeroBottomSheet.show<void>(
                        context,
                        builder: (_, _) => editor,
                      );
                    } else {
                      HeroDialog.show<void>(
                        context,
                        title: const Text('Editing dialog'),
                        body: editor,
                        initialFocus: input,
                      );
                    }
                  },
                  child: const Text('Open editor'),
                ),
              ],
            ),
          ),
        );
        await tester.tap(find.text('Open editor'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(input.hasPrimaryFocus, isTrue);
        toast.show('Notice', duration: null);
        toast.show(
          'Undo message',
          duration: null,
          actionLabel: 'Undo',
          onAction: () => undo++,
        );
        toast.show('Protected', duration: null, showCloseButton: false);
        await tester.pump();
        expect(input.hasPrimaryFocus, isTrue);

        // These Option+Shift combinations can enter text on macOS.
        await _sendToastCommand(tester, LogicalKeyboardKey.keyN);
        await _sendToastCommand(tester, LogicalKeyboardKey.keyX);
        await tester.pumpAndSettle();
        expect(undo, 0);
        expect(find.text('Undo message'), findsOneWidget);
        expect(find.text('Notice'), findsOneWidget);
        expect(input.hasPrimaryFocus, isTrue);

        await _sendToastCommand(tester, LogicalKeyboardKey.f8);
        await tester.pumpAndSettle();
        expect(undo, 1);
        expect(find.text('Undo message'), findsNothing);
        expect(find.text('Notice'), findsOneWidget);
        expect(input.hasPrimaryFocus, isTrue);

        await _sendToastCommand(tester, LogicalKeyboardKey.f9);
        await tester.pumpAndSettle();
        expect(find.text('Notice'), findsNothing);
        expect(find.text('Protected'), findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);
        expect(input.hasPrimaryFocus, isTrue);
        expect(pageActions, 0);
      },
    );
  }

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

  testWidgets('a toast at the other edge is covered until the front moves', (
    tester,
  ) async {
    final toast = await _host(tester, stacked: true);
    final behindId = toast.show(
      'Older bottom toast',
      placement: HeroToastPlacement.bottom,
      duration: null,
    );
    final frontId = toast.show('Newer top toast', duration: null);
    await tester.pumpAndSettle();
    final behind = find.text('Older bottom toast');
    final front = find.text('Newer top toast');
    expect(front.hitTestable(), findsOneWidget);
    expect(behind, findsNothing);
    final behindLayer = find.byWidgetPredicate(
      (widget) => widget is Positioned && widget.key == ValueKey(behindId),
    );
    final hostSize = tester.getSize(find.byType(HeroToastHost));
    expect(tester.getSize(behindLayer).width, hostSize.width - 24);

    final pull = await tester.startGesture(tester.getCenter(front));
    await pull.moveBy(const Offset(0, 30));
    await tester.pumpAndSettle();
    expect(behind, findsOneWidget);
    expect(behind.hitTestable(), findsNothing);
    await pull.up();
    await tester.pumpAndSettle();
    expect(behind, findsNothing);

    toast.dismiss(frontId);
    await tester.pumpAndSettle();
    expect(behind.hitTestable(), findsOneWidget);
    expect(tester.getCenter(behind).dy, greaterThan(hostSize.height / 2));
  });

  testWidgets('a wide stack fills the safe area at either edge', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 650);
    tester.view.padding = const FakeViewPadding(left: 30, right: 70);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    final toast = await _host(tester, stacked: true);

    for (final placement in HeroToastPlacement.values) {
      final id = toast.show(
        placement.name,
        placement: placement,
        duration: null,
        contentBuilder: (_, _) => SizedBox(
          key: ValueKey(placement),
          width: double.infinity,
          height: 64,
        ),
      );
      await tester.pumpAndSettle();
      final bounds = tester.getRect(find.byKey(ValueKey(placement)));
      expect(bounds.left, 42);
      expect(bounds.right, 718);
      toast.dismiss(id);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('toast insets override individual screen edges', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 650);
    tester.view.padding = const FakeViewPadding(
      left: 30,
      top: 50,
      right: 70,
      bottom: 36,
    );
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewInsets);
    final toast = await _host(
      tester,
      stacked: true,
      insets: const HeroToastInsets(top: 25, right: 0, bottom: 28),
    );

    Rect bounds(HeroToastPlacement edge) =>
        tester.getRect(find.byKey(ValueKey(edge)));
    for (final edge in HeroToastPlacement.values) {
      toast.show(
        edge.name,
        placement: edge,
        duration: null,
        contentBuilder: (_, _) =>
            SizedBox(key: ValueKey(edge), width: double.infinity, height: 64),
      );
      await tester.pumpAndSettle();
      expect(bounds(edge).left, 42);
      expect(bounds(edge).right, 800);
      if (edge == HeroToastPlacement.top) {
        expect(bounds(edge).top, 25);
        toast.dismiss();
        await tester.pumpAndSettle();
      }
    }

    expect(bounds(HeroToastPlacement.bottom).bottom, 622);
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    await tester.pumpAndSettle();
    expect(bounds(HeroToastPlacement.bottom).bottom, 402);
  });

  testWidgets('a toast can override each host default', (tester) async {
    final toast = await _host(
      tester,
      stacked: true,
      defaultProps: const HeroToastDefaults(
        variant: HeroToastVariant.success,
        placement: HeroToastPlacement.bottom,
        swipeable: false,
        stackMotion: HeroToastStackMotion(enabled: false),
      ),
    );
    final inherited = find.text('Inherited');
    final local = find.text('Local');
    toast.show('Inherited', duration: null);
    await tester.pump();
    expect(tester.getCenter(inherited).dy, greaterThan(300));
    expect(
      tester.widget<Text>(inherited).style!.color,
      HeroTokens.light.successSoftForeground,
    );
    await tester.drag(inherited, const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(inherited, findsOneWidget);

    toast.show(
      'Local',
      duration: null,
      variant: HeroToastVariant.warning,
      placement: HeroToastPlacement.top,
      swipeable: true,
      stackMotion: const HeroToastStackMotion(),
    );
    await tester.pump();
    expect(tester.getTopLeft(local).dy, lessThan(0));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(local).style!.color,
      HeroTokens.light.warningSoftForeground,
    );
    await tester.drag(local, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(local, findsNothing);
    expect(tester.getCenter(inherited).dy, greaterThan(300));
  });

  testWidgets('host updates apply to toasts with no captured override', (
    tester,
  ) async {
    const motion = HeroToastStackMotion(enabled: false);
    final defaults = ValueNotifier(
      const HeroToastDefaults(stackMotion: motion),
    );
    addTearDown(defaults.dispose);
    late HeroToastController toast;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => ValueListenableBuilder(
          valueListenable: defaults,
          builder: (context, value, child) =>
              HeroToastHost(stacked: true, defaultProps: value, child: child!),
          child: child,
        ),
        home: Builder(
          builder: (context) {
            toast = HeroToastHost.of(context);
            return const Scaffold();
          },
        ),
      ),
    );
    final controller = toast;
    final first = controller.show('Initially unset', duration: null);
    await tester.pump();
    expect(tester.getCenter(find.text('Initially unset')).dy, lessThan(300));
    defaults.value = const HeroToastDefaults(
      variant: HeroToastVariant.success,
      placement: HeroToastPlacement.bottom,
      stackMotion: motion,
    );
    await tester.pump();
    expect(tester.getCenter(find.text('Initially unset')).dy, greaterThan(300));
    controller.dismiss(first);
    final captured = controller.show('Captured default', duration: null);
    await tester.pump();

    defaults.value = const HeroToastDefaults(
      variant: HeroToastVariant.warning,
      placement: HeroToastPlacement.top,
      stackMotion: motion,
    );
    await tester.pump();
    final storedLabel = find.text('Captured default');
    expect(tester.getCenter(storedLabel).dy, greaterThan(300));
    expect(
      tester.widget<Text>(storedLabel).style!.color,
      HeroTokens.light.successSoftForeground,
    );
    controller.dismiss(captured);
    controller.show('From the retained controller', duration: null);
    await tester.pump();
    final latest = find.text('From the retained controller');
    expect(tester.getCenter(latest).dy, lessThan(300));
    expect(
      tester.widget<Text>(latest).style!.color,
      HeroTokens.light.warningSoftForeground,
    );
  });

  testWidgets(
    'a wrapper lays out both toast edges and owns keyboard avoidance',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 650);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      const wrapper = ValueKey('toast content wrapper');
      var pageTaps = 0;
      final toast = await _host(
        tester,
        insets: const HeroToastInsets(top: 20, bottom: 18),
        contentWrapper: (context, content) {
          final keyboard = MediaQuery.viewInsetsOf(context).bottom;
          return Padding(
            key: wrapper,
            padding: EdgeInsets.only(
              top: 11,
              bottom: math.max(0, keyboard - 12),
            ),
            child: content,
          );
        },
        screen: Center(
          child: TextButton(
            onPressed: () => pageTaps++,
            child: const Text('Page action'),
          ),
        ),
      );
      for (final edge in HeroToastPlacement.values) {
        toast.show(
          edge.name,
          duration: null,
          placement: edge,
          contentBuilder: (_, _) =>
              SizedBox(key: ValueKey(edge), width: 300, height: 64),
        );
      }
      await tester.pumpAndSettle();
      final layout = find.byKey(wrapper);
      final top = find.byKey(const ValueKey(HeroToastPlacement.top));
      final bottom = find.byKey(const ValueKey(HeroToastPlacement.bottom));
      expect(layout, findsOneWidget);
      expect(tester.getTopLeft(layout).dy, 20);
      expect(tester.getTopLeft(top).dy, 31);
      expect(tester.getBottomLeft(bottom).dy, 632);

      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(top).dy, 31);
      expect(tester.getBottomLeft(bottom).dy, 424);
      await tester.tap(find.text('Page action'));
      expect(pageTaps, 1);
    },
  );

  testWidgets('the wrapper stays mounted through exit and a quick new toast', (
    tester,
  ) async {
    const wrapper = ValueKey('toast content wrapper');
    final toast = await _host(
      tester,
      stacked: true,
      contentWrapper: (_, content) =>
          SizedBox.expand(key: wrapper, child: content),
    );
    final layer = find.byKey(wrapper);
    expect(layer, findsNothing);
    toast.show('First', duration: null);
    await tester.pumpAndSettle();
    final mountedWrapper = tester.element(layer);

    toast.dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    toast.show('During the exit hold', duration: null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(tester.element(layer), same(mountedWrapper));

    toast.dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 399));
    expect(tester.element(layer), same(mountedWrapper));
    await tester.pump(const Duration(milliseconds: 1));
    expect(layer, findsNothing);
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
  int? maxQueued,
  int? maxToasts,
  Widget? screen,
  HeroToastPlacement placement = HeroToastPlacement.top,
  bool stacked = false,
  bool reduceMotion = false,
  HeroToastInsets insets = const HeroToastInsets(),
  HeroToastDefaults defaultProps = const HeroToastDefaults(),
  Widget Function(BuildContext, Widget)? contentWrapper,
}) async {
  late HeroToastController toast;
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) {
        final host = HeroToastHost(
          maxVisible: maxVisible,
          maxQueued: maxQueued,
          maxToasts: maxToasts,
          placement: placement,
          stacked: stacked,
          insets: insets,
          defaultProps: defaultProps,
          contentWrapper: contentWrapper,
          child: child!,
        );
        return reduceMotion
            ? MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: host,
              )
            : host;
      },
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

Future<void> _sendToastCommand(
  WidgetTester tester,
  LogicalKeyboardKey key,
) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
}
