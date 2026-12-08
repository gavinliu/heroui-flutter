import 'dart:ui' as ui;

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
    await tester.pumpAndSettle();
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
    await tester.pump(const Duration(milliseconds: 500));
    final peak = await _pixels(tester, demo, [first, second]);
    expect(peak, [Colors.black, Colors.black]);
    expect(peak[0], isNot(before[0]));

    await tester.pumpWidget(view(true));
    final still = await _pixels(tester, demo, [first, second]);
    expect(still, [Colors.black, Colors.black]);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    expect(await _pixels(tester, demo, [first, second]), still);
  });

  testWidgets('standalone shimmer moves and theme tokens color both entries', (
    tester,
  ) async {
    const demo = ValueKey('painted theme');
    const first = Offset(40, 8);
    const second = Offset(128, 8);
    Widget view(ThemeMode mode, bool reduced) => _app(
      RepaintBoundary(
        key: demo,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroSkeleton(width: 80),
            SizedBox(width: 8),
            HeroSkeletonGroup(child: HeroSkeletonGroupItem(width: 80)),
          ],
        ),
      ),
      mode: mode,
      reduced: reduced,
    );
    await tester.pumpWidget(view(ThemeMode.light, false));
    final start = await _pixels(tester, demo, [first, second]);
    await tester.pump(const Duration(milliseconds: 750));
    final highlight = await _pixels(tester, demo, [first, second]);
    expect(start[0], isNot(highlight[0]));

    await tester.pumpWidget(view(ThemeMode.light, true));
    final light = await _pixels(tester, demo, [first, second]);
    expect(light[0], light[1]);
    expect(light[0].r, closeTo(HeroTokens.light.muted.r, .015));
    expect(light[0].a, closeTo(.30, .01));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(milliseconds: 750));
    expect(await _pixels(tester, demo, [first, second]), light);

    await tester.pumpWidget(view(ThemeMode.dark, true));
    final dark = await _pixels(tester, demo, [first, second]);
    expect(dark[0], dark[1]);
    expect(dark[0].r, closeTo(HeroTokens.dark.muted.r, .015));
    expect(dark[0].r, greaterThan(light[0].r));
  });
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
