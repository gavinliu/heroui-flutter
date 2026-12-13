import 'dart:ui' show GestureSettings, SemanticsAction, SemanticsRole;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui/src/glass_view.dart' show HeroIosBlurView;
import 'package:heroui/src/sheet_body_pull.dart' show SheetBodyPan;

void main() {
  testWidgets('an undimmed sheet passes taps through the backdrop', (
    tester,
  ) async {
    _viewport(tester);
    var backgroundTaps = 0;
    final trigger = FocusNode();
    addTearDown(trigger.dispose);
    await _openSheet(
      tester,
      trigger: trigger,
      scope: (entry) => Stack(
        children: [
          entry,
          Align(
            alignment: Alignment.topRight,
            child: TextButton(
              onPressed: () => backgroundTaps++,
              child: const Text('Background action'),
            ),
          ),
        ],
      ),
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [.4],
        dimmed: false,
        dimBlur: HeroGlassTint.systemUltraThinMaterialDark,
        dimOpacity: .8,
        builder: (_, _) => const Center(child: Text('Undimmed sheet')),
      ),
    );

    expect(trigger.hasFocus, isTrue);
    expect(find.byType(BackdropFilter), findsNothing);
    await tester.tap(find.text('Background action'));
    await tester.pumpAndSettle();
    expect(backgroundTaps, 1);
    expect(find.text('Undimmed sheet'), findsOneWidget);
  });

  testWidgets(
    'the scrim fades between detents and blocks taps only once visible',
    (tester) async {
      const pixelRatio = 2.625;
      const window = Size(1080, 2424);
      const safeTop = 28.0;
      const safeBottom = 24.0;
      tester.view
        ..devicePixelRatio = pixelRatio
        ..physicalSize = window
        ..padding = const FakeViewPadding(
          top: safeTop * pixelRatio,
          bottom: safeBottom * pixelRatio,
        );
      addTearDown(tester.view.reset);
      final windowHeight = window.height / pixelRatio;
      double sizeFor(double detent) =>
          (windowHeight * detent + safeBottom) / (windowHeight - safeTop);
      var backgroundTaps = 0;
      const tint = Color(0xff0c608c);
      final controller = DraggableScrollableController();
      addTearDown(controller.dispose);
      await _openSheet(
        tester,
        scope: (entry) => SafeArea(
          bottom: false,
          child: Stack(
            children: [
              entry,
              Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  onPressed: () => backgroundTaps++,
                  child: const Text('Background action'),
                ),
              ),
            ],
          ),
        ),
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          detentController: controller,
          isDismissible: false,
          dimmedDetentIndex: 1,
          dimColor: tint,
          dimOpacity: .5,
          builder: (_, scroll) => ListView(
            controller: scroll,
            children: const [Text('Detent dimming')],
          ),
        ),
      );

      final background = tester.getCenter(find.text('Background action'));
      await tester.tapAt(background);
      await tester.pumpAndSettle();
      expect(backgroundTaps, 1);

      final scrim = find.byWidgetPredicate(
        (widget) => widget is ModalBarrier && (widget.color?.a ?? 0) > 0,
      );
      controller.jumpTo(sizeFor(.6));
      await tester.pumpAndSettle();
      final partialTint = tester.widget<ModalBarrier>(scrim).color!;
      expect(partialTint.withValues(alpha: 1), tint);
      expect(partialTint.a, closeTo(.25, .0001));
      await tester.tapAt(background);
      await tester.pumpAndSettle();
      expect(backgroundTaps, 1);

      controller.jumpTo(sizeFor(.8));
      await tester.pumpAndSettle();
      final fullTint = tester.widget<ModalBarrier>(scrim).color!;
      expect(fullTint.withValues(alpha: 1), tint);
      expect(fullTint.a, closeTo(.5, .0001));
      await tester.tapAt(background);
      await tester.pumpAndSettle();
      expect(backgroundTaps, 1);
      final android = defaultTargetPlatform == TargetPlatform.android;
      expect(controller.size, closeTo(sizeFor(android ? .4 : .8), .001));
      expect(find.text('Detent dimming'), findsOneWidget);

      controller.jumpTo(sizeFor(.4));
      await tester.pumpAndSettle();
      expect(scrim, findsNothing);
      await tester.tapAt(background);
      await tester.pumpAndSettle();
      expect(backgroundTaps, 2);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Android updates background accessibility and the grabber at rest',
    (tester) async {
      _viewport(tester);
      final semantics = tester.ensureSemantics();
      final extent = DraggableScrollableController();
      addTearDown(extent.dispose);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          detentController: extent,
          dimmedDetentIndex: 1,
          isDismissible: false,
          builder: (_, scroll) => ListView(controller: scroll),
        ),
      );
      final grabber = find.bySemanticsLabel('Drag handle');
      final background = find.semantics.byLabel('Open');
      final scrim = find.byWidgetPredicate(
        (widget) => widget is ModalBarrier && (widget.color?.a ?? 0) > 0,
      );
      expect(background, findsOne);

      final up = await tester.startGesture(tester.getCenter(grabber));
      await up.moveBy(const Offset(0, -34));
      await up.moveBy(const Offset(0, -36));
      await up.moveBy(const Offset(0, -120));
      await tester.pumpAndSettle();
      expect(extent.size, greaterThan(.4));
      expect(scrim, findsOneWidget);
      expect(background, findsOne);
      expect(
        tester.getSemantics(grabber).getSemanticsData().value,
        'Collapsed',
      );
      await up.moveBy(const Offset(0, -130));
      await tester.pumpAndSettle();
      expect(extent.size, closeTo(.8, .0001));
      expect(background, findsOne);
      await up.up();
      await tester.pumpAndSettle();
      expect(background, findsNothing);
      expect(tester.getSemantics(grabber).getSemanticsData().value, 'Expanded');

      final down = await tester.startGesture(tester.getCenter(grabber));
      await down.moveBy(const Offset(0, 34));
      await down.moveBy(const Offset(0, 36));
      await down.moveBy(const Offset(0, 255));
      await tester.pumpAndSettle();
      expect(extent.size, closeTo(.4, .0001));
      expect(scrim, findsNothing);
      expect(background, findsNothing);
      expect(tester.getSemantics(grabber).getSemanticsData().value, 'Expanded');
      await down.up();
      await tester.pumpAndSettle();
      expect(background, findsOne);
      expect(
        tester.getSemantics(grabber).getSemanticsData().value,
        'Collapsed',
      );
      final grabberNode = find.semantics.byLabel('Drag handle');
      tester.semantics.performAction(grabberNode, SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(background, findsNothing);
      tester.semantics.performAction(grabberNode, SemanticsAction.decrease);
      await tester.pumpAndSettle();
      expect(background, findsOne);
      semantics.dispose();
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('a scrim tap dismisses the lower sheet and its undimmed child', (
    tester,
  ) async {
    _viewport(tester);
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [.6],
        builder: (context, _) => Center(
          child: TextButton(
            onPressed: () => HeroBottomSheet.show<void>(
              context,
              detents: const [.4],
              dimmed: false,
              builder: (_, _) => const Center(child: Text('Undimmed child')),
            ),
            child: const Text('Open child'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open child'));
    await tester.pumpAndSettle();
    expect(find.text('Undimmed child'), findsOneWidget);

    await tester.tapAt(const Offset(400, 100));
    await tester.pumpAndSettle();
    expect(find.text('Undimmed child'), findsNothing);
    expect(find.text('Open child'), findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'a dim material follows the sheet and keeps the barrier dismissible',
    (tester) async {
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      final messenger = tester.binding.defaultBinaryMessenger;
      late MockStreamHandlerEventSink windowBlur;
      if (ios) {
        messenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          (_) async => null,
        );
        addTearDown(
          () => messenger.setMockMethodCallHandler(
            SystemChannels.platform_views,
            null,
          ),
        );
      } else {
        messenger.setMockStreamHandler(
          const EventChannel('dev.heroui/sheet_backdrop'),
          MockStreamHandler.inline(
            onListen: (_, events) {
              windowBlur = events;
              events.success(true);
            },
          ),
        );
      }
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.5],
          dimBlur: HeroGlassTint.systemUltraThinMaterialDark,
          dimOpacity: .4,
          builder: (_, _) => const Center(child: Text('Sheet body')),
        ),
      );

      final barrier = tester.widgetList<ModalBarrier>(
        find.byType(ModalBarrier),
      );
      if (ios) {
        expect(barrier.every((widget) => (widget.color?.a ?? 0) == 0), isTrue);
        final blur = tester.widget<HeroIosBlurView>(
          find.byType(HeroIosBlurView),
        );
        expect(blur.tint, HeroGlassTint.systemUltraThinMaterialDark);
        expect(blur.intensity, closeTo(40, .01));
      } else {
        expect(barrier.last.color!.toARGB32(), 0x2c484848);
        expect(find.byType(BackdropFilter), findsOneWidget);

        windowBlur.success(false);
        await tester.pumpAndSettle();
        final solid = tester.widgetList<ModalBarrier>(
          find.byType(ModalBarrier),
        );
        expect(solid.last.color!.toARGB32(), 0x66484848);
        expect(find.byType(BackdropFilter), findsNothing);
      }

      await tester.tapAt(const Offset(30, 30));
      if (ios) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final blur = tester.widget<HeroIosBlurView>(
          find.byType(HeroIosBlurView),
        );
        expect(blur.intensity, inExclusiveRange(0, 40));
      }
      await tester.pumpAndSettle();
      expect(find.text('Sheet body'), findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Android finishes closing the sheet after 200 milliseconds', (
    tester,
  ) async {
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [HeroSheetDetent.auto],
        builder: (context, _) => TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close sheet'),
        ),
      ),
    );
    final close = find.text('Close sheet');
    await tester.tap(close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(close, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 21));
    await tester.pump();
    expect(close, findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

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

  for (final footerPosition in HeroSheetFooterPosition.values) {
    testWidgets(
      'iOS accessibility follows changes to the ${footerPosition.name} footer',
      (tester) async {
        _viewport(tester);
        final semantics = tester.ensureSemantics();
        final showFooterLabel = ValueNotifier(true);
        final controller = DraggableScrollableController();
        var backgroundTaps = 0;
        addTearDown(showFooterLabel.dispose);
        addTearDown(controller.dispose);

        await _openSheet(
          tester,
          scope: (entry) => Stack(
            children: [
              entry,
              Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  onPressed: () => backgroundTaps++,
                  child: const Text('Background action'),
                ),
              ),
            ],
          ),
          (context) => HeroBottomSheet.show<void>(
            context,
            detents: const [.4, .8],
            dimmedDetentIndex: 1,
            detentController: controller,
            semanticLabel: 'Footer sheet',
            footerPosition: footerPosition,
            footer: ValueListenableBuilder(
              valueListenable: showFooterLabel,
              builder: (_, visible, child) => Semantics(
                container: true,
                label: visible ? 'Footer action' : null,
                child: child,
              ),
              child: const SizedBox(height: 48),
            ),
            builder: (_, scroll) => ListView(
              controller: scroll,
              children: const [Text('Sheet content')],
            ),
          ),
        );

        final background = find.semantics.byLabel('Background action');
        final footer = find.semantics.byLabel('Footer action');
        final tapPosition = tester.getCenter(find.text('Background action'));
        expect(background, findsOne);
        expect(footer, findsOne);
        await tester.tapAt(tapPosition);
        await tester.pumpAndSettle();
        expect(backgroundTaps, 1);

        controller.jumpTo(.8);
        await tester.pumpAndSettle();
        expect(background, findsOne);
        expect(footer, findsOne);
        showFooterLabel.value = false;
        await tester.pumpAndSettle();
        expect(background, findsNothing);
        expect(footer, findsNothing);

        controller.jumpTo(.4);
        await tester.pumpAndSettle();
        expect(background, findsNothing);
        await tester.tapAt(tapPosition);
        await tester.pumpAndSettle();
        expect(backgroundTaps, 2);

        showFooterLabel.value = true;
        controller.jumpTo(.8);
        await tester.pumpAndSettle();
        expect(background, findsOne);
        expect(footer, findsOne);
        await tester.tapAt(tapPosition);
        await tester.pumpAndSettle();
        expect(backgroundTaps, 2);
        expect(find.text('Sheet content'), findsNothing);
        semantics.dispose();
      },
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );
  }

  testWidgets(
    'iOS uses the top sheet to decide which background elements to expose',
    (tester) async {
      _viewport(tester);
      final semantics = tester.ensureSemantics();
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.6],
          semanticLabel: 'Parent sheet',
          builder: (context, _) => Center(
            child: TextButton(
              onPressed: () => HeroBottomSheet.show<void>(
                context,
                detents: const [.4],
                semanticLabel: 'Child sheet',
                footer: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close child'),
                ),
                builder: (_, _) => const Center(child: Text('Child contents')),
              ),
              child: const Text('Open child'),
            ),
          ),
        ),
      );

      final background = find.semantics.byLabel('Open');
      final parent = find.semantics.byLabel('Open child');
      expect(background, findsNothing);
      expect(parent, findsOne);
      await tester.tap(find.text('Open child'));
      await tester.pumpAndSettle();
      expect(background, findsOne);
      expect(parent, findsNothing);
      expect(find.semantics.byLabel('Close child'), findsOne);
      tester.semantics.performAction(
        find.semantics.byLabel('Child sheet'),
        SemanticsAction.dismiss,
      );
      await tester.pumpAndSettle();
      expect(background, findsNothing);
      expect(parent, findsOne);
      semantics.dispose();
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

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
    'an absolute footer overlaps the list and insets its last row',
    (tester) async {
      _viewport(tester);
      tester.view.padding = const FakeViewPadding(bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      final footerHeight = ValueNotifier<double>(60);
      addTearDown(footerHeight.dispose);
      const footer = ValueKey('Floating footer');
      final list = find.byType(ListView);
      late ScrollController controller;

      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.8],
          showDragHandle: false,
          borderRadius: BorderRadius.zero,
          footerPosition: HeroSheetFooterPosition.absolute,
          footer: ValueListenableBuilder(
            valueListenable: footerHeight,
            builder: (_, height, _) => SizedBox(key: footer, height: height),
          ),
          builder: (_, supplied) {
            controller = supplied;
            return ListView.builder(
              controller: supplied,
              itemExtent: 48,
              itemCount: 20,
              itemBuilder: (_, index) => Text('Row $index'),
            );
          },
        ),
      );

      final listBounds = tester.getRect(list);
      final footerBounds = tester.getRect(find.byKey(footer));
      expect(listBounds.bottom, footerBounds.bottom);
      expect(footerBounds.bottom, closeTo(576, 1));

      Future<void> scrollToEnd() async {
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomLeft(find.text('Row 19')).dy,
          closeTo(tester.getTopLeft(find.byKey(footer)).dy, .1),
        );
      }

      await scrollToEnd();
      final oldMaximum = controller.position.maxScrollExtent;
      footerHeight.value = 84;
      await tester.pumpAndSettle();
      expect(tester.getRect(list), listBounds);
      expect(controller.position.maxScrollExtent - oldMaximum, closeTo(24, .1));
      await scrollToEnd();

      tester.view.padding = const FakeViewPadding();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final keyboardTop =
          tester.view.physicalSize.height / tester.view.devicePixelRatio - 260;
      expect(
        tester.getBottomLeft(list).dy,
        tester.getBottomLeft(find.byKey(footer)).dy,
      );
      expect(
        tester.getBottomLeft(find.byKey(footer)).dy,
        lessThanOrEqualTo(keyboardTop),
      );
      await scrollToEnd();
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('a measured sheet counts the absolute footer once', (
    tester,
  ) async {
    _viewport(tester);
    const body = ValueKey('Measured body');
    const footer = ValueKey('Floating footer');
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [HeroSheetDetent.auto],
        showDragHandle: false,
        borderRadius: BorderRadius.zero,
        footerPosition: HeroSheetFooterPosition.absolute,
        footer: const SizedBox(key: footer, height: 48),
        builder: (_, _) => const SizedBox(key: body, height: 80),
      ),
    );

    expect(tester.getTopLeft(find.byKey(body)).dy, closeTo(472, 1));
    expect(tester.getBottomLeft(find.byKey(body)).dy, closeTo(552, 1));
    expect(tester.getTopLeft(find.byKey(footer)).dy, closeTo(552, 1));
    expect(tester.getBottomLeft(find.byKey(footer)).dy, closeTo(600, 1));
  });

  for (final (adjustment, viewportBottom, lastRowBottom) in [
    (HeroSheetContentInsetAdjustment.automatic, 576.0, 516.0),
    (HeroSheetContentInsetAdjustment.safeArea, 576.0, 576.0),
    (HeroSheetContentInsetAdjustment.footer, 600.0, 516.0),
    (HeroSheetContentInsetAdjustment.never, 600.0, 600.0),
  ]) {
    testWidgets(
      'absolute footer with ${adjustment.name} scroll insets',
      (tester) async {
        _viewport(tester);
        const safeArea = FakeViewPadding(bottom: 24);
        tester.view.padding = safeArea;
        tester.view.viewPadding = safeArea;
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
        const footer = ValueKey('Floating footer');
        late ScrollController controller;

        await _openSheet(
          tester,
          (context) => HeroBottomSheet.show<void>(
            context,
            detents: const [.8],
            showDragHandle: false,
            borderRadius: BorderRadius.zero,
            footer: const SafeArea(child: SizedBox(key: footer, height: 60)),
            footerPosition: HeroSheetFooterPosition.absolute,
            contentInsetAdjustment: adjustment,
            builder: (_, supplied) {
              controller = supplied;
              return ListView.builder(
                controller: supplied,
                itemExtent: 48,
                itemCount: 20,
                itemBuilder: (_, index) => Text('Row $index'),
              );
            },
          ),
        );

        expect(tester.getBottomLeft(find.byType(ListView)).dy, viewportBottom);
        expect(tester.getBottomLeft(find.byKey(footer)).dy, 576);
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(tester.getBottomLeft(find.text('Row 19')).dy, lastRowBottom);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }

  testWidgets('auto excludes an overlay without footer insets', (tester) async {
    _viewport(tester);
    const body = ValueKey('Measured body');
    const footer = ValueKey('Floating footer');
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [HeroSheetDetent.auto],
        showDragHandle: false,
        borderRadius: BorderRadius.zero,
        footer: const SizedBox(key: footer, height: 48),
        footerPosition: HeroSheetFooterPosition.absolute,
        contentInsetAdjustment: HeroSheetContentInsetAdjustment.safeArea,
        builder: (_, _) => const SizedBox(key: body, height: 80),
      ),
    );

    expect(tester.getTopLeft(find.byKey(body)).dy, closeTo(520, 1));
    expect(tester.getBottomLeft(find.byKey(body)).dy, closeTo(600, 1));
    expect(tester.getTopLeft(find.byKey(footer)).dy, closeTo(552, 1));
  });

  testWidgets('peek counts a footer that auto lets the body scroll beneath', (
    tester,
  ) async {
    _viewport(tester);
    const header = ValueKey('Header');
    const body = ValueKey('Measured body');
    const footer = ValueKey('Floating footer');
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [HeroSheetDetent.peek, HeroSheetDetent.auto, .9],
        showDragHandle: false,
        borderRadius: BorderRadius.zero,
        header: const SizedBox(key: header, height: 64),
        footerPosition: HeroSheetFooterPosition.absolute,
        contentInsetAdjustment: HeroSheetContentInsetAdjustment.never,
        footer: SizedBox(
          key: footer,
          height: 48,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => HeroBottomSheet.resize(context, 1),
              child: const Text('Expand'),
            ),
          ),
        ),
        builder: (_, _) => const SizedBox(key: body, height: 100),
      ),
    );

    final footerBounds = tester.getRect(find.byKey(footer));
    expect(tester.getTopLeft(find.byKey(header)).dy, closeTo(488, 1));
    expect(footerBounds.top, closeTo(552, 1));
    await tester.tap(find.text('Expand'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(header)).dy, closeTo(436, 1));
    expect(tester.getBottomLeft(find.byKey(body)).dy, closeTo(600, 1));
    expect(tester.getRect(find.byKey(footer)), footerBounds);
  });

  testWidgets('peek keeps an absolute footer visible when resizing', (
    tester,
  ) async {
    _viewport(tester);
    const header = ValueKey('Header');
    const footer = ValueKey('Floating footer');
    final list = find.byType(ListView);
    late ScrollController controller;
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [HeroSheetDetent.peek, .75],
        showDragHandle: false,
        borderRadius: BorderRadius.zero,
        header: const SizedBox(key: header, height: 64),
        footerPosition: HeroSheetFooterPosition.absolute,
        footer: SizedBox(
          key: footer,
          height: 48,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => HeroBottomSheet.resize(context, 1),
              child: const Text('Expand'),
            ),
          ),
        ),
        builder: (context, supplied) {
          controller = supplied;
          return ListView.builder(
            controller: supplied,
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 12,
            ),
            itemCount: 20,
            itemExtent: 48,
            itemBuilder: (_, index) => Text('Row $index'),
          );
        },
      ),
    );

    final pinned = tester.getRect(find.byKey(footer));
    expect(tester.getTopLeft(find.byKey(header)).dy, closeTo(488, 1));
    expect(list.hitTestable(), findsNothing);
    expect(pinned.top, closeTo(552, 1));
    await tester.tap(find.text('Expand'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(header)).dy, closeTo(150, 1));
    expect(tester.getRect(find.byKey(footer)), pinned);
    expect(tester.getBottomLeft(list).dy, pinned.bottom);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text('Row 19')).dy, closeTo(540, 1));
  });

  testWidgets('a single detent sheet scrolls and its handle dismisses it', (
    tester,
  ) async {
    _viewport(tester);
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [.5],
        builder: (_, controller) => ListView.builder(
          controller: controller,
          itemExtent: 48,
          itemCount: 20,
          itemBuilder: (_, index) => Text('Row $index'),
        ),
      ),
    );
    final list = find.byType(ListView);
    final controller = tester.widget<ListView>(list).controller!;
    await tester.drag(list, const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(100));

    final rect = tester.getRect(list);
    final handle = Offset(rect.center.dx, rect.top - 10);
    await tester.dragFrom(handle, const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(tester.getRect(list), rect);
    await tester.dragFrom(handle, const Offset(0, 195));
    await tester.pumpAndSettle();
    expect(list, findsNothing);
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
      expect(initialTop, closeTo(332, 1));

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

      final handle = find.bySemanticsLabel('Drag handle');
      await tester.timedDrag(
        handle,
        const Offset(0, 155),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(initialTop, 1));
      await tester.timedDrag(
        handle,
        const Offset(0, 100),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(initialTop, 1));
      await tester.timedDrag(
        handle,
        const Offset(0, 195),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      expect(header, findsNothing);
      semantics.dispose();
    },
  );

  testWidgets(
    'iOS hands the remaining window travel to a list after expanding',
    (tester) async {
      _viewport(tester);
      final extent = DraggableScrollableController();
      addTearDown(extent.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Transform.scale(
              scale: .8,
              child: DraggableScrollableSheet(
                controller: extent,
                initialChildSize: .4,
                minChildSize: .4,
                maxChildSize: .8,
                builder: (_, controller) => SheetBodyPan(
                  controller: controller,
                  extentController: extent,
                  iosWindowCoordinates: true,
                  child: ListView.builder(
                    controller: controller,
                    itemCount: 50,
                    itemExtent: 44,
                    itemBuilder: (_, index) => Text('Row $index'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      final distanceToTop = extent.sizeToPixels(.8) - extent.pixels;
      final drag = await tester.startGesture(tester.getCenter(list));
      await drag.moveBy(Offset(0, -distanceToTop - 35));
      await tester.pump();

      expect(extent.size, closeTo(.8, .001));
      expect(scroll.offset, closeTo(25, .01));
      await drag.cancel();
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'Android continues an upward list drag to the next sheet detent',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          header: const Text('Scroll detents'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemExtent: 44,
            itemCount: 24,
            itemBuilder: (_, index) => Text('Row $index'),
          ),
        ),
      );
      final header = find.text('Scroll detents');
      final top = tester.getTopLeft(header).dy;
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(ListView)),
      );
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(0, -5));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getTopLeft(header).dy, top);
      await gesture.moveBy(const Offset(0, -5));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(0, -70));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getTopLeft(header).dy, closeTo(top - 70, 1));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(top - 240, 1));
      final scroll = tester.widget<ListView>(find.byType(ListView)).controller!;
      expect(scroll.offset, 0);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'the body scrolls in place when scrolling does not expand the sheet',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          scrollingExpandsSheet: false,
          header: const Text('Routes'),
          footer: const Text('Reserve'),
          builder: (_, controller) => ScrollConfiguration(
            behavior: const MaterialScrollBehavior().copyWith(
              overscroll: false,
            ),
            child: ListView.builder(
              controller: controller,
              itemCount: 40,
              itemExtent: 48,
              itemBuilder: (_, index) => Text('Route $index'),
            ),
          ),
        ),
      );
      final header = find.text('Routes');
      final footer = find.text('Reserve');
      final list = find.byType(ListView);
      final controller = tester.widget<ListView>(list).controller!;
      final lowTop = tester.getTopLeft(header).dy;
      final footerTop = tester.getTopLeft(footer).dy;

      final gesture = await tester.startGesture(tester.getCenter(list));
      const interval = Duration(milliseconds: 16);
      for (var sample = 1; sample <= 12; sample++) {
        await tester.pump(interval);
        await gesture.moveBy(
          const Offset(0, -10),
          timeStamp: interval * sample,
        );
      }
      await tester.pump();
      final releaseOffset = controller.offset;
      expect(releaseOffset, greaterThan(80));
      await gesture.up(timeStamp: interval * 12);
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(releaseOffset));
      expect(tester.getTopLeft(header).dy, closeTo(lowTop, 1));
      expect(tester.getTopLeft(footer).dy, closeTo(footerTop, 1));

      controller.jumpTo(0);
      await tester.pump();
      await tester.timedDrag(
        header,
        const Offset(0, -230),
        const Duration(milliseconds: 480),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(lowTop - 240, 1));

      await tester.timedDrag(
        list,
        const Offset(0, 190),
        const Duration(milliseconds: 360),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(lowTop, 1));
      expect(controller.offset, closeTo(0, .1));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'a non-draggable sheet follows platform scroll and resize behavior',
    (tester) async {
      _viewport(tester);
      final extent = DraggableScrollableController();
      addTearDown(extent.dispose);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          detentController: extent,
          draggable: false,
          header: const Text('Locked sheet'),
          footer: Builder(
            builder: (context) => TextButton(
              onPressed: () => HeroBottomSheet.resize(context, 1),
              child: const Text('Expand by button'),
            ),
          ),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemCount: 40,
            itemExtent: 45,
            itemBuilder: (_, row) => Text('Row $row'),
          ),
        ),
      );

      final title = find.text('Locked sheet');
      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      final low = tester.getTopLeft(title).dy;
      if (defaultTargetPlatform == TargetPlatform.android) {
        expect(low, closeTo(392, .01));
      }
      expect(find.bySemanticsLabel('Resize sheet'), findsNothing);
      expect(find.bySemanticsLabel('Drag handle'), findsNothing);
      await tester.timedDrag(
        title,
        const Offset(0, -230),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title).dy, low);

      final bodyPan = await tester.startGesture(tester.getCenter(list));
      const interval = Duration(milliseconds: 16);
      for (var sample = 1; sample <= 12; sample++) {
        await tester.pump(interval);
        await bodyPan.moveBy(
          const Offset(0, -10),
          timeStamp: interval * sample,
        );
      }
      final releaseOffset = scroll.offset;
      await bodyPan.up(timeStamp: interval * 12);
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(30));
      if (defaultTargetPlatform == TargetPlatform.android) {
        expect(scroll.offset, closeTo(releaseOffset, .01));
      }
      expect(extent.size, closeTo(.4, .0001));
      await tester.tap(find.text('Expand by button'));
      await tester.pumpAndSettle();
      expect(extent.size, closeTo(.8, .0001));

      scroll.jumpTo(0);
      await tester.pump();
      await tester.timedDrag(
        list,
        const Offset(0, 230),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      expect(
        extent.size,
        closeTo(defaultTargetPlatform == TargetPlatform.iOS ? .4 : .8, .0001),
      );
      extent.jumpTo(.4);
      await tester.pumpAndSettle();
      await tester.timedDrag(
        list,
        const Offset(0, 170),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title).dy, low);
      await tester.tapAt(const Offset(400, 72));
      await tester.pumpAndSettle();
      expect(title, findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.linux,
    }),
  );

  testWidgets(
    'a locked Android sheet consumes the first physical move past touch slop',
    (tester) async {
      _viewport(tester);
      const density = 2.625;
      tester.view
        ..devicePixelRatio = density
        ..physicalSize = const Size(2100, 1575)
        ..gestureSettings = const GestureSettings(physicalTouchSlop: 21);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          draggable: false,
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemCount: 40,
            itemExtent: 45,
            itemBuilder: (_, row) => Text('Row $row'),
          ),
        ),
      );
      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      final x = tester.getCenter(list).dx;
      const startOffset = 70.0;
      for (final (direction, origin) in [(-1, 1290.75), (1, 1290.25)]) {
        scroll.jumpTo(startOffset);
        await tester.pump();
        final gesture = await tester.startGesture(Offset(x, origin / density));
        for (final (distance, expectedPixels) in [
          (21.4, 0),
          (22.05, 0),
          (29.5, 7),
          (45.0, 23),
        ]) {
          await gesture.moveTo(
            Offset(x, (origin + direction * distance) / density),
          );
          await tester.pump();
          expect(
            (scroll.offset - startOffset) * density,
            closeTo(-direction * expectedPixels, .001),
          );
        }
        await gesture.up();
        await tester.pumpAndSettle();
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'a non-draggable sheet with a plain body animates API detent changes',
    (tester) async {
      _viewport(tester);
      var index = 0;
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          draggable: false,
          header: const Text('Plain sheet'),
          builder: (context, _) => Center(
            child: TextButton(
              onPressed: () =>
                  HeroBottomSheet.resize(context, index = 1 - index),
              child: const Text('Change detent'),
            ),
          ),
        ),
      );

      final header = find.text('Plain sheet');
      final control = find.text('Change detent');
      final controlElement = tester.element(control);
      final low = tester.getTopLeft(header).dy;
      await tester.tap(control);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getTopLeft(header).dy, inExclusiveRange(low - 240, low));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(low - 240, .01));
      expect(tester.element(control), same(controlElement));
      await tester.tap(control);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(low, .01));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Android compares physical touch coordinates at the list drag threshold',
    (tester) async {
      _viewport(tester);
      const density = 2.625;
      tester.view.devicePixelRatio = density;
      tester.view.physicalSize = const Size(2100, 1575);
      final extent = DraggableScrollableController();
      addTearDown(extent.dispose);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          detentController: extent,
          header: const Text('Scroll detents'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemCount: 30,
            itemExtent: 44,
            itemBuilder: (_, index) => Text('Row $index'),
          ),
        ),
      );
      final title = find.text('Scroll detents');
      final top = tester.getTopLeft(title).dy;
      final center = tester.getCenter(find.byType(ListView));
      final row = (center.dy * density).floor();
      const step = 21.47 / density;
      for (final fraction in [.75, 0.0]) {
        final drag = await tester.startGesture(
          Offset(center.dx, (row + fraction) / density),
        );
        await drag.moveBy(const Offset(0, -step));
        await tester.pump();
        expect(tester.getTopLeft(title).dy, top);

        await drag.moveBy(const Offset(0, -step));
        await tester.pump();
        expect(
          tester.getTopLeft(title).dy,
          closeTo(fraction == 0 ? top - step : top, .01),
        );

        await drag.moveBy(const Offset(0, -step));
        await tester.pump();
        expect(
          tester.getTopLeft(title).dy,
          closeTo(fraction == 0 ? top - 2 * step : top - step, .01),
        );
        await drag.cancel();
        await tester.pumpAndSettle();
        extent.jumpTo(.4);
        await tester.pumpAndSettle();
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android settles a drag captured after the finger leaves the list',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.5, .85],
          header: const Text('Travel options'),
          footer: const Text('Ride details'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemCount: 30,
            itemExtent: 44,
            itemBuilder: (_, index) => Text('Option $index'),
          ),
        ),
      );
      final title = find.text('Travel options');
      final initialTop = tester.getTopLeft(title).dy;
      final list = find.byType(ListView);

      Future<double> dragFrom(Offset start) async {
        final drag = await tester.startGesture(start);
        var time = Duration.zero;
        const interval = Duration(milliseconds: 85);
        for (final dy in [-65.0, -65.0, -40.0]) {
          time += interval;
          await tester.pump(interval);
          await drag.moveBy(Offset(0, dy), timeStamp: time);
        }
        await tester.pump();
        final travel = initialTop - tester.getTopLeft(title).dy;
        const hold = Duration(milliseconds: 460);
        await tester.pump(hold);
        await drag.up(timeStamp: time + hold);
        await tester.pumpAndSettle();
        return travel;
      }

      expect(
        await dragFrom(tester.getTopLeft(list) + const Offset(100, 45)),
        closeTo(40, 1),
      );
      expect(tester.getTopLeft(title).dy, closeTo(initialTop, 1));
      expect(await dragFrom(tester.getCenter(title)), closeTo(40, 1));
      expect(tester.getTopLeft(title).dy, closeTo(initialTop, 1));
      expect(
        await dragFrom(tester.getCenter(find.text('Ride details'))),
        closeTo(40, 1),
      );
      expect(tester.getTopLeft(title).dy, closeTo(initialTop, 1));
      expect(
        await dragFrom(tester.getTopLeft(list) + const Offset(100, 170)),
        closeTo(105, 1),
      );
      expect(tester.getTopLeft(title).dy, closeTo(initialTop - 210, 1));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android flings with the sheet movement included in the touch samples',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemExtent: 44,
            itemCount: 100,
            itemBuilder: (_, index) => Text('Row $index'),
          ),
        ),
      );

      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      final drag = await tester.startGesture(tester.getCenter(list));
      const frame = Duration(milliseconds: 16);
      for (var sample = 1; sample <= 28; sample++) {
        await tester.pump(frame);
        await drag.moveBy(const Offset(0, -10), timeStamp: frame * sample);
      }
      await tester.pump();
      expect(scroll.offset, closeTo(30, .01));

      await drag.up(timeStamp: frame * 28);
      await tester.pumpAndSettle();
      // The first four samples in the release window move up with the sheet,
      // giving a 402 px/s fling and 39 more pixels in the list.
      expect(scroll.offset, closeTo(69, 1));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android stops the first list fling after selecting a half-expanded stop',
    (tester) async {
      _viewport(tester);
      final rowCount = ValueNotifier(100);
      addTearDown(rowCount.dispose);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          initialDetentIndex: 1,
          builder: (_, controller) => ValueListenableBuilder<int>(
            valueListenable: rowCount,
            builder: (_, count, _) => ListView.builder(
              controller: controller,
              itemExtent: 44,
              itemCount: count,
              itemBuilder: (_, index) => Text('Row $index'),
            ),
          ),
        ),
      );

      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      scroll.jumpTo(1000);
      await tester.pumpAndSettle();

      Future<double> downwardFling() async {
        final drag = await tester.startGesture(tester.getCenter(list));
        const frame = Duration(milliseconds: 16);
        for (var sample = 1; sample <= 12; sample++) {
          await tester.pump(frame);
          await drag.moveBy(const Offset(0, 10), timeStamp: frame * sample);
        }
        final releaseOffset = scroll.offset;
        await drag.up(timeStamp: frame * 12);
        await tester.pumpAndSettle();
        return releaseOffset - scroll.offset;
      }

      expect(await downwardFling(), closeTo(0, .01));
      expect(await downwardFling(), greaterThan(40));
      rowCount.value = 104;
      await tester.pumpAndSettle();
      expect(await downwardFling(), closeTo(0, .01));
      expect(await downwardFling(), greaterThan(40));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android passes the remainder of the upward detent drag to its list',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          header: const Text('Scroll detents'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemExtent: 44,
            itemCount: 24,
            itemBuilder: (_, index) => Text('Row $index'),
          ),
        ),
      );
      final header = find.text('Scroll detents');
      final initialTop = tester.getTopLeft(header).dy;
      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      final drag = await tester.startGesture(tester.getCenter(list));

      await drag.moveBy(const Offset(0, -10));
      await tester.pump();
      await drag.moveBy(const Offset(0, -215));
      await tester.pump();
      expect(tester.getTopLeft(header).dy, closeTo(initialTop - 215, 1));
      expect(scroll.offset, 0);

      await drag.moveBy(const Offset(0, -75));
      await tester.pump();
      final expandedTop = tester.getTopLeft(header).dy;
      expect(expandedTop, closeTo(initialTop - 240, 1));
      expect(scroll.offset, closeTo(50, 1));

      await drag.moveBy(const Offset(0, 80));
      await tester.pump();
      expect(scroll.offset, 0);
      expect(tester.getTopLeft(header).dy, expandedTop);

      await drag.moveBy(const Offset(0, 20));
      await tester.pump();
      expect(tester.getTopLeft(header).dy, closeTo(expandedTop + 20, 1));
      await drag.up();
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android expands the sheet before moving a list that is already scrolled',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          header: const Text('Scroll detents'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemExtent: 44,
            itemCount: 24,
            itemBuilder: (_, index) => Text('Row $index'),
          ),
        ),
      );
      final header = find.text('Scroll detents');
      final initialTop = tester.getTopLeft(header).dy;
      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      scroll.jumpTo(70);
      await tester.pump();
      final drag = await tester.startGesture(tester.getCenter(list));
      await drag.moveBy(const Offset(0, -10));
      await tester.pump();

      await drag.moveBy(const Offset(0, -75));
      await tester.pump();
      expect(tester.getTopLeft(header).dy, closeTo(initialTop - 75, 1));
      expect(scroll.offset, closeTo(70, 1));

      await drag.moveBy(const Offset(0, -200));
      await tester.pump();
      expect(tester.getTopLeft(header).dy, closeTo(initialTop - 240, 1));
      expect(scroll.offset, closeTo(105, 1));

      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(initialTop - 240, 1));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android sheet lists use the platform fling slowdown at the expanded stop',
    (tester) async {
      _viewport(tester);
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(2100, 1575);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          initialDetentIndex: 1,
          header: const Text('People'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemExtent: 56,
            itemCount: 30,
            itemBuilder: (_, index) => Text('Person ${index + 1}'),
          ),
        ),
      );
      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      final header = find.text('People');
      final expandedTop = tester.getTopLeft(header).dy;

      for (final direction in [1, -1]) {
        scroll.jumpTo(400);
        await tester.pump();
        final drag = await tester.startGesture(tester.getCenter(list));
        const interval = Duration(milliseconds: 16);
        var elapsed = Duration.zero;
        for (var move = 0; move < 7; move++) {
          elapsed += interval;
          await tester.pump(interval);
          await drag.moveBy(
            Offset(0, -direction * 252 / 7 / 2.625),
            timeStamp: elapsed,
          );
        }
        final heldOffset = scroll.offset;
        const hold = Duration(milliseconds: 550);
        await tester.pump(hold);
        expect(scroll.offset, heldOffset);
        await drag.up(timeStamp: elapsed + hold);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          (scroll.offset - heldOffset) * 2.625,
          closeTo(direction * 358, 3),
        );
        await tester.pumpAndSettle();
        expect(
          (scroll.offset - heldOffset) * 2.625,
          closeTo(direction * 389, 3),
        );
        expect(tester.getTopLeft(header).dy, expandedTop);
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android keeps its list fling trajectory when the content extent grows',
    (tester) async {
      _viewport(tester);
      final rowCount = ValueNotifier(100);
      addTearDown(rowCount.dispose);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          initialDetentIndex: 1,
          builder: (_, controller) => ValueListenableBuilder<int>(
            valueListenable: rowCount,
            builder: (_, count, _) => ListView.builder(
              controller: controller,
              itemExtent: 44,
              itemCount: count,
              itemBuilder: (_, index) => Text('Row $index'),
            ),
          ),
        ),
      );
      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      Future<double> fling({
        bool appendBeforeRelease = false,
        bool appendAfterRelease = false,
      }) async {
        scroll.jumpTo(500);
        await tester.pump();
        final drag = await tester.startGesture(tester.getCenter(list));
        const frame = Duration(milliseconds: 16);
        for (var sample = 1; sample <= 12; sample++) {
          await tester.pump(frame);
          await drag.moveBy(const Offset(0, -18), timeStamp: frame * sample);
        }
        if (appendBeforeRelease) {
          rowCount.value += 4;
          await tester.pump();
        }
        await drag.up(timeStamp: frame * 12);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 96));
        if (appendAfterRelease) rowCount.value += 4;
        await tester.pumpAndSettle();
        return scroll.offset;
      }

      final offset = await fling();
      expect(await fling(appendBeforeRelease: true), closeTo(offset, .01));
      expect(await fling(appendAfterRelease: true), closeTo(offset, .01));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android settles a scrolled sheet using the last downward drag speed',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          initialDetentIndex: 1,
          header: const Text('Scroll detents'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemExtent: 44,
            itemCount: 24,
            itemBuilder: (_, index) => Text('Row $index'),
          ),
        ),
      );
      final header = find.text('Scroll detents');
      final expandedTop = tester.getTopLeft(header).dy;
      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;

      Future<double> dragAndHold(double step) async {
        scroll.jumpTo(46);
        await tester.pump();
        final drag = await tester.startGesture(
          tester.getTopLeft(list) + const Offset(100, 45),
        );
        var elapsed = Duration.zero;
        const interval = Duration(milliseconds: 30);
        for (var distance = 0.0; distance < 132; distance += step) {
          elapsed += interval;
          await tester.pump(interval);
          await drag.moveBy(Offset(0, step), timeStamp: elapsed);
        }
        const hold = Duration(milliseconds: 400);
        await tester.pump(hold);
        expect(scroll.offset, 0);
        final heldTop = tester.getTopLeft(header).dy;
        expect(heldTop, inExclusiveRange(expandedTop + 50, expandedTop + 110));
        await drag.up(timeStamp: elapsed + hold);
        await tester.pump();
        return heldTop;
      }

      final slowRelease = await dragAndHold(3);
      expect(slowRelease, closeTo(expandedTop + 78, 1));
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        tester.getTopLeft(header).dy,
        closeTo(expandedTop + (slowRelease - expandedTop) * .31, 3),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(expandedTop, 1));

      final fastRelease = await dragAndHold(5);
      expect(fastRelease, closeTo(expandedTop + 80, 1));
      await tester.pump(const Duration(milliseconds: 60));
      final collapsedTop = expandedTop + 240;
      expect(
        tester.getTopLeft(header).dy,
        closeTo(fastRelease + (collapsedTop - fastRelease) * .64, 4),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(collapsedTop, 1));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'iOS stretches a scrolled list without lowering its sheet in the same drag',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          initialDetentIndex: 1,
          header: const Text('Scroll detents'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            physics: const BouncingScrollPhysics(),
            itemExtent: 44,
            itemCount: 24,
            itemBuilder: (_, index) => Text('Row $index'),
          ),
        ),
      );
      final header = find.text('Scroll detents');
      final top = tester.getTopLeft(header).dy;
      final list = find.byType(ListView);
      final scroll = tester.widget<ListView>(list).controller!;
      scroll.jumpTo(66);
      await tester.pump();

      Future<TestGesture> dragList(double distance) async {
        final drag = await tester.startGesture(
          tester.getTopLeft(list) + const Offset(100, 50),
        );
        for (var step = 0; step < 12; step++) {
          await drag.moveBy(Offset(0, distance / 12));
          await tester.pump(const Duration(milliseconds: 16));
        }
        return drag;
      }

      final returningDrag = await dragList(235);
      final viewport = scroll.position.viewportDimension;
      const pull = (235 - 10 - 66) * .55;
      final stretch = viewport * pull / (viewport + pull);
      expect(scroll.offset, closeTo(-stretch, 1));
      expect(tester.getTopLeft(header).dy, closeTo(top, 1));
      await returningDrag.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(scroll.offset, closeTo(-stretch * .41, 2));
      expect(tester.getTopLeft(header).dy, closeTo(top, 1));
      await tester.pumpAndSettle();
      expect(scroll.offset, closeTo(0, .01));
      expect(tester.getTopLeft(header).dy, closeTo(top, 1));
      final collapse = await dragList(190);
      await collapse.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(top + 240, 1));
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'Android handles return with the system curve and change stops on a fling',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.4, .8],
          header: const Text('Handle drag sheet'),
          builder: (_, controller) => ListView.builder(
            controller: controller,
            itemExtent: 44,
            itemCount: 24,
            itemBuilder: (_, index) => Text('Row $index'),
          ),
        ),
      );
      final handle = find.bySemanticsLabel('Drag handle');
      final header = find.text('Handle drag sheet');
      final collapsed = tester.getTopLeft(header).dy;
      final expanded = collapsed - 240;

      Future<double> drag(double delta, {Duration hold = Duration.zero}) async {
        final initialTop = tester.getTopLeft(header).dy;
        final gesture = await tester.startGesture(tester.getCenter(handle));
        const interval = Duration(milliseconds: 20);
        var time = Duration.zero;
        for (var sample = 0; sample < 20; sample++) {
          time += interval;
          await tester.pump(interval);
          await gesture.moveBy(Offset(0, delta), timeStamp: time);
          if (sample == 5) {
            await tester.pump();
            expect(tester.getTopLeft(header).dy, initialTop);
          }
        }
        await tester.pump(hold);
        final held = tester.getTopLeft(header).dy;
        await gesture.up(timeStamp: time + hold);
        await tester.pump();
        return held;
      }

      final held = await drag(-5, hold: const Duration(milliseconds: 400));
      expect(held, inExclusiveRange(collapsed - 120, collapsed - 35));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getTopLeft(header).dy,
        closeTo(collapsed - (collapsed - held) * .12, 2),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(collapsed, 1));

      expect(await drag(-5), greaterThan(collapsed - 120));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(expanded, 1));
      expect(await drag(5), lessThan(expanded + 120));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, closeTo(collapsed, 1));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android uses physical pixels to choose a stop after a held drag',
    (tester) async {
      const density = 2.625;
      tester.view
        ..devicePixelRatio = density
        ..physicalSize = const Size(1080, 2424)
        ..padding = const FakeViewPadding(top: 142, bottom: 63);
      addTearDown(tester.view.reset);
      final controller = DraggableScrollableController();
      addTearDown(controller.dispose);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.5, .7, .9],
          initialDetentIndex: 2,
          scrollable: false,
          detentController: controller,
          builder: (_, _) => const SizedBox(
            height: 300,
            child: Center(child: Text('Drag the sheet body')),
          ),
        ),
      );
      final body = find.text('Drag the sheet body');
      final highest = controller.pixels;
      for (final distance in [504, 505]) {
        final start = tester.getCenter(body);
        final gesture = await tester.startGesture(start);
        const interval = Duration(milliseconds: 80);
        var elapsed = Duration.zero;
        for (final move in [16, 32, 60, 82, 110, 150, 250, 395, distance]) {
          elapsed += interval;
          await gesture.moveTo(
            start + Offset(0, move / density),
            timeStamp: elapsed,
          );
          await tester.pump(interval);
        }
        const hold = Duration(seconds: 1);
        await tester.pump(hold);
        expect(
          (highest - controller.pixels) * density,
          closeTo(distance - 110, .01),
        );
        await gesture.up(timeStamp: elapsed + hold);
        await tester.pumpAndSettle();
        expect(
          (highest - controller.pixels) * density,
          closeTo(distance == 504 ? 0 : 484, 1),
        );
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'an Android handle tap cycles its stops and dismisses a single stop',
    (tester) async {
      _viewport(tester);
      var detents = [.4, .6, .8];
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: detents,
          header: const Text('Tap handle'),
          builder: (_, controller) => ListView(
            controller: controller,
            children: const [Text('Content')],
          ),
        ),
      );
      final header = find.text('Tap handle');
      final handle = find.bySemanticsLabel('Drag handle');
      final collapsed = tester.getTopLeft(header).dy;
      await tester.tapAt(tester.getCenter(handle) + const Offset(100, 0));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(header).dy, collapsed);
      for (final (shift, value) in [
        (120, 'Detent 2 of 3'),
        (240, 'Expanded'),
        (0, 'Collapsed'),
      ]) {
        await tester.tap(handle);
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(header).dy, closeTo(collapsed - shift, 1));
        expect(tester.getSemantics(handle).getSemanticsData().value, value);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      detents = [.4];
      tester.view.viewInsets = const FakeViewPadding(bottom: 180);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(
        tester.getRect(header).topCenter - const Offset(0, 16),
      );
      await tester.pumpAndSettle();
      expect(header, findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'sheet handles project a fast downward release differently on each platform',
    (tester) async {
      _viewport(tester);
      final platform = defaultTargetPlatform;
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.5, .7, .9],
          builder: (_, controller) => ListView(
            controller: controller,
            children: const [Text('Release sheet')],
          ),
        ),
      );
      final handle = find.bySemanticsLabel(
        platform == TargetPlatform.android ? 'Drag handle' : 'Resize sheet',
      );
      await tester.fling(handle, const Offset(0, 75), 650);
      await tester.pumpAndSettle();
      expect(
        find.text('Release sheet'),
        platform == TargetPlatform.android ? findsNothing : findsOneWidget,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('an Android sheet can be caught and moved while rebounding', (
    tester,
  ) async {
    _viewport(tester);
    var presses = 0;
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [.5, .7, .9],
        scrollable: false,
        builder: (_, _) => Padding(
          padding: const EdgeInsets.only(top: 40),
          child: TextButton(
            onPressed: () => presses++,
            child: const Text('Body action'),
          ),
        ),
      ),
    );
    final action = find.text('Body action');
    double position() => tester.getTopLeft(action).dy;
    final resting = position();
    final start = tester.getCenter(action);
    final pull = await tester.startGesture(start);
    for (final (index, distance) in [35.0, 65.0, 195.0].indexed) {
      await pull.moveTo(
        start + Offset(0, distance),
        timeStamp: Duration(milliseconds: 120 * (index + 1)),
      );
      await tester.pump();
    }
    expect(position(), closeTo(resting + 130, .01));
    await pull.up(timeStamp: const Duration(milliseconds: 640));
    await tester.pump(const Duration(milliseconds: 55));
    final caught = position();
    expect(caught, inExclusiveRange(resting + 5, resting + 130));

    final touch = await tester.createGesture();
    await touch.down(
      tester.getCenter(action),
      timeStamp: const Duration(milliseconds: 695),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(position(), closeTo(caught, .01));
    await touch.moveBy(
      const Offset(0, 4),
      timeStamp: const Duration(milliseconds: 995),
    );
    await tester.pump();
    expect(position(), closeTo(caught + 4, .01));

    await touch.up(timeStamp: const Duration(milliseconds: 1275));
    await tester.pumpAndSettle();
    expect(position(), closeTo(resting, .01));
    expect(presses, 0);
    await tester.tap(action);
    expect(presses, 1);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Android lets a second drag interrupt a snap to a detent', (
    tester,
  ) async {
    _viewport(tester);
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [.5, .7, .9],
        scrollable: false,
        builder: (_, _) => const Padding(
          padding: EdgeInsets.all(40),
          child: Text('Detent sheet'),
        ),
      ),
    );
    final title = find.text('Detent sheet');
    double sheetTop() => tester.getTopLeft(title).dy;
    final resting = sheetTop();
    final start = tester.getCenter(title);
    final up = await tester.startGesture(start);
    for (final (index, distance) in [35.0, 65.0, 145.0].indexed) {
      await up.moveTo(
        start - Offset(0, distance),
        timeStamp: Duration(milliseconds: 120 * (index + 1)),
      );
      await tester.pump();
    }
    expect(sheetTop(), closeTo(resting - 80, .01));
    await up.up(timeStamp: const Duration(milliseconds: 640));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 55));
    final caught = sheetTop();
    expect(caught, inExclusiveRange(resting - 120, resting - 80));

    final down = await tester.createGesture();
    await down.down(
      tester.getCenter(title),
      timeStamp: const Duration(milliseconds: 695),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(sheetTop(), closeTo(caught, .01));
    await down.moveBy(
      const Offset(0, 4),
      timeStamp: const Duration(milliseconds: 995),
    );
    await tester.pump();
    expect(sheetTop(), closeTo(caught + 4, .01));
    await down.moveBy(
      const Offset(0, 80),
      timeStamp: const Duration(milliseconds: 1150),
    );
    await tester.pump();
    expect(sheetTop(), closeTo(caught + 84, .01));
    await down.up(timeStamp: const Duration(milliseconds: 1450));
    await tester.pumpAndSettle();
    expect(sheetTop(), closeTo(resting, .01));

    var resizeFinished = false;
    final resize = HeroBottomSheet.resize(tester.element(title), 2).then((_) {
      resizeFinished = true;
    });
    await tester.pump(const Duration(milliseconds: 55));
    expect(sheetTop(), inExclusiveRange(resting - 240, resting));
    expect(resizeFinished, isFalse);
    final handle = find.bySemanticsLabel('Drag handle');
    final interrupt = await tester.startGesture(tester.getCenter(handle));
    await tester.pump();
    expect(resizeFinished, isTrue);
    await resize;
    await interrupt.cancel();
    await tester.pumpAndSettle();
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Android defers content detents until a drag and snap settle', (
    tester,
  ) async {
    _viewport(tester);
    final bodyHeight = ValueNotifier(220.0);
    addTearDown(bodyHeight.dispose);
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        showDragHandle: false,
        scrollable: false,
        detents: const [HeroSheetDetent.auto, .75],
        builder: (_, _) => ValueListenableBuilder<double>(
          valueListenable: bodyHeight,
          builder: (_, height, _) => SizedBox(
            height: height,
            child: const Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: 40),
                child: Text('Dynamic content'),
              ),
            ),
          ),
        ),
      ),
    );
    final content = find.text('Dynamic content');
    double top() => tester.getTopLeft(content).dy;
    final resting = top();
    final start = tester.getCenter(content);
    final drag = await tester.startGesture(start);
    for (final (step, distance) in [35.0, 65.0, 105.0].indexed) {
      await drag.moveTo(
        start - Offset(0, distance),
        timeStamp: Duration(milliseconds: 120 * (step + 1)),
      );
      await tester.pump();
    }
    final held = top();
    expect(held, closeTo(resting - 40, .01));

    bodyHeight.value = 320;
    await tester.pump();
    await tester.pump();
    expect(top(), closeTo(held, .01));
    await drag.moveBy(
      const Offset(0, -12),
      timeStamp: const Duration(milliseconds: 480),
    );
    await tester.pump();
    expect(top(), closeTo(held - 12, .01));

    await drag.up(timeStamp: const Duration(milliseconds: 760));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    final settling = top();
    expect(settling, inExclusiveRange(held - 12, resting));
    bodyHeight.value = 340;
    await tester.pump();
    await tester.pump();
    expect(top(), closeTo(settling, .01));

    await tester.pumpAndSettle();
    expect(top(), closeTo(resting - 120, .01));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS measures a direct sheet drag after its ten-point slop', (
    tester,
  ) async {
    _viewport(tester);
    final selected = <int>[];
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [.5, .7, .9],
        scrollable: false,
        onDetentChange: selected.add,
        builder: (_, _) => const Padding(
          padding: EdgeInsets.all(40),
          child: Text('Direct sheet'),
        ),
      ),
    );
    final title = find.text('Direct sheet');
    final start = tester.getCenter(title);

    final coarseDrag = await tester.startGesture(start);
    await coarseDrag.moveTo(
      start - const Offset(0, 24),
      timeStamp: const Duration(milliseconds: 40),
    );
    await tester.pump();
    expect(tester.getCenter(title).dy, closeTo(start.dy, .01));
    await coarseDrag.moveTo(
      start - const Offset(0, 50),
      timeStamp: const Duration(milliseconds: 80),
    );
    await tester.pump();
    expect(tester.getCenter(title).dy, closeTo(start.dy - 26, .01));
    await coarseDrag.moveTo(
      start - const Offset(0, 24),
      timeStamp: const Duration(milliseconds: 400),
    );
    await tester.pump();
    expect(tester.getCenter(title).dy, closeTo(start.dy, .01));
    await coarseDrag.up(timeStamp: const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(tester.getCenter(title).dy, closeTo(start.dy, .01));
    expect(selected, isEmpty);

    final drag = await tester.startGesture(start);
    for (final (index, distance) in [
      4.0,
      8.0,
      10.0,
      12.0,
      36.0,
      18.0,
      114.0,
    ].indexed) {
      await drag.moveTo(
        start - Offset(0, distance),
        timeStamp: Duration(milliseconds: 310 * (index + 1)),
      );
      await tester.pump();
      final shift = (distance - 10).clamp(0.0, double.infinity);
      expect(tester.getCenter(title).dy, closeTo(start.dy - shift, .01));
      expect(selected, isEmpty);
    }
    await drag.up(timeStamp: const Duration(milliseconds: 2630));
    await tester.pump(const Duration(milliseconds: 68));
    expect(start.dy - tester.getCenter(title).dy, inExclusiveRange(104, 118));
    expect(selected, [1]);
    final contact = await tester.startGesture(tester.getCenter(title));
    await tester.pump(const Duration(milliseconds: 132));
    expect(start.dy - tester.getCenter(title).dy, inExclusiveRange(118, 120));
    await contact.cancel();
    await tester.pumpAndSettle();
    expect(tester.getCenter(title).dy, closeTo(start.dy - 120, .01));
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('iOS applies only the UIKit pan origin for the current touch', (
    tester,
  ) async {
    _viewport(tester);
    const channel = MethodChannel('dev.heroui/sheet_pan');
    final messenger = tester.binding.defaultBinaryMessenger;
    final observing = <bool>[];
    final releases = <int>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'releaseVelocity') {
        final contact = call.arguments as int;
        releases.add(contact);
        return contact == 10000 ? -400.0 : -450.0;
      }
      expect(call.method, 'setEnabled');
      observing.add(call.arguments as bool);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [.5, .7],
        scrollable: false,
        builder: (_, _) => const Text('UIKit pan'),
      ),
    );
    expect(observing, [true]);
    final title = find.text('UIKit pan');
    final start = tester.getCenter(title);

    Future<void> report(int contact, int sample, double displacement) async {
      await messenger.handlePlatformMessage(
        channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('start', [
            contact * 1000,
            sample * 1000,
            start.dy - displacement,
          ]),
        ),
        null,
      );
      await tester.pump();
    }

    final first = await tester.createGesture();
    await first.down(start, timeStamp: const Duration(milliseconds: 10));
    await first.moveTo(
      start - const Offset(0, 24),
      timeStamp: const Duration(milliseconds: 40),
    );
    await report(2, 40, 10);
    expect(tester.getCenter(title).dy, closeTo(start.dy, .01));
    await first.moveTo(
      start - const Offset(0, 30),
      timeStamp: const Duration(milliseconds: 60),
    );
    await tester.pump();
    expect(tester.getCenter(title).dy, closeTo(start.dy - 6, .01));
    await report(10, 60, 30);
    expect(tester.getCenter(title).dy, closeTo(start.dy, .01));
    await first.moveTo(
      start - const Offset(0, 46),
      timeStamp: const Duration(milliseconds: 80),
    );
    await first.up(timeStamp: const Duration(milliseconds: 360));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getCenter(title).dy, closeTo(start.dy - 12.3, .2));
    await tester.pumpAndSettle();
    expect(tester.getCenter(title).dy, closeTo(start.dy, .01));

    final second = await tester.createGesture();
    await second.down(start, timeStamp: const Duration(milliseconds: 500));
    await report(500, 550, 32);
    await second.moveTo(
      start - const Offset(0, 24),
      timeStamp: const Duration(milliseconds: 530),
    );
    await second.moveTo(
      start - const Offset(0, 32),
      timeStamp: const Duration(milliseconds: 550),
    );
    await tester.pump();
    expect(tester.getCenter(title).dy, closeTo(start.dy, .01));
    await second.moveTo(
      start - const Offset(0, 52),
      timeStamp: const Duration(milliseconds: 570),
    );
    await tester.pump();
    expect(tester.getCenter(title).dy, closeTo(start.dy - 20, .01));
    await second.up(timeStamp: const Duration(milliseconds: 860));
    await tester.pumpAndSettle();
    expect(tester.getCenter(title).dy, closeTo(start.dy - 120, .01));
    expect(releases, [10000, 500000]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(observing, [true, false]);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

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

  testWidgets(
    'a sheet moving to and from a higher detent reports the stops it passes',
    (tester) async {
      _viewport(tester);
      tester.view.padding = const FakeViewPadding(top: 75);
      tester.view.viewPadding = const FakeViewPadding(top: 75);
      late HeroSheetMotion motion;
      const label = 'Animated detents';
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => HeroBottomSheet.show<void>(
                context,
                detents: const [.5, .7, .9],
                initialDetentIndex: 2,
                semanticLabel: label,
                builder: (context, _) {
                  motion = HeroBottomSheet.motionOf(context);
                  return const SizedBox.expand();
                },
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      final surface = find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == label,
      );
      double height() => 600 - tester.getTopLeft(surface).dy;
      void expectBetweenFirstAndSecondDetents() {
        final actual = height();
        expect(actual, inExclusiveRange(300, 420));
        expect(motion.progress, 1);
        expect(motion.detent, closeTo(actual / 600, .002));
        expect(motion.index, closeTo((actual - 300) / 120, .02));
      }

      await tester.tap(find.text('Open'));
      await tester.pump();
      for (var frame = 0; frame < 24 && height() <= 312; frame++) {
        await tester.pump(const Duration(milliseconds: 12));
      }
      expectBetweenFirstAndSecondDetents();
      await tester.pumpAndSettle();
      expect(height(), closeTo(525, .1));
      expect(motion.detent, closeTo(.9, .002));
      expect(motion.index, 2);

      await tester.binding.handlePopRoute();
      await tester.pump();
      for (var frame = 0; frame < 24 && height() >= 408; frame++) {
        await tester.pump(const Duration(milliseconds: 12));
      }
      expectBetweenFirstAndSecondDetents();
      await tester.pumpAndSettle();
      expect(surface, findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'auto measures content and stays at its stop as content changes',
    (tester) async {
      _viewport(tester);
      final bodyHeight = ValueNotifier<double>(80);
      addTearDown(bodyHeight.dispose);
      const header = ValueKey('Measured header');
      const footer = ValueKey('Measured footer');
      HeroSheetMotion? motion;
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [HeroSheetDetent.auto, .75],
          showDragHandle: false,
          header: const SizedBox(key: header, height: 32),
          footer: SizedBox(
            key: footer,
            height: 48,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  final index = HeroBottomSheet.motionOf(context).index;
                  HeroBottomSheet.resize(context, index < .5 ? 1 : 0);
                },
                child: const Text('Resize'),
              ),
            ),
          ),
          builder: (context, _) {
            motion = HeroBottomSheet.motionOf(context);
            return ValueListenableBuilder(
              valueListenable: bodyHeight,
              builder: (_, height, _) => SizedBox(height: height),
            );
          },
        ),
      );
      final top = find.byKey(header);
      expect(tester.getTopLeft(top).dy, closeTo(440, 1));
      expect(motion?.index, 0);
      expect(motion?.detent, closeTo(160 / 600, .002));

      await tester.tap(find.text('Resize'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(top).dy, closeTo(150, 1));
      expect(motion?.index, 1);
      bodyHeight.value = 110;
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(top).dy, closeTo(150, 1));

      await tester.tap(find.text('Resize'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(top).dy, closeTo(410, 1));
      bodyHeight.value = 130;
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(top).dy, closeTo(390, 1));
      expect(tester.getBottomRight(find.byKey(footer)).dy, closeTo(600, 1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('peek shows the measured slots and can be reached by index', (
    tester,
  ) async {
    _viewport(tester);
    const header = ValueKey('Peek header');
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [HeroSheetDetent.peek, .75],
        initialDetentIndex: 1,
        showDragHandle: false,
        header: const SizedBox(key: header, height: 64),
        footer: SizedBox(
          height: 48,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => HeroBottomSheet.resize(context, 0),
              child: const Text('Peek'),
            ),
          ),
        ),
        builder: (_, controller) => ListView(
          controller: controller,
          children: const [SizedBox(height: 60, child: Text('Scroll content'))],
        ),
      ),
    );
    expect(tester.getTopLeft(find.byKey(header)).dy, closeTo(150, 1));
    expect(find.text('Scroll content').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Peek'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(header)).dy, closeTo(488, 1));
    expect(find.text('Scroll content').hitTestable(), findsNothing);
    expect(find.text('Peek').hitTestable(), findsOneWidget);
  });

  testWidgets('iOS animates programmatic detent changes from rest', (
    tester,
  ) async {
    _viewport(tester);
    final display = tester.view.display;
    display.refreshRate = 60;
    addTearDown(display.resetRefreshRate);
    const label = 'Adjustable sheet';
    final selected = <int>[];
    final body = find.text('Measured body');
    final surface = find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [HeroSheetDetent.auto, .75],
        showDragHandle: false,
        onDetentChange: selected.add,
        semanticLabel: label,
        builder: (_, _) =>
            const SizedBox(height: 160, child: Text('Measured body')),
      ),
    );

    double top() => tester.getTopLeft(surface).dy;
    final collapsedTop = top();
    const expandedTop = 150.0;
    final distance = collapsedTop - expandedTop;
    final context = tester.element(body);
    final expanding = HeroBottomSheet.resize(context, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect((collapsedTop - top()) / distance, closeTo(.54, .015));
    expect(selected, isEmpty);
    final duplicate = HeroBottomSheet.resize(context, 1);
    await tester.pump(const Duration(milliseconds: 90));
    expect(selected, isEmpty);
    await tester.pump(const Duration(milliseconds: 3));
    expect(selected, [1]);
    await tester.pump(const Duration(milliseconds: 7));
    expect((collapsedTop - top()) / distance, closeTo(.88, .015));
    await tester.pump(const Duration(milliseconds: 266));
    await expanding;
    await duplicate;
    expect(top(), closeTo(expandedTop, .01));

    display.refreshRate = 120;
    final collapsing = HeroBottomSheet.resize(context, 0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect((top() - expandedTop) / distance, closeTo(.54, .015));
    expect(selected, [1]);
    await tester.pump(const Duration(milliseconds: 93));
    expect(selected, [1]);
    await tester.pump(const Duration(milliseconds: 4));
    expect(selected, [1, 0]);
    await tester.pumpAndSettle();
    await collapsing;
    expect(top(), closeTo(collapsedTop, .01));
    expect(selected, [1, 0]);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('a registered sheet presents, resizes, and dismisses by name', (
    tester,
  ) async {
    _viewport(tester);
    late BuildContext caller;
    var presented = false;
    final selected = <int>[];
    final navigator = GlobalKey<NavigatorState>();
    await _openSheet(
      tester,
      navigator: navigator,
      scope: (child) => HeroNamedSheetHost(
        routes: {
          'filters': (context, settings) => HeroBottomSheet.route<void>(
            context,
            settings: settings,
            detents: const [.4, .8],
            onDetentChange: selected.add,
            header: const Text('Named filters'),
            builder: (_, controller) => ListView(controller: controller),
          ),
        },
        child: child,
      ),
      (context) async {
        caller = context;
        await HeroBottomSheet.presentNamed(context, 'filters');
        presented = true;
      },
    );
    expect(presented, isTrue);
    expect(selected, isEmpty);
    final header = find.text('Named filters');
    final initialTop = tester.getTopLeft(header).dy;
    final resized = HeroBottomSheet.resizeNamed(caller, 'filters', 1);
    await tester.pumpAndSettle();
    await resized;
    expect(tester.getTopLeft(header).dy, closeTo(initialTop - 240, 1));
    expect(selected, [1]);

    navigator.currentState!.push<void>(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: Text('Newer page')),
      ),
    );
    await tester.pumpAndSettle();
    final dismissed = HeroBottomSheet.dismissNamed(caller, 'filters');
    await tester.pumpAndSettle();
    await dismissed;
    expect(find.text('Newer page'), findsOneWidget);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(header, findsNothing);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('a named sheet ignores a duplicate present during dismissal', (
    tester,
  ) async {
    _viewport(tester);
    late BuildContext caller;
    var presentations = 0;
    await _openSheet(
      tester,
      scope: (child) => HeroNamedSheetHost(
        routes: {
          'filters': (context, settings) {
            presentations++;
            return HeroBottomSheet.route<void>(
              context,
              settings: settings,
              detents: const [.4],
              builder: (_, _) => const Text('Named filters'),
            );
          },
        },
        child: child,
      ),
      (context) {
        caller = context;
        return HeroBottomSheet.presentNamed(context, 'filters');
      },
    );

    final dismissal = HeroBottomSheet.dismissNamed(caller, 'filters');
    await tester.pump();
    final duplicatePresentation = HeroBottomSheet.presentNamed(
      caller,
      'filters',
    );
    expect(presentations, 1);
    final duplicateDismissal = HeroBottomSheet.dismissNamed(caller, 'filters');
    await tester.pumpAndSettle();
    await dismissal;
    await duplicateDismissal;
    await duplicatePresentation;
    expect(find.text('Named filters'), findsNothing);

    final presentation = HeroBottomSheet.presentNamed(caller, 'filters');
    await tester.pumpAndSettle();
    await presentation;
    expect(presentations, 2);
    expect(find.text('Named filters'), findsOneWidget);
  });

  testWidgets(
    'a sheet can close its stack while preserving a separate overlay',
    (tester) async {
      _viewport(tester);
      late BuildContext caller;
      late BuildContext parentContext;
      final navigator = GlobalKey<NavigatorState>();
      Future<void> openTop(BuildContext context) => HeroBottomSheet.show<void>(
        context,
        detents: const [.4],
        builder: (_, _) => const Text('Top sheet'),
      );
      Future<void> openMiddle(BuildContext context) =>
          HeroBottomSheet.show<void>(
            context,
            detents: const [.6],
            builder: (context, _) => TextButton(
              onPressed: () => openTop(context),
              child: const Text('Open top sheet'),
            ),
          );
      await _openSheet(
        tester,
        navigator: navigator,
        scope: (child) => HeroNamedSheetHost(
          routes: {
            'parent': (context, settings) => HeroBottomSheet.route<void>(
              context,
              settings: settings,
              detents: const [.8],
              builder: (context, _) {
                parentContext = context;
                return TextButton(
                  onPressed: () => openMiddle(context),
                  child: const Text('Open middle sheet'),
                );
              },
            ),
          },
          child: child,
        ),
        (context) {
          caller = context;
          return HeroBottomSheet.presentNamed(context, 'parent');
        },
      );

      Future<void> presentChildren() async {
        await tester.tap(find.text('Open middle sheet'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open top sheet'));
        await tester.pumpAndSettle();
        expect(find.text('Top sheet'), findsOneWidget);
      }

      await presentChildren();
      final children = HeroBottomSheet.dismissStack(parentContext);
      await tester.pumpAndSettle();
      await children;
      expect(find.text('Open middle sheet').hitTestable(), findsOneWidget);
      expect(find.text('Open top sheet'), findsNothing);
      expect(find.text('Top sheet'), findsNothing);

      await presentChildren();
      navigator.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Independent page')),
        ),
      );
      await tester.pumpAndSettle();
      final stack = HeroBottomSheet.dismissNamed(caller, 'parent');
      await tester.pumpAndSettle();
      await stack;
      expect(find.text('Independent page'), findsOneWidget);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text('Open').hitTestable(), findsOneWidget);
      expect(find.text('Open middle sheet'), findsNothing);
      expect(find.text('Open top sheet'), findsNothing);
      expect(find.text('Top sheet'), findsNothing);

      final reopen = HeroBottomSheet.presentNamed(caller, 'parent');
      await tester.pumpAndSettle();
      await reopen;
      await presentChildren();
      final immediate = HeroBottomSheet.dismiss(parentContext, animated: false);
      await tester.pump();
      expect(find.text('Open').hitTestable(), findsOneWidget);
      expect(find.text('Open middle sheet'), findsNothing);
      expect(find.text('Open top sheet'), findsNothing);
      expect(find.text('Top sheet'), findsNothing);
      await immediate;
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('a sheet without a handle can dismiss from the scroll body', (
    tester,
  ) async {
    _viewport(tester);
    const body = ValueKey('handleless sheet body');
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [.6],
        showDragHandle: false,
        builder: (_, controller) => ListView(
          key: body,
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          children: const [Text('Sheet content')],
        ),
      ),
    );
    Future<void> dragDown(double distance) async {
      final gesture = await tester.startGesture(
        tester.getTopLeft(find.byKey(body)) + const Offset(100, 40),
      );
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump();
      await gesture.moveBy(Offset(0, distance - 30));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    final initialTop = tester.getTopLeft(find.byKey(body)).dy;
    await dragDown(45);
    expect(tester.getTopLeft(find.byKey(body)).dy, initialTop);
    await dragDown(160);
    expect(tester.getTopLeft(find.byKey(body)).dy, initialTop);
    await dragDown(222);
    expect(find.text('Sheet content'), findsNothing);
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
    'Mobile sheets follow each keyboard inset and preserve Android safe padding',
    (tester) async {
      _viewport(tester);
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      tester.view.padding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          fitContent: true,
          builder: (_, _) => const Column(
            mainAxisSize: MainAxisSize.min,
            children: [TextField(), Text('Send code')],
          ),
        ),
      );
      final action = find.text('Send code');
      await tester.tap(find.byType(TextField));
      await tester.pump();
      final restingBottom = tester.getRect(action).bottom;
      expect(restingBottom, closeTo(576, 1));

      tester.view.padding = const FakeViewPadding();
      final keyboardBottom = defaultTargetPlatform == TargetPlatform.android
          ? restingBottom
          : 600.0;
      for (final inset in [90.0, 180.0, 290.0, 150.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: inset);
        await tester.pump(const Duration(milliseconds: 16));
        expect(
          tester.getRect(action).bottom,
          closeTo(keyboardBottom - inset, 1),
        );
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Android moves a focused sheet toward the keyboard before insets arrive',
    (tester) async {
      _viewport(tester);
      final editor = FocusNode();
      addTearDown(editor.dispose);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          fitContent: true,
          builder: (_, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(focusNode: editor),
              const Text('Send code'),
            ],
          ),
        ),
      );
      final action = find.text('Send code');
      final restingBottom = tester.getRect(action).bottom;

      Future<void> reportOpeningInset(double? inset) async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'dev.heroui/sheet_keyboard',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('openingInset', inset),
          ),
          (_) {},
        );
      }

      addTearDown(() => reportOpeningInset(null));
      await reportOpeningInset(290);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(action).bottom, restingBottom);
      await reportOpeningInset(null);

      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(editor.hasFocus, isTrue);
      await reportOpeningInset(290);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(action).bottom, lessThan(restingBottom - 100));
      expect(tester.getRect(action).bottom, greaterThan(restingBottom - 290));
      expect(editor.hasFocus, isTrue);

      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await reportOpeningInset(null);
      await tester.pump();
      await tester.pump();
      expect(tester.getRect(action).bottom, closeTo(restingBottom - 290, 1));
      expect(editor.hasFocus, isTrue);

      tester.view.viewInsets = const FakeViewPadding();
      await tester.pump();
      expect(tester.getRect(action).bottom, closeTo(restingBottom, 1));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('dragging a sheet down dismisses its keyboard first', (
    tester,
  ) async {
    _viewport(tester);
    final editor = FocusNode();
    addTearDown(editor.dispose);
    const body = ValueKey('Keyboard drag area');
    await _openSheet(
      tester,
      (context) => HeroBottomSheet.show<void>(
        context,
        detents: const [HeroSheetDetent.auto],
        showDragHandle: false,
        builder: (_, _) => Column(
          children: [
            TextField(focusNode: editor),
            const SizedBox(key: body, height: 112),
          ],
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Still here');
    tester.view.viewInsets = const FakeViewPadding(bottom: 290);
    await tester.pumpAndSettle();

    Future<void> pull() async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(body)),
      );
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump();
      await gesture.moveBy(const Offset(0, 100));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await pull();
    expect(editor.hasFocus, isFalse);
    expect(find.text('Still here'), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding();
    await tester.pumpAndSettle();
    await pull();
    expect(find.text('Still here'), findsNothing);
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
      final sheet = tester.getSemantics(find.bySemanticsLabel('Themed sheet'));
      expect(sheet.getSemanticsData().role, SemanticsRole.dialog);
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
    'a stacked sheet blends its dim during push and pop',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          dimOpacity: .5,
          detents: const [.7],
          builder: (context, _) => TextButton(
            onPressed: () => HeroBottomSheet.show<void>(
              context,
              dimOpacity: .25,
              detents: const [.4],
              builder: (_, _) => const Text('Top sheet'),
            ),
            child: const Text('Open top sheet'),
          ),
        ),
      );

      double barrierOpacity() => tester
          .widgetList<ModalBarrier>(find.byType(ModalBarrier))
          .map((barrier) => barrier.color?.a ?? 0)
          .where((opacity) => opacity > 0)
          .single;

      expect(barrierOpacity(), .5);
      await tester.tap(find.text('Open top sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(barrierOpacity(), inExclusiveRange(.25, .5));
      await tester.pumpAndSettle();
      expect(barrierOpacity(), .25);

      await tester.tapAt(const Offset(20, 20));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(barrierOpacity(), inExclusiveRange(.25, .5));
      await tester.pumpAndSettle();
      expect(barrierOpacity(), .5);
      expect(find.text('Open top sheet').hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'shorter sheets move and restore the panels underneath',
    (tester) async {
      _viewport(tester);
      const stops = [.8, .6, .4];
      Future<void> open(BuildContext context, int index) =>
          HeroBottomSheet.show<void>(
            context,
            semanticLabel: 'Panel $index',
            detents: [stops[index]],
            builder: (context, _) => index == stops.length - 1
                ? const SizedBox.expand()
                : Align(
                    alignment: Alignment.topCenter,
                    child: TextButton(
                      onPressed: () => open(context, index + 1),
                      child: Text('Open panel ${index + 1}'),
                    ),
                  ),
          );

      double panelTop(int index) => tester
          .getTopLeft(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.label == 'Panel $index',
            ),
          )
          .dy;

      await _openSheet(tester, (context) => open(context, 0));
      final firstTop = panelTop(0);
      await tester.tap(find.text('Open panel 1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final firstTopDuringPush = panelTop(0);
      await tester.pumpAndSettle();
      final secondTop = panelTop(1);
      expect(secondTop, greaterThan(firstTop));
      expect(firstTopDuringPush, inExclusiveRange(firstTop, secondTop));
      expect(panelTop(0), closeTo(secondTop, .1));

      await tester.tap(find.text('Open panel 2'));
      await tester.pumpAndSettle();
      final thirdTop = panelTop(2);
      expect(thirdTop, greaterThan(secondTop));
      expect(panelTop(0), closeTo(thirdTop, .1));
      expect(panelTop(1), closeTo(thirdTop, .1));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(panelTop(0), closeTo(secondTop, .1));
      expect(panelTop(1), closeTo(secondTop, .1));
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(panelTop(0), inExclusiveRange(firstTop, secondTop));
      await tester.pumpAndSettle();
      expect(panelTop(0), closeTo(firstTop, .1));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'iOS presents a stacked sheet with a spring and dismisses it promptly',
    (tester) async {
      _viewport(tester);
      await _openSheet(
        tester,
        (context) => HeroBottomSheet.show<void>(
          context,
          detents: const [.8],
          semanticLabel: 'Underlying sheet',
          builder: (context, _) => TextButton(
            onPressed: () => HeroBottomSheet.show<void>(
              context,
              detents: const [.6],
              semanticLabel: 'Shorter sheet',
              builder: (_, _) => const SizedBox.expand(),
            ),
            child: const Text('Open shorter sheet'),
          ),
        ),
      );
      Finder panel(String label) => find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == label,
      );
      final sheet = panel('Shorter sheet');
      final parent = panel('Underlying sheet');
      double top(Finder panel) => tester.getTopLeft(panel).dy;
      final parentTop = top(parent);

      await tester.tap(find.text('Open shorter sheet'));
      await tester.pump();
      final hiddenTop = top(sheet);
      await tester.pump(const Duration(milliseconds: 100));
      final incomingTop = top(sheet);
      final parentIncomingTop = top(parent);
      await tester.pumpAndSettle();
      final restingTop = top(sheet);
      final travel = hiddenTop - restingTop;
      final parentTravel = restingTop - parentTop;
      const springAt100ms = .545;
      expect((hiddenTop - incomingTop) / travel, closeTo(springAt100ms, .02));
      expect(
        (parentIncomingTop - parentTop) / parentTravel,
        closeTo(springAt100ms, .02),
      );

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect((top(sheet) - restingTop) / travel, closeTo(springAt100ms, .02));
      expect(
        (restingTop - top(parent)) / parentTravel,
        closeTo(springAt100ms, .02),
      );
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);

      await tester.tap(find.text('Open shorter sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      final interruptedTop = top(sheet);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(top(sheet), closeTo(interruptedTop, .1));
      await tester.pump(const Duration(milliseconds: 80));
      expect(top(sheet), greaterThan(interruptedTop));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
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
