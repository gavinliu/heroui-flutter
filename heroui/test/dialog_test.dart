import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('a default-open dialog can close and reopen from its trigger', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      _host(
        (_) => HeroDialog(
          isDefaultOpen: true,
          onOpenChange: changes.add,
          triggerBuilder: (_, open) =>
              TextButton(onPressed: open, child: const Text('Open dialog')),
          builder: (_, close) => HeroDialogSurface(
            child: TextButton(onPressed: close, child: const Text('Confirm')),
          ),
        ),
      ),
    );
    final confirm = find.text('Confirm');
    await tester.pumpAndSettle();
    expect(confirm, findsOneWidget);
    expect(changes, isEmpty);

    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(confirm, findsNothing);
    expect(changes, [false]);

    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();
    expect(confirm, findsOneWidget);
    expect(changes, [false, true]);
  });

  testWidgets('controlled dialog requests closure and keeps live content', (
    tester,
  ) async {
    late StateSetter updateOwner;
    late NavigatorState navigator;
    var isOpen = false;
    var title = 'Initial title';
    final changes = <bool>[];
    final trigger = find.text('Open dialog');
    final panel = find.byType(HeroDialogSurface);
    await tester.pumpWidget(
      _host(
        (_) => StatefulBuilder(
          builder: (context, setState) {
            updateOwner = setState;
            navigator = Navigator.of(context);
            return HeroDialog(
              isOpen: isOpen,
              isDefaultOpen: true,
              onOpenChange: changes.add,
              triggerBuilder: (_, open) =>
                  TextButton(onPressed: open, child: const Text('Open dialog')),
              builder: (_, close) => HeroDialogSurface(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title),
                    TextButton(onPressed: close, child: const Text('Confirm')),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    expect(panel, findsNothing);

    updateOwner(() => isOpen = true);
    await tester.pumpAndSettle();
    final original = tester.element(panel);
    updateOwner(() => title = 'Updated title');
    await tester.pumpAndSettle();
    expect(tester.element(panel), same(original));
    expect(find.text('Updated title'), findsOneWidget);

    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(changes, [true, false, false, false]);
    expect(tester.element(panel), same(original));

    final resting = tester.getCenter(find.text('Updated title'));
    await tester.dragFrom(resting, const Offset(0, 140));
    await tester.pumpAndSettle();
    expect(changes, [true, false, false, false, false]);
    expect(tester.getCenter(find.text('Updated title')), resting);

    updateOwner(() => isOpen = false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    updateOwner(() => isOpen = true);
    await tester.pumpAndSettle();
    expect(panel, findsOneWidget);
    expect(tester.element(panel), isNot(same(original)));

    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Newer page')),
      ),
    );
    await tester.pumpAndSettle();
    updateOwner(() => isOpen = false);
    await tester.pumpAndSettle();
    expect(find.text('Newer page'), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(changes, [true, false, false, false, false]);

    updateOwner(() => isOpen = true);
    await tester.pumpAndSettle();
    navigator.popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(changes, [true, false, false, false, false, false]);
  });

  testWidgets('the solid barrier eases independently of the dialog panel', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => HeroDialog.show<void>(
            context,
            title: const Text('Panel'),
            body: const Text('Contents'),
          ),
          child: const Text('Open'),
        ),
      ),
    );

    double barrierAlpha() => tester
        .widgetList<ModalBarrier>(find.byType(ModalBarrier))
        .map((barrier) => barrier.color)
        .whereType<Color>()
        .last
        .a;

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(barrierAlpha(), closeTo(.025, .003));
    await tester.pumpAndSettle();
    expect(barrierAlpha(), closeTo(.2, .003));

    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(microseconds: 37500));
    expect(barrierAlpha(), closeTo(.175, .003));
    await tester.pumpAndSettle();
  });

  testWidgets('the dialog and barrier play a full exit during entrance', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => HeroDialog.show<void>(
            context,
            title: const Text('Panel'),
            body: const Text('Contents'),
          ),
          child: const Text('Open'),
        ),
      ),
    );

    final panel = find.widgetWithText(ScaleTransition, 'Panel');
    double scale() => tester.widget<ScaleTransition>(panel).scale.value;
    double barrierAlpha() => tester
        .widgetList<ModalBarrier>(find.byType(ModalBarrier))
        .last
        .color!
        .a;

    final trigger = tester.getCenter(find.text('Open'));
    await tester.tapAt(trigger);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(scale(), lessThan(.98));
    expect(barrierAlpha(), closeTo(.025, .003));

    await tester.tapAt(const Offset(8, 8));
    await tester.pump();
    expect(scale(), 1);
    expect(barrierAlpha(), closeTo(.2, .003));

    await tester.pump(const Duration(microseconds: 37500));
    expect(scale(), closeTo(.996, .001));
    expect(barrierAlpha(), closeTo(.175, .003));
    await tester.tapAt(trigger);
    await tester.pump(const Duration(milliseconds: 100));
    expect(panel, findsOneWidget);
    await tester.pumpAndSettle();
    expect(panel, findsNothing);

    await tester.tapAt(trigger);
    await tester.pumpAndSettle();
    expect(panel, findsOneWidget);
  });

  testWidgets('custom dialog phases keep their own timing beside the barrier', (
    tester,
  ) async {
    const entryKey = ValueKey('panel entry');
    const exitKey = ValueKey('panel exit');
    await tester.pumpWidget(
      _host(
        (_) => HeroDialog(
          motion: HeroDialogMotion(
            enter: HeroDialogTransition(
              duration: const Duration(milliseconds: 80),
              builder: (_, visibility, child) => FadeTransition(
                key: entryKey,
                opacity: visibility,
                child: child,
              ),
            ),
            exit: HeroDialogTransition(
              duration: const Duration(milliseconds: 100),
              builder: (_, visibility, child) => FadeTransition(
                key: exitKey,
                opacity: visibility,
                child: child,
              ),
            ),
            backdropEnterDuration: const Duration(milliseconds: 200),
            backdropExitDuration: const Duration(milliseconds: 250),
          ),
          triggerBuilder: (_, open) =>
              TextButton(onPressed: open, child: const Text('Open')),
          builder: (_, close) => HeroDialogSurface(
            child: TextButton(onPressed: close, child: const Text('Confirm')),
          ),
        ),
      ),
    );
    final trigger = find.text('Open');
    final confirm = find.text('Confirm');
    double opacity(Key key) =>
        tester.widget<FadeTransition>(find.byKey(key)).opacity.value;
    double barrierAlpha() => tester
        .widgetList<ModalBarrier>(find.byType(ModalBarrier))
        .map((barrier) => barrier.color)
        .whereType<Color>()
        .last
        .a;

    await tester.tap(trigger);
    await tester.pump();
    await tester.pump();
    final original = tester.element(confirm);
    await tester.pump(const Duration(milliseconds: 40));
    expect(opacity(entryKey), closeTo(.5, .001));
    expect(opacity(exitKey), 1);
    expect(barrierAlpha(), closeTo(.016, .002));
    await tester.pump(const Duration(milliseconds: 40));
    expect(opacity(entryKey), 1);

    await tester.tap(confirm);
    await tester.pump();
    await tester.pump();
    expect(barrierAlpha(), closeTo(.2, .002));
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(entryKey), 1);
    expect(opacity(exitKey), closeTo(.5, .001));
    expect(barrierAlpha(), closeTo(.184, .002));
    expect(tester.element(confirm), same(original));
    await tester.pump(const Duration(milliseconds: 60));
    expect(opacity(exitKey), 0);
    expect(barrierAlpha(), greaterThan(0));
    await tester.tapAt(tester.getCenter(trigger));
    await tester.pumpAndSettle();
    expect(confirm, findsNothing);
  });

  testWidgets('dialog exit retains the last input outline as focus leaves', (
    tester,
  ) async {
    const firstKey = ValueKey('first input');
    const secondKey = ValueKey('second input');
    final editorFocus = FocusNode();
    addTearDown(editorFocus.dispose);
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            HeroDialog.contentRoute<void>(
              context,
              builder: (_) => HeroDialogSurface(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const HeroInput(key: firstKey, autofocus: true),
                    HeroInput(key: secondKey, focusNode: editorFocus),
                  ],
                ),
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    InputDecorator decoration(Key key) => tester.widget<InputDecorator>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(InputDecorator),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(decoration(firstKey).isFocused, isTrue);
    editorFocus.requestFocus();
    await tester.pumpAndSettle();
    final resting = decoration(firstKey).decoration.enabledBorder;
    final focused = decoration(secondKey).decoration.focusedBorder;
    expect(focused, isNot(resting));
    expect(decoration(firstKey).isFocused, isFalse);
    expect(decoration(secondKey).isFocused, isTrue);

    await tester.tapAt(const Offset(8, 8));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(editorFocus.hasFocus, isFalse);
    expect(decoration(secondKey).isFocused, isFalse);
    expect(decoration(firstKey).decoration.enabledBorder, resting);
    expect(decoration(secondKey).decoration.enabledBorder, focused);
    await tester.pumpAndSettle();
    expect(find.byKey(secondKey), findsNothing);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(decoration(secondKey).decoration.enabledBorder, resting);
  });

  testWidgets('a dialog above the keyboard scales around the panel center', (
    tester,
  ) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => HeroDialog.show<void>(
            context,
            title: const Text('Panel'),
            body: const Text('Contents'),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    final surface = find.descendant(
      of: find.byType(HeroDialogSurface),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Material &&
            widget.type == MaterialType.card &&
            widget.color != Colors.transparent,
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final entering = tester.getRect(surface);
    await tester.pumpAndSettle();
    final resting = tester.getRect(surface);
    expect(entering.width, lessThan(resting.width));
    expect(entering.center.dy, closeTo(resting.center.dy, .01));

    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    final exiting = tester.getRect(surface);
    expect(exiting.width, lessThan(resting.width));
    expect(exiting.center.dy, closeTo(resting.center.dy, .01));
    await tester.pumpAndSettle();
  });

  testWidgets('an explicit iOS blur backdrop clears as the panel moves', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final blurSettings = <Map<Object?, Object?>>[];
    final channels = <MethodChannel>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final viewType = call.arguments['viewType'];
        final viewId = call.arguments['id'];
        final channel = MethodChannel('$viewType/$viewId');
        channels.add(channel);
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'configure') {
            blurSettings.add(call.arguments as Map<Object?, Object?>);
          }
          return null;
        });
      }
      return null;
    });
    addTearDown(() {
      for (final channel in channels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
    });
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => HeroDialog.show<void>(
            context,
            title: const Text('Panel'),
            body: const Text('Contents'),
            blurBackdrop: true,
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(blurSettings.last['intensity'], 50);
    expect(blurSettings.last['tint'], 'systemUltraThinMaterialDark');

    final pull = await tester.startGesture(
      tester.getCenter(find.text('Panel')),
    );
    await pull.moveBy(const Offset(0, 12));
    await pull.moveBy(const Offset(0, 28));
    await tester.pump();
    expect(blurSettings.last['intensity'] as num, inExclusiveRange(1, 50));
    await pull.up();
    await tester.pumpAndSettle();
    expect(blurSettings.last['intensity'] as num, closeTo(50, .01));

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('Panel'), findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('a custom backdrop stays mounted while the panel is pulled', (
    tester,
  ) async {
    const key = ValueKey('custom-backdrop');
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            HeroDialog.contentRoute<void>(
              context,
              backdropBuilder: (_, animation) => FadeTransition(
                key: key,
                opacity: animation,
                child: const ColoredBox(color: Colors.black),
              ),
              builder: (_) => const HeroDialogSurface(
                child: SizedBox(
                  height: 260,
                  child: Center(child: Text('Panel')),
                ),
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final backdrop = find.byKey(key);
    final mounted = tester.element(backdrop);

    final pull = await tester.startGesture(
      tester.getCenter(find.text('Panel')),
    );
    await pull.moveBy(const Offset(0, 12));
    await pull.moveBy(const Offset(0, 24));
    await tester.pump();
    expect(tester.element(backdrop), same(mounted));
    expect(tester.widget<FadeTransition>(backdrop).opacity.value, lessThan(1));

    await pull.up();
    await tester.pumpAndSettle();
    expect(tester.element(backdrop), same(mounted));
    expect(tester.widget<FadeTransition>(backdrop).opacity.value, 1);
  });

  testWidgets('a short drag rebounds and a downward swipe dismisses', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => HeroDialog.show<void>(
            context,
            title: const Text('Save changes'),
            body: const Text('Changes will be visible immediately.'),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final title = find.text('Save changes');
    final restingCenter = tester.getCenter(title);

    final shortDrag = await tester.startGesture(restingCenter);
    await shortDrag.moveBy(const Offset(0, 8));
    await tester.pump();
    expect(tester.getCenter(title), restingCenter);
    await shortDrag.moveBy(const Offset(0, 6));
    await shortDrag.moveBy(const Offset(0, 10));
    await tester.pump();
    final heldDistance = tester.getCenter(title).dy - restingCenter.dy;
    expect(heldDistance, greaterThan(0));
    await shortDrag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final rebound = tester.getCenter(title).dy - restingCenter.dy;
    // The native spring advances 64 ms during this frame.
    expect(rebound / heldDistance, closeTo(.750470, .001));
    await tester.pumpAndSettle();
    expect(tester.getCenter(title), restingCenter);

    await tester.drag(title, const Offset(0, 130));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
  });

  testWidgets(
    'a drag during dialog rebound starts from the new touch',
    (tester) async {
      const marker = ValueKey('dialog content');
      await tester.pumpWidget(
        _host(
          (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              HeroDialog.contentRoute<void>(
                context,
                builder: (_) => const HeroDialogSurface(
                  child: SizedBox(key: marker, height: 260),
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final panel = find.byKey(marker);
      final rest = tester.getCenter(panel);
      final ios =
          Theme.of(tester.element(panel)).platform == TargetPlatform.iOS;

      Future<TestGesture> startPull(
        double distance, {
        double activation = 12,
      }) async {
        final gesture = await tester.startGesture(rest);
        await gesture.moveBy(Offset(0, activation));
        await gesture.moveBy(Offset(0, distance));
        await tester.pump();
        return gesture;
      }

      final baseline = await startPull(14);
      final held = tester.getCenter(panel);
      expect(held.dy, closeTo(rest.dy + (ios ? 16 : 14), .01));
      await baseline.up();
      await tester.pumpAndSettle();

      final first = await startPull(32);
      await first.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(tester.getCenter(panel).dy, greaterThan(rest.dy + 20));

      final second = ios
          ? await startPull(10, activation: 16)
          : await startPull(14);
      expect(tester.getCenter(panel), held);
      await second.up();
      await tester.pumpAndSettle();
      expect(tester.getCenter(panel), rest);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('a horizontal dialog drag cancels a close button press', (
    tester,
  ) async {
    var pressOuts = 0;
    await tester.pumpWidget(
      _host(
        (_) => HeroDialog(
          triggerBuilder: (_, open) =>
              TextButton(onPressed: open, child: const Text('Open')),
          builder: (_, close) => HeroDialogSurface(
            child: SizedBox(
              height: 140,
              child: Center(
                child: HeroCloseButton(
                  onPressed: close,
                  onPressOut: () => pressOuts++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final panel = find.byType(HeroDialogSurface);
    final before = tester.getRect(panel);
    final close = find.byType(HeroCloseButton);
    final gesture = await tester.startGesture(tester.getCenter(close));
    await tester.pump(const Duration(milliseconds: 150));

    await gesture.moveBy(const Offset(-6, 0));
    expect(pressOuts, 0);
    await gesture.moveBy(const Offset(-10, 0));
    await tester.pump();
    expect(pressOuts, 1);
    expect(tester.getRect(panel), before);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(panel, findsOneWidget);

    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
  });

  testWidgets('a dismissed dialog follows the two release travel segments', (
    tester,
  ) async {
    const panel = ValueKey('panel');
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            HeroDialog.contentRoute<void>(
              context,
              builder: (_) => const HeroDialogSurface(
                child: SizedBox(key: panel, height: 260),
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final target = find.byKey(panel);
    final rest = tester.getRect(target);
    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final remainingHeight = screenHeight - rest.top;
    const distance = 120.0;
    final start = distance / remainingHeight;
    final pull = await tester.startGesture(rest.center);
    await pull.moveBy(const Offset(0, 12));
    await pull.moveBy(const Offset(0, distance));
    await tester.pump();
    expect(
      tester.getCenter(target).dy - rest.center.dy,
      closeTo(distance, .01),
    );
    await pull.up();
    await tester.pump();

    double springTravel(int milliseconds) {
      final phase = 15 * milliseconds / 1000;
      return (1 - start) * (1 - (1 + phase) * math.exp(-phase));
    }

    await tester.pump(const Duration(milliseconds: 40));
    expect(
      tester.getCenter(target).dy - rest.center.dy,
      closeTo(distance + 500 * springTravel(40), .1),
    );
    await tester.pump(const Duration(milliseconds: 35));
    expect(
      tester.getCenter(target).dy - rest.center.dy,
      closeTo(
        distance + 50 - 200 * (springTravel(75) - .1) / (1 - start - .1),
        .1,
      ),
    );
    final releaseLayer = find
        .ancestor(of: target, matching: find.byType(Opacity))
        .first;
    await tester.pump(const Duration(milliseconds: 220));
    expect(tester.widget<Opacity>(releaseLayer).opacity, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 5));
    expect(tester.widget<Opacity>(releaseLayer).opacity, 0);
    await tester.pumpAndSettle();
    expect(target, findsNothing);
  });

  testWidgets('an upward pull keeps moving beyond the panel top and rebounds', (
    tester,
  ) async {
    const label = 'Panel marker';
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            HeroDialog.contentRoute<void>(
              context,
              builder: (_) => const HeroDialogSurface(
                alignment: Alignment.topCenter,
                insetPadding: EdgeInsets.all(40),
                child: SizedBox(height: 320, child: Center(child: Text(label))),
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final marker = find.text(label);
    final rest = tester.getCenter(marker);
    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;

    final drag = await tester.startGesture(rest);
    await drag.moveBy(const Offset(0, -12));
    await drag.moveBy(const Offset(0, -80));
    await tester.pump();
    expect(
      tester.getCenter(marker).dy,
      closeTo(rest.dy - 80 * 50 / screenHeight, .01),
    );

    await drag.moveBy(const Offset(0, 20));
    await tester.pump();
    final releaseY = rest.dy - 60 * 50 / screenHeight;
    expect(tester.getCenter(marker).dy, closeTo(releaseY, .01));

    await drag.up();
    await tester.pump();
    expect(tester.getCenter(marker).dy, closeTo(releaseY, .01));
    await tester.pumpAndSettle();
    expect(tester.getCenter(marker), rest);
  });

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

  testWidgets('a drag from a scrollable list stays in the list at its edge', (
    tester,
  ) async {
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    await tester.pumpWidget(
      _host(
        (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            HeroDialog.contentRoute<void>(
              context,
              builder: (_) => HeroDialogSurface(
                child: SizedBox(
                  height: 300,
                  child: Column(
                    children: [
                      const Text('Country'),
                      Expanded(
                        child: ListView.builder(
                          controller: scrollController,
                          physics: const ClampingScrollPhysics(),
                          itemCount: 20,
                          itemExtent: 48,
                          itemBuilder: (_, index) => Text('Country $index'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final heading = find.text('Country');
    final rest = tester.getCenter(heading);
    final list = find.byType(ListView);

    final pull = await tester.startGesture(
      tester.getTopLeft(list) + const Offset(60, 32),
    );
    await pull.moveBy(const Offset(0, 12));
    await pull.moveBy(const Offset(0, 130));
    await tester.pump();
    expect(tester.getCenter(heading), rest);
    expect(scrollController.offset, 0);
    await pull.up();
    await tester.pumpAndSettle();
    expect(heading, findsOneWidget);

    final scroll = await tester.startGesture(tester.getCenter(list));
    await scroll.moveBy(const Offset(0, -12));
    await scroll.moveBy(const Offset(0, -100));
    await scroll.up();
    await tester.pumpAndSettle();
    expect(scrollController.offset, greaterThan(90));
    expect(tester.getCenter(heading), rest);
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
      await tester.drag(find.text('Publish draft?'), const Offset(0, 130));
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
      DefaultTextStyle.of(
        tester.element(find.text('Scoped colors')),
      ).style.color,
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
          (widget) =>
              widget is Material &&
              widget.type == MaterialType.card &&
              widget.color != Colors.transparent,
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
