import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui/src/spring_curve.dart';

enum _Shape { circle, triangle, square }

const _options = [
  HeroSelectOption(_Shape.circle, 'Circle'),
  HeroSelectOption(_Shape.triangle, 'Triangle', enabled: false),
  HeroSelectOption(_Shape.square, 'Square'),
];

Widget _host(Widget field) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.topCenter,
      child: SizedBox(width: 320, child: field),
    ),
  ),
);

bool _hasFlag(SemanticsData data, SemanticsFlag flag) =>
    // ignore: deprecated_member_use
    data.hasFlag(flag);

String get _sheetGrabberLabel =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? 'Drag handle'
    : 'Resize sheet';

// An unchanged caller from the original single-select API can still use an
// exhaustive switch expression without a default case.
String _legacyPresentationName(HeroSelectPresentation mode) => switch (mode) {
  HeroSelectPresentation.adaptive => 'adaptive',
  HeroSelectPresentation.popover => 'popover',
  HeroSelectPresentation.bottomSheet => 'bottom sheet',
};

void main() {
  testWidgets(
    'a default-open Select reports closing separately from its value',
    (tester) async {
      final events = <Object>[];
      await tester.pumpWidget(
        _host(
          HeroSelect<_Shape>(
            label: 'Shape',
            options: _options,
            value: _Shape.circle,
            uncontrolled: true,
            isDefaultOpen: true,
            presentation: HeroSelectPresentation.popover,
            onChanged: events.add,
            onOpenChange: events.add,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HeroPopoverPanel), findsOneWidget);
      expect(events, isEmpty);
      await tester.tap(find.text('Square'));
      await tester.pumpAndSettle();
      expect(find.text('Square'), findsOneWidget);
      expect(find.byType(HeroPopoverPanel), findsNothing);
      expect(events, [false, _Shape.square]);
    },
  );

  testWidgets(
    'anchored Select keeps the owner in control and preserves outside focus',
    (tester) async {
      final events = <Object>[];
      final editing = FocusNode();
      addTearDown(editing.dispose);
      late StateSetter updateOwner;
      var open = false;
      var accept = false;
      var selected = _Shape.circle;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, update) {
              updateOwner = update;
              return Column(
                children: [
                  TextField(focusNode: editing),
                  const SizedBox(height: 40),
                  HeroSelect<_Shape>(
                    label: 'Shape',
                    options: _options,
                    value: selected,
                    presentation: HeroSelectPresentation.popover,
                    isOpen: open,
                    isDefaultOpen: true,
                    onChanged: (value) {
                      events.add(value);
                      update(() => selected = value);
                    },
                    onOpenChange: (next) {
                      events.add(next);
                      if (accept) update(() => open = next);
                    },
                  ),
                ],
              );
            },
          ),
        ),
      );
      final panel = find.byType(HeroPopoverPanel);
      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      expect(events, [true]);

      updateOwner(() => open = true);
      await tester.pumpAndSettle();
      final original = tester.element(panel);
      await tester.tap(find.text('Square'));
      await tester.pumpAndSettle();
      expect(tester.element(panel), same(original));
      expect(find.text('Square'), findsNWidgets(2));
      expect(events, [true, _Shape.square, false]);

      accept = true;
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      expect(editing.hasPrimaryFocus, isTrue);
      expect(events, [true, _Shape.square, false, false]);
    },
  );

  for (final dialog in [false, true]) {
    testWidgets(
      'controlled Select ${dialog ? 'dialog' : 'sheet'} separates edits and dismissal',
      (tester) async {
        final events = <Object>[];
        final focus = FocusNode();
        addTearDown(focus.dispose);
        late StateSetter updateOwner;
        var open = true;
        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (_, update) {
                updateOwner = update;
                return HeroSelect<_Shape>(
                  focusNode: focus,
                  label: 'Shape',
                  options: _options,
                  value: _Shape.circle,
                  onChanged: events.add,
                  isOpen: open,
                  onOpenChange: events.add,
                  presentation: HeroSelectPresentation.bottomSheet,
                  useDialog: dialog,
                );
              },
            ),
          ),
        );
        final option = find.text('Square');
        await tester.pumpAndSettle();
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(events, [_Shape.square, false]);
        expect(option, findsOneWidget);

        await tester.tap(find.byTooltip('Close options'));
        await tester.pumpAndSettle();
        expect(events, [_Shape.square, false, false]);
        expect(option, findsOneWidget);

        await tester.tapAt(const Offset(10, 10));
        await tester.pump();
        if (!dialog) expect(events, [_Shape.square, false, false]);
        await tester.pumpAndSettle();
        expect(option, dialog ? findsOneWidget : findsNothing);
        expect(events, [_Shape.square, false, false, false]);

        updateOwner(() => open = false);
        await tester.pumpAndSettle();
        expect(option, findsNothing);
        expect(focus.hasPrimaryFocus, isTrue);
        updateOwner(() => open = true);
        await tester.pumpAndSettle();
        expect(option, findsOneWidget);
        expect(events, [_Shape.square, false, false, false]);

        final original = tester.element(option);
        updateOwner(() => open = false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        updateOwner(() => open = true);
        await tester.pumpAndSettle();
        expect(option, findsOneWidget);
        expect(tester.element(option), isNot(same(original)));
        expect(events, [_Shape.square, false, false, false]);
      },
    );
  }

  testWidgets(
    'an uncontrolled select keeps its own choice without a callback',
    (tester) async {
      Widget field({required _Shape initial, bool enabled = true}) => _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          options: _options,
          value: initial,
          uncontrolled: true,
          enabled: enabled,
          presentation: HeroSelectPresentation.popover,
        ),
      );

      await tester.pumpWidget(field(initial: _Shape.circle));
      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Square'));
      await tester.pumpAndSettle();
      expect(find.text('Square'), findsOneWidget);
      expect(find.text('Circle'), findsNothing);

      await tester.pumpWidget(field(initial: _Shape.circle, enabled: false));
      await tester.tap(find.text('Square'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Square'), findsOneWidget);
      expect(find.text('Circle'), findsNothing);

      await tester.pumpWidget(field(initial: _Shape.circle));
      await tester.tap(find.text('Square'));
      await tester.pumpAndSettle();
      expect(find.text('Circle'), findsOneWidget);
      final selected = tester.getSemantics(find.text('Square').last);
      expect(
        _hasFlag(selected.getSemanticsData(), SemanticsFlag.isSelected),
        isTrue,
      );
    },
  );

  testWidgets('Select changes width modes without replacing open options', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 650);
    const safeInsets = FakeViewPadding(left: 14, right: 6);
    tester.view.viewPadding = safeInsets;
    tester.view.padding = safeInsets;
    addTearDown(tester.view.reset);
    late StateSetter setOwnerState;
    var mode = HeroPopoverWidth.contentFit;
    double? fixedWidth;
    const contentKey = ValueKey('custom option layout');
    const selected = <String>{};
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) {
            setOwnerState = setState;
            return HeroSelect<String>.multiple(
              label: 'State',
              values: selected,
              options: [
                const HeroSelectOption('short', 'NY'),
                HeroSelectOption(
                  'long',
                  'Northern Mariana Islands',
                  content: LayoutBuilder(
                    builder: (_, _) => const SizedBox(
                      key: contentKey,
                      width: 164,
                      height: 30,
                      child: Text('Northern Mariana Islands'),
                    ),
                  ),
                ),
              ],
              onChangedMultiple: (_) {},
              presentation: HeroSelectPresentation.popover,
              popoverWidthMode: mode,
              popoverWidth: fixedWidth,
              showOptionSeparators: true,
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Select options'));
    await tester.pumpAndSettle();
    final scroll = find.byType(SingleChildScrollView);
    final content = find.byKey(contentKey);
    final mounted = tester.element(content);
    final short = find.byKey(const ValueKey('short'));
    final long = find.byKey(const ValueKey('long'));
    expect(tester.getSize(scroll).width, 180);
    expect(tester.getSize(short).width, tester.getSize(long).width);

    setOwnerState(() => mode = HeroPopoverWidth.trigger);
    await tester.pumpAndSettle();
    expect(tester.getSize(scroll).width, 320 - 24);
    expect(tester.element(content), same(mounted));

    setOwnerState(() => mode = HeroPopoverWidth.full);
    await tester.pumpAndSettle();
    expect(tester.getSize(scroll).width, 402 - 14 - 6 - 24 - 24);
    expect(tester.getTopLeft(scroll).dx, 14 + 12 + 12);
    expect(tester.element(content), same(mounted));

    setOwnerState(() => fixedWidth = 200);
    await tester.pumpAndSettle();
    expect(tester.getSize(scroll).width, 200 - 24);
    expect(tester.element(content), same(mounted));
  });

  for (final presentation in [
    HeroSelectPresentation.popover,
    HeroSelectPresentation.bottomSheet,
  ]) {
    testWidgets(
      '${presentation.name} distinguishes a retained option press from scrolling',
      (tester) async {
        final choices = <int>[];
        await tester.pumpWidget(
          _host(
            HeroSelect<int>(
              label: 'Country',
              value: null,
              options: [
                for (var i = 1; i <= 14; i++) HeroSelectOption(i, 'Row $i'),
              ],
              onChanged: choices.add,
              presentation: presentation,
              popoverHeight: 176,
              optionHeight: 44,
              sheetOptions: const HeroSelectSheetOptions(
                detents: [.5],
                initialDetentIndex: 0,
                showHeader: false,
                padding: EdgeInsets.symmetric(horizontal: 48),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Select an option'));
        await tester.pumpAndSettle();

        final row = find.byKey(const ValueKey(2));
        final scroll = find
            .ancestor(of: row, matching: find.byType(SingleChildScrollView))
            .first;
        final controller = tester
            .widget<SingleChildScrollView>(scroll)
            .controller!;
        await tester.drag(row, const Offset(0, -82));
        await tester.pumpAndSettle();
        expect(controller.offset, greaterThan(30));
        expect(choices, isEmpty);
        controller.jumpTo(0);
        await tester.pumpAndSettle();

        final frame = tester.getRect(row);
        final canceled = await tester.startGesture(frame.center);
        await canceled.moveTo(Offset(frame.right + 40, frame.center.dy));
        await canceled.up();
        await tester.pumpAndSettle();
        expect(choices, isEmpty);
        expect(row, findsOneWidget);

        final retained = await tester.startGesture(frame.center);
        await retained.moveBy(const Offset(48, 0));
        await retained.up();
        await tester.pumpAndSettle();
        expect(choices, [2]);
        expect(row, findsNothing);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }

  testWidgets(
    'Android Select flashes the scroll thumb on open and when scrolling',
    (tester) async {
      await tester.pumpWidget(
        _host(
          HeroSelect<int>(
            label: 'State',
            value: null,
            options: [
              for (var i = 0; i < 10; i++) HeroSelectOption(i, 'Row $i'),
            ],
            onChanged: (_) {},
            presentation: HeroSelectPresentation.popover,
            popoverHeight: 150,
            optionHeight: 44,
            centerSelectedOption: true,
            firstPopoverCenterIndex: 1,
            consumeOutsideTaps: true,
          ),
        ),
      );

      final scrollbar = find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            widget.foregroundPainter is ScrollbarPainter,
      );
      double opacity() {
        final painter =
            tester.widget<CustomPaint>(scrollbar).foregroundPainter!
                as ScrollbarPainter;
        return painter.fadeoutOpacityAnimation.value;
      }

      await tester.tap(find.text('Select an option'));
      await tester.pump();
      expect(opacity(), 1);
      final controller = tester
          .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
          .controller!;
      expect(controller.offset, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(controller.offset, closeTo(3, .001));
      await tester.pump(const Duration(milliseconds: 1299));
      expect(opacity(), 1);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 125));
      expect(opacity(), closeTo(.5, .01));
      await tester.pump(const Duration(milliseconds: 125));
      expect(opacity(), 0);

      controller.jumpTo(70);
      await tester.pump();
      expect(opacity(), 1);
      await tester.pump(const Duration(milliseconds: 740));
      expect(opacity(), 1);
      controller.jumpTo(95);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 399));
      expect(opacity(), 1);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 125));
      expect(opacity(), closeTo(.5, .01));
      await tester.pump(const Duration(milliseconds: 125));
      expect(opacity(), 0);

      await tester.tapAt(const Offset(32, 410));
      await tester.pumpAndSettle();
      expect(scrollbar, findsNothing);
      await tester.tap(find.text('Select an option'));
      await tester.pump();
      expect(opacity(), 1);
      expect(controller.offset, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(controller.offset, closeTo(3, .001));
      await tester.tapAt(const Offset(32, 410));
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'iOS Select positions the first selection without waking its scroll thumb',
    (tester) async {
      await tester.pumpWidget(
        _host(
          HeroSelect<int>(
            label: 'State',
            value: 0,
            options: [
              for (var i = 0; i < 10; i++) HeroSelectOption(i, 'Row $i'),
            ],
            onChanged: (_) {},
            presentation: HeroSelectPresentation.popover,
            popoverHeight: 150,
            optionHeight: 44,
            centerSelectedOption: true,
            firstPopoverCenterIndex: 1,
          ),
        ),
      );

      await tester.tap(find.text('Row 0'));
      await tester.pumpAndSettle();
      final controller = tester
          .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
          .controller!;
      expect(controller.offset, closeTo(3, .001));
      expect(
        tester.widget<RawScrollbar>(find.byType(RawScrollbar)).crossAxisMargin,
        3,
      );
      final bar =
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is CustomPaint &&
                          widget.foregroundPainter is ScrollbarPainter,
                    ),
                  )
                  .foregroundPainter!
              as ScrollbarPainter;
      expect(bar.fadeoutOpacityAnimation.value, 0);

      controller.jumpTo(52);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(bar.fadeoutOpacityAnimation.value, 1);
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('Android back dismisses the Select popover before the page', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const Text('Home')));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(
      navigator.push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            body: HeroSelect<_Shape>(
              label: 'Shape',
              value: null,
              options: _options,
              onChanged: (_) {},
              presentation: HeroSelectPresentation.popover,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    expect(find.text('Circle'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Circle'), findsNothing);
    expect(find.text('Shape'), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('a custom Select sheet opens at the requested detent', (
    tester,
  ) async {
    int? chosen;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (_, setState) => HeroSelect<int>(
            label: 'Country',
            value: chosen,
            options: const [
              HeroSelectOption(1, 'France', content: Text('🇫🇷  +33  France')),
              HeroSelectOption(2, 'Japan', content: Text('🇯🇵  +81  Japan')),
            ],
            presentation: HeroSelectPresentation.bottomSheet,
            sheetOptions: const HeroSelectSheetOptions(
              detents: [.35, .5],
              initialDetentIndex: 0,
              showHeader: false,
              padding: EdgeInsets.all(16),
              showScrollShadow: true,
            ),
            onChanged: (value) => setState(() => chosen = value),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    final sheet = tester.widget<DraggableScrollableSheet>(
      find.byType(DraggableScrollableSheet),
    );
    expect(sheet.initialChildSize, closeTo(.35, .001));
    expect(sheet.maxChildSize, closeTo(.5, .001));
    expect(find.byType(HeroCloseButton), findsNothing);
    expect(find.byType(HeroScrollShadow), findsOneWidget);
    await tester.tap(find.text('🇫🇷  +33  France'));
    await tester.pumpAndSettle();
    expect(chosen, 1);
    expect(find.text('France').hitTestable(), findsOneWidget);
  });

  testWidgets(
    'the Select fade reaches the bottom of a mobile sheet',
    (tester) async {
      const navigationBar = 24.0;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 600);
      tester.view.padding = const FakeViewPadding(bottom: navigationBar);
      tester.view.viewPadding = const FakeViewPadding(bottom: navigationBar);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await tester.pumpWidget(
        _host(
          HeroSelect<int>(
            label: 'Country',
            value: null,
            options: [
              for (var i = 1; i <= 12; i++) HeroSelectOption(i, 'Row $i'),
            ],
            presentation: HeroSelectPresentation.bottomSheet,
            sheetOptions: const HeroSelectSheetOptions(
              detents: [.35, .5],
              initialDetentIndex: 0,
              showHeader: false,
              padding: EdgeInsets.all(16),
              showScrollShadow: true,
            ),
            onChanged: (_) {},
          ),
        ),
      );
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();

      final shadow = find.byType(HeroScrollShadow);
      final viewport = tester.getRect(shadow);
      expect(viewport.bottom, tester.view.physicalSize.height);
      final scroll = find.descendant(
        of: shadow,
        matching: find.byType(SingleChildScrollView),
      );
      final controller = tester
          .widget<SingleChildScrollView>(scroll)
          .controller!;
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.text('Row 12')).dy,
        lessThan(viewport.bottom - navigationBar),
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('iOS Select preserves the drag across its thresholds', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      _host(
        HeroSelect<int>(
          label: 'Country',
          value: null,
          options: [
            for (var i = 1; i <= 12; i++) HeroSelectOption(i, 'Row $i'),
          ],
          presentation: HeroSelectPresentation.bottomSheet,
          sheetOptions: const HeroSelectSheetOptions(
            detents: [.35, .5],
            initialDetentIndex: 0,
            showHeader: false,
          ),
          onChanged: (value) => selected = value,
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();

    final scroll = find.byType(SingleChildScrollView);
    final controller = tester.widget<SingleChildScrollView>(scroll).controller!;
    final expand = await tester.startGesture(tester.getCenter(scroll));
    await expand.moveBy(
      const Offset(0, -120),
      timeStamp: const Duration(milliseconds: 32),
    );
    await tester.pump();
    expect(controller.offset, closeTo(20, .01));
    controller.jumpTo(0);
    await expand.cancel();
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(scroll));
    await gesture.moveBy(
      const Offset(0, -8),
      timeStamp: const Duration(milliseconds: 16),
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.offset, 0);

    await gesture.moveBy(
      const Offset(0, -8),
      timeStamp: const Duration(milliseconds: 24),
    );
    await tester.pump(const Duration(milliseconds: 8));
    expect(controller.offset, closeTo(6, .01));

    await gesture.moveBy(
      const Offset(0, -4),
      timeStamp: const Duration(milliseconds: 32),
    );
    await tester.pump();

    expect(controller.offset, closeTo(10, .01));
    for (final millis in [48, 64, 80, 96]) {
      await gesture.moveBy(
        Offset.zero,
        timeStamp: Duration(milliseconds: millis),
      );
    }
    await gesture.up(timeStamp: const Duration(milliseconds: 112));
    await tester.pumpAndSettle();

    controller.jumpTo(30);
    await tester.pump();
    final expandedTop = tester.getTopLeft(scroll).dy;
    final collapse = await tester.startGesture(tester.getCenter(scroll));
    await collapse.moveBy(
      const Offset(0, 120),
      timeStamp: const Duration(milliseconds: 32),
    );
    await tester.pump();
    await collapse.moveBy(
      const Offset(0, 20),
      timeStamp: const Duration(milliseconds: 48),
    );
    await tester.pump();
    final viewport = controller.position.viewportDimension;
    expect(controller.offset, closeTo(-55 * viewport / (viewport + 55), .01));
    expect(tester.getTopLeft(scroll).dy, closeTo(expandedTop, .01));
    await collapse.up(timeStamp: const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(0, .01));
    expect(tester.getTopLeft(scroll).dy, closeTo(expandedTop, .01));

    final fromTop = await tester.startGesture(tester.getCenter(scroll));
    await fromTop.moveBy(
      const Offset(0, 90),
      timeStamp: const Duration(milliseconds: 32),
    );
    await tester.pump();
    expect(controller.offset, 0);
    expect(tester.getTopLeft(scroll).dy - expandedTop, closeTo(80, .01));
    await fromTop.up(timeStamp: const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    final lowestTop = tester.getTopLeft(scroll).dy;
    expect(lowestTop - expandedTop, closeTo(90, .01));
    double dimOpacity() =>
        tester.widget<ModalBarrier>(find.byType(ModalBarrier).last).color!.a;
    final restingDim = dimOpacity();
    final restingHeight =
        .35 * tester.view.physicalSize.height / tester.view.devicePixelRatio;
    void expectDimToFollowPosition() {
      final displacement = tester.getTopLeft(scroll).dy - lowestTop;
      expect(
        dimOpacity(),
        closeTo(restingDim * (1 - displacement / restingHeight), .005),
      );
    }

    final pull = await tester.startGesture(tester.getCenter(scroll));
    await pull.moveBy(
      const Offset(0, 50),
      timeStamp: const Duration(milliseconds: 84),
    );
    await tester.pump();
    expect(controller.offset, 0);
    expect(tester.getTopLeft(scroll).dy - lowestTop, closeTo(40, .01));
    expectDimToFollowPosition();
    await pull.moveBy(
      const Offset(0, -20),
      timeStamp: const Duration(milliseconds: 100),
    );
    await tester.pump();
    expect(tester.getTopLeft(scroll).dy - lowestTop, closeTo(20, .01));
    expectDimToFollowPosition();
    await tester.pump(const Duration(milliseconds: 500));
    await pull.up(timeStamp: const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(scroll).dy - lowestTop, inInclusiveRange(7, 11));
    expectDimToFollowPosition();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(scroll).dy, closeTo(lowestTop, .01));

    final flick = await tester.startGesture(tester.getCenter(scroll));
    for (final millis in [29, 58, 87, 116]) {
      await flick.moveBy(
        const Offset(0, 16),
        timeStamp: Duration(milliseconds: millis),
      );
    }
    await tester.pump();
    final heldTop = tester.getTopLeft(scroll).dy;
    await flick.up(timeStamp: const Duration(milliseconds: 118));
    // The first frame after lift already includes the elapsed spring travel.
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getTopLeft(scroll).dy, greaterThan(heldTop + 2));
    expectDimToFollowPosition();
    await tester.pumpAndSettle();
    expect(scroll, findsOneWidget);
    expect(tester.getTopLeft(scroll).dy, closeTo(lowestTop, .01));
    expectDimToFollowPosition();

    await tester.tap(find.byKey(const ValueKey(2)));
    await tester.pumpAndSettle();
    expect(selected, 2);

    const shortFlick = [(100000, 25.0), (116667, 27.7), (133333, 10.3)];
    for (final (pause, moves) in const [
      (Duration.zero, shortFlick),
      (Duration(milliseconds: 700), shortFlick),
      // The two last moves can arrive as a single sample on iOS.
      (Duration(milliseconds: 700), [(100000, 25.0), (133333, 38.0)]),
    ]) {
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      final quickDismiss = await tester.startGesture(tester.getCenter(scroll));
      for (final (micros, distance) in moves) {
        await quickDismiss.moveBy(
          Offset(0, distance),
          timeStamp: Duration(microseconds: micros),
        );
      }
      await tester.pump(pause);
      final heldTop = tester.getTopLeft(scroll).dy;
      final heldDim = dimOpacity();
      expectDimToFollowPosition();
      await quickDismiss.up(
        timeStamp: const Duration(microseconds: 133333) + pause,
      );
      await tester.pump();
      expect(dimOpacity(), closeTo(heldDim, .005));
      await tester.pump(const Duration(milliseconds: 96));
      expect(tester.getTopLeft(scroll).dy, greaterThan(heldTop + 70));
      expectDimToFollowPosition();
      await tester.pumpAndSettle();
      expect(scroll, findsNothing, reason: 'Dismiss after a $pause hold');
    }

    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    final dismiss = await tester.startGesture(
      tester.getTopLeft(scroll) + const Offset(50, 18),
    );
    await dismiss.moveBy(
      const Offset(0, 152),
      timeStamp: const Duration(milliseconds: 32),
    );
    for (final millis in [48, 64, 80, 96]) {
      await dismiss.moveBy(
        Offset.zero,
        timeStamp: Duration(milliseconds: millis),
      );
    }
    await dismiss.up(timeStamp: const Duration(milliseconds: 112));
    await tester.pumpAndSettle();
    expect(scroll, findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('anchored Select holds its entrance frame when dismissed', (
    tester,
  ) async {
    const offset = 9.0;
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          value: null,
          options: _options,
          presentation: HeroSelectPresentation.popover,
          popoverOffset: offset,
          onChanged: (_) {},
        ),
      ),
    );
    final trigger = find.text('Select an option');
    final option = find.text('Square');
    final panel = find.byType(HeroPopoverPanel);
    final opacity = find.descendant(of: panel, matching: find.byType(Opacity));
    double currentOpacity() => tester.widget<Opacity>(opacity.first).opacity;

    await tester.tap(trigger);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final entryOpacity = currentOpacity();
    final entryRect = tester.getRect(option);
    expect(entryOpacity, allOf(greaterThan(0), lessThan(1)));

    await tester.tapAt(const Offset(700, 540));
    await tester.pump();
    expect(currentOpacity(), closeTo(entryOpacity, .001));
    expect(tester.getRect(option), entryRect);
    expect(option.hitTestable(), findsNothing);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    final exitProgress = Curves.easeOut.transform(.5);
    expect(currentOpacity(), closeTo(entryOpacity * (1 - exitProgress), .001));
    final exitRect = tester.getRect(option);
    expect(exitRect.top, closeTo(entryRect.top - offset * exitProgress, .001));
    expect(exitRect.width, closeTo(entryRect.width, .001));
    expect(exitRect.height, closeTo(entryRect.height, .001));
    await tester.pump(const Duration(milliseconds: 74));
    expect(option, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2));
    expect(option, findsNothing);
  });

  testWidgets('anchored Select fades on exit and can reopen during dismissal', (
    tester,
  ) async {
    final values = <_Shape>[];
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          value: null,
          options: _options,
          presentation: HeroSelectPresentation.popover,
          onChanged: values.add,
        ),
      ),
    );
    final trigger = find.text('Select an option');
    final option = find.text('Square');
    final panel = find.byType(HeroPopoverPanel);
    final opacity = find.descendant(of: panel, matching: find.byType(Opacity));
    double currentOpacity() => tester.widget<Opacity>(opacity.first).opacity;
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(option.hitTestable(), findsOneWidget);

    await tester.tapAt(const Offset(700, 540));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(currentOpacity(), 1);
    expect(option.hitTestable(), findsNothing);
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(option.hitTestable(), findsOneWidget);

    await tester.tapAt(const Offset(700, 540));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(option, findsOneWidget);
    expect(option.hitTestable(), findsNothing);
    expect(
      tester.widget<HeroPopoverPanel>(panel).exitAnimation!.status,
      AnimationStatus.reverse,
    );

    final exitOpacity = currentOpacity();
    final exitRect = tester.getRect(option);
    await tester.tap(trigger);
    await tester.pump();
    expect(currentOpacity(), closeTo(exitOpacity, .001));
    expect(tester.getRect(option), exitRect);
    await tester.pumpAndSettle();
    expect(option.hitTestable(), findsOneWidget);
    await tester.tap(option);
    await tester.pump();
    expect(values, [_Shape.square]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 149));
    expect(option, findsOneWidget);
    expect(option.hitTestable(), findsNothing);
    await tester.pump(const Duration(milliseconds: 2));
    expect(option, findsNothing);
  });

  testWidgets('Select content and its overlay have independent transitions', (
    tester,
  ) async {
    const panelEntry = ValueKey('panel entry');
    const panelExit = ValueKey('panel exit');
    const backdropEntry = ValueKey('overlay entry');
    const backdropExit = ValueKey('overlay exit');
    Widget Function(BuildContext, double, Widget) fade(
      Key key, {
      bool exit = false,
    }) =>
        (_, progress, child) => Opacity(
          key: key,
          opacity: exit ? 1 - progress : progress,
          child: child,
        );
    final selections = <_Shape>[];
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          value: _Shape.circle,
          uncontrolled: true,
          options: const [
            HeroSelectOption(
              _Shape.circle,
              'Circle',
              selectedIndicator: Icon(Icons.check_circle),
            ),
            HeroSelectOption(
              _Shape.square,
              'Square',
              selectedIndicator: Icon(Icons.check_box),
            ),
          ],
          onChanged: selections.add,
          presentation: HeroSelectPresentation.popover,
          consumeOutsideTaps: true,
          popoverOverlay: const ColoredBox(color: Colors.black26),
          popoverMotion: HeroPopoverMotion(
            enter: HeroPopoverTransition(
              duration: const Duration(milliseconds: 80),
              builder: fade(panelEntry),
            ),
            exit: HeroPopoverTransition(
              duration: const Duration(milliseconds: 100),
              builder: fade(panelExit, exit: true),
            ),
            overlayEnter: HeroPopoverTransition(
              duration: const Duration(milliseconds: 240),
              builder: fade(backdropEntry),
            ),
            overlayExit: HeroPopoverTransition(
              duration: const Duration(milliseconds: 200),
              builder: fade(backdropExit, exit: true),
            ),
          ),
        ),
      ),
    );
    double opacity(Key key) => tester.widget<Opacity>(find.byKey(key)).opacity;
    final circleMarker = find.byIcon(Icons.check_circle);
    final squareMarker = find.byIcon(Icons.check_box);
    await tester.tap(find.widgetWithText(TextButton, 'Circle'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(opacity(panelEntry), closeTo(.5, .001));
    expect(opacity(backdropEntry), closeTo(1 / 6, .001));
    await tester.pump(const Duration(milliseconds: 80));
    expect(opacity(panelEntry), 1);
    expect(opacity(backdropEntry), closeTo(.5, .001));
    expect(circleMarker, findsOneWidget);

    await tester.tap(find.text('Square'));
    await tester.pump();
    expect(selections, [_Shape.square]);
    expect(find.widgetWithText(TextButton, 'Square'), findsOneWidget);
    expect(circleMarker, findsOneWidget);
    expect(squareMarker, findsNothing);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(panelExit), closeTo(.5, .001));
    expect(opacity(backdropExit), closeTo(.75, .001));
    await tester.pump(const Duration(milliseconds: 60));
    expect(opacity(panelExit), 0);
    expect(opacity(backdropExit), closeTo(.45, .001));
    final trigger = find.widgetWithText(TextButton, 'Square');
    await tester.tapAt(tester.getCenter(trigger));
    await tester.pumpAndSettle();
    expect(find.byKey(panelExit), findsNothing);
    expect(find.byKey(backdropExit), findsNothing);
    expect(selections, [_Shape.square]);

    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(circleMarker, findsNothing);
    expect(squareMarker, findsOneWidget);
  });

  testWidgets('multiple Select labels follow selection order', (tester) async {
    await tester.pumpWidget(
      _host(
        HeroSelect<int>.multiple(
          label: 'States',
          values: const {3, 1, 2},
          options: const [
            HeroSelectOption(1, 'New York'),
            HeroSelectOption(2, 'Texas'),
            HeroSelectOption(3, 'California'),
          ],
          onChangedMultiple: (_) {},
        ),
      ),
    );
    expect(find.text('California, New York and Texas'), findsOneWidget);
  });

  testWidgets('anchored Select keeps the outgoing checkmark while closing', (
    tester,
  ) async {
    var value = _Shape.circle;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (_, setState) => HeroSelect<_Shape>(
            label: 'Shape',
            value: value,
            options: _options,
            presentation: HeroSelectPresentation.popover,
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );

    final panel = find.byType(HeroPopoverPanel);
    final checkmark = find.descendant(
      of: panel,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            widget.painter != null &&
            widget.size == const Size.square(16),
      ),
    );
    Finder row(String label) =>
        find.descendant(of: panel, matching: find.text(label));
    void expectCheckBeside(String label) {
      expect(
        tester.getCenter(checkmark).dy,
        closeTo(tester.getCenter(row(label)).dy, .5),
      );
    }

    await tester.tap(find.text('Circle'));
    await tester.pumpAndSettle();
    expectCheckBeside('Circle');

    await tester.tap(row('Square'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(value, _Shape.square);
    expectCheckBeside('Circle');
    await tester.pumpAndSettle();
    expect(panel, findsNothing);

    await tester.tap(find.text('Square'));
    await tester.pumpAndSettle();
    expectCheckBeside('Square');
  });

  testWidgets(
    'a touch selection leaves Select focused without an accent ring',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final manager = FocusManager.instance;
      final strategy = manager.highlightStrategy;
      manager.highlightStrategy = FocusHighlightStrategy.automatic;
      addTearDown(() => manager.highlightStrategy = strategy);
      _Shape? selection;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => HeroSelect<_Shape>(
              label: 'Shape',
              value: selection,
              options: _options,
              onChanged: (value) => setState(() => selection = value),
              focusNode: focus,
              presentation: HeroSelectPresentation.popover,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      expect(selection, _Shape.circle);
      expect(focus.hasPrimaryFocus, isTrue);
      expect(manager.highlightMode, FocusHighlightMode.touch);
      final trigger = find.widgetWithText(TextButton, 'Circle');
      final ring = paints
        ..something(
          (call, arguments) =>
              call == #drawDRRect &&
              arguments.any(
                (value) =>
                    value is Paint &&
                    value.color.toARGB32() ==
                        HeroTokens.light.accent.toARGB32(),
              ),
        );
      expect(trigger, isNot(ring));

      await tester.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(focus.hasPrimaryFocus, isTrue);
      expect(trigger, ring);
    },
  );

  testWidgets('the anchored indicator springs open and returns on selection', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          options: _options,
          value: null,
          onChanged: (_) {},
          presentation: HeroSelectPresentation.popover,
        ),
      ),
    );
    final trigger = find.widgetWithText(TextButton, 'Select an option');
    final rotation = find.descendant(
      of: trigger,
      matching: find.byType(RotationTransition),
    );
    double turns() => tester.widget<RotationTransition>(rotation).turns.value;
    expect(turns(), 0);

    await tester.tap(find.text('Select an option'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(turns(), inExclusiveRange(-.5, 0));
    await tester.pumpAndSettle();
    expect(turns(), -.5);

    final opacity = find
        .descendant(
          of: find.byType(HeroPopoverPanel),
          matching: find.byType(Opacity),
        )
        .first;
    await tester.tap(find.text('Circle'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(turns(), inExclusiveRange(-.5, 0));
    expect(tester.widget<Opacity>(opacity).opacity, 1);
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.widget<Opacity>(opacity).opacity, lessThan(1));
    await tester.pumpAndSettle();
    expect(turns(), 0);
  });

  testWidgets(
    'a custom Select trigger and indicator follow the live selection',
    (tester) async {
      const spring = SpringDescription(mass: 2, stiffness: 400, damping: 50);
      final animate = ValueNotifier(true);
      addTearDown(animate.dispose);
      await tester.pumpWidget(
        _host(
          HeroSelect<_Shape>(
            label: 'Shape',
            options: const [
              HeroSelectOption(
                _Shape.circle,
                'Circle',
                selectedIndicator: Icon(Icons.check_circle),
              ),
              HeroSelectOption(_Shape.square, 'Square'),
            ],
            value: _Shape.circle,
            uncontrolled: true,
            presentation: HeroSelectPresentation.popover,
            triggerBuilder: (context, open, focus, value) => TextButton(
              onPressed: open,
              focusNode: focus,
              child: Row(
                children: [
                  Text(value),
                  ValueListenableBuilder(
                    valueListenable: animate,
                    builder: (_, enabled, child) => HeroSelectTriggerIndicator(
                      motion: HeroSelectIndicatorMotion(
                        enabled: enabled,
                        closedTurns: .125,
                        openTurns: .375,
                        spring: spring,
                      ),
                      child: child,
                    ),
                    child: const Icon(Icons.unfold_more),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final rotation = find.ancestor(
        of: find.byIcon(Icons.unfold_more),
        matching: find.byType(RotationTransition),
      );
      double turns() => tester.widget<RotationTransition>(rotation).turns.value;
      expect(turns(), .125);
      await tester.tap(find.widgetWithText(TextButton, 'Circle'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final progress = HeroNativeSpringSimulation(spring, 0, 1, 0).x(.064);
      expect(turns(), closeTo(.125 + .25 * progress, .001));
      await tester.pumpAndSettle();
      expect(turns(), .375);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      await tester.tap(find.text('Square'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(turns(), inExclusiveRange(.125, .375));
      animate.value = false;
      await tester.pump();
      expect(turns(), .125);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextButton, 'Square'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Square'));
      await tester.pump();
      expect(turns(), .375);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle), findsNothing);
    },
  );

  for (final closeButton in [true, false]) {
    testWidgets(
      'anchored Select preserves the surrounding dialog action (close button: $closeButton)',
      (tester) async {
        String? result;
        var completed = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: TextButton(
                    onPressed: () async {
                      result = await HeroDialog.show<String>(
                        context,
                        title: const Text('Edit document'),
                        body: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Builder(
                              builder: (context) => TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop<String>('saved'),
                                child: const Text('Save document'),
                              ),
                            ),
                            HeroSelect<int>(
                              label: 'Status',
                              options: const [HeroSelectOption(1, 'Published')],
                              value: null,
                              onChanged: (_) {},
                              presentation: HeroSelectPresentation.popover,
                            ),
                          ],
                        ),
                      );
                      completed = true;
                    },
                    child: const Text('Open dialog'),
                  ),
                );
              },
            ),
          ),
        );
        await tester.tap(
          find.text('Open dialog'),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text('Select an option'),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(find.text('Published'), findsOneWidget);
        await tester.tap(
          closeButton
              ? find.byType(HeroCloseButton)
              : find.text('Save document'),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(completed, isTrue);
        expect(result, closeButton ? null : 'saved');
      },
    );
  }

  testWidgets(
    'a fixed-height Select starts at the selected row and scrolls it to center',
    (tester) async {
      await tester.pumpWidget(
        _host(
          HeroSelect<int>(
            label: 'State',
            value: 5,
            options: [
              for (var index = 0; index < 9; index++)
                HeroSelectOption(index, 'State $index'),
            ],
            onChanged: (_) {},
            presentation: HeroSelectPresentation.popover,
            popoverHeight: 150,
            optionHeight: 44,
            centerSelectedOption: true,
          ),
        ),
      );

      await tester.tap(find.text('State 5'));
      await tester.pump();
      final scroll = find.byType(SingleChildScrollView);
      final controller = tester
          .widget<SingleChildScrollView>(scroll)
          .controller!;
      final selected = find.byKey(const ValueKey(5));
      expect(controller.offset, closeTo(5 * 44, 1));

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.offset, inExclusiveRange(179, 220));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(selected).dy,
        closeTo(tester.getCenter(scroll).dy, 1),
      );
    },
  );

  testWidgets('a Select dismiss barrier consumes the first outside tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        Column(
          children: [
            TextButton(
              onPressed: () => taps++,
              child: const Text('Outside action'),
            ),
            HeroSelect<int>(
              label: 'State',
              options: const [HeroSelectOption(1, 'California')],
              value: null,
              onChanged: (_) {},
              presentation: HeroSelectPresentation.popover,
              consumeOutsideTaps: true,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    expect(find.text('California').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('California'), findsOneWidget);

    final action = find.text('Outside action');
    final outside = tester.getCenter(action);
    await tester.tapAt(outside);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    await tester.tapAt(outside);
    await tester.pumpAndSettle();
    expect(find.text('California'), findsNothing);
    expect(taps, 0);

    await tester.tap(action);
    expect(taps, 1);
  });

  testWidgets('a modal Select blocks another trigger until its exit ends', (
    tester,
  ) async {
    final selected = <int?>[];
    await tester.pumpWidget(
      _host(
        Row(
          children: [
            Expanded(
              child: HeroSelect<int>(
                label: 'State',
                placeholder: 'Pick state',
                options: const [HeroSelectOption(1, 'California')],
                value: null,
                onChanged: selected.add,
                presentation: HeroSelectPresentation.popover,
                consumeOutsideTaps: true,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: HeroSelect<int>(
                label: 'Country',
                placeholder: 'Pick country',
                options: const [HeroSelectOption(2, 'Canada')],
                value: null,
                onChanged: (_) {},
                presentation: HeroSelectPresentation.popover,
                consumeOutsideTaps: true,
              ),
            ),
          ],
        ),
      ),
    );
    final country = find.text('Pick country');
    final countryCenter = tester.getCenter(country);
    await tester.tap(find.text('Pick state'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('California'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(find.text('California'), findsOneWidget);
    expect(selected, [1]);

    await tester.tapAt(countryCenter);
    await tester.pumpAndSettle();
    expect(find.text('Canada'), findsNothing);

    await tester.tap(country);
    await tester.pumpAndSettle();
    expect(find.text('Canada').hitTestable(), findsOneWidget);
  });

  testWidgets('an iOS popover scrolls the distance past the touch threshold', (
    tester,
  ) async {
    int? choice;
    await tester.pumpWidget(
      _host(
        HeroSelect<int>(
          label: 'State',
          value: null,
          options: [
            for (var index = 0; index < 9; index++)
              HeroSelectOption(index, 'State $index'),
          ],
          onChanged: (value) => choice = value,
          presentation: HeroSelectPresentation.popover,
          popoverHeight: 150,
          optionHeight: 44,
          showPopoverScrollShadow: true,
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    final scroll = find.byType(SingleChildScrollView);
    final viewport = tester.getRect(scroll);
    final controller = tester.widget<SingleChildScrollView>(scroll).controller!;
    final gesture = await tester.startGesture(
      Offset(viewport.center.dx, viewport.bottom - 4),
    );
    var time = Duration.zero;
    for (final step in [8.0, 5.0, ...List.filled(24, 4.0), 2.0]) {
      time += const Duration(milliseconds: 16);
      await gesture.moveBy(Offset(0, -step), timeStamp: time);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.offset, closeTo(101, .5));
    // Keep the finger stationary at the end of this deliberate, slow drag.
    for (var sample = 0; sample < 8; sample++) {
      time += const Duration(milliseconds: 16);
      await gesture.moveBy(Offset.zero, timeStamp: time);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up(timeStamp: time);
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(101, .5));
    await tester.tapAt(Offset(viewport.center.dx, viewport.bottom - 2));
    await tester.pumpAndSettle();
    expect(choice, 5);
  }, variant: TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('an Android popover retains release velocity through a hold', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2.625;
    tester.view.physicalSize = const Size(2100, 1575);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      _host(
        HeroSelect<int>(
          label: 'State',
          value: null,
          options: [
            for (var index = 0; index < 9; index++)
              HeroSelectOption(index, 'State $index'),
          ],
          onChanged: (_) {},
          presentation: HeroSelectPresentation.popover,
          popoverHeight: 150,
          optionHeight: 44,
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    final scroll = find.byType(SingleChildScrollView);
    final viewport = tester.getRect(scroll);
    final controller = tester.widget<SingleChildScrollView>(scroll).controller!;
    final gesture = await tester.startGesture(
      Offset(viewport.center.dx, viewport.bottom - 8),
    );
    var timestamp = const Duration(milliseconds: 48);
    await tester.pump(timestamp);
    for (var move = 0; move < 26; move++) {
      const interval = Duration(milliseconds: 16);
      timestamp += interval;
      await gesture.moveBy(const Offset(0, -111 / 26), timeStamp: timestamp);
      await tester.pump(interval);
    }
    final heldOffset = controller.offset;
    const hold = Duration(milliseconds: 530);
    await tester.pump(hold);
    expect(controller.offset, heldOffset);
    await gesture.up(timeStamp: timestamp + hold);
    await tester.pumpAndSettle();

    expect(controller.offset - heldOffset, closeTo(19.4, 1));
  }, variant: TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'an Android popover moves immediately after interrupting a fling',
    (tester) async {
      const density = 2.625;
      tester.view.devicePixelRatio = density;
      tester.view.physicalSize = const Size(2100, 1575);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      int? choice;
      await tester.pumpWidget(
        _host(
          HeroSelect<int>(
            label: 'Country',
            value: null,
            options: [
              for (var index = 0; index < 12; index++)
                HeroSelectOption(index, 'Option $index'),
            ],
            onChanged: (value) => choice = value,
            presentation: HeroSelectPresentation.popover,
            popoverHeight: 150,
            optionHeight: 44,
          ),
        ),
      );
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      final scroll = find.byType(SingleChildScrollView);
      final controller = tester
          .widget<SingleChildScrollView>(scroll)
          .controller!;
      final viewport = tester.getRect(scroll);
      final first = await tester.startGesture(
        Offset(viewport.center.dx, viewport.bottom - 8),
      );
      const interval = Duration(milliseconds: 16);
      var timestamp = Duration.zero;
      for (var sample = 0; sample < 8; sample++) {
        timestamp += interval;
        await first.moveBy(const Offset(0, -10), timeStamp: timestamp);
        await tester.pump(interval);
      }
      final releaseOffset = controller.offset;
      await first.up(timeStamp: timestamp + interval);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(controller.offset, greaterThan(releaseOffset));
      final interrupted = await tester.startGesture(viewport.center);
      final restingOffset = controller.offset;
      await tester.pump(const Duration(milliseconds: 250));
      expect(controller.offset, restingOffset);

      await interrupted.moveBy(const Offset(0, -9 / density));
      await tester.pump();
      expect(controller.offset - restingOffset, closeTo(9 / density, .01));
      await interrupted.up();
      await tester.pumpAndSettle();
      expect(choice, isNull);
    },
    variant: TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'outside click keeps focus on an editor outside the Select focus scope',
    (tester) async {
      final editorFocus = FocusNode();
      addTearDown(editorFocus.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TextField(
                  focusNode: editorFocus,
                  decoration: const InputDecoration(labelText: 'Draft editor'),
                ),
                FocusScope(
                  child: HeroSelect<int>(
                    label: 'Status',
                    options: const [HeroSelectOption(1, 'Published')],
                    value: null,
                    onChanged: (_) {},
                    presentation: HeroSelectPresentation.popover,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(
        find.text('Select an option'),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text('Published'), findsOneWidget);
      await tester.tap(
        find.byType(EditableText),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text('Published'), findsNothing);
      expect(editorFocus.hasPrimaryFocus, isTrue);
    },
  );

  testWidgets('Select can reopen after its change callback throws', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final failure = StateError('change failure');
    final errors = <Object>[];
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          options: _options,
          value: null,
          focusNode: focus,
          useDialog: true,
          onChanged: (_) => throw failure,
        ),
      ),
    );
    await runZonedGuarded(() async {
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Square'));
      await tester.pumpAndSettle();
    }, (error, _) => errors.add(error));
    expect(errors, [same(failure)]);
    expect(find.text('Square'), findsNothing);
    expect(focus.hasPrimaryFocus, isTrue);
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsOneWidget);
  });

  test('the original Select presentation switch remains exhaustive', () {
    expect(HeroSelectPresentation.values.map(_legacyPresentationName), [
      'adaptive',
      'popover',
      'bottom sheet',
    ]);
  });

  testWidgets(
    'single dialog ignores disabled and repeated choices, emits a new typed choice, and restores focus',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final updates = <_Shape>[];
      var value = _Shape.circle;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) => HeroSelect<_Shape>(
              label: 'Shape',
              options: _options,
              value: value,
              focusNode: focus,
              useDialog: true,
              onChanged: (next) => setState(() {
                updates.add(next);
                value = next;
              }),
            ),
          ),
        ),
      );
      final dialog = find.byType(Dialog);
      Finder option(String label) =>
          find.descendant(of: dialog, matching: find.text(label));

      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      await tester.tap(option('Triangle'));
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
      expect(updates, isEmpty);

      await tester.tap(find.bySemanticsLabel('Close options'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(find.text('Circle'), findsOneWidget);
      expect(updates, isEmpty);
      expect(focus.hasFocus, isTrue);

      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      await tester.tap(option('Circle'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(updates, isEmpty);
      expect(focus.hasFocus, isTrue);

      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      await tester.tap(option('Square'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(updates, [_Shape.square]);
      expect(find.text('Square'), findsOneWidget);
      expect(focus.hasFocus, isTrue);
    },
  );

  testWidgets(
    'adaptive single-select presents for the platform and returns the typed choice',
    (tester) async {
      final updates = <_Shape>[];
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _host(
          HeroSelect<_Shape>(
            label: 'Shape',
            options: _options,
            value: null,
            focusNode: focus,
            onChanged: updates.add,
          ),
        ),
      );
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();

      final mobile =
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      expect(
        find.bySemanticsLabel(_sheetGrabberLabel),
        mobile ? findsOneWidget : findsNothing,
      );
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.text('Square'));
      await tester.pumpAndSettle();

      expect(updates, [_Shape.square]);
      expect(find.text('Square'), findsNothing);
      expect(focus.hasFocus, isTrue);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  for (final (name, presentation, useDialog) in [
    ('dialog', HeroSelectPresentation.adaptive, true),
    ('bottom sheet', HeroSelectPresentation.bottomSheet, false),
  ]) {
    testWidgets('$name uses the latest options when a held press ends', (
      tester,
    ) async {
      var options = _options;
      final updates = <_Shape>[];
      late StateSetter updateOwner;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setState) {
              updateOwner = setState;
              return HeroSelect<_Shape>(
                label: 'Shape',
                options: options,
                value: null,
                presentation: presentation,
                useDialog: useDialog,
                onChanged: updates.add,
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();

      final circle = find.text('Circle').hitTestable();
      final first = await tester.startGesture(tester.getCenter(circle));
      updateOwner(() {
        options = [
          const HeroSelectOption(_Shape.circle, 'Circle', enabled: false),
          ..._options.skip(1),
        ];
      });
      // The owner has rebuilt but its popup has not rendered the new options.
      await tester.pump();
      await first.up();
      await tester.pumpAndSettle();
      expect(updates, isEmpty);
      expect(circle, findsOneWidget);

      final square = find.text('Square').hitTestable();
      final second = await tester.startGesture(tester.getCenter(square));
      updateOwner(() {
        options = options
            .where((option) => option.value != _Shape.square)
            .toList();
      });
      await tester.pump();
      await second.up();
      await tester.pumpAndSettle();
      expect(updates, isEmpty);
      expect(circle, findsOneWidget);
      expect(square, findsNothing);

      updateOwner(() => options = _options);
      await tester.pumpAndSettle();
      final third = await tester.startGesture(tester.getCenter(square));
      updateOwner(() {
        options = [
          ..._options.take(2),
          const HeroSelectOption(_Shape.square, 'Square', closeOnPress: false),
        ];
      });
      await tester.pump();
      await third.up();
      await tester.pumpAndSettle();
      expect(updates, [_Shape.square]);
      expect(square, findsOneWidget);

      await tester.tap(circle);
      await tester.pumpAndSettle();
      expect(updates, [_Shape.square, _Shape.circle]);
      expect(circle, findsNothing);
    });
  }

  testWidgets('one outside click switches between anchored Selects', (
    tester,
  ) async {
    final right = FocusNode();
    final outside = FocusNode();
    addTearDown(right.dispose);
    addTearDown(outside.dispose);
    var clicks = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 240,
                child: HeroSelect<_Shape>(
                  label: 'First',
                  options: _options,
                  value: _Shape.circle,
                  presentation: HeroSelectPresentation.popover,
                  onChanged: (_) {},
                ),
              ),
              SizedBox(
                width: 240,
                child: HeroSelect<int>(
                  label: 'Second',
                  options: const [
                    HeroSelectOption(1, 'One'),
                    HeroSelectOption(2, 'Two'),
                  ],
                  value: 1,
                  focusNode: right,
                  presentation: HeroSelectPresentation.popover,
                  onChanged: (_) {},
                ),
              ),
              TextButton(
                focusNode: outside,
                onPressed: () {
                  clicks++;
                  outside.requestFocus();
                },
                child: const Text('Outside action'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Circle'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsOneWidget);

    await tester.tap(find.text('One'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsNothing);
    expect(find.text('Two'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Two'), findsNothing);
    expect(right.hasPrimaryFocus, isTrue);

    await tester.tap(find.text('One'), kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Outside action'),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(clicks, 1);
    expect(outside.hasPrimaryFocus, isTrue);
    expect(find.text('Two'), findsNothing);
  });

  testWidgets('popover arrow navigation skips a disabled option', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final updates = <_Shape>[];
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          options: _options,
          value: null,
          focusNode: focus,
          presentation: HeroSelectPresentation.popover,
          onChanged: updates.add,
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(updates, [_Shape.square]);
    expect(find.text('Square'), findsNothing);
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('adaptive Select uses a sheet for narrow Web touch', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _host(
        HeroSelect<_Shape>(
          label: 'Shape',
          options: _options,
          value: null,
          focusNode: focus,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.tap(
      find.text('Select an option'),
      kind: PointerDeviceKind.touch,
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Resize sheet'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsNothing);
    expect(focus.hasFocus, isTrue);
  }, skip: !kIsWeb);

  testWidgets('explicit dialog belongs to the root navigator', (tester) async {
    final root = GlobalKey<NavigatorState>();
    final nested = GlobalKey<NavigatorState>();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: root,
        home: Navigator(
          key: nested,
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (_) => Scaffold(
              body: HeroSelect<_Shape>(
                label: 'Shape',
                options: _options,
                value: null,
                useDialog: true,
                focusNode: focus,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    expect(root.currentState!.canPop(), isTrue);
    expect(nested.currentState!.canPop(), isFalse);
    root.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Square'), findsNothing);
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('sheet Select exposes the shared resize action', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroSelect<_Shape>(
            label: 'Shape',
            options: _options,
            value: null,
            presentation: HeroSelectPresentation.bottomSheet,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    final resize = find.bySemanticsLabel(_sheetGrabberLabel);
    final before = tester.getTopLeft(resize).dy;
    await tester.timedDrag(
      resize,
      const Offset(0, -180),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(resize).dy, lessThan(before));
  });

  testWidgets('removing Select under a newer route leaves that route intact', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    final updates = <_Shape>[];
    var visible = true;
    late VoidCallback removeTrigger;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              removeTrigger = () => setState(() => visible = false);
              return visible
                  ? HeroSelect<_Shape>(
                      label: 'Shape',
                      options: _options,
                      value: null,
                      presentation: HeroSelectPresentation.popover,
                      onChanged: updates.add,
                    )
                  : const Text('Home');
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    final observer = navigator.currentState!;
    observer.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('New page'))),
    );
    await tester.pumpAndSettle();
    removeTrigger();
    await tester.pumpAndSettle();
    expect(find.text('New page'), findsOneWidget);
    observer.pop();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Square'), findsNothing);
    expect(updates, isEmpty);
  });

  for (final (name, presentation, useDialog) in [
    ('dialog', HeroSelectPresentation.adaptive, true),
    ('bottom sheet', HeroSelectPresentation.bottomSheet, false),
    ('popover', HeroSelectPresentation.popover, false),
  ]) {
    testWidgets('removing the trigger retires its $name', (tester) async {
      final focus = FocusNode();
      final fallback = FocusNode();
      addTearDown(focus.dispose);
      addTearDown(fallback.dispose);
      final updates = <Set<_Shape>>[];
      late VoidCallback remove;
      var visible = true;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (_, setVisible) {
              remove = () => setVisible(() => visible = false);
              return Column(
                children: [
                  TextButton(
                    autofocus: true,
                    focusNode: fallback,
                    onPressed: () {},
                    child: const Text('Other action'),
                  ),
                  if (visible)
                    HeroSelect<_Shape>.multiple(
                      label: 'Shapes',
                      options: _options,
                      values: const {},
                      focusNode: focus,
                      presentation: presentation,
                      useDialog: useDialog,
                      onChangedMultiple: updates.add,
                    ),
                ],
              );
            },
          ),
        ),
      );
      final overlay = find.text('Square');
      await tester.tap(find.text('Select options'));
      await tester.pumpAndSettle();
      expect(overlay, findsOneWidget);

      // Remove the trigger while the modal still owns keyboard focus. Until
      // its route is gone, a stale option must not deliver a change.
      remove();
      await tester.pump();
      final staleOption = find.text('Square').hitTestable();
      if (staleOption.evaluate().isNotEmpty) {
        await tester.tap(staleOption);
      }
      await tester.pumpAndSettle();

      expect(updates, isEmpty);
      expect(overlay, findsNothing);
      expect(focus.hasFocus, isFalse);
      await tester.tap(find.text('Other action'));
      await tester.pumpAndSettle();
      expect(fallback.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (name, presentation, useDialog) in [
    ('dialog', HeroSelectPresentation.adaptive, true),
    ('bottom sheet', HeroSelectPresentation.bottomSheet, false),
    ('popover', HeroSelectPresentation.popover, false),
  ]) {
    for (final (uncontrolled, multiple) in const [
      (false, false),
      (false, true),
      (true, false),
      (true, true),
    ]) {
      final mode =
          '${uncontrolled ? 'uncontrolled ' : ''}${multiple ? 'multiple' : 'single'}';
      testWidgets('$mode $name honors the option dismissal setting', (
        tester,
      ) async {
        const options = [
          HeroSelectOption(_Shape.circle, 'Circle', closeOnPress: false),
          HeroSelectOption(
            _Shape.triangle,
            'Triangle',
            enabled: false,
            closeOnPress: true,
          ),
          HeroSelectOption(_Shape.square, 'Square', closeOnPress: true),
        ];
        final focus = FocusNode();
        addTearDown(focus.dispose);
        final updates = <Set<_Shape>>[];
        var values = <_Shape>{};
        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (_, setState) {
                void update(Set<_Shape> next) {
                  updates.add(next);
                  if (!uncontrolled) setState(() => values = next);
                }

                return multiple
                    ? HeroSelect<_Shape>.multiple(
                        label: 'Shape',
                        placeholder: 'Choose a shape',
                        options: options,
                        values: values,
                        uncontrolled: uncontrolled,
                        focusNode: focus,
                        presentation: presentation,
                        useDialog: useDialog,
                        onChangedMultiple: update,
                      )
                    : HeroSelect<_Shape>(
                        label: 'Shape',
                        placeholder: 'Choose a shape',
                        options: options,
                        value: values.firstOrNull,
                        uncontrolled: uncontrolled,
                        focusNode: focus,
                        presentation: presentation,
                        useDialog: useDialog,
                        onChanged: (value) => update({value}),
                      );
              },
            ),
          ),
        );

        await tester.tap(find.text('Choose a shape'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Triangle'));
        await tester.pumpAndSettle();
        expect(find.text('Square'), findsOneWidget);
        expect(updates, isEmpty);

        await tester.tap(find.text('Circle'));
        if (uncontrolled) expect(updates, isEmpty);
        await tester.pumpAndSettle();
        expect(find.text('Square'), findsOneWidget);
        expect(updates, [
          {_Shape.circle},
        ]);
        final selected = tester.getSemantics(find.text('Circle').last);
        expect(
          _hasFlag(selected.getSemanticsData(), SemanticsFlag.isSelected),
          isTrue,
        );

        await tester.tap(find.text('Square'));
        await tester.pumpAndSettle();
        expect(find.text('Triangle'), findsNothing);
        expect(updates, [
          {_Shape.circle},
          {if (multiple) _Shape.circle, _Shape.square},
        ]);
        expect(
          find.text(multiple ? 'Circle and Square' : 'Square'),
          findsOneWidget,
        );
        expect(focus.hasFocus, isTrue);
      });
    }

    testWidgets(
      'multiple $name exposes option state and restores the placeholder after clearing the last selection',
      (tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        var values = {_Shape.circle};
        final updates = <Set<_Shape>>[];
        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (_, setState) => HeroSelect<_Shape>.multiple(
                label: 'Shapes',
                options: _options,
                values: values,
                focusNode: focus,
                presentation: presentation,
                useDialog: useDialog,
                onChangedMultiple: (next) => setState(() {
                  updates.add(next);
                  values = next;
                }),
              ),
            ),
          ),
        );

        Finder option(String label) => find.text(label).last;
        void expectOption(
          String label, {
          required bool selected,
          bool enabled = true,
        }) {
          // Read the option's merged semantic node rather than matching a
          // label globally: the trigger can repeat the selected choice.
          final data = tester.getSemantics(option(label)).getSemanticsData();
          expect(data.label, label);
          expect(_hasFlag(data, SemanticsFlag.hasSelectedState), isTrue);
          expect(_hasFlag(data, SemanticsFlag.hasEnabledState), isTrue);
          expect(_hasFlag(data, SemanticsFlag.isSelected), selected);
          expect(_hasFlag(data, SemanticsFlag.isEnabled), enabled);
          expect(data.hasAction(SemanticsAction.tap), enabled);
        }

        await tester.tap(find.text('Circle'));
        await tester.pumpAndSettle();
        expectOption('Circle', selected: true);
        expectOption('Square', selected: false);
        expectOption('Triangle', selected: false, enabled: false);

        await tester.tap(option('Circle'));
        await tester.pumpAndSettle();
        expect(updates, [<_Shape>{}]);
        expect(() => updates.single.add(_Shape.square), throwsUnsupportedError);
        expectOption('Circle', selected: false);

        Future<void> dismiss() async {
          if (presentation == HeroSelectPresentation.popover) {
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          } else {
            await tester.tap(find.bySemanticsLabel('Close options'));
          }
          await tester.pumpAndSettle();
        }

        await dismiss();
        expect(find.text('Square'), findsNothing);
        expect(find.text('Select options'), findsOneWidget);
        expect(focus.hasFocus, isTrue);

        await tester.tap(find.text('Select options'));
        await tester.pumpAndSettle();
        expectOption('Circle', selected: false);
        expectOption('Square', selected: false);
        expectOption('Triangle', selected: false, enabled: false);
        expect(updates, [<_Shape>{}]);

        await tester.tap(option('Square'));
        await tester.pumpAndSettle();
        expect(updates, [
          <_Shape>{},
          {_Shape.square},
        ]);
        await dismiss();
        expect(find.text('Square'), findsOneWidget);
        expect(focus.hasFocus, isTrue);

        await tester.tap(find.text('Square'));
        await tester.pumpAndSettle();
        expectOption('Square', selected: true);
        expectOption('Circle', selected: false);
        expect(updates, [
          <_Shape>{},
          {_Shape.square},
        ]);
      },
    );
  }
}
