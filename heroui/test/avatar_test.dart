import 'dart:convert';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('default fallback fill is neutral and soft accent is opt-in', (
    tester,
  ) async {
    const neutral = Color(0xffbccad0);
    const accent = Color(0xff123456);
    await tester.pumpWidget(
      MaterialApp(
        home: HeroTheme(
          light: HeroTokens.light.copyWith(neutral: neutral, accent: accent),
          child: const Row(
            children: [
              HeroAvatar(semanticLabel: 'Default'),
              HeroAvatar(
                semanticLabel: 'Soft',
                variant: HeroAvatarVariant.soft,
              ),
            ],
          ),
        ),
      ),
    );
    final fills = tester.widgetList<ColoredBox>(
      find.descendant(
        of: find.byType(HeroAvatar),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(fills.map((box) => box.color), [neutral, accent.withAlpha(38)]);
  });

  testWidgets('a missing portrait uses initials with a single full name', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: HeroAvatar(semanticLabel: 'Avery Rivera', initials: 'AR'),
        ),
      ),
    );

    expect(find.text('AR'), findsOneWidget);
    expect(find.bySemanticsLabel('Avery Rivera'), findsOneWidget);
    expect(find.bySemanticsLabel('AR'), findsNothing);
  });

  testWidgets(
    'built-in avatar initials follow the native font scale limit',
    (tester) async {
      final android = defaultTargetPlatform == TargetPlatform.android;
      final density = android ? 2.625 : 3.0;
      tester.view.devicePixelRatio = density;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HeroAvatar(semanticLabel: 'Avery Rivera'),
                HeroAvatar(
                  semanticLabel: 'Guest',
                  fallback: Text('GB', style: TextStyle(fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      );

      RenderParagraph paragraph(String label) =>
          tester.renderObject<RenderParagraph>(find.text(label));
      double fontSize(RenderParagraph text) =>
          text.textScaler.scale(text.text.style!.fontSize!);

      final initials = paragraph('AR');
      const preferred = 14 * 1.4;
      expect(
        fontSize(initials),
        closeTo(
          android ? (preferred * density).ceil() / density : preferred,
          .001,
        ),
      );
      expect(
        fontSize(initials) * initials.text.style!.height!,
        closeTo(android ? 40 : 28, .001),
      );
      expect(fontSize(paragraph('GB')), 28);
      expect(find.bySemanticsLabel('Avery Rivera'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('the fallback appears only after a failed portrait load', (
    tester,
  ) async {
    final broken = MemoryImage(base64Decode('bm90IGEgcG9ydHJhaXQ='));
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: HeroAvatar(semanticLabel: 'Morgan Lee', image: broken),
        ),
      ),
    );
    final avatar = find.byType(HeroAvatar);
    expect(find.text('ML'), findsNothing);
    expect(find.bySemanticsLabel('Morgan Lee'), findsOneWidget);

    Object? loadError;
    await tester.runAsync(
      () => precacheImage(
        broken,
        tester.element(avatar),
        onError: (error, _) => loadError = error,
      ),
    );
    await tester.pumpAndSettle();
    expect(loadError, isNotNull);
    expect(find.text('ML'), findsOneWidget);
    expect(find.bySemanticsLabel('Morgan Lee'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a decoded portrait fades in for 200 ms without losing identity',
    (tester) async {
      final portrait = _portrait();
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: HeroAvatar(
              semanticLabel: 'Alex Rivera',
              image: portrait,
              size: HeroSize.small,
            ),
          ),
        ),
      );
      final avatar = find.byType(HeroAvatar);
      final originalSize = tester.getSize(avatar);
      final fade = find.descendant(
        of: avatar,
        matching: find.byType(FadeTransition),
      );
      expect(fade, findsNothing);
      await tester.runAsync(
        () => precacheImage(portrait, tester.element(avatar)),
      );
      await tester.pump();
      expect(tester.widget<FadeTransition>(fade).opacity.value, 0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.widget<FadeTransition>(fade).opacity.value,
        closeTo(.315, .02),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
      expect(find.text('AR'), findsNothing);
      expect(tester.getSize(avatar), originalSize);
      expect(find.bySemanticsLabel('Alex Rivera'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('fallback delay follows the device motion setting', (
    tester,
  ) async {
    Widget gallery({required bool reduceMotion}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: const Center(
          child: HeroAvatar(
            semanticLabel: 'Avery Rivera',
            fallbackDelay: Duration(milliseconds: 100),
          ),
        ),
      ),
    );

    await tester.pumpWidget(gallery(reduceMotion: false));
    final fade = find.descendant(
      of: find.byType(HeroAvatar),
      matching: find.byType(FadeTransition),
    );
    await tester.pump(const Duration(milliseconds: 99));
    expect(tester.widget<FadeTransition>(fade).opacity.value, 0);
    await tester.pump(const Duration(milliseconds: 101));
    expect(
      tester.widget<FadeTransition>(fade).opacity.value,
      closeTo(.315, .02),
    );
    await tester.pumpWidget(gallery(reduceMotion: true));
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.text('AR'), findsOneWidget);
  });

  testWidgets(
    'portrait opacity and a custom fallback have separate entrances',
    (tester) async {
      final portrait = _portrait();
      const decoration = BoxDecoration(color: Color(0xfff5a524));
      const slideKey = ValueKey('fallback slide');
      Widget view({
        double opacity = .8,
        bool animate = true,
        bool animateFallback = true,
        bool applyOpacity = true,
      }) => MaterialApp(
        home: Center(
          child: Row(
            children: [
              HeroAvatar(
                semanticLabel: 'Portrait',
                image: portrait,
                applyImageOpacity: applyOpacity,
                imageMotion: HeroAvatarImageMotion(
                  initialOpacity: .2,
                  loadedOpacity: opacity,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.linear,
                ),
              ),
              HeroAvatar(
                semanticLabel: 'Fallback',
                animate: animate,
                animateFallback: animateFallback,
                fallbackDecoration: decoration,
                fallbackDelay: const Duration(milliseconds: 50),
                fallbackMotion: HeroAvatarFallbackMotion(
                  duration: const Duration(milliseconds: 100),
                  curve: Curves.linear,
                  transition: (context, progress, child) => SlideTransition(
                    key: slideKey,
                    position: Tween<Offset>(
                      begin: const Offset(0, .5),
                      end: Offset.zero,
                    ).animate(progress),
                    child: child,
                  ),
                ),
                fallback: Builder(
                  builder: (context) => Text(
                    MediaQuery.disableAnimationsOf(context)
                        ? 'Still'
                        : 'Active',
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      await tester.pumpWidget(view());
      final photo = find.bySemanticsLabel('Portrait');
      final fade = find.descendant(
        of: photo,
        matching: find.byType(FadeTransition),
      );
      double imageOpacity() =>
          tester.widget<FadeTransition>(fade).opacity.value;
      Offset fallbackOffset() =>
          tester.widget<SlideTransition>(find.byKey(slideKey)).position.value;
      final background = find.byWidgetPredicate(
        (widget) => widget is DecoratedBox && widget.decoration == decoration,
      );
      expect(tester.getSize(background), const Size.square(48));
      expect(fallbackOffset(), const Offset(0, .5));
      await tester.runAsync(
        () => precacheImage(portrait, tester.element(photo)),
      );
      await tester.pump();
      expect(imageOpacity(), .2);
      await tester.pump(const Duration(milliseconds: 100));
      expect(fallbackOffset().dy, closeTo(.25, .001));
      expect(imageOpacity(), closeTo(.35, .001));

      await tester.pumpWidget(view(opacity: .6, animateFallback: false));
      expect(fallbackOffset(), Offset.zero);
      expect(find.text('Active'), findsOneWidget);
      expect(imageOpacity(), closeTo(.35, .001));
      await tester.pump(const Duration(milliseconds: 200));
      expect(imageOpacity(), closeTo(.475, .001));

      await tester.pumpWidget(
        view(opacity: .6, animate: false, applyOpacity: false),
      );
      expect(fade, findsNothing);
      expect(find.text('Still'), findsOneWidget);
      expect(find.bySemanticsLabel('Fallback'), findsOneWidget);
      expect(fallbackOffset(), Offset.zero);
      expect(tester.hasRunningAnimations, isFalse);
    },
  );

  testWidgets('reenabling motion keeps the visible portrait and fallback', (
    tester,
  ) async {
    final portrait = _portrait();
    const fallbackKey = ValueKey('custom fallback');
    Widget view({required bool reduceMotion}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Row(
          children: [
            HeroAvatar(semanticLabel: 'Alex Rivera', image: portrait),
            const HeroAvatar(
              semanticLabel: 'Morgan Lee',
              fallback: Text('ML', key: fallbackKey),
            ),
          ],
        ),
      ),
    );
    final avatars = find.byType(HeroAvatar);
    final fades = find.descendant(
      of: avatars,
      matching: find.byType(FadeTransition),
    );
    List<double> opacities() => [
      for (final fade in tester.widgetList<FadeTransition>(fades))
        fade.opacity.value,
    ];
    await tester.pumpWidget(view(reduceMotion: false));
    await tester.runAsync(
      () => precacheImage(portrait, tester.element(avatars.first)),
    );
    await tester.pumpAndSettle();
    expect(opacities(), [1, 1]);
    final fallback = tester.element(find.byKey(fallbackKey));

    await tester.pumpWidget(view(reduceMotion: true));
    expect(opacities(), [1, 1]);
    await tester.pumpWidget(view(reduceMotion: false));
    expect(opacities(), [1, 1]);
    expect(tester.element(find.byKey(fallbackKey)), same(fallback));
    expect(find.bySemanticsLabel('Alex Rivera'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a replacement portrait reports its own load result', (
    tester,
  ) async {
    final results = <HeroAvatarImageStatus>[];
    final broken = MemoryImage(base64Decode('bm90IGEgcG9ydHJhaXQ='));
    final portrait = _portrait();
    Widget view(ImageProvider? image) => MaterialApp(
      home: Center(
        child: HeroAvatar(
          semanticLabel: 'Morgan Lee',
          image: image,
          onLoadingStatusChange: results.add,
        ),
      ),
    );
    final avatar = find.byType(HeroAvatar);
    final fade = find.descendant(
      of: avatar,
      matching: find.byType(FadeTransition),
    );
    await tester.pumpWidget(view(null));
    expect(results, isEmpty);

    await tester.pumpWidget(view(broken));
    expect(find.text('ML'), findsNothing);
    await tester.runAsync(
      () => precacheImage(broken, tester.element(avatar), onError: (_, _) {}),
    );
    await tester.pumpAndSettle();
    expect(results, [HeroAvatarImageStatus.error]);
    expect(find.text('ML'), findsOneWidget);

    await tester.pumpWidget(view(portrait));
    expect(find.text('ML'), findsNothing);
    await tester.runAsync(
      () => precacheImage(portrait, tester.element(avatar)),
    );
    await tester.pump();
    expect(results, [
      HeroAvatarImageStatus.error,
      HeroAvatarImageStatus.loaded,
    ]);
    expect(tester.widget<FadeTransition>(fade).opacity.value, 0);
    await tester.pumpAndSettle();

    await tester.pumpWidget(view(MemoryImage(portrait.bytes)));
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    expect(results, [
      HeroAvatarImageStatus.error,
      HeroAvatarImageStatus.loaded,
    ]);
  });
}

MemoryImage _portrait() => MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAFklEQVR4nGNclBfKwMDAxMDAwMDAAAARMwFpHm+QNgAAAABJRU5ErkJggg==',
  ),
);
