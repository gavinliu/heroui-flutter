import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

Widget _app(
  Widget child, {
  ThemeMode mode = ThemeMode.light,
  bool reduced = false,
}) {
  return MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: HeroTheme(
          mode: mode,
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a standalone placeholder exposes its status, not its action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var activations = 0;
    var loading = true;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroSkeleton(
                key: const ValueKey('profile'),
                isLoading: loading,
                semanticLabel: 'Loading profile',
                width: 180,
                height: 48,
                child: TextButton(
                  onPressed: () => activations++,
                  child: const Text('Open profile'),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => loading = false),
                child: const Text('Finish loading'),
              ),
            ],
          ),
        ),
      ),
    );

    final profile = find.byKey(const ValueKey('profile'));
    expect(tester.getSize(profile), const Size(180, 48));
    expect(find.bySemanticsLabel('Loading profile'), findsOneWidget);
    expect(find.bySemanticsLabel('Open profile'), findsNothing);
    await tester.tapAt(tester.getCenter(profile));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    final labels = tester.semantics.simulatedAccessibilityTraversal().map(
      (node) => node.label,
    );
    expect(labels, isNot(contains('Loading profile')));
    expect(labels, contains('Open profile'));
    final previous = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics && widget.properties.label == 'Loading profile',
    );
    expect(previous, findsOneWidget);
    await tester.pumpAndSettle();
    expect(previous, findsNothing);
    expect(activations, 0);
    expect(find.bySemanticsLabel('Loading profile'), findsNothing);
    expect(find.bySemanticsLabel('Open profile'), findsOneWidget);
    await tester.tap(find.text('Open profile'));
    expect(activations, 1);
    semantics.dispose();
  });

  testWidgets('a group shares its status and restores related content', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const pure = ValueKey('pure layout');
    Widget view(bool loading) => _app(
      HeroSkeletonGroup(
        isLoading: loading,
        semanticLabel: 'Loading team',
        variant: HeroSkeletonVariant.none,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const HeroSkeletonGroupItem(child: Text('Mio')),
            const Padding(
              padding: EdgeInsets.all(8),
              child: HeroSkeletonGroupItem(child: Text('Airi')),
            ),
            const HeroSkeletonGroupItem(
              isLoading: false,
              child: Text('Always visible'),
            ),
            HeroSkeletonGroup(
              isLoading: loading,
              isSkeletonOnly: true,
              semanticLabel: null,
              variant: HeroSkeletonVariant.none,
              child: const Padding(
                key: pure,
                padding: EdgeInsets.all(12),
                child: HeroSkeletonGroupItem(),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(view(true));
    expect(find.bySemanticsLabel('Loading team'), findsOneWidget);
    expect(find.text('Mio'), findsNothing);
    expect(find.text('Airi'), findsNothing);
    expect(find.text('Always visible'), findsOneWidget);
    expect(find.byKey(pure), findsOneWidget);

    await tester.pumpWidget(view(false));
    expect(find.bySemanticsLabel('Loading team'), findsNothing);
    expect(find.text('Mio'), findsOneWidget);
    expect(find.text('Airi'), findsOneWidget);
    expect(find.text('Always visible'), findsOneWidget);
    expect(find.byKey(pure), findsNothing);
    semantics.dispose();
  });

  testWidgets(
    'a skeleton-only group collapses before its items finish fading',
    (tester) async {
      final semantics = tester.ensureSemantics();
      const demo = ValueKey('skeleton-only exit');
      const remainder = ValueKey('next row');
      const sample = [Offset(16, 20), Offset(48, 20), Offset(80, 20)];
      Widget view(bool loading) => _app(
        RepaintBoundary(
          key: demo,
          child: SizedBox(
            width: 96,
            height: 60,
            child: Column(
              children: [
                HeroSkeletonGroup(
                  isLoading: loading,
                  isSkeletonOnly: true,
                  variant: HeroSkeletonVariant.none,
                  color: Colors.black,
                  child: const Row(
                    children: [
                      HeroSkeletonGroupItem(
                        width: 32,
                        height: 40,
                        fadeDuration: Duration(milliseconds: 120),
                      ),
                      Column(
                        children: [
                          HeroSkeletonGroupItem(
                            width: 32,
                            fadeDuration: Duration(milliseconds: 300),
                          ),
                        ],
                      ),
                      HeroSkeletonGroupItem(width: 32, height: 40),
                    ],
                  ),
                ),
                const SizedBox(key: remainder, height: 12),
              ],
            ),
          ),
        ),
      );

      await tester.pumpWidget(view(true));
      await tester.pumpAndSettle();
      final boundary = find.byKey(demo);
      final next = find.byKey(remainder);
      expect(tester.getTopLeft(next).dy - tester.getTopLeft(boundary).dy, 40);
      expect((await _pixels(tester, demo, sample)).map((color) => color.a), [
        1.0,
        1.0,
        1.0,
      ]);

      await tester.pumpWidget(view(false));
      expect(tester.getTopLeft(next).dy, tester.getTopLeft(boundary).dy);
      expect(
        tester.semantics.simulatedAccessibilityTraversal().map(
          (node) => node.label,
        ),
        isNot(contains('Loading')),
      );
      await tester.pump(const Duration(milliseconds: 60));
      final departing = await _pixels(tester, demo, sample);
      expect(departing[0].a, closeTo(.5, .02));
      expect(departing[1].a, closeTo(.92, .02));
      expect(departing[2].a, 0);

      await tester.pump(const Duration(milliseconds: 90));
      final longExit = await _pixels(tester, demo, sample);
      expect(longExit[0].a, 0);
      expect(longExit[1].a, closeTo(.5, .02));
      await tester.pump(const Duration(milliseconds: 151));
      expect(find.byType(HeroSkeletonGroupItem), findsNothing);

      await tester.pumpWidget(view(true));
      await tester.pump(const Duration(milliseconds: 40));
      expect((await _pixels(tester, demo, sample)).first.a, lessThan(.5));
      await tester.pumpWidget(view(false));
      expect((await _pixels(tester, demo, sample)).first.a, 1);
      await tester.pumpAndSettle();
      semantics.dispose();
    },
  );

  testWidgets('a collapsing group can reopen around a global key', (
    tester,
  ) async {
    final shape = GlobalKey();
    Widget view(bool loading) => _app(
      HeroSkeletonGroup(
        isLoading: loading,
        isSkeletonOnly: true,
        child: Padding(
          padding: EdgeInsets.zero,
          child: HeroSkeletonGroupItem(key: shape),
        ),
      ),
    );

    await tester.pumpWidget(view(true));
    await tester.pump(const Duration(milliseconds: 400));
    final mountedShape = tester.element(find.byKey(shape));
    await tester.pumpWidget(view(false));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(view(true));
    expect(tester.takeException(), isNull);
    expect(tester.element(find.byKey(shape)), same(mountedShape));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(shape), findsOneWidget);
  });

  testWidgets(
    'skeleton-only items keep their custom exit when loading resumes',
    (tester) async {
      const enterKey = ValueKey('skeleton entry');
      const exitKey = ValueKey('skeleton exit');
      Future<void> show(bool loading, {bool reduced = false}) =>
          tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(disableAnimations: reduced),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: HeroSkeletonGroup(
                      isLoading: loading,
                      isSkeletonOnly: true,
                      variant: HeroSkeletonVariant.none,
                      enterTransition: HeroSkeletonTransition(
                        curve: Curves.linear,
                        builder: (_, progress, child) => FadeTransition(
                          key: enterKey,
                          opacity: progress,
                          child: child,
                        ),
                      ),
                      exitTransition: HeroSkeletonTransition(
                        curve: Curves.linear,
                        builder: (_, progress, child) => ScaleTransition(
                          key: exitKey,
                          scale: progress,
                          child: child,
                        ),
                      ),
                      child: const HeroSkeletonGroupItem(width: 64, height: 16),
                    ),
                  ),
                ),
              ),
            ),
          );
      double enterValue() =>
          tester.widget<FadeTransition>(find.byKey(enterKey)).opacity.value;
      double exitValue() =>
          tester.widget<ScaleTransition>(find.byKey(exitKey)).scale.value;

      await show(true);
      await tester.pump(const Duration(milliseconds: 150));
      expect(enterValue(), closeTo(.5, .001));

      await show(false);
      expect(find.byKey(enterKey), findsNothing);
      expect(exitValue(), 1);
      expect(find.byKey(exitKey).hitTestable(), findsNothing);
      await tester.pump(const Duration(milliseconds: 75));
      expect(exitValue(), closeTo(.75, .001));

      await show(true);
      expect(enterValue(), 0);
      expect(exitValue(), closeTo(.75, .001));
      await tester.pump(const Duration(milliseconds: 150));
      expect(enterValue(), closeTo(.5, .001));
      expect(exitValue(), closeTo(.25, .001));

      await show(true, reduced: true);
      expect(find.byKey(exitKey), findsNothing);
      expect(enterValue(), 1);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('outgoing content keeps its layout and drops keyboard focus', (
    tester,
  ) async {
    const content = ValueKey('loaded content');
    final focus = FocusNode();
    addTearDown(focus.dispose);
    Widget view(bool loading) => _app(
      SizedBox(
        width: 180,
        height: 48,
        child: HeroSkeleton(
          isLoading: loading,
          child: Focus(
            focusNode: focus,
            child: const SizedBox(key: content, width: 12, height: 10),
          ),
        ),
      ),
    );

    await tester.pumpWidget(view(false));
    await tester.pumpAndSettle();
    final loaded = find.byKey(content);
    final element = tester.element(loaded);
    expect(tester.getSize(loaded), const Size(180, 48));
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    await tester.pumpWidget(view(true));
    expect(tester.element(loaded), same(element));
    expect(focus.hasFocus, isFalse);
    await tester.pump(const Duration(milliseconds: 301));
    await tester.pump();
    expect(loaded, findsNothing);
  });

  testWidgets('pulse items share a phase and reduced motion stops it', (
    tester,
  ) async {
    const demo = ValueKey('painted content');
    const first = Offset(15, 8);
    const second = Offset(55, 8);
    Widget view(bool reduced) => _app(
      RepaintBoundary(
        key: demo,
        child: HeroSkeletonGroup(
          variant: HeroSkeletonVariant.pulse,
          color: Colors.black,
          borderRadius: BorderRadius.zero,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroSkeletonGroupItem(width: 32),
              SizedBox(width: 8),
              HeroSkeletonGroupItem(width: 32),
            ],
          ),
        ),
      ),
      reduced: reduced,
    );
    await tester.pumpWidget(view(false));
    final before = await _pixels(tester, demo, [first, second, Offset.zero]);
    expect(before[0], before[1]);
    expect(before[0], before[2], reason: 'group supplies square corners');
    await tester.pump(const Duration(milliseconds: 1000));
    final peak = await _pixels(tester, demo, [first, second]);
    expect(peak, [Colors.black, Colors.black]);
    expect(peak[0], isNot(before[0]));
    await tester.pump(const Duration(milliseconds: 250));
    final falling = await _pixels(tester, demo, [first, second]);
    expect(falling[0], falling[1]);
    final eased = Curves.easeIn.transform(.5);
    expect(falling[0].a, closeTo(1 - eased / 4, .01));

    await tester.pumpWidget(view(true));
    final still = await _pixels(tester, demo, [first, second]);
    expect(still, [Colors.black, Colors.black]);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    expect(await _pixels(tester, demo, [first, second]), still);
  });

  testWidgets('a later group item starts its own pulse', (tester) async {
    const demo = ValueKey('pulse group');
    Widget view(bool second) => _app(
      RepaintBoundary(
        key: demo,
        child: HeroSkeletonGroup(
          variant: HeroSkeletonVariant.pulse,
          color: Colors.black,
          borderRadius: BorderRadius.zero,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const HeroSkeletonGroupItem(width: 32),
              if (second) const HeroSkeletonGroupItem(width: 32),
            ],
          ),
        ),
      ),
    );

    await tester.pumpWidget(view(false));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpWidget(view(true));
    await tester.pump(const Duration(milliseconds: 300));
    final pulse = await _pixels(tester, demo, [
      const Offset(16, 8),
      const Offset(48, 8),
    ]);
    expect(pulse.first.a, 1);
    expect(pulse.last.a, inExclusiveRange(.5, .75));
  });

  testWidgets(
    'both sides of a skeleton swap paint in their own layout bounds',
    (tester) async {
      const demo = ValueKey('changing skeleton layout');
      const ready = Offset(20, 16);
      const placeholder = Offset(80, 38);
      const expandedPhoto = Offset(80, 16);
      const duringFade = Duration(milliseconds: 150);
      const red = Color(0xffff0000);
      const blue = Color(0xff0000ff);
      Widget view(bool loading) => _app(
        RepaintBoundary(
          key: demo,
          child: SizedBox(
            width: 140,
            height: 100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: loading ? 28 : 12),
                HeroSkeleton(
                  isLoading: loading,
                  variant: HeroSkeletonVariant.none,
                  fadeDuration: const Duration(milliseconds: 300),
                  width: 90,
                  height: 20,
                  borderRadius: BorderRadius.zero,
                  color: red,
                  child: const ColoredBox(
                    color: blue,
                    child: SizedBox(width: 50, height: 10),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpWidget(view(true));
      await tester.pumpAndSettle();
      expect((await _pixels(tester, demo, [placeholder])).single, red);

      await tester.pumpWidget(view(false));
      await tester.pump(duringFade);
      final revealed = await _pixels(tester, demo, [placeholder, ready]);
      expect(revealed[0].r, closeTo(red.r, .01));
      expect(revealed[0].a, closeTo(.5, .02));
      expect(revealed[1].b, closeTo(blue.b, .01));
      expect(revealed[1].a, closeTo(.5, .02));

      await tester.pumpAndSettle();
      await tester.pumpWidget(view(true));
      await tester.pump(duringFade);
      final hidden = await _pixels(tester, demo, [
        placeholder,
        ready,
        expandedPhoto,
      ]);
      expect(hidden[0].r, closeTo(red.r, .01));
      expect(hidden[0].a, closeTo(.5, .02));
      expect(hidden[1].b, closeTo(blue.b, .01));
      expect(hidden[1].a, closeTo(.5, .02));
      expect(hidden[2].a, 0);
    },
  );

  testWidgets('an interrupted skeleton reveal starts a full exit fade', (
    tester,
  ) async {
    const demo = ValueKey('interrupted skeleton fade');
    const photo = Offset(48, 8);
    final photoKey = GlobalKey();
    Widget view(bool loading) => _app(
      RepaintBoundary(
        key: demo,
        child: SizedBox(
          width: 80,
          height: 20,
          child: Align(
            alignment: Alignment.topLeft,
            child: HeroSkeleton(
              isLoading: loading,
              variant: HeroSkeletonVariant.none,
              fadeDuration: const Duration(milliseconds: 300),
              width: 32,
              child: ColoredBox(
                key: photoKey,
                color: Colors.blue,
                child: const SizedBox(width: 64, height: 16),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(view(true));
    await tester.pumpAndSettle();
    await tester.pumpWidget(view(false));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      (await _pixels(tester, demo, [photo])).single.a,
      inExclusiveRange(.15, .3),
    );

    await tester.pumpWidget(view(true));
    expect((await _pixels(tester, demo, [photo])).single.a, 1);
    await tester.pump(const Duration(milliseconds: 150));
    expect((await _pixels(tester, demo, [photo])).single.a, closeTo(.5, .02));
    await tester.pump(const Duration(milliseconds: 151));
    expect((await _pixels(tester, demo, [photo])).single.a, 0);

    await tester.pumpWidget(view(false));
    final mountedPhoto = tester.element(find.byKey(photoKey));
    await tester.pumpWidget(view(true));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(view(false));
    expect(tester.element(find.byKey(photoKey)), same(mountedPhoto));
    await tester.pumpAndSettle();
  });

  testWidgets('custom pulse easing runs in both directions', (tester) async {
    const demo = ValueKey('custom pulse');
    const sample = [Offset(16, 8)];
    await tester.pumpWidget(
      _app(
        const RepaintBoundary(
          key: demo,
          child: HeroSkeletonGroup(
            variant: HeroSkeletonVariant.pulse,
            color: Colors.black,
            borderRadius: BorderRadius.zero,
            curve: Curves.easeIn,
            fadeDuration: Duration.zero,
            pulseMinOpacity: 0,
            child: HeroSkeletonGroupItem(width: 32),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 750));
    final rising = (await _pixels(tester, demo, sample)).single.a;
    expect(rising, closeTo(Curves.easeIn.transform(.75), .01));
    await tester.pump(const Duration(milliseconds: 500));
    expect((await _pixels(tester, demo, sample)).single.a, 1);
    await tester.pump(const Duration(milliseconds: 250));
    final falling = (await _pixels(tester, demo, sample)).single.a;
    expect(falling, closeTo(1 - Curves.easeIn.transform(.25), .01));
  });

  testWidgets('a departing pulse fades from its last opacity', (tester) async {
    const demo = ValueKey('pulse fade');
    const sample = [Offset(16, 8)];
    Widget view(bool loading) => _app(
      RepaintBoundary(
        key: demo,
        child: HeroSkeleton(
          isLoading: loading,
          variant: HeroSkeletonVariant.pulse,
          width: 32,
          color: Colors.black,
          child: const SizedBox(width: 32, height: 16),
        ),
      ),
    );

    await tester.pumpWidget(view(true));
    await tester.pump(const Duration(milliseconds: 500));
    final resting = (await _pixels(tester, demo, sample)).single.a;
    expect(resting, closeTo(.75, .01));

    await tester.pumpWidget(view(false));
    await tester.pump(const Duration(milliseconds: 150));
    final fading = (await _pixels(tester, demo, sample)).single.a;
    expect(fading, closeTo(resting / 2, .01));
  });

  testWidgets('changing the loaded variant preserves a departing fade', (
    tester,
  ) async {
    const demo = ValueKey('changing skeleton variant');
    const sample = [Offset(48, 8)];
    Widget view(bool loading, HeroSkeletonVariant variant) => _app(
      RepaintBoundary(
        key: demo,
        child: SizedBox(
          width: 80,
          height: 20,
          child: Align(
            alignment: Alignment.topLeft,
            child: HeroSkeleton(
              isLoading: loading,
              variant: variant,
              width: 80,
              color: Colors.black,
              highlightColor: Colors.transparent,
              child: const SizedBox(width: 24, height: 16),
            ),
          ),
        ),
      ),
    );
    Future<double> alpha() async =>
        (await _pixels(tester, demo, sample)).single.a;

    await tester.pumpWidget(view(true, HeroSkeletonVariant.shimmer));
    await tester.pump(const Duration(milliseconds: 350));
    expect(await alpha(), 1);
    await tester.pumpWidget(view(false, HeroSkeletonVariant.shimmer));
    await tester.pump(const Duration(milliseconds: 80));
    final beforeChange = await alpha();
    expect(beforeChange, inExclusiveRange(.8, .9));

    await tester.pumpWidget(view(false, HeroSkeletonVariant.none));
    expect(await alpha(), beforeChange);
    await tester.pump(const Duration(milliseconds: 70));
    expect(await alpha(), closeTo(.5, .01));
    await tester.pump(const Duration(milliseconds: 151));
    expect(await alpha(), 0);
  });

  testWidgets('switching pulse replaces the loading layer with a transition', (
    tester,
  ) async {
    const demo = ValueKey('switch skeleton motion');
    const sample = [Offset(16, 8)];
    Widget view(HeroSkeletonVariant variant) => _app(
      RepaintBoundary(
        key: demo,
        child: HeroSkeleton(
          variant: variant,
          width: 32,
          color: const Color(0x80000000),
          highlightColor: Colors.transparent,
          pulseMinOpacity: .5,
          pulseMaxOpacity: .5,
        ),
      ),
    );
    Future<double> alpha() async =>
        (await _pixels(tester, demo, sample)).single.a;

    await tester.pumpWidget(view(HeroSkeletonVariant.none));
    expect(await alpha(), closeTo(.5, .01));

    await tester.pumpWidget(view(HeroSkeletonVariant.pulse));
    expect(await alpha(), 0);
    await tester.pump(const Duration(milliseconds: 150));
    expect(await alpha(), closeTo(.125, .01));
    await tester.pump(const Duration(milliseconds: 151));
    expect(await alpha(), closeTo(.25, .01));

    await tester.pumpWidget(view(HeroSkeletonVariant.shimmer));
    expect(await alpha(), closeTo(.25, .01));
    await tester.pump(const Duration(milliseconds: 150));
    expect(await alpha(), closeTo(.34375, .01));
    await tester.pump(const Duration(milliseconds: 151));
    expect(await alpha(), closeTo(.5, .01));

    await tester.pumpWidget(view(HeroSkeletonVariant.none));
    expect(await alpha(), closeTo(.5, .01));
    await tester.pumpWidget(view(HeroSkeletonVariant.pulse));
    await tester.pump(const Duration(milliseconds: 70));
    await tester.pumpWidget(view(HeroSkeletonVariant.none));
    expect(await alpha(), closeTo(.625, .01));
    await tester.pump(const Duration(milliseconds: 301));
    expect(await alpha(), closeTo(.5, .01));
  });

  testWidgets('repeating motion can stop while Skeleton transitions run', (
    tester,
  ) async {
    const demo = ValueKey('static motion with fades');
    const points = [Offset(16, 8), Offset(48, 8), Offset(67, 8), Offset(80, 8)];
    Widget view(bool loading, {bool animateLoading = false}) => _app(
      RepaintBoundary(
        key: demo,
        child: HeroSkeletonGroup(
          isLoading: loading,
          animateLoading: animateLoading,
          variant: HeroSkeletonVariant.pulse,
          color: Colors.black,
          curve: Curves.linear,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroSkeletonGroupItem(
                width: 32,
                child: SizedBox(width: 32, height: 16),
              ),
              HeroSkeletonGroupItem(
                width: 32,
                animateLoading: true,
                child: SizedBox(width: 32, height: 16),
              ),
              HeroSkeletonGroupItem(
                width: 32,
                variant: HeroSkeletonVariant.shimmer,
                highlightColor: Colors.white,
                child: SizedBox(width: 32, height: 16),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpWidget(view(true));
    await tester.pump(const Duration(milliseconds: 150));
    expect((await _pixels(tester, demo, points)).first.a, closeTo(.5, .01));
    await tester.pump(const Duration(milliseconds: 150));
    final resting = await _pixels(tester, demo, points);
    expect(resting[0].a, 1);
    expect(resting[1].a, closeTo(.65, .01));
    expect(resting[3].r, greaterThan(resting[2].r));
    await tester.pump(const Duration(milliseconds: 200));
    final later = await _pixels(tester, demo, points);
    expect(later[0], resting[0]);
    expect(later[1].a, closeTo(.75, .01));
    expect(later.sublist(2), resting.sublist(2));

    await tester.pumpWidget(view(true, animateLoading: true));
    final resumed = await _pixels(tester, demo, points);
    expect(resumed[0].a, closeTo(later[1].a, .01));

    await tester.pumpWidget(view(true));
    await tester.pumpWidget(view(false));
    await tester.pump(const Duration(milliseconds: 150));
    expect((await _pixels(tester, demo, points)).first.a, closeTo(.5, .01));
    await tester.pump(const Duration(milliseconds: 151));
    expect((await _pixels(tester, demo, points)).first.a, 0);
  });

  testWidgets('group items inherit and override the two fade durations', (
    tester,
  ) async {
    const demo = ValueKey('independent skeleton fades');
    const points = [Offset(16, 8), Offset(48, 8)];
    Widget view(bool loading) => _app(
      RepaintBoundary(
        key: demo,
        child: HeroSkeletonGroup(
          isLoading: loading,
          variant: HeroSkeletonVariant.none,
          color: Colors.black,
          enterDuration: const Duration(milliseconds: 80),
          exitDuration: const Duration(milliseconds: 200),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroSkeletonGroupItem(
                width: 32,
                child: SizedBox(width: 32, height: 16),
              ),
              HeroSkeletonGroupItem(
                width: 32,
                enterDuration: Duration.zero,
                exitDuration: Duration.zero,
                child: SizedBox(width: 32, height: 16),
              ),
            ],
          ),
        ),
      ),
    );
    Future<List<double>> alpha() async => [
      for (final pixel in await _pixels(tester, demo, points)) pixel.a,
    ];

    await tester.pumpWidget(view(true));
    expect(await alpha(), [0, 1]);
    await tester.pump(const Duration(milliseconds: 40));
    expect(await alpha(), [closeTo(.5, .01), 1]);
    await tester.pumpAndSettle();
    await tester.pumpWidget(view(false));
    expect(await alpha(), [1, 0]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(await alpha(), [closeTo(.5, .01), 0]);
    await tester.pump(const Duration(milliseconds: 101));
    expect(await alpha(), [0, 0]);
  });

  testWidgets('a delayed Skeleton exit continues the interrupted entrance', (
    tester,
  ) async {
    const sample = ValueKey('delayed skeleton');
    Widget view(bool loading, {bool reduced = false}) => _app(
      RepaintBoundary(
        key: sample,
        child: HeroSkeleton(
          isLoading: loading,
          variant: HeroSkeletonVariant.none,
          width: 32,
          color: Colors.black,
          enterDuration: const Duration(milliseconds: 100),
          exitDuration: const Duration(milliseconds: 120),
          enterTransition: const HeroSkeletonTransition(
            delay: Duration(milliseconds: 60),
            curve: Curves.linear,
          ),
          exitTransition: const HeroSkeletonTransition(
            delay: Duration(milliseconds: 20),
            curve: Curves.linear,
          ),
          child: const SizedBox(width: 32, height: 16),
        ),
      ),
      reduced: reduced,
    );
    Future<double> opacity() async =>
        (await _pixels(tester, sample, const [Offset(16, 8)])).single.a;

    await tester.pumpWidget(view(true));
    await tester.pump(const Duration(milliseconds: 60));
    expect(await opacity(), 0);
    await tester.pump(const Duration(milliseconds: 50));
    expect(await opacity(), closeTo(.5, .01));

    await tester.pumpWidget(view(false));
    expect(await opacity(), closeTo(.5, .01));
    await tester.pump(const Duration(milliseconds: 10));
    expect(await opacity(), closeTo(.6, .01));
    await tester.pump(const Duration(milliseconds: 10));
    expect(await opacity(), closeTo(.7, .01));
    await tester.pump(const Duration(milliseconds: 60));
    expect(await opacity(), closeTo(.35, .01));
    await tester.pump(const Duration(milliseconds: 61));
    expect(await opacity(), 0);

    await tester.pumpWidget(view(true, reduced: true));
    expect(await opacity(), 1);
    await tester.pumpWidget(view(false, reduced: true));
    expect(await opacity(), 0);
  });

  testWidgets('a skeleton-only group waits for the longest delayed exit', (
    tester,
  ) async {
    const sample = ValueKey('delayed skeleton group');
    const content = ValueKey('content below skeletons');
    const points = [Offset(16, 8), Offset(48, 8)];
    Widget view(bool loading) => _app(
      RepaintBoundary(
        key: sample,
        child: SizedBox(
          width: 64,
          height: 48,
          child: Column(
            children: [
              HeroSkeletonGroup(
                isLoading: loading,
                isSkeletonOnly: true,
                variant: HeroSkeletonVariant.none,
                color: Colors.black,
                exitDuration: const Duration(milliseconds: 80),
                exitTransition: const HeroSkeletonTransition(
                  delay: Duration(milliseconds: 100),
                  curve: Curves.linear,
                ),
                child: const Row(
                  children: [
                    HeroSkeletonGroupItem(width: 32),
                    HeroSkeletonGroupItem(
                      width: 32,
                      exitDuration: Duration.zero,
                      exitTransition: HeroSkeletonTransition(
                        delay: Duration(milliseconds: 260),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(key: content, height: 16),
            ],
          ),
        ),
      ),
    );
    Future<List<double>> opacity() async => [
      for (final pixel in await _pixels(tester, sample, points)) pixel.a,
    ];

    await tester.pumpWidget(view(true));
    final contentTop = tester.getTopLeft(find.byKey(content)).dy;
    await tester.pumpWidget(view(false));
    expect(tester.getTopLeft(find.byKey(content)).dy, contentTop - 16);
    await tester.pump(const Duration(milliseconds: 140));
    expect(await opacity(), [closeTo(.5, .01), 1]);
    await tester.pump(const Duration(milliseconds: 41));
    expect(await opacity(), [0, 1]);
    await tester.pump(const Duration(milliseconds: 80));
    expect(await opacity(), [0, 0]);
    expect(find.byType(HeroSkeletonGroupItem), findsNothing);
  });

  testWidgets('shimmer speed shortens its sweep', (tester) async {
    const demo = ValueKey('shimmer speed');
    const sample = [Offset(40, 8)];
    Widget view({required bool animate}) => _app(
      RepaintBoundary(
        key: demo,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroSkeleton(
              width: 80,
              shimmerSpeed: 2,
              fadeDuration: Duration.zero,
              animate: animate,
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(view(animate: true));
    final rest = (await _pixels(tester, demo, sample)).single;
    await tester.pump(const Duration(milliseconds: 68));
    final highlight = (await _pixels(tester, demo, sample)).single;
    expect(highlight.r, greaterThan(rest.r));
    await tester.pump(const Duration(milliseconds: 750));
    expect((await _pixels(tester, demo, sample)).single, rest);
    await tester.pump(const Duration(milliseconds: 68));
    expect((await _pixels(tester, demo, sample)).single, highlight);

    await tester.pumpWidget(view(animate: false));
    final staticHighlight = (await _pixels(tester, demo, sample)).single;
    expect(staticHighlight.r, greaterThan(rest.r));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    expect((await _pixels(tester, demo, sample)).single, staticHighlight);
  });

  testWidgets('shimmer starts its next sweep on an exact repeat boundary', (
    tester,
  ) async {
    const boundary = ValueKey('shimmer repeat boundary');
    const center = [Offset(40, 8)];
    await tester.pumpWidget(
      _app(
        const RepaintBoundary(
          key: boundary,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroSkeleton(
                width: 80,
                color: Colors.black,
                highlightColor: Colors.white,
                duration: Duration(milliseconds: 500),
                fadeDuration: Duration.zero,
              ),
            ],
          ),
        ),
      ),
    );

    // A slightly late first repeat still ends the next sweep exactly 500 ms
    // later. The next sampled frame should already show the new highlight.
    await tester.pump(const Duration(microseconds: 500001));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 45));
    expect((await _pixels(tester, boundary, center)).single.r, greaterThan(.9));
  });

  testWidgets(
    'shimmer keeps its first loading layout across resizing and reloads',
    (tester) async {
      const boundary = ValueKey('shimmer layout');
      const resizedSample = [Offset(124, 8)];
      const sampleTime = Duration(milliseconds: 180);
      Widget view({
        required double leading,
        required double width,
        bool loading = true,
        Key key = const ValueKey('original bone'),
      }) => _app(
        RepaintBoundary(
          key: boundary,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: leading),
              HeroSkeleton(
                key: key,
                isLoading: loading,
                width: width,
                borderRadius: BorderRadius.zero,
                color: Colors.black,
                highlightColor: Colors.white,
                fadeDuration: Duration.zero,
                enterDuration: const Duration(milliseconds: 1),
              ),
            ],
          ),
        ),
      );
      Future<double> sample() async =>
          (await _pixels(tester, boundary, resizedSample)).single.r;

      await tester.pumpWidget(view(leading: 8, width: 0));
      await tester.pumpWidget(view(leading: 24, width: 80));
      await tester.pumpWidget(view(leading: 72, width: 160));
      await tester.pump(sampleTime);
      expect(await sample(), greaterThan(.5));

      await tester.pumpWidget(view(leading: 72, width: 160, loading: false));
      await tester.pumpWidget(view(leading: 72, width: 160));
      await tester.pump(sampleTime);
      expect(await sample(), greaterThan(.5));

      await tester.pumpWidget(
        view(leading: 72, width: 160, key: const ValueKey('new bone')),
      );
      await tester.pump(sampleTime);
      expect(await sample(), lessThan(.02));
    },
  );

  testWidgets('reduced motion holds the themed shimmer still', (tester) async {
    const demo = ValueKey('painted theme');
    const first = Offset(40, 8);
    const second = Offset(128, 8);
    const plain = Offset(216, 8);
    Widget view(ThemeMode mode, bool reduced) => _app(
      RepaintBoundary(
        key: demo,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroSkeleton(width: 80),
            SizedBox(width: 8),
            HeroSkeletonGroup(child: HeroSkeletonGroupItem(width: 80)),
            SizedBox(width: 8),
            HeroSkeleton(width: 80, variant: HeroSkeletonVariant.none),
          ],
        ),
      ),
      mode: mode,
      reduced: reduced,
    );
    await tester.pumpWidget(view(ThemeMode.light, false));
    await tester.pump(const Duration(milliseconds: 1500));
    final start = await _pixels(tester, demo, [first, second]);
    await tester.pump(const Duration(milliseconds: 136));
    final highlight = await _pixels(tester, demo, [first, second]);
    expect(highlight[0].r, greaterThan(start[0].r));
    expect(highlight[1], start[1]);
    await tester.pump(const Duration(milliseconds: 614));
    expect(await _pixels(tester, demo, [first, second]), start);

    await tester.pumpWidget(view(ThemeMode.light, true));
    final light = await _pixels(tester, demo, [first, second, plain]);
    expect(light[0], light[1]);
    expect(light[0].a, greaterThan(light[2].a));
    expect(light[2].r, closeTo(HeroTokens.light.muted.r, .015));
    expect(light[2].a, closeTo(.30, .01));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(milliseconds: 750));
    expect(await _pixels(tester, demo, [first, second, plain]), light);

    await tester.pumpWidget(view(ThemeMode.dark, true));
    final dark = await _pixels(tester, demo, [first, second, plain]);
    expect(dark[0], dark[1]);
    expect(dark[0].a, greaterThan(dark[2].a));
    expect(dark[2].r, closeTo(HeroTokens.dark.muted.r, .015));
    expect(dark[2].r, greaterThan(light[2].r));
  });

  testWidgets(
    'shimmer blends its transparent stops like native SVG',
    (tester) async {
      const demo = ValueKey('colored shimmer');
      await tester.pumpWidget(
        _app(
          const RepaintBoundary(
            key: demo,
            child: HeroSkeleton(
              width: 80,
              color: Colors.white,
              highlightColor: Color(0x4d3b82f6),
            ),
          ),
          reduced: true,
        ),
      );
      final [slope, center] = await _pixels(tester, demo, [
        const Offset(20, 8),
        const Offset(40, 8),
      ]);
      final android = defaultTargetPlatform == TargetPlatform.android;
      expect(slope.r * 255, closeTo(android ? 225 : 240, 2));
      expect(center.r * 255, closeTo(196, 2));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}

Future<List<Color>> _pixels(
  WidgetTester tester,
  Key boundaryKey,
  List<Offset> offsets,
) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(boundaryKey),
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final data = (await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
      return [
        for (final offset in offsets)
          Color.fromARGB(
            data.getUint8(
              (offset.dy.toInt() * image.width + offset.dx.toInt()) * 4 + 3,
            ),
            data.getUint8(
              (offset.dy.toInt() * image.width + offset.dx.toInt()) * 4,
            ),
            data.getUint8(
              (offset.dy.toInt() * image.width + offset.dx.toInt()) * 4 + 1,
            ),
            data.getUint8(
              (offset.dy.toInt() * image.width + offset.dx.toInt()) * 4 + 2,
            ),
          ),
      ];
    } finally {
      image.dispose();
    }
  }))!;
}
