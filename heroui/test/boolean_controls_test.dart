import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/checkbox.dart';
import 'package:heroui/src/control_field.dart';
import 'package:heroui/src/spring_curve.dart';
import 'package:heroui/src/switch.dart';
import 'package:heroui/src/theme.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

Finder _switchTrack() => find
    .descendant(
      of: find.byType(HeroSwitchIndicator),
      matching: find.byType(ClipRRect),
    )
    .first;

void main() {
  testWidgets('checkbox indicator properties follow their individual timings', (
    tester,
  ) async {
    Future<void> show(bool value, {bool animate = true}) => tester.pumpWidget(
      _host(
        HeroCheckboxIndicator(
          value: value,
          style: HeroCheckboxStyle(
            indicatorAnimation: HeroCheckboxIndicatorAnimation(
              enabled: animate,
              opacity: const HeroCheckboxIndicatorMotion(
                .1,
                .9,
                duration: Duration(milliseconds: 400),
                curve: Curves.linear,
              ),
              translateX: const HeroCheckboxIndicatorMotion(
                -10,
                6,
                duration: Duration(milliseconds: 200),
                curve: Curves.linear,
              ),
              scale: const HeroCheckboxIndicatorMotion(.5, 1),
              borderRadius: const HeroCheckboxIndicatorMotion(
                8,
                0,
                duration: Duration(milliseconds: 200),
                curve: Curves.linear,
              ),
            ),
          ),
        ),
      ),
    );
    final indicator = find.byType(HeroCheckboxIndicatorTransition);
    Finder part(Type type) =>
        find.descendant(of: indicator, matching: find.byType(type));
    double opacity() => tester.widget<Opacity>(part(Opacity)).opacity;
    double offset() =>
        tester.widget<Transform>(part(Transform).first).transform.entry(0, 3);
    double scale() =>
        tester.widget<Transform>(part(Transform).last).transform.entry(0, 0);
    double radius() {
      final decoration = tester.widget<DecoratedBox>(part(DecoratedBox));
      final corners = (decoration.decoration as BoxDecoration).borderRadius!;
      return corners.resolve(TextDirection.ltr).topLeft.x;
    }

    await show(false);
    expect(opacity(), .1);
    expect(offset(), -10);
    expect(scale(), .5);
    expect(radius(), 8);

    await show(true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(), closeTo(.3, .001));
    expect(offset(), -2);
    expect(scale(), 1);
    expect(radius(), 4);

    final mark = part(HeroCheckboxMark);
    final originalMark = tester.element(mark);
    await show(true, animate: false);
    expect(opacity(), .9);
    expect(offset(), 6);
    expect(radius(), 0);
    expect(tester.element(mark), same(originalMark));
    expect(tester.widget<HeroCheckboxMark>(mark).animate, isFalse);
    expect(tester.getSize(mark), const Size.square(16));

    await show(false, animate: false);
    expect(opacity(), .1);
    expect(offset(), -10);
    expect(scale(), .5);
    expect(radius(), 8);

    await show(true);
    await tester.pumpAndSettle();
    await show(false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(), closeTo(.7, .001));
    expect(offset(), -2);
    expect(scale(), .5);
    expect(radius(), 4);
  });

  testWidgets('reduced motion uses the filled checkbox mark', (tester) async {
    final custom = GlobalKey();
    await tester.pumpWidget(
      _host(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const HeroCheckboxIndicator(value: true),
              RepaintBoundary(
                key: custom,
                child: const ColoredBox(
                  color: Colors.white,
                  child: HeroCheckboxMark(
                    value: true,
                    color: Colors.black,
                    size: 32,
                    strokeWidth: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final defaultMark = find.descendant(
      of: find.byType(HeroCheckboxIndicator),
      matching: find.byType(HeroCheckboxMark),
    );
    expect(tester.getSize(defaultMark), const Size.square(16));
    expect(tester.getSize(find.byKey(custom)), const Size.square(32));
    final endOfMark = await tester.runAsync(() => _pixel(custom, 27, 8));
    expect(endOfMark!.r, lessThan(.3));
  });

  testWidgets('a checkbox keeps erasing its stroke during the reselect delay', (
    tester,
  ) async {
    final mark = GlobalKey();
    Future<void> showMark(bool selected) => tester.pumpWidget(
      _host(
        RepaintBoundary(
          key: mark,
          child: ColoredBox(
            color: Colors.white,
            child: HeroCheckboxMark(
              value: selected,
              color: Colors.black,
              exitDuration: const Duration(milliseconds: 200),
            ),
          ),
        ),
      ),
    );
    Future<double> tipRed() async =>
        (await tester.runAsync(() => _pixel(mark, 12, 8)))!.r;

    await showMark(true);
    expect(await tipRed(), lessThan(.33));
    await showMark(false);
    await tester.pump(const Duration(milliseconds: 40));
    await showMark(true);
    expect(await tipRed(), lessThan(.33));

    // A new check waits 100 ms while the previous exit keeps moving.
    await tester.pump(const Duration(milliseconds: 80));
    expect(await tipRed(), greaterThan(.95));

    await tester.pumpAndSettle();
    expect(await tipRed(), lessThan(.33));

    await showMark(false);
    await tester.pumpAndSettle();
    await showMark(true);
    await tester.pump(const Duration(milliseconds: 45));
    await showMark(false);
    await tester.pumpAndSettle();
    expect(await tipRed(), greaterThan(.95));
  });

  testWidgets(
    'disabled switch colors composite like native on each platform',
    (tester) async {
      final key = GlobalKey();
      const background = Color(0xfff2f2f2);
      const track = Color(0xff0485f7);
      const thumb = Color(0xfffcfcfc);
      await tester.pumpWidget(
        _host(
          RepaintBoundary(
            key: key,
            child: const ColoredBox(
              color: background,
              child: HeroSwitchIndicator(
                value: true,
                enabled: false,
                style: HeroSwitchStyle(trackOn: track, thumbOn: thumb),
              ),
            ),
          ),
        ),
      );
      final trackOverBackground = Color.alphaBlend(
        track.withValues(alpha: .5),
        background,
      );
      final thumbBackground =
          Theme.of(tester.element(find.byType(HeroSwitchIndicator))).platform ==
              TargetPlatform.android
          ? trackOverBackground
          : background;
      final thumbOverBackground = Color.alphaBlend(
        thumb.withValues(alpha: .5),
        thumbBackground,
      );
      final colors = await tester.runAsync(
        () async => [await _pixel(key, 10, 12), await _pixel(key, 32, 12)],
      );
      for (final (actual, expected) in [
        (colors![0], trackOverBackground),
        (colors[1], thumbOverBackground),
      ]) {
        expect(actual.r, closeTo(expected.r, 2 / 255));
        expect(actual.g, closeTo(expected.g, 2 / 255));
        expect(actual.b, closeTo(expected.b, 2 / 255));
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('quick choice taps keep their indicator press animation', (
    tester,
  ) async {
    final changes = <bool>[];
    for (final (control, indicator) in [
      (
        HeroCheckbox(value: true, onChanged: changes.add),
        find.byType(HeroCheckboxIndicator),
      ),
      (HeroSwitch(value: true, onChanged: changes.add), _switchTrack()),
      (
        HeroControlField(
          label: 'Notifications',
          value: true,
          onChanged: changes.add,
        ),
        _switchTrack(),
      ),
    ]) {
      await tester.pumpWidget(
        _host(
          SizedBox(
            height: 200,
            child: ListView(
              key: ValueKey(control.runtimeType),
              children: [control, const SizedBox(height: 300)],
            ),
          ),
        ),
      );
      final width = tester.getRect(indicator).width;
      final pointer = await tester.startGesture(
        tester.getCenter(find.byWidget(control)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final widthAtRelease = tester.getRect(indicator).width;
      expect(widthAtRelease, lessThan(width));
      await pointer.up();
      expect(changes, [false]);
      changes.clear();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getRect(indicator).width, lessThan(widthAtRelease));
      await tester.pumpAndSettle();
      expect(tester.getRect(indicator).width, width);
      await tester.drag(find.byWidget(control), const Offset(0, -70));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
        greaterThan(0),
      );
    }
  });

  testWidgets('choice drags retain the press and can leave and re-enter', (
    tester,
  ) async {
    final changes = <bool>[];
    for (final (control, indicator) in [
      (
        HeroCheckbox(value: false, onChanged: changes.add, compact: true),
        find.byType(HeroCheckboxIndicator),
      ),
      (HeroSwitch(value: false, onChanged: changes.add), _switchTrack()),
      (
        HeroControlField(
          label: 'Notifications',
          value: false,
          onChanged: changes.add,
        ),
        _switchTrack(),
      ),
    ]) {
      await tester.pumpWidget(
        _host(
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: control,
            ),
          ),
        ),
      );
      final bounds = tester.getRect(find.byWidget(control));
      final indicatorWidth = tester.getRect(indicator).width;
      final start = bounds.centerLeft + const Offset(3, 0);
      final retained = bounds.centerRight + const Offset(12, 0);
      final outside = bounds.centerRight + const Offset(27, 0);
      Future<void> settlePress() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 180));
      }

      final pointer = await tester.startGesture(start);
      await settlePress();
      await pointer.moveTo(retained);
      await settlePress();
      expect(tester.getRect(indicator).width, lessThan(indicatorWidth));
      expect(changes, isEmpty);
      await pointer.moveTo(outside);
      await settlePress();
      expect(tester.getRect(indicator).width, indicatorWidth);
      await pointer.moveTo(retained);
      await settlePress();
      expect(tester.getRect(indicator).width, lessThan(indicatorWidth));
      await pointer.up();
      await tester.pumpAndSettle();
      expect(changes, [true]);
      expect(tester.getRect(indicator).width, indicatorWidth);
      changes.clear();

      final canceled = await tester.startGesture(start);
      await canceled.moveTo(outside);
      await canceled.up();
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
    }
  });

  testWidgets('checkbox reentry keeps the first press-out deadline', (
    tester,
  ) async {
    const markKey = ValueKey('indicator');
    final events = <String>[];
    Widget checkbox({bool animatePress = false}) => _host(
      HeroCheckbox(
        value: true,
        onChanged: (value) => events.add('selected $value'),
        onPressIn: () => events.add('in'),
        onPressOut: () => events.add('out'),
        animatePress: animatePress,
        indicator: const SizedBox.square(key: markKey, dimension: 32),
      ),
    );

    await tester.pumpWidget(checkbox());
    final mark = find.byKey(markKey);
    final control = find.byType(HeroCheckbox);
    final center = tester.getCenter(control);
    final outside = tester.getRect(control).centerRight + const Offset(26, 0);
    final pointer = await tester.startGesture(center);
    expect(events, ['in']);
    await tester.pump(const Duration(milliseconds: 38));
    await pointer.moveTo(outside);
    await tester.pump(const Duration(milliseconds: 47));
    await pointer.moveTo(center);
    expect(events, ['in', 'in']);
    await tester.pump(const Duration(milliseconds: 44));
    expect(events, ['in', 'in']);
    await tester.pump(const Duration(milliseconds: 1));
    expect(events, ['in', 'in', 'out']);
    expect(tester.getRect(mark).width, 32);
    await tester.pump(const Duration(milliseconds: 260));
    await pointer.up();
    expect(events, ['in', 'in', 'out', 'out', 'selected false']);

    events.clear();
    await tester.pumpWidget(checkbox(animatePress: true));
    final next = await tester.startGesture(center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getRect(mark).width, lessThan(32));
    await next.cancel();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 35));
    expect(tester.getRect(mark).width, lessThan(32));
    await tester.pumpWidget(checkbox());
    expect(tester.getRect(mark).width, 32);
    expect(events, ['in', 'out']);
  });

  testWidgets(
    'boolean semantic focus reaches attached nodes only when enabled',
    (tester) async {
      final checkbox = FocusNode(), toggle = FocusNode();
      addTearDown(checkbox.dispose);
      addTearDown(toggle.dispose);
      await tester.pumpWidget(
        _host(
          Column(
            children: [
              HeroCheckbox(
                value: false,
                semanticLabel: 'Approval',
                focusNode: checkbox,
                onChanged: (_) {},
              ),
              HeroSwitch(
                value: true,
                semanticLabel: 'Updates',
                focusNode: toggle,
                onChanged: (_) {},
              ),
              const HeroCheckbox(
                value: false,
                onChanged: null,
                semanticLabel: 'Unavailable',
              ),
            ],
          ),
        ),
      );
      for (final (label, focus) in [
        ('Approval', checkbox),
        ('Updates', toggle),
      ]) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(
          node.getSemanticsData().hasAction(ui.SemanticsAction.focus),
          isTrue,
        );
        node.owner!.performAction(node.id, ui.SemanticsAction.focus);
        await tester.pump();
        expect(focus.hasPrimaryFocus, isTrue);
      }
      final disabled = tester.getSemantics(
        find.bySemanticsLabel('Unavailable'),
      );
      expect(
        disabled.getSemanticsData().hasAction(ui.SemanticsAction.focus),
        isFalse,
      );
    },
  );

  testWidgets('checkbox requests the opposite value without owning state', (
    tester,
  ) async {
    final changes = <bool>[];
    const label = 'Accept terms';
    final control = find.bySemanticsLabel(label);

    Future<void> show(bool value) => tester.pumpWidget(
      _host(
        HeroCheckbox(
          value: value,
          onChanged: changes.add,
          semanticLabel: label,
        ),
      ),
    );

    await show(false);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    expect(
      tester.getSemantics(control),
      matchesSemantics(
        label: label,
        hasCheckedState: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
        textDirection: TextDirection.ltr,
      ),
    );

    await show(true);
    expect(
      tester.getSemantics(control),
      matchesSemantics(
        label: label,
        hasCheckedState: true,
        isChecked: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
        textDirection: TextDirection.ltr,
      ),
    );
    await tester.tap(control);
    expect(changes, [true, false]);
  });

  testWidgets('switch toggles by keyboard and parent owns the value', (
    tester,
  ) async {
    final changes = <bool>[];
    var value = false;
    const label = 'Sync drafts';
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => HeroSwitch(
            value: value,
            semanticLabel: label,
            onChanged: (next) {
              changes.add(next);
              setState(() => value = next);
            },
          ),
        ),
      ),
    );
    final control = find.bySemanticsLabel(label);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    expect(
      tester.getSemantics(control),
      matchesSemantics(
        label: label,
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
        isFocused: true,
        textDirection: TextDirection.ltr,
      ),
    );
    await tester.tap(control);
    expect(changes, [true, false]);
  });

  testWidgets(
    'custom checkbox press state clears on cancellation and disable',
    (tester) async {
      final changes = <bool>[];
      const key = ValueKey('custom-checkbox');
      Future<void> show({required bool enabled}) => tester.pumpWidget(
        _host(
          HeroCheckbox(
            key: key,
            value: true,
            onChanged: enabled ? changes.add : null,
            pressedScale: 1,
            indicatorBuilder: (_, pressed) =>
                Text(pressed ? 'Pressed' : 'Resting'),
          ),
        ),
      );

      await show(enabled: true);
      final control = find.byKey(key);
      var pointer = await tester.startGesture(tester.getCenter(control));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Pressed'), findsOneWidget);
      await pointer.cancel();
      await tester.pump();
      expect(find.text('Resting'), findsOneWidget);
      expect(changes, isEmpty);

      pointer = await tester.startGesture(tester.getCenter(control));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Pressed'), findsOneWidget);
      await show(enabled: false);
      expect(find.text('Resting'), findsOneWidget);
      await pointer.up();
      expect(changes, isEmpty);

      await show(enabled: true);
      pointer = await tester.startGesture(tester.getCenter(control));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Pressed'), findsOneWidget);
      await tester.pumpWidget(_host(const SizedBox()));
      await pointer.up();
      expect(changes, isEmpty);
    },
  );

  testWidgets('switch thumb follows the native damping limit', (tester) async {
    const thumb = ValueKey('thumb');
    Future<void> show(bool selected) => tester.pumpWidget(
      _host(
        HeroSwitchIndicator(
          value: selected,
          style: const HeroSwitchStyle(
            size: Size(40, 24),
            thumbSize: Size.square(20),
          ),
          thumbContent: const SizedBox.square(key: thumb, dimension: 1),
        ),
      ),
    );

    await show(false);
    final start = tester.getCenter(find.byKey(thumb)).dx;
    await show(true);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getCenter(find.byKey(thumb)).dx - start, closeTo(12.38, .04));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byKey(thumb)).dx - start, 16);
  });

  testWidgets('the switch thumb caps delayed frames and retargets in place', (
    tester,
  ) async {
    const thumb = ValueKey('thumb');
    const style = HeroSwitchStyle();
    final movement = HeroNativeSpringSimulation(style.spring, 0, 1, 0);
    double thumbX() => tester.getCenter(find.byKey(thumb)).dx;
    Future<void> show(bool value) => tester.pumpWidget(
      _host(
        HeroSwitchIndicator(
          value: value,
          style: style,
          thumbContent: const SizedBox.square(key: thumb, dimension: 1),
        ),
      ),
    );

    await show(false);
    final start = thumbX();
    await show(true);
    await tester.pump(const Duration(milliseconds: 150));
    final moving = 16 * movement.x(.064);
    expect(thumbX(), closeTo(start + moving, .01));

    await show(false);
    expect(thumbX(), closeTo(start + moving, .01));
    await tester.pump(const Duration(milliseconds: 150));
    expect(thumbX(), closeTo(start + moving * (1 - movement.x(.064)), .01));
  });

  testWidgets('switch thumb springs in logical pixels as the track resizes', (
    tester,
  ) async {
    const thumb = ValueKey('resizing thumb');
    const style = HeroSwitchStyle(size: Size(80, 24));
    for (final direction in TextDirection.values) {
      Future<void> show(double width, bool value, {bool animate = true}) =>
          tester.pumpWidget(
            _host(
              MediaQuery(
                data: MediaQueryData(disableAnimations: !animate),
                child: Directionality(
                  key: ValueKey(direction),
                  textDirection: direction,
                  child: SizedBox(
                    width: width,
                    child: HeroSwitchIndicator(
                      value: value,
                      style: style,
                      thumbContent: const SizedBox.square(
                        key: thumb,
                        dimension: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
      double start() {
        final track = tester.getRect(find.byType(HeroSwitchIndicator));
        final center = tester.getCenter(find.byKey(thumb)).dx;
        return (direction == TextDirection.ltr
                ? center - track.left
                : track.right - center) -
            style.thumbSize.width / 2;
      }

      await show(48, false);
      expect(start(), 2);
      await show(48, true);
      await tester.pump(const Duration(milliseconds: 48));
      final beforeResize = start();
      expect(beforeResize, inExclusiveRange(2, 18));

      await show(64, true);
      expect(start(), closeTo(beforeResize, .01));
      await tester.pump(const Duration(milliseconds: 48));
      final beforeReverse = start();
      expect(beforeReverse, inExclusiveRange(beforeResize, 34));

      await show(56, false);
      expect(start(), closeTo(beforeReverse, .01));
      await tester.pump(const Duration(milliseconds: 48));
      final reverse = HeroNativeSpringSimulation(
        style.spring,
        beforeReverse,
        2,
        0,
      );
      expect(start(), closeTo(reverse.x(.048), .01));
      await show(56, true, animate: false);
      expect(start(), 26);
    }
  });

  testWidgets(
    'a switch places its thumb immediately on the first measured track',
    (tester) async {
      const thumb = ValueKey('first measured thumb');
      Future<void> show(double width, {required bool value}) =>
          tester.pumpWidget(
            _host(
              SizedBox(
                width: width,
                child: HeroSwitchIndicator(
                  value: value,
                  thumbContent: const SizedBox.square(key: thumb, dimension: 1),
                ),
              ),
            ),
          );
      final track = find.byType(HeroSwitchIndicator);
      double thumbCenter() =>
          tester.getCenter(find.byKey(thumb)).dx - tester.getTopLeft(track).dx;

      await show(0, value: true);
      expect(tester.getSize(track).width, 0);
      await show(48, value: true);
      expect(thumbCenter(), 32);

      await show(48, value: false);
      expect(thumbCenter(), 32);
      await tester.pump(const Duration(milliseconds: 60));
      expect(thumbCenter(), inExclusiveRange(16, 32));

      await show(0, value: false);
      await show(48, value: false);
      expect(thumbCenter(), 16);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('switch track and thumb animate and stop independently', (
    tester,
  ) async {
    const thumb = ValueKey('thumb');
    final thumbFinder = find.byKey(thumb);
    final indicator = find.byType(HeroSwitchIndicator);
    final trackFinder = find.descendant(
      of: indicator,
      matching: find.byType(ColoredBox),
    );
    final thumbDecoration = find.ancestor(
      of: thumbFinder,
      matching: find.byType(DecoratedBox),
    );
    Color trackColor() => tester.widget<ColoredBox>(trackFinder).color;
    Color thumbColor() =>
        (tester.widget<DecoratedBox>(thumbDecoration).decoration
                as BoxDecoration)
            .color!;
    double thumbX() => tester.getCenter(thumbFinder).dx;
    Future<void> show(
      bool value, {
      bool animateRoot = true,
      bool animateThumb = true,
    }) => tester.pumpWidget(
      _host(
        HeroSwitchIndicator(
          value: value,
          style: HeroSwitchStyle(
            trackOff: Colors.black,
            trackOn: Colors.white,
            thumbOff: Colors.white,
            thumbOn: Colors.black,
            animateRoot: animateRoot,
            animateThumb: animateThumb,
            trackTiming: const HeroSwitchTiming(
              duration: Duration(milliseconds: 100),
              curve: Curves.linear,
            ),
            thumbTiming: const HeroSwitchTiming(
              duration: Duration(milliseconds: 400),
              curve: Curves.linear,
            ),
          ),
          thumbContent: const SizedBox.square(key: thumb, dimension: 1),
        ),
      ),
    );

    await show(false);
    final start = thumbX();
    final thumbElement = tester.element(thumbFinder);
    await show(true);
    await tester.pump(const Duration(milliseconds: 50));
    expect(trackColor().r, closeTo(.730, .001));
    expect(thumbColor().r, closeTo(.941, .001));
    expect(thumbX(), inExclusiveRange(start, start + 16));

    await show(true, animateRoot: false);
    expect(trackColor().r, 1);
    expect(thumbColor().r, closeTo(.941, .001));
    expect(thumbX(), inExclusiveRange(start, start + 16));

    await show(true, animateRoot: false, animateThumb: false);
    expect(thumbColor().r, 0);
    expect(thumbX(), start + 16);
    expect(tester.element(thumbFinder), same(thumbElement));

    await show(false, animateThumb: false);
    expect(thumbColor().r, 1);
    expect(thumbX(), start);
    await tester.pump(const Duration(milliseconds: 50));
    expect(trackColor().r, closeTo(.730, .001));
    await tester.pumpAndSettle();
  });

  for (final inField in [false, true]) {
    final placement = inField ? 'in a field' : 'standalone';
    testWidgets('switch press timing applies $placement', (tester) async {
      const style = HeroSwitchStyle(
        restingScale: .98,
        pressedScale: .78,
        pressTiming: HeroSwitchTiming(
          duration: Duration(milliseconds: 200),
          curve: Curves.linear,
        ),
      );
      const label = 'Sync drafts';
      void onChanged(bool _) {}
      final control = inField
          ? HeroControlField(
              label: label,
              value: false,
              onChanged: onChanged,
              switchStyle: style,
            )
          : HeroSwitch(
              semanticLabel: label,
              value: false,
              onChanged: onChanged,
              style: style,
            );
      final transform = find.descendant(
        of: find.byType(HeroSwitchIndicator),
        matching: find.byType(Transform),
      );
      double scale() =>
          tester.widget<Transform>(transform).transform.entry(0, 0);
      await tester.pumpWidget(_host(control));
      expect(scale(), closeTo(.98, .001));
      final gesture = await tester.startGesture(
        tester.getCenter(inField ? find.text(label) : transform),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(scale(), closeTo(.88, .001));
      await tester.pump(const Duration(milliseconds: 100));
      expect(scale(), closeTo(.78, .001));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scale(), closeTo(.98, .001));
    });
  }

  testWidgets('unavailable controls have no input actions or focus', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroCheckbox(
              value: false,
              invalid: true,
              onChanged: null,
              semanticLabel: 'Read-only consent',
            ),
            HeroSwitch(
              value: true,
              onChanged: null,
              semanticLabel: 'Managed sync',
            ),
          ],
        ),
      ),
    );
    final checkbox = find.bySemanticsLabel('Read-only consent');
    final toggle = find.bySemanticsLabel('Managed sync');
    await tester.tap(checkbox);
    await tester.tap(toggle);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(checkbox),
      matchesSemantics(
        label: 'Read-only consent',
        hasCheckedState: true,
        hasEnabledState: true,
        textDirection: TextDirection.ltr,
        validationResult: SemanticsValidationResult.invalid,
      ),
    );
    expect(
      tester.getSemantics(toggle),
      matchesSemantics(
        label: 'Managed sync',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        textDirection: TextDirection.ltr,
      ),
    );
  });

  for (final (mode, expected) in [
    (ThemeMode.light, HeroTokens.light),
    (ThemeMode.dark, HeroTokens.dark),
  ]) {
    testWidgets('scoped ${mode.name} resolves choice fills from tokens', (
      tester,
    ) async {
      const normalAccent = Color(0xff1964bd);
      const customDanger = Color(0xffd24133);
      final tokens = expected.copyWith(
        accent: normalAccent,
        danger: customDanger,
      );
      final keys = List.generate(6, (_) => GlobalKey());
      void noop(bool _) {}
      final controls = <Widget>[
        HeroCheckbox(value: false, onChanged: noop),
        HeroCheckbox(
          value: false,
          onChanged: noop,
          variant: HeroCheckboxVariant.secondary,
        ),
        HeroCheckbox(value: true, onChanged: noop),
        HeroCheckbox(value: true, onChanged: noop, invalid: true),
        HeroSwitch(value: false, onChanged: noop),
        HeroSwitch(value: true, onChanged: noop),
      ];
      await tester.pumpWidget(
        _host(
          HeroTheme(
            mode: mode,
            light: mode == ThemeMode.light ? tokens : null,
            dark: mode == ThemeMode.dark ? tokens : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < controls.length; i++)
                  RepaintBoundary(key: keys[i], child: controls[i]),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final actual = await tester.runAsync(
        () async => [
          for (var i = 0; i < 6; i++)
            // Checkbox near the edge, outside the check mark; Switch on the
            // opposite side of its thumb, clear of the thumb's shadow.
            await _pixel(
              keys[i],
              i == 4
                  ? 43
                  : i == 5
                  ? 14
                  : 16,
              24,
            ),
        ],
      );
      expect(actual, [
        expected.field,
        expected.neutral,
        normalAccent,
        customDanger,
        expected.neutral,
        normalAccent,
      ]);
    });
  }
}

Future<Color> _pixel(GlobalKey key, int x, int y) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage();
  try {
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final i = (y * image.width + x) * 4;
    return Color.fromARGB(
      bytes.getUint8(i + 3),
      bytes.getUint8(i),
      bytes.getUint8(i + 1),
      bytes.getUint8(i + 2),
    );
  } finally {
    image.dispose();
  }
}
