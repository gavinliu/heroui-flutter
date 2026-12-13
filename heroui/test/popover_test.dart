import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('default-open popover measures its laid-out trigger', (
    tester,
  ) async {
    final changes = <bool>[];
    final trigger = find.text('Open popover');
    final content = find.text('Popover details');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: const Alignment(-.5, -.5),
            child: HeroPopover(
              isDefaultOpen: true,
              onOpenChange: changes.add,
              triggerBuilder: (_, open, focus) => TextButton(
                onPressed: open,
                focusNode: focus,
                child: const Text('Open popover'),
              ),
              builder: (_, _) => const Text('Popover details'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(content).dx, tester.getCenter(trigger).dx);
    expect(
      tester.getTopLeft(content).dy,
      greaterThan(tester.getBottomLeft(trigger).dy),
    );
    expect(changes, isEmpty);

    await tester.tapAt(const Offset(12, 12));
    await tester.pump();
    expect(changes, [false]);
    expect(content, findsOneWidget);
    await tester.pumpAndSettle();
    expect(content, findsNothing);
    expect(changes, [false]);

    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(content, findsOneWidget);
    expect(changes, [false, true]);
  });

  testWidgets('controlled anchored popover waits for its owner to close', (
    tester,
  ) async {
    final changes = <bool>[];
    late StateSetter setOwnerState;
    late NavigatorState navigator;
    var isOpen = false;
    var title = 'Popover details';
    final trigger = find.text('Open popover');
    final content = find.text('Popover details');
    final reopened = find.text('Reopened details');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setOwnerState = setState;
              navigator = Navigator.of(context);
              final heading = title;
              return Center(
                child: HeroPopover(
                  isOpen: isOpen,
                  isDefaultOpen: true,
                  onOpenChange: changes.add,
                  triggerBuilder: (_, open, focus) => TextButton(
                    onPressed: open,
                    focusNode: focus,
                    child: const Text('Open popover'),
                  ),
                  builder: (_, _) => Text(heading),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(content, findsNothing);
    expect(changes, [true]);

    setOwnerState(() => isOpen = true);
    await tester.pumpAndSettle();
    final original = tester.element(content);
    await tester.tapAt(const Offset(12, 12));
    await tester.pumpAndSettle();
    expect(tester.element(content), same(original));
    expect(changes, [true, false]);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.element(content), same(original));
    expect(changes, [true, false, false]);

    setOwnerState(() => isOpen = false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    setOwnerState(() {
      isOpen = true;
      title = 'Reopened details';
    });
    await tester.pump();
    expect(tester.element(content), same(original));
    expect(reopened, findsNothing);
    await tester.pumpAndSettle();
    expect(content, findsNothing);
    expect(tester.element(reopened), isNot(same(original)));

    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Newer page')),
      ),
    );
    await tester.pumpAndSettle();
    setOwnerState(() => isOpen = false);
    await tester.pumpAndSettle();
    expect(find.text('Newer page'), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(trigger, findsOneWidget);
    expect(reopened, findsNothing);
    expect(changes, [true, false, false]);

    setOwnerState(() => isOpen = true);
    await tester.pumpAndSettle();
    expect(reopened, findsOneWidget);
    navigator.popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(reopened, findsNothing);
    expect(changes, [true, false, false, false]);
  });

  testWidgets('a controlled sheet reports dismissal when its exit finishes', (
    tester,
  ) async {
    final changes = <bool>[];
    late StateSetter setOwnerState;
    var isOpen = true;
    final content = find.text('Sheet details');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              setOwnerState = setState;
              return HeroPopover(
                presentation: HeroPopoverPresentation.sheet,
                isOpen: isOpen,
                onOpenChange: changes.add,
                triggerBuilder: (_, open, focus) => TextButton(
                  onPressed: open,
                  focusNode: focus,
                  child: const Text('Open sheet'),
                ),
                builder: (_, _) => const Text('Sheet details'),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(content, findsOneWidget);
    expect(changes, isEmpty);

    await tester.tapAt(const Offset(12, 12));
    await tester.pump();
    expect(changes, isEmpty);
    await tester.pumpAndSettle();
    expect(content, findsNothing);
    expect(changes, [false]);

    setOwnerState(() => isOpen = false);
    await tester.pumpAndSettle();
    setOwnerState(() => isOpen = true);
    await tester.pumpAndSettle();
    expect(content, findsOneWidget);
    setOwnerState(() => isOpen = false);
    await tester.pumpAndSettle();
    expect(content, findsNothing);
    expect(changes, [false]);
  });

  testWidgets('a dark popover has a soft inset edge', (tester) async {
    const capture = ValueKey('dark popover capture');
    const body = ValueKey('dark popover body');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 400);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  HeroPopover.route<void>(
                    context,
                    presentation: HeroPopoverPresentation.anchored,
                    anchor: () => const Rect.fromLTWH(80, 60, 100, 48),
                    builder: (_, _) =>
                        const SizedBox(key: body, width: 160, height: 96),
                  ),
                ),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byKey(body));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(capture),
    );
    final reds = await tester.runAsync(() async {
      const scale = 3.0;
      final image = await boundary.toImage(pixelRatio: scale);
      try {
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        final start = (rect.left * scale).round();
        final row = (rect.center.dy * scale).round();
        return [
          for (final inset in [0, 1, 8])
            pixels.getUint8(4 * (row * image.width + start + inset)),
        ];
      } finally {
        image.dispose();
      }
    });
    expect(reds![2], HeroTokens.dark.overlay.r * 255);
    expect(reds[0], greaterThan(reds[1]));
    expect(reds[1], greaterThan(reds[2]));
  });

  testWidgets('an open popover updates content and layout in place', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 650);
    const safeArea = FakeViewPadding(left: 18, right: 6);
    tester.view.viewPadding = safeArea;
    tester.view.padding = safeArea;
    addTearDown(tester.view.reset);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    var width = HeroPopoverWidth.trigger;
    var placement = HeroPopoverPlacement.bottom;
    var offset = 9.0;
    var title = 'Original title';
    late StateSetter setOwnerState;
    const marker = ValueKey('resizing popover body');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                setOwnerState = setState;
                final heading = title;
                return HeroPopover(
                  width: width,
                  placement: placement,
                  offset: offset,
                  triggerBuilder: (_, open, node) => SizedBox(
                    width: 160,
                    child: TextButton(
                      focusNode: node,
                      onPressed: open,
                      child: const Text('Show'),
                    ),
                  ),
                  builder: (_, _) => SizedBox(
                    key: marker,
                    height: 96,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(heading),
                        TextField(focusNode: focus),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    final body = find.byKey(marker);
    final mounted = tester.element(body);
    final initial = tester.getRect(body);
    expect(initial.width, 160);
    await tester.enterText(find.byType(TextField), 'Keep this');

    setOwnerState(() => title = 'Updated title');
    await tester.pumpAndSettle();
    expect(find.text('Updated title'), findsOneWidget);
    expect(find.text('Original title'), findsNothing);
    expect(tester.getRect(body), initial);
    expect(tester.element(body), same(mounted));
    expect(focus.hasPrimaryFocus, isTrue);

    setOwnerState(() => width = HeroPopoverWidth.full);
    await tester.pumpAndSettle();
    expect(tester.getRect(body), Rect.fromLTWH(30, initial.top, 354, 96));
    expect(tester.element(body), same(mounted));
    expect(focus.hasPrimaryFocus, isTrue);
    expect(find.text('Keep this'), findsOneWidget);

    setOwnerState(() => width = HeroPopoverWidth.trigger);
    await tester.pumpAndSettle();
    expect(tester.getRect(body), initial);
    expect(tester.element(body), same(mounted));

    setOwnerState(() {
      placement = HeroPopoverPlacement.top;
      offset = 24;
    });
    await tester.pumpAndSettle();
    final anchorTop = tester.getTopLeft(find.byType(TextButton)).dy;
    expect(
      tester.getRect(body),
      Rect.fromLTWH(initial.left, anchorTop - 24 - 96, 160, 96),
    );
    expect(tester.element(body), same(mounted));
    expect(focus.hasPrimaryFocus, isTrue);
    expect(find.text('Keep this'), findsOneWidget);
  });

  testWidgets('an open sheet popover receives updated content', (tester) async {
    final title = ValueNotifier('Original');
    addTearDown(title.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<String>(
            valueListenable: title,
            builder: (_, heading, _) => HeroPopover(
              presentation: HeroPopoverPresentation.sheet,
              triggerBuilder: (_, open, focus) => TextButton(
                onPressed: open,
                focusNode: focus,
                child: const Text('Show'),
              ),
              builder: (_, _) => Text(heading),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    final content = tester.element(find.text('Original'));
    title.value = 'Updated';
    await tester.pumpAndSettle();
    expect(tester.element(find.text('Updated')), same(content));
  });

  testWidgets('content-fit popover can use the available viewport width', (
    tester,
  ) async {
    const marker = ValueKey('wide popover body');
    Future<void> open(BoxConstraints constraints) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: HeroPopover(
                constraints: constraints,
                triggerBuilder: (_, open, node) => TextButton(
                  focusNode: node,
                  onPressed: open,
                  child: const Text('Show'),
                ),
                builder: (_, _) =>
                    const SizedBox(key: marker, width: 420, height: 96),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
    }

    await open(const BoxConstraints());
    expect(tester.getSize(find.byKey(marker)).width, 420);
    await tester.tapAt(const Offset(24, 24));
    await tester.pumpAndSettle();

    await open(const BoxConstraints(maxWidth: 300));
    expect(tester.getSize(find.byKey(marker)).width, 300);
  });

  testWidgets('anchored entrance begins after the real panel layout', (
    tester,
  ) async {
    final anchor = ValueNotifier(const Rect.fromLTWH(80, 100, 100, 48));
    addTearDown(anchor.dispose);
    const marker = ValueKey('measured popover body');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                HeroPopover.route<void>(
                  context,
                  presentation: HeroPopoverPresentation.anchored,
                  anchor: () => anchor.value,
                  builder: (_, _) =>
                      const SizedBox(key: marker, width: 140, height: 80),
                ),
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();
    // The route may have spent time open before it can lay out the panel.
    await tester.pump(const Duration(milliseconds: 80));
    final body = find.byKey(marker);
    final mounted = tester.element(body);
    final opacity = find.ancestor(of: body, matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(opacity.first).opacity, 0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester.widget<Opacity>(opacity.first).opacity,
      closeTo(Curves.easeOut.transform(.25), .01),
    );

    anchor.value = anchor.value.shift(const Offset(32, 24));
    await tester.pumpAndSettle();
    expect(tester.element(body), same(mounted));
    expect(tester.widget<Opacity>(opacity.first).opacity, 1);
    expect(tester.getTopLeft(body).dy, anchor.value.bottom + 9);
  });

  testWidgets('interrupted popovers exit from their last painted position', (
    tester,
  ) async {
    final navigation = GlobalKey<NavigatorState>();
    var anchor = const Rect.fromLTWH(80, 100, 100, 48);
    const marker = ValueKey('interrupted popover body');
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigation,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                HeroPopover.route<void>(
                  context,
                  presentation: HeroPopoverPresentation.anchored,
                  anchor: () => anchor,
                  builder: (_, _) =>
                      const SizedBox(key: marker, width: 140, height: 80),
                ),
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );

    final body = find.byKey(marker);
    double opacity() => tester
        .widget<Opacity>(
          find.ancestor(of: body, matching: find.byType(Opacity)).first,
        )
        .opacity;

    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final beforeClose = tester.getRect(body);
    final visibleOpacity = opacity();
    expect(visibleOpacity, inExclusiveRange(0, 1));

    navigation.currentState!.pop();
    await tester.pump();
    expect(opacity(), closeTo(visibleOpacity, .001));
    expect(tester.getRect(body), beforeClose);

    anchor = anchor.shift(const Offset(50, 40));
    await tester.pump(const Duration(milliseconds: 75));
    final halfway = Curves.easeOut.transform(.5);
    expect(opacity(), closeTo(visibleOpacity * (1 - halfway), .01));
    expect(tester.getRect(body).left, closeTo(beforeClose.left, .01));
    expect(
      tester.getRect(body).top,
      closeTo(beforeClose.top - 9 * halfway, .01),
    );
    expect(tester.getRect(body).width, closeTo(beforeClose.width, .01));
    await tester.pump(const Duration(milliseconds: 74));
    expect(body, findsOneWidget);
    await tester.pumpAndSettle();
    expect(body, findsNothing);
  });

  testWidgets('popover content and overlay use independent transition times', (
    tester,
  ) async {
    const contentEnter = ValueKey('content enter');
    const contentExit = ValueKey('content exit');
    const overlayEnter = ValueKey('overlay enter');
    const overlayExit = ValueKey('overlay exit');
    Widget fadeIn(BuildContext context, double progress, Widget child) =>
        Opacity(key: contentEnter, opacity: progress, child: child);
    Widget fadeOut(BuildContext context, double progress, Widget child) =>
        Opacity(key: contentExit, opacity: 1 - progress, child: child);
    Widget overlayIn(BuildContext context, double progress, Widget child) =>
        Opacity(key: overlayEnter, opacity: progress, child: child);
    Widget overlayOut(BuildContext context, double progress, Widget child) =>
        Opacity(key: overlayExit, opacity: 1 - progress, child: child);
    final changes = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: HeroPopover(
              onOpenChange: changes.add,
              overlay: const ColoredBox(color: Colors.black54),
              motion: HeroPopoverMotion(
                enter: HeroPopoverTransition(
                  duration: const Duration(milliseconds: 80),
                  builder: fadeIn,
                ),
                exit: HeroPopoverTransition(
                  duration: const Duration(milliseconds: 100),
                  builder: fadeOut,
                ),
                overlayEnter: HeroPopoverTransition(
                  duration: const Duration(milliseconds: 240),
                  builder: overlayIn,
                ),
                overlayExit: HeroPopoverTransition(
                  duration: const Duration(milliseconds: 200),
                  builder: overlayOut,
                ),
              ),
              triggerBuilder: (_, open, focus) => TextButton(
                onPressed: open,
                focusNode: focus,
                child: const Text('Open popover'),
              ),
              builder: (_, _) => const Text('Popover details'),
            ),
          ),
        ),
      ),
    );
    final trigger = find.text('Open popover');
    final body = find.text('Popover details');
    double opacity(Key key) => tester.widget<Opacity>(find.byKey(key)).opacity;

    await tester.tap(trigger);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    final bodyElement = tester.element(body);
    await tester.pump(const Duration(milliseconds: 40));
    expect(opacity(contentEnter), closeTo(.5, .001));
    expect(opacity(overlayEnter), closeTo(1 / 6, .001));
    expect(opacity(contentExit), 1);
    expect(opacity(overlayExit), 1);
    await tester.pump(const Duration(milliseconds: 80));
    expect(opacity(contentEnter), 1);
    expect(opacity(overlayEnter), closeTo(.5, .001));

    await tester.tapAt(const Offset(12, 12));
    await tester.pump();
    expect(changes, [true, false]);
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(contentExit), closeTo(.5, .001));
    expect(opacity(overlayExit), closeTo(.75, .001));
    expect(tester.element(body), same(bodyElement));
    await tester.pump(const Duration(milliseconds: 60));
    expect(opacity(contentExit), 0);
    expect(opacity(overlayExit), closeTo(.45, .001));
    await tester.tapAt(tester.getCenter(trigger));
    await tester.pumpAndSettle();
    expect(body, findsNothing);
    expect(find.byKey(overlayExit), findsNothing);
    expect(changes, [true, false]);

    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(body, findsOneWidget);
    expect(changes, [true, false, true]);
  });

  testWidgets('Popover restores focus without a ring after touch dismissal', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final focusManager = FocusManager.instance;
    final strategy = focusManager.highlightStrategy;
    focusManager.highlightStrategy = FocusHighlightStrategy.automatic;
    addTearDown(() => focusManager.highlightStrategy = strategy);
    const key = ValueKey('popover trigger');
    final trigger = find.byKey(key);
    final ring = paints
      ..something(
        (call, arguments) =>
            call == #drawDRRect &&
            arguments.any(
              (value) =>
                  value is Paint &&
                  value.color.toARGB32() ==
                      HeroTokens.light.foreground.toARGB32(),
            ),
      );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: Center(
            child: HeroPopover(
              focusNode: focus,
              triggerBuilder: (_, open, node) => HeroButton(
                key: key,
                variant: HeroButtonVariant.secondary,
                focusNode: node,
                onPressed: open,
                child: const Text('Open'),
              ),
              builder: (_, _) => const Text('Popover details'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(find.text('Popover details'), findsOneWidget);
    await tester.tapAt(const Offset(30, 30));
    await tester.pumpAndSettle();
    expect(focus.hasPrimaryFocus, isTrue);
    expect(focusManager.highlightMode, FocusHighlightMode.touch);
    expect(trigger, isNot(ring));

    await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(focus.hasPrimaryFocus, isTrue);
    expect(trigger, ring);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Popover details'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(focus.hasPrimaryFocus, isTrue);
    expect(trigger, ring);
  });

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
  testWidgets('edge placement clamps and scroll/resize keeps focused content', (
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
                  showArrow: true,
                  outlineColor: Colors.blue,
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
    expect(original.bottom, 388);
    expect(original.overlaps(tester.getRect(find.byKey(trigger))), isTrue);
    expect(original.right, lessThanOrEqualTo(472));
    expect(editFocus.hasPrimaryFocus, isTrue);
    await tester.enterText(find.byType(TextField), 'Retain this');
    scroll.jumpTo(100);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(panel)), original);
    scroll.jumpTo(200);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(panel)).top,
      closeTo(tester.getBottomLeft(find.byKey(trigger)).dy + 9, 1),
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

  testWidgets('a sheet popover defaults to fitting its content', (
    tester,
  ) async {
    const details = ValueKey('sheet content');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: HeroPopover(
              presentation: HeroPopoverPresentation.sheet,
              triggerBuilder: (_, open, focus) => HeroButton(
                onPressed: open,
                focusNode: focus,
                child: const Text('Share'),
              ),
              builder: (_, _) => const SizedBox(
                height: 72,
                key: details,
                child: Text('Details'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    final content = tester.getRect(find.byKey(details));
    final viewportHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(content.height, 72);
    expect(content.bottom, viewportHeight);
    expect(find.text('Details').hitTestable(), findsOneWidget);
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(find.text('Anchored details'), findsOneWidget);
    await tester.tap(find.text('Background action'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(backgroundActions, 0);
    expect(find.text('Anchored details'), findsNothing);
    expect(focus.hasPrimaryFocus, isTrue);
    await tester.tap(find.text('Background action'));
    expect(backgroundActions, 1);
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
