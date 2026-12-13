import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart' show DeviceGestureSettings;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderParagraph, RenderRepaintBoundary;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

Widget _host(
  Widget child, {
  bool reduceMotion = false,
  DeviceGestureSettings? gestureSettings,
}) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduceMotion,
          gestureSettings: gestureSettings,
        ),
        child: Center(child: child),
      ),
    ),
  ),
);

void main() {
  testWidgets('long press keeps feedback and consumes the release tap', (
    tester,
  ) async {
    const childKey = ValueKey('press target');
    final calls = <String>[];
    await tester.pumpWidget(
      _host(
        HeroPressableFeedback(
          onPressed: () => calls.add('tap'),
          onLongPress: () => calls.add('hold'),
          child: const SizedBox(key: childKey, width: 120, height: 48),
        ),
      ),
    );
    final target = find.byKey(childKey);
    final originalWidth = tester.getRect(target).width;
    final pointer = await tester.startGesture(tester.getCenter(target));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 499));
    expect(calls, isEmpty);
    expect(tester.getRect(target).width, lessThan(originalWidth));
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls, ['hold']);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.getRect(target).width, lessThan(originalWidth));
    await pointer.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(target).width, originalWidth);
    expect(calls, ['hold']);

    await tester.tapAt(tester.getCenter(target));
    await tester.pumpAndSettle();
    expect(calls, ['hold', 'tap']);
  });

  testWidgets('a scroll cancels a pending button long press', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var longPresses = 0;
    var taps = 0;
    await tester.pumpWidget(
      _host(
        ListView(
          controller: controller,
          children: [
            HeroButton(
              onPressed: () => taps++,
              onLongPress: () => longPresses++,
              child: const Text('Hold or scroll'),
            ),
            const SizedBox(height: 1500),
          ],
        ),
      ),
    );
    final pointer = await tester.startGesture(
      tester.getCenter(find.text('Hold or scroll')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await pointer.moveBy(const Offset(0, -24));
    await pointer.moveBy(const Offset(0, -90));
    await tester.pump(const Duration(milliseconds: 500));
    expect(controller.offset, greaterThan(0));
    expect(longPresses, 0);
    await pointer.up();
    await tester.pumpAndSettle();
    expect(taps, 0);
  });

  testWidgets('button long press allows ten logical pixels of movement', (
    tester,
  ) async {
    final calls = <String>[];
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        HeroButton(
          onPressed: () => calls.add('tap'),
          onLongPress: () => calls.add('hold'),
          child: const Text('Hold or tap'),
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Hold or tap'));
    expect(node.getSemanticsData().hasAction(ui.SemanticsAction.tap), isTrue);
    expect(
      node.getSemanticsData().hasAction(ui.SemanticsAction.longPress),
      isTrue,
    );
    node.owner!.performAction(node.id, ui.SemanticsAction.longPress);
    expect(calls, ['hold']);
    semantics.dispose();
    calls.clear();
    final center = tester.getCenter(find.text('Hold or tap'));
    for (final (movement, expected) in [
      (const Offset(6, 8), 'hold'),
      (const Offset(8, 8), 'tap'),
    ]) {
      final pointer = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 100));
      await pointer.moveBy(movement);
      // Moving back within the threshold doesn't restart a cancelled hold.
      await pointer.moveBy(-movement);
      await tester.pump(const Duration(milliseconds: 400));
      expect(calls, expected == 'hold' ? ['hold'] : isEmpty);
      await pointer.up();
      expect(calls, [expected]);
      calls.clear();
      await tester.pumpAndSettle();
    }
  });

  for (final tapAction in [true, false]) {
    testWidgets('a cancelled long press permits a late scroll ($tapAction)', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final calls = <String>[];
      await tester.pumpWidget(
        _host(
          ListView(
            controller: controller,
            children: [
              HeroButton(
                onPressed: tapAction ? () => calls.add('tap') : null,
                onLongPress: () => calls.add('hold'),
                child: const Text('Long press or scroll'),
              ),
              const SizedBox(height: 1500),
            ],
          ),
        ),
      );
      final pointer = await tester.startGesture(
        tester.getCenter(find.text('Long press or scroll')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await pointer.moveBy(const Offset(0, -12));
      await tester.pump(const Duration(milliseconds: 420));
      expect(calls, isEmpty);
      await pointer.moveBy(const Offset(0, -30));
      await pointer.moveBy(const Offset(0, -80));
      await tester.pump();
      expect(controller.offset, greaterThan(0));
      await pointer.up();
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
    });
  }

  testWidgets(
    'button variants allow long-only actions and honor disabled state',
    (tester) async {
      final calls = <String>[];
      final focus = FocusNode();
      addTearDown(focus.dispose);
      Widget controls(bool enabled, {bool tapAction = false}) => _host(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroButton(
              isLoading: !enabled,
              focusNode: focus,
              onPressed: tapAction ? () => calls.add('tap') : null,
              onLongPress: () => calls.add('button'),
              child: const Text('Hold button'),
            ),
            HeroCloseButton(
              enabled: enabled,
              onLongPress: () => calls.add('close'),
            ),
            HeroLinkButton(
              enabled: enabled,
              onLongPress: () => calls.add('link'),
              child: const Text('Hold link'),
            ),
          ],
        ),
        reduceMotion: true,
        gestureSettings: const DeviceGestureSettings(touchSlop: 8),
      );
      final button = find.widgetWithText(HeroButton, 'Hold button');
      final close = find.byType(HeroCloseButton);
      final link = find.byType(HeroLinkButton);

      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(controls(true));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(focus.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(calls, isEmpty);
      await tester.pumpAndSettle();
      for (final label in ['Hold button', 'Close', 'Hold link']) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        final data = node.getSemanticsData();
        // Flutter 3.32 does not yet expose flagsCollection.
        // ignore: deprecated_member_use
        expect(data.hasFlag(ui.SemanticsFlag.isEnabled), isTrue);
        expect(data.hasAction(ui.SemanticsAction.longPress), isTrue);
        expect(data.hasAction(ui.SemanticsAction.tap), isFalse);
        node.owner!.performAction(node.id, ui.SemanticsAction.longPress);
      }
      expect(calls, ['button', 'close', 'link']);
      calls.clear();
      semantics.dispose();
      await tester.pumpWidget(controls(true, tapAction: true));
      expect(focus.hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(calls, ['tap']);
      calls.clear();
      await tester.pumpWidget(controls(true));
      expect(focus.hasPrimaryFocus, isTrue);
      for (final target in [button, close, link]) {
        await tester.tap(target);
      }
      expect(calls, isEmpty);
      for (final target in [button, close, link]) {
        final center = tester.getCenter(target);
        final pointer = await tester.startGesture(center);
        await tester.pump(const Duration(milliseconds: 100));
        await pointer.moveBy(const Offset(6, 8));
        await tester.pump(const Duration(milliseconds: 400));
        await pointer.up();
      }
      expect(calls, ['button', 'close', 'link']);

      final held = await tester.startGesture(tester.getCenter(button));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(controls(false));
      await tester.pump(const Duration(milliseconds: 400));
      await held.up();
      expect(focus.canRequestFocus, isFalse);
      for (final target in [button, close, link]) {
        await tester.longPress(target);
      }
      expect(calls, ['button', 'close', 'link']);
    },
  );

  testWidgets(
    'Button uses native label metrics and honors explicit emphasis',
    (tester) async {
      const density = 2.625;
      const scale = 1.3;
      tester.view.devicePixelRatio = density;
      tester.view.physicalSize = const Size(1080, 2424);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        _host(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final size in HeroSize.values)
                HeroButton(
                  size: size,
                  onPressed: () {},
                  child: Text(size.name),
                ),
              HeroButton(
                onPressed: () {},
                child: const Text(
                  'Emphasized',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );

      RichText paragraph(String label) => tester.widget<RichText>(
        find.descendant(of: find.text(label), matching: find.byType(RichText)),
      );

      final android = defaultTargetPlatform == TargetPlatform.android;
      for (final (size, fontSize, lineHeight) in const [
        (HeroSize.small, 14.0, 20.0),
        (HeroSize.medium, 16.0, 24.0),
        (HeroSize.large, 18.0, 28.0),
      ]) {
        final label = paragraph(size.name);
        final labelStyle = label.text.style!;
        expect(
          labelStyle.fontWeight,
          android ? FontWeight.w400 : FontWeight.w500,
        );
        expect(labelStyle.leadingDistribution, TextLeadingDistribution.even);
        final paintedSize =
            label.textScaler.scale(labelStyle.fontSize!) * density;
        final scaledSize = fontSize * scale * density;
        final scaledLineHeight = lineHeight * scale * density;
        expect(
          paintedSize,
          closeTo(android ? scaledSize.ceil() : scaledSize, .001),
        );
        expect(
          paintedSize * labelStyle.height!,
          closeTo(android ? scaledLineHeight.ceil() : scaledLineHeight, .001),
        );
      }
      expect(paragraph('Emphasized').text.style?.fontWeight, FontWeight.w700);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'a wrapping Button label fits inside each native button height',
    (tester) async {
      const label = 'Use full width';
      const buttonKey = ValueKey('narrow button');
      var presses = 0;
      for (final (size, height) in const [
        (HeroSize.small, 40.0),
        (HeroSize.medium, 48.0),
        (HeroSize.large, 56.0),
      ]) {
        await tester.pumpWidget(
          _host(
            SizedBox(
              width: 185,
              child: HeroButton(
                key: buttonKey,
                size: size,
                variant: HeroButtonVariant.secondary,
                onPressed: () => presses++,
                child: const Text(label),
              ),
            ),
          ),
        );

        final button = tester.getRect(find.byKey(buttonKey));
        final text = find.text(label);
        final paragraph = tester.renderObject<RenderParagraph>(text);
        final lineBoxes = paragraph.getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: label.length),
        );
        expect(lineBoxes.map((box) => box.top).toSet(), hasLength(2));
        expect(button.height, height);
        expect(tester.getRect(text).center.dy, button.center.dy);
        expect(lineBoxes.last.bottom, lessThanOrEqualTo(paragraph.size.height));

        await tester.tapAt(Offset(button.center.dx, button.bottom - 3));
        await tester.pumpAndSettle();
      }
      expect(presses, HeroSize.values.length);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'disabled Button keeps the platform opacity composition',
    (tester) async {
      const capture = Key('disabled-button-capture');
      for (final (label, decoration, background) in const [
        ('default', null, null),
        ('decoration', BoxDecoration(color: Colors.teal), null),
        ('custom background', null, ColoredBox(color: Colors.teal)),
      ]) {
        await tester.pumpWidget(
          _host(
            RepaintBoundary(
              key: capture,
              child: ColoredBox(
                color: Colors.white,
                child: SizedBox(
                  width: 150,
                  height: 48,
                  child: HeroButton(
                    background: background,
                    backgroundDecoration: decoration,
                    child: const ColoredBox(
                      color: Colors.white,
                      child: SizedBox(width: 20, height: 16),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(capture),
        );
        final image = boundary.toImageSync();
        try {
          final rgba = (await tester.runAsync(
            () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
          ))!;
          int redAt(int x) => rgba.getUint8((24 * image.width + x) * 4);

          final fill = redAt(40);
          final expected = defaultTargetPlatform == TargetPlatform.android
              ? (fill + 255) / 2
              : 255.0;
          expect(fill, lessThan(225), reason: label);
          expect(redAt(75), closeTo(expected, 1), reason: label);
        } finally {
          image.dispose();
        }
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'a quick Button tap retains scale and highlight before easing back',
    (tester) async {
      const content = Key('content');
      const tint = Color(0x1aff6020);
      var presses = 0;
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 300,
            height: 200,
            child: ListView(
              children: [
                HeroButton(
                  onPressed: () => presses++,
                  pressColor: tint,
                  child: const SizedBox(key: content, width: 250, height: 20),
                ),
                const SizedBox(height: 300),
              ],
            ),
          ),
        ),
      );
      final target = find.byKey(content);
      final width = tester.getRect(target).width;
      void expectHighlightAbove(double opacity) {
        expect(
          find.byType(HeroButton),
          paints..something(
            (_, arguments) => arguments.any((argument) {
              return argument is Paint &&
                  argument.color.withAlpha(255) == tint.withAlpha(255) &&
                  argument.color.a > opacity;
            }),
          ),
        );
      }

      final pointer = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final widthAtRelease = tester.getRect(target).width;
      expect(widthAtRelease, lessThan(width));
      expectHighlightAbove(.004);
      expect(presses, 0);
      await pointer.up();
      expect(presses, 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getRect(target).width, lessThan(widthAtRelease));
      expectHighlightAbove(.05);
      await tester.pump(const Duration(milliseconds: 13));
      expectHighlightAbove(.075);
      await tester.pumpAndSettle();
      expect(tester.getRect(target).width, width);
    },
  );

  testWidgets('Button gradient supports a ripple outside the label', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      _host(
        HeroButton(
          onPressed: () => presses++,
          feedback: HeroFeedback.ripple,
          pressColor: const Color(0x80ffffff),
          backgroundDecoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.teal, Colors.pink]),
          ),
          child: const HeroIgnoreRipple(child: Text('Gradient')),
        ),
      ),
    );

    bool hasShader(List<Object?> arguments) =>
        arguments.any((value) => value is Paint && value.shader != null);
    bool isRipple(Symbol call, List<Object?> arguments) =>
        call == #drawCircle && hasShader(arguments);

    final target = find.byType(HeroButton);
    expect(
      target,
      paints..something((call, args) => call == #drawRect && hasShader(args)),
    );
    final label = await tester.startGesture(tester.getCenter(target));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(target, isNot(paints..something(isRipple)));
    await label.up();
    await tester.pumpAndSettle();
    expect(presses, 1);

    final touch = await tester.startGesture(
      tester.getRect(target).centerLeft + const Offset(8, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      target,
      paints
        ..something((call, args) => call == #drawRect && hasShader(args))
        ..something(isRipple),
    );
    await touch.up();
    await tester.pumpAndSettle();
    expect(presses, 2);
  });

  testWidgets('changing feedback layout retargets a held press', (
    tester,
  ) async {
    final layout = ValueNotifier<({double width, Size? feedbackSize})>((
      width: 120,
      feedbackSize: const Size(120, 48),
    ));
    addTearDown(layout.dispose);
    await tester.pumpWidget(
      _host(
        ValueListenableBuilder(
          valueListenable: layout,
          builder: (_, size, _) => SizedBox(
            width: size.width,
            child: HeroButton(
              fullWidth: true,
              feedbackLayoutSize: size.feedbackSize,
              onPressed: () {},
              child: const Text('Run'),
            ),
          ),
        ),
      ),
    );
    final surface = find.byType(TextButton);
    final pointer = await tester.startGesture(tester.getCenter(surface));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getRect(surface).width, closeTo(115.5, .01));

    layout.value = (width: 120, feedbackSize: const Size(48, 48));
    await tester.pump();
    expect(
      find.byType(HeroButton),
      paints..something(
        (call, args) =>
            call == #clipRect &&
            args.whereType<Rect>().contains(const Rect.fromLTWH(0, 0, 48, 48)),
      ),
    );
    expect(tester.getRect(surface).width, closeTo(115.5, .01));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getRect(surface).width, lessThan(115.5));
    await tester.pump(const Duration(milliseconds: 284));
    expect(tester.getRect(surface).width, closeTo(108.75, .01));
    expect(tester.getSize(surface), const Size(120, 48));

    layout.value = (width: 180, feedbackSize: const Size(48, 48));
    await tester.pumpAndSettle();
    expect(tester.getRect(surface).width, closeTo(163.125, .01));

    layout.value = (width: 180, feedbackSize: null);
    await tester.pump();
    expect(tester.getRect(surface).width, closeTo(163.125, .01));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getRect(surface).width, closeTo(175.5, .01));

    await pointer.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(surface).width, 180);
  });

  testWidgets('CloseButton announces its caller-provided action name', (
    tester,
  ) async {
    var closes = 0;
    const label = 'Dismiss settings';
    await tester.pumpWidget(
      _host(HeroCloseButton(semanticLabel: label, onPressed: () => closes++)),
    );

    final close = find.bySemanticsLabel(label);
    expect(close, findsOneWidget);
    expect(tester.getSize(find.byType(HeroCloseButton)), const Size.square(32));
    final data = tester.getSemantics(close).getSemanticsData();
    expect(data.label, label);
    // Flutter 3.32 uses SemanticsFlag rather than flagsCollection.
    // ignore: deprecated_member_use
    expect(data.hasFlag(ui.SemanticsFlag.isButton), isTrue);
    expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
    expect(find.bySemanticsLabel('Close'), findsNothing);
    await tester.tap(close);
    expect(closes, 1);
    final visualButton = tester.getRect(find.byType(HeroCloseButton));
    await tester.tapAt(visualButton.centerRight + const Offset(10, 0));
    expect(closes, 2);
    await tester.tapAt(visualButton.centerRight + const Offset(13, 0));
    expect(closes, 2);
  });

  testWidgets('CloseButton keeps press feedback through a long hold', (
    tester,
  ) async {
    const label = 'Close panel';
    var closes = 0;
    await tester.pumpWidget(
      _host(
        HeroCloseButton(
          semanticLabel: label,
          iconSize: 24,
          onPressed: () => closes++,
        ),
      ),
    );
    final control = find.byType(HeroCloseButton);
    final icon = find.descendant(
      of: control,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.size == const Size.square(24),
      ),
    );
    final pointer = await tester.startGesture(tester.getCenter(control));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getRect(icon).width, closeTo(24 * (1 - 4.5 / 32), .01));
    expect(find.text(label), findsNothing);
    expect(closes, 0);

    await pointer.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(icon).width, 24);
    expect(closes, 1);
  });

  testWidgets('CloseButton retention includes the expanded hit area', (
    tester,
  ) async {
    var closes = 0;
    await tester.pumpWidget(
      _host(HeroCloseButton(onPressed: () => closes++), reduceMotion: true),
    );
    final bounds = tester.getRect(find.byType(HeroCloseButton));

    await tester.tapAt(bounds.centerLeft - const Offset(26, 0));
    expect(closes, 0);

    final retainedPress = await tester.startGesture(bounds.center);
    await retainedPress.moveTo(bounds.centerLeft - const Offset(26, 0));
    await retainedPress.up();
    expect(closes, 1);

    final cancelledPress = await tester.startGesture(bounds.center);
    await cancelledPress.moveTo(bounds.centerLeft - const Offset(37, 0));
    await cancelledPress.up();
    expect(closes, 1);
  });

  testWidgets('CloseButton forwards custom press geometry and scale', (
    tester,
  ) async {
    const glyph = ValueKey('close glyph');
    final events = <String>[];
    await tester.pumpWidget(
      _host(
        HeroCloseButton(
          hitSlop: const EdgeInsets.only(left: 24),
          pressRetentionOffset: const EdgeInsets.only(left: 8),
          feedback: HeroFeedback.scale,
          scaleAnimation: const HeroPressScaleAnimation(
            value: .8,
            adjustToWidth: false,
            duration: Duration(milliseconds: 120),
            curve: Curves.linear,
          ),
          onPressed: () => events.add('tap'),
          onPressIn: () => events.add('in'),
          onPressOut: () => events.add('out'),
          icon: const Icon(Icons.close, key: glyph, size: 20),
        ),
      ),
    );
    final bounds = tester.getRect(find.byType(HeroCloseButton));
    final icon = find.byKey(glyph);
    await tester.tapAt(bounds.centerRight + const Offset(2, 0));
    expect(events, isEmpty);

    final press = await tester.startGesture(
      bounds.centerLeft - const Offset(21, 0),
    );
    expect(events, ['in']);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getRect(icon).width, closeTo(18, .01));
    await tester.pump(const Duration(milliseconds: 90));
    expect(tester.getRect(icon).width, closeTo(16, .01));
    await press.moveTo(bounds.centerLeft - const Offset(31, 0));
    expect(events, ['in']);
    await press.up();
    await tester.pumpAndSettle();
    expect(events, unorderedEquals(['in', 'out', 'tap']));
    expect(tester.getRect(icon).width, 20);

    events.clear();
    final shortDrag = await tester.startGesture(
      bounds.centerLeft - const Offset(23, 0),
    );
    await shortDrag.moveTo(bounds.centerLeft - const Offset(34, 0));
    await shortDrag.up();
    await tester.pumpAndSettle();
    expect(events, ['in', 'out']);
  });

  testWidgets('standalone Spinner announces the work in progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(semanticsLabel: 'System progress'),
            HeroSpinner(),
            HeroSpinner(semanticLabel: 'Syncing drafts'),
          ],
        ),
      ),
    );

    final systemRole = tester
        .getSemantics(find.bySemanticsLabel('System progress'))
        .getSemanticsData()
        .role;
    for (final label in ['Loading', 'Syncing drafts']) {
      final progress = find.bySemanticsLabel(label);
      expect(progress, findsOneWidget);
      final data = tester.getSemantics(progress).getSemanticsData();
      expect(data.label, label);
      expect(data.role, systemRole);
    }
  });

  testWidgets(
    'Spinner rotates at the requested speed and honors reduced motion',
    (tester) async {
      const spinner = HeroSpinner(indicator: Icon(Icons.refresh), speed: 2);
      double turns() => tester
          .widget<RotationTransition>(
            find.descendant(
              of: find.byType(HeroSpinner),
              matching: find.byType(RotationTransition),
            ),
          )
          .turns
          .value;

      await tester.pumpWidget(_host(spinner));
      await tester.pump(const Duration(milliseconds: 125));
      expect(turns(), closeTo(.25, .001));
      await tester.pump(const Duration(milliseconds: 125));
      expect(turns(), closeTo(.5, .001));
      await tester.pump(const Duration(milliseconds: 300));
      expect(turns(), 1);
      await tester.pump(const Duration(milliseconds: 125));
      expect(turns(), closeTo(.25, .001));
      await tester.pump(const Duration(milliseconds: 375));
      await tester.pump(const Duration(milliseconds: 125));
      expect(turns(), closeTo(.25, .001));

      await tester.pumpWidget(_host(spinner, reduceMotion: true));
      await tester.pumpAndSettle();
      expect(turns(), 0);
      expect(find.byIcon(Icons.refresh), findsOneWidget);
    },
  );

  testWidgets('changing Spinner timing keeps its current angle', (
    tester,
  ) async {
    Widget spinner(double speed, {Curve curve = Curves.linear}) =>
        _host(HeroSpinner(speed: speed, rotationCurve: curve));
    double turns() => tester
        .widget<RotationTransition>(
          find.descendant(
            of: find.byType(HeroSpinner),
            matching: find.byType(RotationTransition),
          ),
        )
        .turns
        .value;

    await tester.pumpWidget(spinner(1));
    await tester.pump(const Duration(milliseconds: 250));
    expect(turns(), closeTo(.25, .001));

    await tester.pumpWidget(spinner(2));
    expect(turns(), closeTo(.25, .001));
    await tester.pump(const Duration(milliseconds: 250));
    expect(turns(), closeTo(.625, .001));
    await tester.pump(const Duration(milliseconds: 250));
    expect(turns(), 1);
    await tester.pump(const Duration(milliseconds: 125));
    expect(turns(), closeTo(.4375, .001));

    await tester.pumpWidget(spinner(2, curve: Curves.easeIn));
    expect(turns(), closeTo(.4375, .001));
    await tester.pump(const Duration(milliseconds: 250));
    expect(turns(), closeTo(.4375 + .5625 * Curves.easeIn.transform(.5), .001));
  });

  testWidgets('a stationary Spinner can still fade in', (tester) async {
    await tester.pumpWidget(_host(const HeroSpinner(animateRotation: false)));
    await tester.pump(const Duration(milliseconds: 100));
    final spinner = find.byType(HeroSpinner);
    final rotation = tester.widget<RotationTransition>(
      find.descendant(of: spinner, matching: find.byType(RotationTransition)),
    );
    final fade = tester.widget<FadeTransition>(
      find.descendant(of: spinner, matching: find.byType(FadeTransition)),
    );
    expect(rotation.turns.value, 0);
    expect(fade.opacity.value, closeTo(Curves.easeOut.transform(.5), .001));
    await tester.pump(const Duration(milliseconds: 100));
    expect(rotation.turns.value, 0);
    expect(fade.opacity.value, 1);
  });

  testWidgets('an idle Spinner preserves its size and restarts from zero', (
    tester,
  ) async {
    const key = ValueKey('progress');
    Widget spinner(bool loading) => HeroSpinner(
      key: key,
      isLoading: loading,
      size: HeroSize.large,
      speed: 2,
      rotationCurve: Curves.easeIn,
      indicator: const Text('Decorative symbol'),
    );
    final turns = find.descendant(
      of: find.byKey(key),
      matching: find.byType(RotationTransition),
    );

    await tester.pumpWidget(_host(spinner(true)));
    final size = tester.getSize(find.byKey(key));
    expect(find.bySemanticsLabel('Decorative symbol'), findsNothing);
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      tester.widget<RotationTransition>(turns).turns.value,
      closeTo(Curves.easeIn.transform(.5), .001),
    );

    await tester.pumpWidget(_host(spinner(false)));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Loading'), findsNothing);
    expect(turns, findsNothing);
    expect(find.text('Decorative symbol'), findsNothing);
    expect(tester.getSize(find.byKey(key)), size);

    await tester.pumpWidget(_host(spinner(true)));
    expect(tester.widget<RotationTransition>(turns).turns.value, 0);
    expect(tester.getSize(find.byKey(key)), size);
  });

  testWidgets('a Spinner resumes the unfinished rotation reset', (
    tester,
  ) async {
    Widget spinner(bool loading) =>
        _host(HeroSpinner(isLoading: loading, speed: 1));
    final rotation = find.descendant(
      of: find.byType(HeroSpinner),
      matching: find.byType(RotationTransition),
    );
    double turns() => tester.widget<RotationTransition>(rotation).turns.value;

    await tester.pumpWidget(spinner(true));
    await tester.pump(const Duration(milliseconds: 500));
    expect(turns(), closeTo(.5, .001));

    await tester.pumpWidget(spinner(false));
    await tester.pump(const Duration(milliseconds: 120));
    expect(rotation, findsNothing);
    expect(find.bySemanticsLabel('Loading'), findsNothing);

    await tester.pumpWidget(spinner(true));
    expect(turns(), closeTo(.34, .001));
    await tester.pump(const Duration(milliseconds: 250));
    expect(turns(), closeTo(.505, .001));

    await tester.pumpWidget(spinner(false));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(spinner(true));
    expect(turns(), 0);
  });

  testWidgets('Spinner delays entrance while a custom exit completes', (
    tester,
  ) async {
    const exit = ValueKey('spinner exit');
    Future<void> show(bool visible) => tester.pumpWidget(
      _host(
        HeroSpinner(
          visible: visible,
          speed: 1,
          entering: const HeroSpinnerMotion(
            duration: Duration(milliseconds: 150),
            delay: Duration(milliseconds: 50),
            curve: Curves.linear,
          ),
          exiting: HeroSpinnerMotion(
            duration: const Duration(milliseconds: 100),
            curve: Curves.linear,
            transition: (_, progress, child) =>
                ScaleTransition(key: exit, scale: progress, child: child),
          ),
        ),
      ),
    );
    final spinner = find.byType(HeroSpinner);
    final rotation = find.descendant(
      of: spinner,
      matching: find.byType(RotationTransition),
    );
    final fade = find.descendant(
      of: spinner,
      matching: find.byType(FadeTransition),
    );
    double turns() => tester.widget<RotationTransition>(rotation).turns.value;
    double opacity() => tester.widget<FadeTransition>(fade).opacity.value;
    double scale() =>
        tester.widget<ScaleTransition>(find.byKey(exit)).scale.value;

    await show(false);
    final size = tester.getSize(spinner);
    expect(rotation, findsNothing);
    await show(true);
    expect(tester.getSize(spinner), size);
    await tester.pump(const Duration(milliseconds: 49));
    expect(opacity(), 0);
    await tester.pump(const Duration(milliseconds: 51));
    expect(opacity(), closeTo(1 / 3, .001));
    final turning = turns();

    await show(false);
    expect(find.bySemanticsLabel('Loading'), findsNothing);
    expect(scale(), 1);
    await tester.pump(const Duration(milliseconds: 75));
    expect(scale(), closeTo(.25, .001));
    expect(turns(), turning);

    await show(true);
    expect(scale(), closeTo(.25, .001));
    expect(opacity(), 0);
    final newRotation = find.descendant(
      of: fade,
      matching: find.byType(RotationTransition),
    );
    expect(tester.widget<RotationTransition>(newRotation).turns.value, 0);
    await tester.pump(const Duration(milliseconds: 26));
    expect(find.byKey(exit), findsNothing);
    await tester.pump(const Duration(milliseconds: 174));
    expect(opacity(), 1);

    await show(false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(rotation, findsNothing);
    expect(tester.getSize(spinner), size);
  });

  testWidgets('Spinner continues its fade-in during a delayed fade-out', (
    tester,
  ) async {
    Future<void> show(bool visible) => tester.pumpWidget(
      _host(
        HeroSpinner(
          visible: visible,
          animateRotation: false,
          entering: const HeroSpinnerMotion(
            duration: Duration(milliseconds: 180),
            delay: Duration(milliseconds: 90),
            curve: Curves.linear,
          ),
          exiting: const HeroSpinnerMotion(
            duration: Duration(milliseconds: 200),
            delay: Duration(milliseconds: 60),
            curve: Curves.linear,
          ),
        ),
      ),
    );
    final fade = find.descendant(
      of: find.byType(HeroSpinner),
      matching: find.byType(FadeTransition),
    );
    double opacity() => tester.widget<FadeTransition>(fade).opacity.value;

    await show(true);
    await tester.pump(const Duration(milliseconds: 135));
    expect(opacity(), closeTo(.25, .001));

    await show(false);
    expect(opacity(), closeTo(.25, .001));
    await tester.pump(const Duration(milliseconds: 30));
    expect(opacity(), closeTo(75 / 180, .001));
    await tester.pump(const Duration(milliseconds: 30));
    expect(opacity(), closeTo(105 / 180, .001));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(), closeTo(105 / 360, .001));
    await tester.pump(const Duration(milliseconds: 100));
    expect(fade, findsNothing);
  });

  testWidgets('a Spinner ring can fade out behind a fresh entrance', (
    tester,
  ) async {
    Future<void> show(bool visible, {bool animate = true}) => tester.pumpWidget(
      _host(
        HeroSpinner(
          visible: visible,
          animate: animate,
          animateRotation: false,
          entering: const HeroSpinnerMotion(
            duration: Duration(milliseconds: 180),
            delay: Duration(milliseconds: 90),
            curve: Curves.linear,
          ),
          exiting: const HeroSpinnerMotion(
            duration: Duration(milliseconds: 200),
            delay: Duration(milliseconds: 180),
            curve: Curves.linear,
          ),
        ),
      ),
    );
    final fades = find.descendant(
      of: find.byType(HeroSpinner),
      matching: find.byType(FadeTransition),
    );
    List<double> opacities() => tester
        .widgetList<FadeTransition>(fades)
        .map((fade) => fade.opacity.value)
        .toList();

    await show(true);
    await tester.pump(const Duration(milliseconds: 135));
    await show(false);
    await tester.pump(const Duration(milliseconds: 100));

    await show(true);
    expect(opacities(), [closeTo(145 / 180, .001), 0]);
    await tester.pump(const Duration(milliseconds: 80));
    expect(opacities(), [1, 0]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacities(), [closeTo(.5, .001), closeTo(.5, .001)]);
    await tester.pump(const Duration(milliseconds: 101));
    expect(opacities(), [1]);

    await show(false);
    await show(true);
    expect(fades, findsNWidgets(2));
    await show(true, animate: false);
    expect(opacities(), [1]);
  });

  testWidgets('a custom Spinner indicator keeps its delayed exit motion', (
    tester,
  ) async {
    final indicator = GlobalKey();
    Widget zoom(BuildContext context, Animation<double> scale, Widget child) =>
        ScaleTransition(scale: scale, child: child);
    Future<void> show(bool visible, Color color) => tester.pumpWidget(
      _host(
        HeroSpinner(
          visible: visible,
          animateRotation: false,
          entering: HeroSpinnerMotion(
            duration: const Duration(milliseconds: 180),
            delay: const Duration(milliseconds: 90),
            curve: Curves.linear,
            transition: zoom,
          ),
          exiting: HeroSpinnerMotion(
            duration: const Duration(milliseconds: 200),
            delay: const Duration(milliseconds: 180),
            curve: Curves.linear,
            transition: zoom,
          ),
          indicator: ColoredBox(
            key: indicator,
            color: color,
            child: const SizedBox.square(dimension: 20),
          ),
        ),
      ),
    );
    final scales = find.descendant(
      of: find.byType(HeroSpinner),
      matching: find.byType(ScaleTransition),
    );
    Iterable<double> values() => tester
        .widgetList<ScaleTransition>(scales)
        .map((view) => view.scale.value);

    await show(true, Colors.red);
    await tester.pump(const Duration(milliseconds: 135));
    await show(false, Colors.red);
    expect(values(), [closeTo(.25, .001)]);
    await tester.pump(const Duration(milliseconds: 100));
    await show(true, Colors.green);
    expect(values(), [closeTo(145 / 180, .001), 0]);
    expect(find.byType(RawImage), findsOneWidget);
    expect(find.byKey(indicator), findsOneWidget);
    expect(
      tester.widget<ColoredBox>(find.byKey(indicator)).color,
      Colors.green,
    );
    await tester.pump(const Duration(milliseconds: 180));
    expect(values(), [closeTo(.5, .001), closeTo(.5, .001)]);
    await tester.pump(const Duration(milliseconds: 101));
    expect(values(), [1]);
    expect(find.byType(RawImage), findsNothing);
  });

  testWidgets('a Spinner transition can reuse a wrapper GlobalKey', (
    tester,
  ) async {
    final wrapper = GlobalKey();
    Widget zoom(BuildContext context, Animation<double> scale, Widget child) =>
        ScaleTransition(key: wrapper, scale: scale, child: child);
    final motion = HeroSpinnerMotion(
      duration: const Duration(milliseconds: 200),
      curve: Curves.linear,
      transition: zoom,
    );
    Future<void> show(bool visible) => tester.pumpWidget(
      _host(
        HeroSpinner(
          visible: visible,
          animateRotation: false,
          entering: motion,
          exiting: motion,
        ),
      ),
    );

    await show(true);
    await tester.pumpAndSettle();
    await show(false);
    await tester.pump(const Duration(milliseconds: 100));
    await show(true);
    final frozen = find.byType(RawImage);
    expect(frozen, findsOneWidget);
    expect(find.byKey(wrapper), findsOneWidget);
    expect(tester.takeException(), isNull);
    final fade = find.descendant(
      of: find.byType(HeroSpinner),
      matching: find.byType(FadeTransition),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester.widget<FadeTransition>(fade).opacity.value,
      closeTo(.5, .001),
    );
    await tester.pumpAndSettle();
    expect(frozen, findsNothing);
  });

  for (final (
        name,
        feedback,
        animate,
        reduceMotion,
        scales,
        highlights,
        ripples,
      )
      in [
        ('default', null, true, false, true, true, false),
        ('scale only', HeroFeedback.scale, true, false, true, false, false),
        (
          'scale and ripple',
          HeroFeedback.ripple,
          true,
          false,
          true,
          false,
          true,
        ),
        ('highlight opt-out', null, false, false, false, false, false),
        (
          'ripple opt-out',
          HeroFeedback.ripple,
          false,
          false,
          false,
          false,
          false,
        ),
        (
          'reduced motion with highlight',
          HeroFeedback.highlight,
          true,
          true,
          false,
          false,
          false,
        ),
        (
          'reduced motion with ripple',
          HeroFeedback.ripple,
          true,
          true,
          false,
          false,
          false,
        ),
        (
          'no press effect',
          HeroFeedback.none,
          true,
          false,
          false,
          false,
          false,
        ),
      ]) {
    testWidgets('PressableFeedback: $name preserves activation', (
      tester,
    ) async {
      const foreground = Color(0xff7f1d54);
      final tokens = HeroTokens.light.copyWith(foreground: foreground);
      var presses = 0;
      final child = const SizedBox(width: 24, height: 24, key: Key('content'));
      final control = feedback == null
          ? HeroPressableFeedback(
              animate: animate,
              pressColor: foreground.withValues(alpha: .1),
              onPressed: () => presses++,
              child: child,
            )
          : HeroPressableFeedback(
              feedback: feedback,
              animate: animate,
              pressColor: foreground.withValues(alpha: .1),
              onPressed: () => presses++,
              child: child,
            );
      await tester.pumpWidget(
        _host(
          HeroTheme(mode: ThemeMode.light, light: tokens, child: control),
          reduceMotion: reduceMotion,
        ),
      );

      final content = find.byKey(const Key('content'));
      final target = find.byType(HeroPressableFeedback);
      final restingWidth = tester.getRect(content).width;
      bool isPressPaint(Object? argument) {
        if (argument is! Paint) return false;
        final color = argument.color;
        return color.withAlpha(255) == foreground &&
            color.a > 0 &&
            color.a < .25;
      }

      final paintsHighlight = paints
        ..something(
          (call, arguments) =>
              (call == #drawRect || call == #drawRRect) &&
              arguments.any(isPressPaint),
        );
      final paintsRipple = paints
        ..something(
          (call, arguments) =>
              call == #drawCircle &&
              arguments.any((value) => value is Paint && value.shader != null),
        );
      expect(target, isNot(paintsHighlight));
      expect(target, isNot(paintsRipple));
      final pointer = await tester.startGesture(tester.getCenter(content));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        tester.getRect(content).width,
        scales ? lessThan(restingWidth) : restingWidth,
      );
      expect(target, highlights ? paintsHighlight : isNot(paintsHighlight));
      expect(target, ripples ? paintsRipple : isNot(paintsRipple));
      expect(presses, 0);

      await pointer.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(content).width, restingWidth);
      expect(target, isNot(paintsHighlight));
      expect(target, isNot(paintsRipple));
      expect(presses, 1);
    });
  }

  testWidgets('Button highlight and ripple can run with scaling disabled', (
    tester,
  ) async {
    const marker = ValueKey('button content');
    const tint = Color(0x809c37fc);
    var presses = 0;
    for (final feedback in [HeroFeedback.highlight, HeroFeedback.ripple]) {
      await tester.pumpWidget(
        _host(
          HeroButton(
            feedback: feedback,
            scaleAnimation: const HeroPressScaleAnimation(enabled: false),
            pressColor: tint,
            onPressed: () => presses++,
            child: const SizedBox(key: marker, width: 120, height: 24),
          ),
        ),
      );

      final target = find.byType(HeroButton);
      final label = find.byKey(marker);
      final rest = tester.getRect(label);
      final pointer = await tester.startGesture(rest.center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(tester.getRect(label), rest);
      final effect = paints
        ..something((call, arguments) {
          if (feedback == HeroFeedback.ripple) {
            return call == #drawCircle &&
                arguments.any(
                  (argument) => argument is Paint && argument.shader != null,
                );
          }
          return (call == #drawRect || call == #drawRRect) &&
              arguments.any(
                (argument) =>
                    argument is Paint &&
                    argument.color.withAlpha(255) == tint.withAlpha(255) &&
                    argument.color.a > .49,
              );
        });
      expect(target, effect);

      await pointer.up();
      await tester.pumpAndSettle();
      expect(target, isNot(effect));
      expect(tester.getRect(label), rest);
    }
    expect(presses, 2);
  });

  testWidgets('selected content can scale with its own value and timing', (
    tester,
  ) async {
    const iconKey = ValueKey('scaled icon');
    const textKey = ValueKey('stationary text');
    const root = ValueKey('stationary pressable');
    var presses = 0;
    await tester.pumpWidget(
      _host(
        HeroPressableFeedback(
          key: root,
          onPressed: () => presses++,
          feedback: HeroFeedback.scale,
          scaleAnimation: const HeroPressScaleAnimation(enabled: false),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroPressableScale(
                animation: HeroPressScaleAnimation(
                  value: 1.2,
                  adjustToWidth: false,
                  duration: Duration(milliseconds: 800),
                  curve: Curves.linear,
                ),
                child: SizedBox(key: iconKey, width: 30, height: 24),
              ),
              SizedBox(key: textKey, width: 120, height: 24),
            ],
          ),
        ),
      ),
    );
    final button = find.byKey(root);
    final icon = find.byKey(iconKey);
    final label = find.byKey(textKey);
    final buttonAtRest = tester.getRect(button);
    final labelAtRest = tester.getRect(label);

    final pointer = await tester.startGesture(labelAtRest.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getRect(icon).width, closeTo(31.5, .001));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.getRect(icon).width, closeTo(36, .001));
    expect(tester.getRect(button), buttonAtRest);
    expect(tester.getRect(label), labelAtRest);

    await pointer.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getRect(icon).width, closeTo(33, .001));
    await tester.pumpAndSettle();
    expect(tester.getRect(icon).width, 30);
    expect(presses, 1);
  });

  for (final (label, automatic, contentOnly) in [
    ('whole control', true, false),
    ('whole content', true, true),
    ('selected content', false, false),
  ]) {
    testWidgets('a held press scale follows the control width ($label)', (
      tester,
    ) async {
      const marker = ValueKey('scaled content');
      const motion = HeroPressScaleAnimation(value: .95, curve: Curves.linear);
      const content = SizedBox(key: marker, width: 60, height: 24);
      final width = ValueNotifier(120.0);
      addTearDown(width.dispose);
      var taps = 0;
      await tester.pumpWidget(
        _host(
          ValueListenableBuilder<double>(
            valueListenable: width,
            builder: (_, width, _) => SizedBox(
              width: width,
              child: HeroPressableFeedback(
                onPressed: () => taps++,
                feedback: HeroFeedback.scale,
                scaleAutomatically: automatic,
                scaleContentOnly: contentOnly,
                scaleAnimation: motion,
                child: automatic
                    ? content
                    : const HeroPressableScale(child: content),
              ),
            ),
          ),
        ),
      );
      final target = find.byKey(marker);
      final press = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getRect(target).width, closeTo(52.5, .01));

      width.value = 240;
      await tester.pump();
      expect(tester.getRect(target).width, closeTo(52.5, .01));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(target).width, closeTo(52.7, .01));
      await tester.pump(const Duration(milliseconds: 134));
      expect(tester.getRect(target).width, closeTo(54.375, .01));

      width.value = 150;
      await tester.pump();
      expect(tester.getRect(target).width, closeTo(54.375, .01));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(target).width, closeTo(54.355, .01));
      await tester.pump(const Duration(milliseconds: 284));
      expect(tester.getRect(target).width, closeTo(54, .01));

      await press.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(target).width, 60);
      expect(taps, 1);
    });
  }

  testWidgets('a dragged press stays active and can leave and re-enter', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(
      _host(
        Center(
          child: SizedBox(
            width: 200,
            height: 64,
            child: HeroPressableFeedback(
              onPressed: () => activations++,
              child: const Text('Press'),
            ),
          ),
        ),
      ),
    );
    final control = find.byType(TextButton);
    final frame = tester.getRect(control);
    final touch = await tester.startGesture(frame.center);
    Future<void> hold() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    await hold();
    final pressedWidth = tester.getRect(control).width;
    expect(pressedWidth, lessThan(frame.width));
    await touch.moveBy(const Offset(76, 0));
    await hold();
    expect(tester.getRect(control).width, pressedWidth);

    await touch.moveTo(frame.centerRight + const Offset(12, 0));
    await hold();
    expect(tester.getRect(control).width, pressedWidth);
    await touch.moveTo(frame.centerRight + const Offset(28, 0));
    await hold();
    expect(tester.getRect(control).width, frame.width);

    await touch.moveTo(frame.center);
    await hold();
    expect(tester.getRect(control).width, pressedWidth);
    expect(activations, 0);
    await touch.up();
    await tester.pumpAndSettle();
    expect(activations, 1);
    expect(tester.getRect(control).width, frame.width);

    final outside = await tester.startGesture(frame.center);
    await outside.moveTo(frame.centerRight + const Offset(28, 0));
    await outside.up();
    await tester.pumpAndSettle();
    expect(activations, 1);
  });

  testWidgets('a quick re-entry preserves the already scheduled release', (
    tester,
  ) async {
    const tint = Color(0xff6e2f64);
    var activations = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 200,
          height: 64,
          child: HeroPressableFeedback(
            pressColor: tint,
            onPressed: () => activations++,
            child: const Text('Press'),
          ),
        ),
      ),
    );
    final button = find.byType(TextButton);
    final frame = tester.getRect(button);
    final tintPaint = paints
      ..something((call, arguments) {
        return (call == #drawRect || call == #drawRRect) &&
            arguments.whereType<Paint>().any(
              (paint) =>
                  paint.color.withAlpha(255) == tint && paint.color.a > 0,
            );
      });
    final touch = await tester.startGesture(frame.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    await touch.moveTo(frame.centerRight + const Offset(40, 0));
    await tester.pump(const Duration(milliseconds: 45));
    await touch.moveTo(frame.center);
    await tester.pump(const Duration(milliseconds: 45));
    expect(button, tintPaint);
    expect(tester.getRect(button).width, lessThan(frame.width));

    await tester.pump(const Duration(milliseconds: 210));
    await tester.pump(const Duration(milliseconds: 100));
    expect(button, isNot(tintPaint));
    expect(tester.getRect(button).width, frame.width);
    expect(activations, 0);
    await touch.up();
    await tester.pumpAndSettle();
    expect(activations, 1);
  });

  testWidgets('the last move decides whether a retained press activates', (
    tester,
  ) async {
    const target = ValueKey('press target');
    var presses = 0;
    void activate() => presses++;
    for (final control in [
      HeroPressableFeedback(onPressed: activate, child: const Text('Open')),
      HeroCheckbox(value: false, onChanged: (_) => activate()),
    ]) {
      await tester.pumpWidget(
        _host(SizedBox(key: target, width: 200, height: 64, child: control)),
      );
      final frame = tester.getRect(find.byKey(target));
      final inside = frame.centerRight + const Offset(19, 0);
      final outside = frame.centerRight + const Offset(21, 0);
      for (final (index, (move, up, activates)) in [
        (inside, outside, true),
        (outside, inside, false),
        (null, outside, true),
        (frame.centerLeft - const Offset(20, 0), frame.center, false),
        (frame.centerLeft - const Offset(19, 0), frame.center, true),
        (frame.topCenter - const Offset(0, 20), frame.center, false),
        (frame.topCenter - const Offset(0, 19), frame.center, true),
      ].indexed) {
        presses = 0;
        final pointer = TestPointer(index + 1);
        await tester.sendEventToBinding(pointer.down(frame.center));
        if (move != null) {
          await tester.sendEventToBinding(pointer.move(move));
        }
        await tester.pumpAndSettle();
        // The engine reports a synthetic move when the up position changes.
        await tester.sendEventToBinding(
          pointer.move(up).copyWith(synthesized: true),
        );
        await tester.sendEventToBinding(pointer.up());
        await tester.pumpAndSettle();
        expect(
          presses,
          activates ? 1 : 0,
          reason: '${control.runtimeType}, last real move at $move',
        );
      }
    }
  });

  for (final (effect, label, foreground) in [
    (HeroFeedback.ripple, 'background ripple', false),
    (HeroFeedback.ripple, 'foreground ripple in nested scroll views', true),
    (
      HeroFeedback.highlight,
      'foreground highlight in nested scroll views',
      true,
    ),
  ]) {
    testWidgets(
      'Press feedback starts on touch and fades during scrolling ($label)',
      (tester) async {
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        var presses = 0;
        final button = HeroPressableFeedback(
          feedback: effect,
          foregroundFeedback: foreground,
          pressColor: const Color(0x1aff6020),
          onPressed: () => presses++,
          style: const ButtonStyle(
            padding: WidgetStatePropertyAll(EdgeInsets.zero),
          ),
          child: const SizedBox(height: 200),
        );
        await tester.pumpWidget(
          _host(
            ListView(
              controller: scroll,
              children: [
                if (foreground)
                  SizedBox(
                    height: 200,
                    child: SingleChildScrollView(child: button),
                  )
                else
                  button,
                const SizedBox(height: 800),
              ],
            ),
          ),
        );
        final target = find.byType(HeroPressableFeedback);
        final surface = find.byType(TextButton);
        final restingWidth = tester.getRect(surface).width;
        final paintsFeedback = paints
          ..something(
            (call, args) => effect == HeroFeedback.ripple
                ? call == #drawCircle &&
                      args.any((arg) => arg is Paint && arg.shader != null)
                : call == #drawRect &&
                      args.any(
                        (arg) =>
                            arg is Paint &&
                            arg.color.withAlpha(255) ==
                                const Color(0xffff6020) &&
                            arg.color.a > 0,
                      ),
          );
        final touch = await tester.startGesture(tester.getCenter(target));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(target, paintsFeedback);
        expect(tester.getRect(surface).width, lessThan(restingWidth));
        expect(presses, 0);

        await touch.moveBy(const Offset(0, -40));
        await touch.moveBy(const Offset(0, -40));
        await tester.pump();
        expect(scroll.offset, greaterThan(0));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(seconds: 2));
        expect(target, isNot(paintsFeedback));
        expect(tester.getRect(surface).width, restingWidth);
        await touch.up();
        expect(presses, 0);

        await tester.pumpAndSettle();
        await tester.tapAt(tester.getBottomLeft(target) + const Offset(80, -6));
        expect(presses, 1);
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('A button inside a ripple card owns its pointer', (tester) async {
    const cardKey = Key('ripple card');
    var cardPresses = 0;
    var buttonPresses = 0;
    await tester.pumpWidget(
      _host(
        HeroPressableFeedback(
          key: cardKey,
          feedback: HeroFeedback.ripple,
          onPressed: () => cardPresses++,
          child: SizedBox(
            width: 220,
            height: 100,
            child: Center(
              child: HeroButton(
                feedback: HeroFeedback.scale,
                onPressed: () => buttonPresses++,
                child: const Text('Notify'),
              ),
            ),
          ),
        ),
      ),
    );
    final card = find.byKey(cardKey);
    final surface = find.descendant(
      of: card,
      matching: find.byType(TextButton),
    );
    final cardWidth = tester.getRect(surface.first).width;
    final buttonWidth = tester.getRect(surface.last).width;
    final paintsRipple = paints
      ..something(
        (call, args) =>
            call == #drawCircle &&
            args.any((arg) => arg is Paint && arg.shader != null),
      );
    final buttonTouch = await tester.startGesture(
      tester.getCenter(find.text('Notify')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(card, isNot(paintsRipple));
    expect(tester.getRect(surface.first).width, cardWidth);
    expect(tester.getRect(surface.last).width, lessThan(buttonWidth));
    await buttonTouch.up();
    expect(buttonPresses, 1);
    expect(cardPresses, 0);
    await tester.pumpAndSettle();

    final cardTouch = await tester.startGesture(
      tester.getCenter(card) + const Offset(-85, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(card, paintsRipple);
    await cardTouch.cancel();
    await tester.pumpAndSettle();
    expect(card, isNot(paintsRipple));
    expect(cardPresses, 0);
  });

  testWidgets('foreground ripples retain two slots under successive taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        HeroPressableFeedback(
          onPressed: () => taps++,
          feedback: HeroFeedback.ripple,
          foregroundFeedback: true,
          style: const ButtonStyle(
            padding: WidgetStatePropertyAll(EdgeInsets.zero),
          ),
          child: const ColoredBox(
            color: Colors.black,
            child: SizedBox(width: 220, height: 100),
          ),
        ),
      ),
    );
    final button = find.byType(HeroPressableFeedback);
    final center = tester.getCenter(button);
    PaintPattern gradients(int count) {
      final pattern = paints;
      for (var index = 0; index < count; index++) {
        pattern.something(
          (call, args) =>
              call == #drawCircle &&
              args.any((arg) => arg is Paint && arg.shader != null),
        );
      }
      return pattern;
    }

    for (final horizontal in [-70.0, 0.0, 70.0]) {
      final press = await tester.startGesture(center + Offset(horizontal, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 65));
      await press.up();
      await tester.pump(const Duration(milliseconds: 30));
      if (horizontal == -70) {
        expect(button, gradients(1));
        expect(button, isNot(gradients(2)));
      }
    }

    expect(taps, 3);
    expect(button, gradients(2));
    expect(button, isNot(gradients(3)));
    await tester.pumpAndSettle();
    expect(button, isNot(gradients(1)));

    // Both downs happen before the first ripple has advanced off zero.
    final left = center - const Offset(70, 0);
    final right = center + const Offset(70, 0);
    final first = await tester.startGesture(left);
    final second = await tester.startGesture(right);
    await tester.pumpAndSettle();
    expect(button, gradients(2));

    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(button, gradients(1));
    expect(button, isNot(gradients(2)));

    // The next press reuses the remaining ripple's slot.
    await tester.tapAt(center);
    await tester.pumpAndSettle();
    expect(button, isNot(gradients(1)));
  });

  testWidgets('either participating touch can release the active ripple', (
    tester,
  ) async {
    const rippleDuration = Duration(milliseconds: 220);
    await tester.pumpWidget(
      _host(
        HeroPressableFeedback(
          onPressed: () {},
          feedback: HeroFeedback.ripple,
          foregroundFeedback: true,
          rippleAnimation: const HeroPressRippleAnimation(
            baseDuration: rippleDuration,
            minimumDuration: Duration.zero,
            adjustDurationToSize: false,
          ),
          child: const SizedBox(
            width: 220,
            height: 96,
            child: Center(
              child: HeroIgnoreRipple(child: SizedBox(width: 42, height: 42)),
            ),
          ),
        ),
      ),
    );
    final control = find.byType(HeroPressableFeedback);
    final center = tester.getCenter(control);
    final ripple = paints
      ..something((call, arguments) {
        return call == #drawCircle &&
            arguments.whereType<Paint>().any((paint) => paint.shader != null);
      });

    final first = await tester.startGesture(center - const Offset(70, 0));
    await tester.pump();
    await tester.pump(rippleDuration);
    expect(control, ripple);

    final ignored = await tester.startGesture(center);
    await ignored.up();
    await tester.pump();
    await tester.pump(rippleDuration);
    expect(control, ripple);

    final second = await tester.startGesture(center + const Offset(70, 0));
    await tester.pump();
    await tester.pump(rippleDuration);
    expect(control, ripple);

    await first.up();
    await tester.pump();
    await tester.pump(rippleDuration);
    expect(control, isNot(ripple));

    await second.up();
    await tester.pumpAndSettle();
    expect(control, isNot(ripple));
  });

  for (final (label, olderFirst, leave, cancel) in [
    ('older touch lifts first', true, false, false),
    ('newer touch lifts first', false, false, false),
    ('remaining touch leaves the control', true, true, false),
    ('remaining touch is cancelled', true, false, true),
  ]) {
    testWidgets('two touches share one press ($label)', (tester) async {
      const tint = Color(0xff6e2f64);
      final calls = <String>[];
      await tester.pumpWidget(
        _host(
          HeroPressableFeedback(
            pressColor: tint,
            onPressIn: () => calls.add('in'),
            onPressOut: () => calls.add('out'),
            onPressed: () => calls.add('tap'),
            child: const SizedBox(width: 120, height: 48, key: Key('surface')),
          ),
        ),
      );
      final marker = find.byKey(const Key('surface'));
      final button = find.byType(HeroPressableFeedback);
      final highlight = paints
        ..something((call, arguments) {
          return (call == #drawRect || call == #drawRRect) &&
              arguments.whereType<Paint>().any(
                (paint) =>
                    paint.color.withAlpha(255) == tint && paint.color.a > .99,
              );
        });
      final center = tester.getCenter(marker);
      final first = await tester.startGesture(center - const Offset(30, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final pressedWidth = tester.getRect(marker).width;
      expect(pressedWidth, lessThan(120));
      expect(button, highlight);

      final second = await tester.startGesture(center + const Offset(30, 0));
      final lifting = olderFirst ? first : second;
      final remaining = olderFirst ? second : first;
      await lifting.up();
      await tester.pumpAndSettle();
      expect(calls, ['in']);
      expect(tester.getRect(marker).width, pressedWidth);
      expect(button, highlight);

      if (leave) await remaining.moveBy(const Offset(160, 0));
      if (cancel) {
        await remaining.cancel();
      } else {
        await remaining.up();
      }
      await tester.pumpAndSettle();
      expect(calls, ['in', 'out', if (!leave && !cancel) 'tap']);
      expect(tester.getRect(marker).width, 120);
      expect(button, isNot(highlight));
    });
  }

  testWidgets('a long-pressed group does not activate on its last lift', (
    tester,
  ) async {
    final calls = <String>[];
    await tester.pumpWidget(
      _host(
        HeroPressableFeedback(
          onLongPress: () => calls.add('hold'),
          onPressed: () => calls.add('tap'),
          child: const SizedBox(width: 120, height: 48),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(HeroPressableFeedback));
    final first = await tester.startGesture(center - const Offset(30, 0));
    final second = await tester.startGesture(center + const Offset(30, 0));
    await tester.pump(const Duration(milliseconds: 550));
    expect(calls, ['hold']);

    await first.up();
    final third = await tester.startGesture(center);
    await third.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(calls, ['hold']);
  });

  for (final (label, allowTap, move) in [
    ('long-only control', false, false),
    ('control with a tap action', true, false),
    ('remaining finger moves beyond the long press tolerance', true, true),
  ]) {
    testWidgets('long press after the first lift ($label)', (tester) async {
      final calls = <String>[];
      await tester.pumpWidget(
        _host(
          HeroPressableFeedback(
            onPressed: allowTap ? () => calls.add('tap') : null,
            onLongPress: () => calls.add('hold'),
            child: const SizedBox(width: 120, height: 48),
          ),
        ),
      );
      final center = tester.getCenter(find.byType(HeroPressableFeedback));
      final first = await tester.startGesture(center - const Offset(25, 0));
      await tester.pump(const Duration(milliseconds: 100));
      final second = await tester.startGesture(
        center + Offset(move ? -21 : 25, 0),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await first.up();
      if (move) await second.moveBy(const Offset(7, 0));
      await tester.pump(const Duration(milliseconds: 299));
      expect(calls, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(calls, [if (!move) 'hold']);

      await second.up();
      await tester.pumpAndSettle();
      expect(calls, [move ? 'tap' : 'hold']);
    });
  }

  testWidgets('ripple interpolates its radius and opacity through release', (
    tester,
  ) async {
    const boundaryKey = ValueKey('ripple paint');
    const animation = HeroPressRippleAnimation(
      baseDuration: Duration(milliseconds: 400),
      minimumDuration: Duration.zero,
      adjustDurationToSize: false,
      scale: (start: 0, peak: .3, end: .7),
      opacity: (start: 0, peak: .5, end: 0),
    );
    await tester.pumpWidget(
      _host(
        RepaintBoundary(
          key: boundaryKey,
          child: HeroPressableFeedback(
            onPressed: () {},
            feedback: HeroFeedback.ripple,
            scaleAnimation: const HeroPressScaleAnimation(enabled: false),
            foregroundFeedback: true,
            pressColor: Colors.white,
            rippleAnimation: animation,
            style: const ButtonStyle(
              padding: WidgetStatePropertyAll(EdgeInsets.zero),
            ),
            child: const ColoredBox(
              color: Colors.black,
              child: SizedBox(width: 300, height: 80),
            ),
          ),
        ),
      ),
    );

    final button = find.byType(HeroPressableFeedback);
    final boundary = find.byKey(boundaryKey);
    Future<void> expectRipple(double scale, int channel) async {
      final radius = math.sqrt(300 * 300 + 80 * 80) * 1.25 * math.sqrt2 * .7;
      expect(
        button,
        paints..something((call, args) {
          return call == #drawCircle &&
              args.any(
                (value) =>
                    value is double && (value - radius * scale).abs() < .01,
              );
        }),
      );
      final result = await tester.runAsync(() async {
        final image = await tester
            .renderObject<RenderRepaintBoundary>(boundary)
            .toImage();
        try {
          final data = (await image.toByteData())!;
          return data.getUint8((40 * image.width + 150) * 4);
        } finally {
          image.dispose();
        }
      });
      expect(result, closeTo(channel, 2));
    }

    final press = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await expectRipple(.15, 64);
    await tester.pump(const Duration(milliseconds: 200));
    await expectRipple(.3, 128);
    await press.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await expectRipple(.5, 64);
    await tester.pumpAndSettle();
    expect(button, isNot(paints..circle()));
  });

  testWidgets('an active ripple uses the latest measured control size', (
    tester,
  ) async {
    var width = 100.0;
    late StateSetter setControlState;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) {
            setControlState = setState;
            return HeroPressableFeedback(
              onPressed: () {},
              feedback: HeroFeedback.ripple,
              scaleAnimation: const HeroPressScaleAnimation(enabled: false),
              rippleAnimation: const HeroPressRippleAnimation(
                minimumDuration: Duration.zero,
              ),
              style: const ButtonStyle(
                padding: WidgetStatePropertyAll(EdgeInsets.zero),
              ),
              child: SizedBox(width: width, height: 60),
            );
          },
        ),
      ),
    );

    final button = find.byType(HeroPressableFeedback);
    final press = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    setControlState(() => width = 460);
    await tester.pump();
    final radius = math.sqrt(460 * 460 + 60 * 60) * 1.25 * math.sqrt2 * .7;
    final paintsResizedRipple = paints
      ..something((call, args) {
        return call == #drawCircle &&
            args.any(
              (value) => value is double && (value - radius).abs() < .01,
            );
      });
    expect(button, paintsResizedRipple);

    // The original diagonal yields a 259 ms duration. On release the new
    // diagonal yields 1031 ms, so the ripple should still be visible at 600 ms.
    await press.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(button, paintsResizedRipple);
    await tester.pumpAndSettle();
    expect(button, isNot(paintsResizedRipple));
  });

  testWidgets('highlight follows the native 200 ms opacity curve', (
    tester,
  ) async {
    const tint = Color(0xff6e2f64);
    await tester.pumpWidget(
      _host(
        HeroPressableFeedback(
          onPressed: () {},
          pressColor: tint,
          child: const SizedBox(width: 120, height: 36),
        ),
      ),
    );
    final button = find.byType(HeroPressableFeedback);
    PaintPattern opacity(double expected) =>
        paints..something((call, arguments) {
          if (call != #drawRect && call != #drawRRect) return false;
          return arguments.whereType<Paint>().any(
            (paint) =>
                paint.color.withAlpha(255) == tint &&
                (paint.color.a - expected).abs() < .005,
          );
        });

    final press = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(button, opacity(.125));
    await tester.pump(const Duration(milliseconds: 150));
    expect(button, opacity(1));
    await press.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(button, opacity(.875));
    await tester.pumpAndSettle();
    expect(button, isNot(opacity(.125)));
  });

  testWidgets('configured Button highlight keeps its own timing and opacity', (
    tester,
  ) async {
    const tint = Color(0xff12786d);
    const settings = HeroPressHighlightAnimation(
      color: tint,
      opacity: .4,
      duration: Duration(milliseconds: 400),
      curve: Curves.linear,
    );
    final highlight = ValueNotifier(settings);
    addTearDown(highlight.dispose);
    await tester.pumpWidget(
      _host(
        ValueListenableBuilder(
          valueListenable: highlight,
          builder: (_, animation, child) => HeroButton(
            highlightAnimation: animation,
            onPressed: () {},
            child: child!,
          ),
          child: const Text('Highlight'),
        ),
      ),
    );
    final button = find.byType(HeroButton);
    PaintPattern ink({double? alpha}) => paints
      ..something((call, arguments) {
        if (call != #drawRect && call != #drawRRect) return false;
        return arguments.whereType<Paint>().any(
          (paint) =>
              paint.color.withAlpha(255) == tint &&
              (alpha == null || (paint.color.a - alpha).abs() < .005),
        );
      });

    expect(button, isNot(ink()));
    final pointer = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(button, ink(alpha: .1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(button, ink(alpha: .4));
    await pointer.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(button, ink(alpha: .2));
    await tester.pumpAndSettle();
    expect(button, isNot(ink()));

    final label = find.text('Highlight');
    final restingWidth = tester.getRect(label).width;
    final second = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final pressedWidth = tester.getRect(label).width;
    expect(pressedWidth, lessThan(restingWidth));
    highlight.value = const HeroPressHighlightAnimation(enabled: false);
    await tester.pumpAndSettle();
    expect(button, isNot(ink()));
    expect(tester.getRect(label).width, pressedWidth);
    await second.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(label).width, restingWidth);
  });

  for (final (label, foreground, customBackground) in [
    ('material', false, false),
    ('custom background', false, true),
    ('foreground', true, true),
  ]) {
    testWidgets('highlight returns to its resting opacity ($label)', (
      tester,
    ) async {
      const tint = Color(0xffad2954);
      await tester.pumpWidget(
        _host(
          HeroPressableFeedback(
            onPressed: () {},
            background: customBackground
                ? const ColoredBox(color: Colors.white)
                : null,
            foregroundFeedback: foreground,
            highlightAnimation: const HeroPressHighlightAnimation(
              color: tint,
              restingOpacity: .6,
              opacity: .2,
              curve: Curves.linear,
            ),
            child: const SizedBox(width: 120, height: 48),
          ),
        ),
      );
      final control = find.byType(HeroPressableFeedback);
      PaintPattern shade(double alpha) => paints
        ..something((call, arguments) {
          if (call != #drawRect && call != #drawRRect) return false;
          return arguments.whereType<Paint>().any(
            (paint) =>
                paint.color.withAlpha(255) == tint &&
                (paint.color.a - alpha).abs() < .005,
          );
        });

      expect(control, shade(.6));
      final pointer = await tester.startGesture(tester.getCenter(control));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(control, shade(.4));
      expect(control, isNot(shade(.6)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(control, shade(.2));

      await pointer.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(control, shade(.4));
      await tester.pumpAndSettle();
      expect(control, shade(.6));
    });
  }

  testWidgets('a fresh quick tap keeps its highlight on the original curve', (
    tester,
  ) async {
    const tint = Color(0xff6e2f64);
    var activations = 0;
    await tester.pumpWidget(
      _host(
        HeroPressableFeedback(
          pressColor: tint,
          onPressed: () => activations++,
          child: const SizedBox(width: 120, height: 36),
        ),
      ),
    );
    final button = find.byType(HeroPressableFeedback);
    final center = tester.getCenter(button);
    final first = await tester.startGesture(center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 45));
    await first.up();
    await tester.pump(const Duration(milliseconds: 55));
    final second = await tester.startGesture(center);
    await tester.pump(const Duration(milliseconds: 105));
    expect(
      button,
      paints..something((call, arguments) {
        return (call == #drawRect || call == #drawRRect) &&
            arguments.whereType<Paint>().any(
              (paint) =>
                  paint.color.withAlpha(255) == tint && paint.color.a > .999,
            );
      }),
    );
    expect(activations, 1);
    await second.up();
    await tester.pumpAndSettle();
    expect(activations, 2);
  });

  testWidgets('a running highlight uses the current button tint', (
    tester,
  ) async {
    const first = Color(0xff6e2f64);
    const second = Color(0xff148fbd);
    final tint = ValueNotifier(first);
    addTearDown(tint.dispose);
    await tester.pumpWidget(
      _host(
        ValueListenableBuilder(
          valueListenable: tint,
          builder: (context, color, child) =>
              HeroButton(pressColor: color, onPressed: () {}, child: child!),
          child: const SizedBox(width: 120, height: 36),
        ),
      ),
    );
    final button = find.byType(HeroButton);
    PaintPattern ink(Color color, double alpha) =>
        paints..something((call, arguments) {
          return (call == #drawRect || call == #drawRRect) &&
              arguments.whereType<Paint>().any(
                (paint) =>
                    paint.color.withAlpha(255) == color &&
                    (paint.color.a - alpha).abs() < .005,
              );
        });

    final touch = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(button, ink(first, .5));
    tint.value = second;
    await tester.pump();
    expect(button, ink(second, .5));
    expect(button, isNot(ink(first, .5)));

    await touch.up();
    await tester.pumpAndSettle();
  });
}
