import 'dart:math' as math;
import 'dart:typed_data' show ByteData, Uint8List;
import 'dart:ui'
    show CheckedState, GestureSettings, ImageByteFormat, SemanticsAction;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart' show SpringDescription, SpringSimulation;
import 'package:flutter/rendering.dart'
    show RenderParagraph, RenderRepaintBoundary;
import 'package:flutter/services.dart'
    show
        MethodCall,
        MethodChannel,
        StandardMessageCodec,
        StandardMethodCodec,
        SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
// ignore: implementation_imports
import 'package:heroui/src/android_scroll_indicator.dart';
// ignore: implementation_imports
import 'package:heroui/src/check_mark.dart';
import 'package:heroui/src/ios_text_layout.dart';
import 'package:heroui_example/main.dart';

import 'native_catalog_variants.dart';

void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpDisplayFrames(WidgetTester tester, Duration elapsed) async {
  const frame = Duration(microseconds: 16667);
  while (elapsed > frame) {
    await tester.pump(frame);
    elapsed -= frame;
  }
  await tester.pump(elapsed);
}

Future<void> _openShowcaseGallery(WidgetTester tester) async {
  _usePhoneViewport(tester);
  await tester.pumpWidget(const GalleryApp(useNativePreview: true));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Showcases'));
  await tester.pumpAndSettle();
  await tester.drag(
    find.byKey(const ValueKey('showcase-pages')),
    const Offset(0, -700),
  );
  await tester.pumpAndSettle();
}

Future<void> _openCookingShowcase(WidgetTester tester) async {
  await _openShowcaseGallery(tester);
  await tester.drag(
    find.byKey(const ValueKey('showcase-pages')),
    const Offset(0, -700),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cooking Onboarding').hitTestable());
  await tester.pump();
}

Future<void> _openLinearIssue(WidgetTester tester) async {
  await _openShowcaseGallery(tester);
  final pages = find.byKey(const ValueKey('showcase-pages'));
  for (var page = 0; page < 2; page++) {
    await tester.drag(pages, const Offset(0, -700));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.bySemanticsLabel('Open Linear Issue').hitTestable());
  await tester.pumpAndSettle();
}

Future<void> _openDownloadPreview(
  WidgetTester tester, {
  bool arabic = false,
}) async {
  _usePhoneViewport(tester);
  await tester.pumpWidget(const GalleryApp(useNativePreview: true));
  await tester.pumpAndSettle();
  if (arabic) {
    await tester.tap(find.byTooltip('Open settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(arabic ? 'المكوّنات' : 'Components'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('catalog-button')));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Show variants'));
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .text(
          arabic ? 'عرض توضيحي لانتقالات التخطيط' : 'Layout transitions demo',
        )
        .hitTestable(),
  );
  await tester.pumpAndSettle();
}

Future<void> _openBooleanPreview(
  WidgetTester tester,
  Demo demo, {
  bool arabic = false,
  String? variant,
}) async {
  _usePhoneViewport(tester);
  await tester.pumpWidget(const GalleryApp(useNativePreview: true));
  await tester.pumpAndSettle();
  if (arabic) {
    await tester.tap(find.byTooltip('Open settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(arabic ? 'المكوّنات' : 'Components'));
  await tester.pumpAndSettle();
  final row = find.byKey(ValueKey('catalog-${demo.name}'));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Show variants'));
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .text(variant ?? (arabic ? 'أنماط مخصصة' : 'Custom styles'))
        .hitTestable(),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final glassChannels = <MethodChannel>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method != 'create') return null;
      final viewType = call.arguments['viewType'];
      if (viewType == 'dev.heroui/glass_view' ||
          viewType == 'dev.heroui.example/toolbar_glass_action' ||
          viewType == 'dev.heroui.example/showcase_glass_close') {
        final channel = MethodChannel('$viewType/${call.arguments['id']}');
        glassChannels.add(channel);
        messenger.setMockMethodCallHandler(channel, (_) async => null);
      }
      return null;
    });
    addTearDown(() {
      for (final channel in glassChannels) {
        messenger.setMockMethodCallHandler(channel, null);
      }
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
    });
  });

  testWidgets('password errors enter in order and fade out in place', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('catalog-fieldError'));
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Multiple errors').hitTestable());
    await tester.pumpAndSettle();

    final errors = [
      find.text('• At least 8 characters long'),
      find.text('• At least one uppercase letter'),
      find.text('• At least one number'),
      find.text(r'• At least one special character (!@#$%^&*)'),
    ];
    final toggle = find.text('Validate Password');
    double opacity(Finder error) {
      final fades = find.ancestor(
        of: error,
        matching: find.byType(FadeTransition),
      );
      final layers = find.ancestor(of: error, matching: find.byType(Opacity));
      return tester
          .widgetList<FadeTransition>(fades)
          .map((fade) => fade.opacity.value)
          .followedBy(tester.widgetList<Opacity>(layers).map((e) => e.opacity))
          .fold(1.0, (total, opacity) => total * opacity);
    }

    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    final startingPositions = errors.map(tester.getTopLeft).toList();
    expect(errors.map(opacity), [greaterThan(0), 0, 0, 0]);
    await tester.pump(const Duration(milliseconds: 75));
    expect(errors.map(opacity), [1, greaterThan(0), 0, 0]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(errors.map(opacity), [1, greaterThan(0), greaterThan(0), 0]);
    await tester.pumpAndSettle();
    final finalPositions = errors.map(tester.getTopLeft).toList();
    expect(startingPositions.first, finalPositions.first);
    for (var index = 1; index < errors.length; index++) {
      expect(startingPositions[index].dy - finalPositions[index].dy, 25);
    }
    for (var index = 1; index < errors.length; index++) {
      expect(
        finalPositions[index].dy - finalPositions[index - 1].dy,
        tester.getSize(errors[index - 1]).height + 8,
      );
    }

    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(errors.map(tester.getTopLeft), finalPositions);
    expect(errors.map(opacity), everyElement(inExclusiveRange(0, 1)));
    await tester.pump(const Duration(milliseconds: 51));
    for (final error in errors) {
      expect(error, findsNothing);
    }

    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    final interruptedPositions = errors.map(tester.getTopLeft).toList();
    expect(errors.map(opacity), [greaterThan(0), greaterThan(0), 0, 0]);
    await tester.tap(toggle);
    await tester.pump();
    expect(errors.map(opacity), everyElement(1));
    await tester.pump(const Duration(milliseconds: 80));
    expect(errors.map(tester.getTopLeft), interruptedPositions);
    expect(errors.map(opacity), everyElement(inExclusiveRange(0, 1)));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Home artwork fades from mount independently of each card delay',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pump();

      void expectArtworkOpacity(double opacity) {
        for (final card in ['components', 'themes', 'showcases']) {
          final image = find.byWidgetPredicate(
            (widget) =>
                widget is Image &&
                widget.image ==
                    AssetImage('assets/native/home-$card-light.png'),
          );
          final fades = tester.widgetList<FadeTransition>(
            find.ancestor(of: image, matching: find.byType(FadeTransition)),
          );
          expect(
            fades.map((fade) => fade.opacity.value),
            contains(closeTo(opacity, .001)),
            reason: card,
          );
        }
      }

      await tester.pump(const Duration(milliseconds: 50));
      expectArtworkOpacity(1 / 18);
      await tester.pump(const Duration(milliseconds: 175));
      expectArtworkOpacity(.875);
      await tester.pumpAndSettle();
      expectArtworkOpacity(1);
    },
  );

  testWidgets(
    'iOS navigation titles keep their native size at larger text sizes',
    (tester) async {
      _usePhoneViewport(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 28 / 17;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final title = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Components'),
        ),
      );
      expect(title.textScaler.scale(title.text.style!.fontSize!), 17);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'Android navigation titles use the system text size on a single line',
    (tester) async {
      _usePhoneViewport(tester);
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(1080, 2424);
      final dispatcher = tester.platformDispatcher;
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final finder = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Components'),
      );
      for (final scale in [1.0, 1.3, 2.0]) {
        dispatcher.textScaleFactorTestValue = scale;
        await tester.pumpAndSettle();
        final title = tester.renderObject<RenderParagraph>(finder);
        final fontSize = title.text.style!.fontSize!;
        final expectedPixels = (20 * scale * 2.625).ceil();
        expect(
          title.textScaler.scale(fontSize) * 2.625,
          closeTo(expectedPixels, .001),
        );
        expect(title.maxLines, 1);
        expect(title.overflow, TextOverflow.ellipsis);
      }

      tester.view.physicalSize = const Size(834, 1870);
      await tester.pumpAndSettle();
      final compact = tester.getRect(finder);
      expect(compact.left * 2.625, closeTo(189, .001));
      expect(compact.right * 2.625, closeTo(676.5, .001));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android navigation titles draw the native ellipsis and baseline',
    (tester) async {
      const channel = MethodChannel('dev.heroui.example/paragraph_layout');
      final messenger = tester.binding.defaultBinaryMessenger;
      final widths = <int>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'layoutTitle');
        final args = call.arguments as Map;
        expect(args['text'], 'Components');
        expect(args['fontSize'], 90);
        expect(args['language'], 'en');
        final width = args['width'] as int;
        widths.add(width);
        return {
          'text': width == 487 ? 'Compone…' : 'Components',
          'width': width == 487 ? 487 : 557,
          'height': 130,
          'baseline': 100,
          'rtl': false,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      _usePhoneViewport(tester);
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(834, 1870);
      tester.platformDispatcher.textScaleFactorTestValue = 1.7;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final truncated = find.text('Compone…');
      expect(tester.widget<Text>(truncated).semanticsLabel, 'Components');
      final baseline = find.ancestor(
        of: truncated,
        matching: find.byType(Baseline),
      );
      expect(tester.widget<Baseline>(baseline).baseline * 2.625, 100);
      final clippingBounds = tester.getSize(
        find.ancestor(of: truncated, matching: find.byType(OverflowBox)).first,
      );
      expect(clippingBounds.width * 2.625, closeTo(487, .001));
      expect(clippingBounds.height * 2.625, closeTo(130, .001));

      tester.view.physicalSize = const Size(1080, 2424);
      await tester.pumpAndSettle();
      expect(widths, [487, 733]);
      expect(truncated, findsNothing);
      expect(find.text('Components'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'reduced motion shows a persistent startup warning once per launch',
    (tester) async {
      _usePhoneViewport(tester);
      final warning = find.text('Reduce motion enabled');
      final dispatcher = tester.binding.platformDispatcher;
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);

      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      expect(warning, findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());

      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      if (!ios) {
        dispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
      }
      final gallery = GalleryApp(
        useNativePreview: true,
        nativeReduceMotion: ios,
      );
      await tester.pumpWidget(gallery);
      await tester.pumpAndSettle();
      expect(warning, findsOneWidget);
      expect(find.text('All animations will be disabled'), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
      expect(warning, findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(warning, findsNothing);
      await tester.tap(find.byTooltip('Dark appearance'));
      await tester.pumpAndSettle();
      expect(warning, findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(gallery);
      await tester.pumpAndSettle();
      expect(warning, findsOneWidget);
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('catalog-accordion')), findsOneWidget);
      expect(warning, findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Themes fades the selected ring in with the native curve', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Themes'));
    await tester.pumpAndSettle();

    const palettes = ['Default', 'Lavender', 'Mint', 'Sky'];
    const horizontalPadding = 20;
    final circles = [
      for (final palette in palettes)
        tester.getRect(find.widgetWithText(HeroPressableFeedback, palette)),
    ];
    final occupied = circles.fold(0.0, (sum, circle) => sum + circle.width);
    final spacing = (402 - 2 * horizontalPadding - occupied) / circles.length;
    var left = horizontalPadding + spacing / 2;
    for (final circle in circles) {
      expect(circle.left, closeTo(left, .01));
      left += circle.width + spacing;
    }

    Finder ring(String palette) => find.descendant(
      of: find.widgetWithText(HeroPressableFeedback, palette),
      matching: find.byWidgetPredicate((widget) {
        if (widget is! DecoratedBox) return false;
        final decoration = widget.decoration;
        return decoration is ShapeDecoration &&
            decoration.shape is CircleBorder &&
            (decoration.shape as CircleBorder).side.width == 2;
      }),
    );
    double opacity() => tester
        .widget<Opacity>(
          find
              .ancestor(of: ring('Lavender'), matching: find.byType(Opacity))
              .first,
        )
        .opacity;

    expect(ring('Default'), findsOneWidget);
    expect(ring('Lavender'), findsNothing);
    await tester.tap(find.text('Lavender'));
    await tester.pump();
    expect(ring('Default'), findsNothing);
    expect(opacity(), 0);
    for (final expected in [.125, .5, .875, 1.0]) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(opacity(), closeTo(expected, .001));
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'preview toolbar activates on release and on leaving a pressed action',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();

      final settings = find.byTooltip('Open settings');
      final settingsPress = await tester.startGesture(
        tester.getCenter(settings),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Open settings'), findsNothing);
      expect(find.text('Language'), findsNothing);
      await settingsPress.moveBy(const Offset(110, 100));
      await tester.pumpAndSettle();
      expect(find.text('Language'), findsOneWidget);
      await settingsPress.up();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      final appearance = find.byTooltip('Dark appearance');
      final appearancePress = await tester.startGesture(
        tester.getCenter(appearance),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Dark appearance'), findsNothing);
      expect(find.byTooltip('Light appearance'), findsNothing);
      await appearancePress.up();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Light appearance'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'an interrupted theme glyph keeps zooming through its full exit fade',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Dark appearance'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final lightAction = find.byTooltip('Light appearance');
      final sunlight = tester
          .widgetList<Icon>(
            find.descendant(of: lightAction, matching: find.byType(Icon)),
          )
          .last;
      final sun = find.byIcon(sunlight.icon!);

      double zoom() {
        var scale = 1.0;
        tester.element(sun).visitAncestorElements((element) {
          final widget = element.widget;
          if (widget is Transform) {
            scale = widget.transform.entry(0, 0);
            return false;
          }
          return widget is! AnimatedSwitcher;
        });
        return scale;
      }

      final beforeReverse = zoom();
      expect(beforeReverse, inExclusiveRange(0, .5));
      await tester.tap(lightAction);
      await tester.pump();
      expect(zoom(), closeTo(beforeReverse, .001));
      await tester.pump(const Duration(milliseconds: 100));
      expect(zoom(), inExclusiveRange(beforeReverse, 1));
      final fade = find.ancestor(
        of: sun,
        matching: find.byType(FadeTransition),
      );
      expect(
        tester.widget<FadeTransition>(fade.first).opacity.value,
        closeTo(7 / 9, .001),
      );
      await tester.pump(const Duration(milliseconds: 190));
      expect(sun, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 20));
      expect(sun, findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'iOS stack navigation blurs the theme glyph and keeps its glass view',
    (tester) async {
      _usePhoneViewport(tester);
      const presentation = MethodChannel(
        'dev.heroui.example/presentation_accessibility',
      );
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        presentation,
        (call) async => call.method == 'liquidGlassNavigation',
      );
      addTearDown(() => messenger.setMockMethodCallHandler(presentation, null));

      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      final themeAction = find.byTooltip('Dark appearance');
      final glass = find.descendant(
        of: themeAction,
        matching: find.byType(UiKitView),
      );
      final blur = find.descendant(
        of: themeAction,
        matching: find.byType(ImageFiltered),
      );
      expect(blur, findsNothing);
      final homeGlass = tester.state(glass);

      await tester.tap(find.text('Components'));
      await tester.pump();
      // The first visible frame may arrive late while the new page is built.
      await tester.pump(const Duration(milliseconds: 280));
      final catalog = ModalRoute.of(tester.element(find.text('Accordion')))!;
      expect(catalog.animation!.value, 0);
      await tester.pump(const Duration(milliseconds: 130));
      expect(blur, findsOneWidget);
      expect(tester.widget<ImageFiltered>(blur).enabled, isTrue);
      final catalogGlass = tester.state(glass);
      await tester.pumpAndSettle();
      expect(blur, findsNothing);
      expect(tester.state(glass), same(catalogGlass));

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      expect(blur, findsOneWidget);
      expect(tester.widget<ImageFiltered>(blur).enabled, isTrue);
      expect(tester.state(glass), same(homeGlass));
      await tester.pumpAndSettle();
      expect(blur, findsNothing);
      expect(tester.state(glass), same(homeGlass));
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'iOS paging follows the drag and responds to Reduce Transparency',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('catalog-button')));
      await tester.pumpAndSettle();

      final pages = find.byKey(const ValueKey('variant-pages'));
      final controller = tester.widget<PageView>(pages).controller!;
      final glass = find.byType(HeroGlassView);
      expect(tester.widget<HeroGlassView>(glass).intensity, 100);
      final gesture = await tester.startGesture(const Offset(304, 680));
      await gesture.moveBy(const Offset(0, -8));
      expect(controller.offset, 0);
      await gesture.moveBy(const Offset(0, -6));
      expect(controller.offset, closeTo(4, .001));
      await gesture.moveBy(const Offset(0, 2));
      expect(controller.offset, closeTo(2, .001));
      await gesture.moveBy(const Offset(0, -426));
      await tester.pump();
      final halfway = controller.page!.clamp(0, .5) * 2;
      final blur = tester
          .widgetList<HeroGlassView>(glass)
          .firstWhere(
            (widget) =>
                widget.tint == HeroGlassTint.systemUltraThinMaterialLight,
          );
      expect(blur.intensity, closeTo(halfway * 30, .001));
      expect(blur.intensity, greaterThan(27));

      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'dev.heroui.example/presentation_accessibility',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('reduceTransparency', true),
        ),
        (_) {},
      );
      await tester.pump();
      expect(glass, findsNothing);
      final fade = find.ancestor(
        of: find.text('Small Button'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Opacity &&
              (widget.opacity - (1 - halfway)).abs() < .001,
        ),
      );
      expect(fade, findsOneWidget);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(glass, findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('iOS variants distinguish a held flick from a slow short drag', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('catalog-button')));
    await tester.pumpAndSettle();

    final pages = tester
        .widget<PageView>(find.byKey(const ValueKey('variant-pages')))
        .controller!;

    Future<double> shortDrag(Duration step, Duration hold) async {
      final gesture = await tester.startGesture(const Offset(361, 670));
      for (var index = 1; index <= 12; index++) {
        await tester.pump(step);
        await gesture.moveBy(const Offset(0, -20), timeStamp: step * index);
      }
      expect(pages.page, inExclusiveRange(.2, .3));
      await tester.pump(hold);
      final releasedAt = pages.page!;
      await gesture.up(timeStamp: step * 12 + hold);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final duringSnap = pages.page!;
      await tester.pumpAndSettle();
      final target = pages.page!;
      expect(
        duringSnap,
        closeTo(target + (releasedAt - target) * math.pow(.99, 100), .015),
      );
      return target;
    }

    final flick = await shortDrag(
      const Duration(milliseconds: 16),
      const Duration(milliseconds: 80),
    );
    pages.jumpToPage(0);
    await tester.pumpAndSettle();
    final slow = await shortDrag(
      const Duration(milliseconds: 80),
      const Duration(milliseconds: 16),
    );
    expect([flick, slow], [1.0, 0.0]);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('iOS variant boundaries stretch and return at both ends', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('catalog-button')));
    await tester.pumpAndSettle();

    final pages = tester
        .widget<PageView>(find.byKey(const ValueKey('variant-pages')))
        .controller!;
    final position = pages.position;
    final viewport = position.viewportDimension;
    const pull = 240.0;
    const resisted = (pull - 10) * .55;
    final stretch = viewport * resisted / (viewport + resisted);
    for (final direction in const [-1.0, 1.0]) {
      final last = direction > 0;
      final edge = last ? position.maxScrollExtent : position.minScrollExtent;
      position.jumpTo(edge);
      await tester.pumpAndSettle();
      final label = find.text(last ? 'Download now' : 'Small Button');
      final resting = tester.getRect(label);

      final gesture = await tester.startGesture(Offset(361, last ? 670 : 230));
      await gesture.moveBy(Offset(0, -direction * pull));
      await tester.pump();
      expect(direction * (position.pixels - edge), closeTo(stretch, .1));
      expect(
        tester.getRect(label).width,
        closeTo(resting.width * (1 - .2 * stretch / viewport), .1),
      );

      await gesture.cancel();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(direction * (position.pixels - edge), closeTo(stretch * .15, 1));
      await tester.pumpAndSettle();
      expect(position.pixels, edge);

      final flick = position.physics.createBallisticSimulation(
        position.copyWith(pixels: edge + direction * 90),
        direction * 750,
      )!;
      expect(direction * (flick.x(.2) - edge), closeTo(19.5, 1.5));

      final shortFlick = position.physics.createBallisticSimulation(
        position.copyWith(pixels: edge + direction * 64),
        direction * 1200,
      )!;
      expect(direction * (shortFlick.x(.025) - edge), closeTo(70, 1));
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'iOS status bar returns variants to the first page and updates the picker',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('catalog-button')));
      await tester.pumpAndSettle();

      final pages = tester
          .widget<PageView>(find.byKey(const ValueKey('variant-pages')))
          .controller!;
      Future<void> tapStatusBar() async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.statusBar.name,
          SystemChannels.statusBar.codec.encodeMethodCall(
            const MethodCall('handleScrollToTop'),
          ),
          (_) {},
        );
      }

      Finder selected(String label) => find.ancestor(
        of: find.text(label).hitTestable(),
        matching: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.selected == true,
        ),
      );

      pages.jumpToPage(5);
      await tester.pumpAndSettle();
      await tapStatusBar();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      expect(pages.page, lessThan(5));
      expect(pages.page, greaterThan(0));
      await tester.pumpAndSettle();
      expect(pages.page, 0);

      pages.jumpToPage(5);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show variants'));
      final backdrop = find.byKey(const ValueKey('variant-picker-backdrop'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        tester.widget<HeroGlassView>(backdrop).intensity,
        closeTo(6.25, .1),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<HeroGlassView>(backdrop).intensity, 50);
      expect(tester.widget<HeroGlassView>(backdrop).tint, HeroGlassTint.light);
      expect(selected('Icon only'), findsOneWidget);

      await tapStatusBar();
      await tester.pumpAndSettle();
      expect(pages.page, 0);
      expect(selected('Sizes'), findsOneWidget);
      expect(selected('Icon only'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(backdrop, findsNothing);
      await tester.tap(find.byTooltip('Dark appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      expect(tester.widget<HeroGlassView>(backdrop).intensity, 75);
      expect(tester.widget<HeroGlassView>(backdrop).tint, HeroGlassTint.dark);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      final shadow = find.byKey(const ValueKey('catalog-scrollShadow'));
      await tester.ensureVisible(shadow);
      await tester.pumpAndSettle();
      await tester.tap(shadow);
      await tester.pumpAndSettle();

      final shadowPages = tester
          .widget<PageView>(find.byKey(const ValueKey('variant-pages')))
          .controller!;
      shadowPages.jumpToPage(1);
      await tester.pumpAndSettle();
      await tapStatusBar();
      await tester.pumpAndSettle();
      expect(shadowPages.page, 1);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'Android gallery offsets both routes and fades the new page on push and pop',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();

      final homeLogo = find.byWidgetPredicate(
        (widget) => widget is Image && widget.semanticLabel == 'HeroUI',
      );
      final title = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Components'),
      );
      double opacityOf(Finder finder) {
        final fades = find.ancestor(
          of: finder,
          matching: find.byType(FadeTransition),
        );
        return tester
            .widgetList<FadeTransition>(fades)
            .fold(1.0, (opacity, fade) => opacity * fade.opacity.value);
      }

      final homeCenter = tester.getCenter(homeLogo).dx;
      await tester.tap(find.text('Components'));
      await tester.pump();
      await tester.pump();
      final firstTitleCenter = tester.getCenter(title).dx;
      expect(opacityOf(title), 0);

      await tester.pump(const Duration(milliseconds: 45));
      expect(opacityOf(title), 0);
      expect(tester.getCenter(homeLogo).dx, lessThan(homeCenter));
      expect(opacityOf(homeLogo), 1);
      await tester.pump(const Duration(milliseconds: 45));
      expect(opacityOf(title), closeTo(40 / 83, .01));

      await tester.pumpAndSettle();
      final titleCenter = tester.getCenter(title).dx;
      expect(firstTitleCenter - titleCenter, closeTo(40.2, .1));
      expect(opacityOf(title), 1);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 33));
      expect(opacityOf(title), 1);
      expect(opacityOf(homeLogo), 1);
      expect(tester.getCenter(title).dx, greaterThan(titleCenter));
      await tester.pump(const Duration(milliseconds: 44));
      expect(opacityOf(title), closeTo(41 / 83, .01));
      await tester.pump(const Duration(milliseconds: 47));
      expect(opacityOf(title), 0);
      await tester.pumpAndSettle();
      expect(tester.getCenter(homeLogo).dx, homeCenter);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('Android gallery selects the scale transition below API 33', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    const platform = MethodChannel(
      'dev.heroui.example/presentation_accessibility',
    );
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(platform, (call) async {
      expect(call.method, 'androidStackTransitions');
      return {'modern': false, 'bottomSlideMillis': 400};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(platform, null));
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();

    final title = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Components'),
    );
    await tester.tap(find.text('Components'));
    await tester.pump();
    await tester.pump();
    final entering = tester.getRect(title);
    await tester.pumpAndSettle();
    final settled = tester.getRect(title);
    expect(entering.center.dx, closeTo(settled.center.dx, .1));
    expect(entering.width, closeTo(settled.width * .85, .1));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Android catalog completes a return that interrupts a push', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();

    final catalogTitle = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Components'),
    );
    final resting = tester.getCenter(catalogTitle).dx;
    await tester.tap(find.byKey(const ValueKey('catalog-button')));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(
      tester.getCenter(catalogTitle).dx,
      inExclusiveRange(resting - 40.2, resting),
    );

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(tester.getCenter(catalogTitle).dx, closeTo(resting - 40.2, .1));

    final destinationTitle = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Button'),
    );
    final fades = tester.widgetList<FadeTransition>(
      find.ancestor(
        of: destinationTitle,
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fades.any((fade) => fade.opacity.value == 0), isTrue);

    await tester.pump(const Duration(milliseconds: 150));
    final eased = Curves.easeInOutCubicEmphasized.transform(150 / 450);
    expect(
      tester.getCenter(catalogTitle).dx,
      closeTo(resting - 40.2 * (1 - eased), .1),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getCenter(catalogTitle).dx, resting);
    expect(destinationTitle, findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'Android showcases slides from the bottom at the system medium duration',
    (tester) async {
      _usePhoneViewport(tester);
      const platform = MethodChannel(
        'dev.heroui.example/presentation_accessibility',
      );
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(platform, (_) async {
        return {'modern': true, 'bottomSlideMillis': 440};
      });
      addTearDown(() => messenger.setMockMethodCallHandler(platform, null));
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();

      final entry = find.text('Showcases');
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pump();
      await tester.pump();
      final title = find.text('Super App Paywall');
      final start = tester.getCenter(title).dy;
      await tester.pump(const Duration(milliseconds: 110));
      final quarter = tester.getCenter(title).dy;
      await tester.pumpAndSettle();
      final settled = tester.getCenter(title).dy;
      expect(start - settled, closeTo(874, 1));
      expect((start - quarter) / (start - settled), closeTo(.14645, .001));

      final carousel = find.byKey(const ValueKey('showcase-pages'));
      final backdrop = find.descendant(
        of: carousel,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image ==
                  const AssetImage(
                    'assets/native/showcase-backdrop-super-app-paywall-light.png',
                  ),
        ),
      );
      expect(tester.widget<Image>(backdrop).opacity?.value, .30);
      expect(
        find.descendant(of: carousel, matching: find.byType(ImageFiltered)),
        findsNothing,
      );

      final pages = tester.widget<PageView>(carousel).controller!;
      pages.jumpTo(pages.position.viewportDimension * .75);
      await tester.pump();
      final raycastBackdrop = find.descendant(
        of: carousel,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image ==
                  const AssetImage(
                    'assets/native/showcase-backdrop-raycast-showcase-light.png',
                  ),
        ),
      );
      final raycastOpacity = tester.widget<Image>(raycastBackdrop).opacity!;
      var backdropRepaints = 0;
      void onBackdropOpacityChanged() => backdropRepaints++;
      raycastOpacity.addListener(onBackdropOpacityChanged);
      pages.jumpToPage(1);
      raycastOpacity.removeListener(onBackdropOpacityChanged);
      expect(backdropRepaints, greaterThan(0));
      expect(raycastOpacity.value, .30);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Showcases anchors the outgoing layer and expands the incoming backdrop',
    (tester) async {
      _usePhoneViewport(tester);
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();

      final entry = find.text('Showcases');
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      final carousel = find.byKey(const ValueKey('showcase-pages'));
      final viewport = tester.getRect(carousel);
      final title = find.text('Super App Paywall');
      final titleStyle = tester.widget<Text>(title).style!;
      final artwork = find.descendant(
        of: carousel,
        matching: find.byWidgetPredicate(
          (widget) => widget is AspectRatio && widget.aspectRatio == .5,
        ),
      );
      expect(titleStyle.height, 28 / 24);
      expect(titleStyle.fontWeight, ios ? FontWeight.w600 : FontWeight.w400);
      expect(
        tester.getTopLeft(artwork).dy - tester.getBottomLeft(title).dy,
        closeTo(20, .01),
      );
      final titleY = tester.getCenter(title).dy;
      final pages = tester.widget<PageView>(carousel).controller!;

      pages.jumpTo(viewport.height / 2);
      await tester.pump();
      Finder backdrop(String file) {
        final root = ios
            ? find.descendant(
                of: carousel,
                matching: find.byType(ImageFiltered),
              )
            : carousel;
        final asset = AssetImage(
          'assets/native/${ios ? '' : 'showcase-backdrop-'}$file',
        );
        return find.descendant(
          of: root,
          matching: find.byWidgetPredicate(
            (widget) => widget is Image && widget.image == asset,
          ),
        );
      }

      final outgoing = tester.getRect(backdrop('super-app-paywall-light.png'));
      final incoming = tester.getRect(backdrop('raycast-showcase-light.png'));
      expect(outgoing.center.dy, closeTo(viewport.center.dy, .01));
      expect(incoming.center.dy, closeTo(viewport.bottom, .01));
      expect(incoming.width, closeTo(viewport.width * 3, .01));
      final scaledTitleY =
          viewport.center.dy + (titleY - viewport.center.dy) * .75;
      expect(
        tester.getCenter(title).dy,
        closeTo(scaledTitleY - (ios ? 0 : viewport.height / 2), .01),
      );
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'Showcases applies touch slop and keeps drag velocity through a hold',
    (tester) async {
      _usePhoneViewport(tester);
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      final entry = find.text('Showcases');
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      final carousel = find.byKey(const ValueKey('showcase-pages'));
      final pages = tester.widget<PageView>(carousel).controller!;

      final gesture = await tester.startGesture(const Offset(20, 640));
      final distance = ios ? 350.0 : 208.0;
      for (var frame = 1; frame <= 8; frame++) {
        await tester.pump(const Duration(milliseconds: 30));
        await gesture.moveBy(
          Offset(0, -distance / 8),
          timeStamp: Duration(milliseconds: frame * 30),
        );
      }
      await tester.pump(const Duration(milliseconds: 760));
      expect(pages.page, closeTo((ios ? 340 : 182) / 874, .001));
      await gesture.up(timeStamp: const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(pages.page, 1);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('iOS Showcases lets a fast fling pass an intermediate page', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Showcases'));
    await tester.pumpAndSettle();
    final carousel = find.byKey(const ValueKey('showcase-pages'));
    final pages = tester.widget<PageView>(carousel).controller!;

    await tester.flingFrom(const Offset(44, 750), const Offset(0, -646), 3000);
    await tester.pump();
    final releasedAt = pages.page!;
    await tester.pump(const Duration(milliseconds: 100));
    final duringSnap = pages.page!;
    expect(duringSnap, closeTo(2 - (2 - releasedAt) * math.pow(.99, 100), .01));

    final touch = await tester.startGesture(const Offset(44, 600));
    await tester.pump(const Duration(milliseconds: 80));
    expect(pages.page, closeTo(duringSnap, .001));
    await touch.up();
    await tester.pumpAndSettle();
    expect(pages.page, 2);
    expect(find.text('Cooking Onboarding').hitTestable(), findsOneWidget);

    await tester.flingFrom(const Offset(44, 104), const Offset(0, 646), 3000);
    await tester.pumpAndSettle();
    expect(pages.page, 0);
    expect(find.text('Super App Paywall').hitTestable(), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'Android gallery consumes the touch sample that starts the drag',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final scroll = find.ancestor(
        of: find.byKey(const ValueKey('catalog-accordion')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll).position;
      for (final x in [12.0, 130.0]) {
        final gesture = await tester.startGesture(Offset(x, 490));
        await gesture.moveBy(const Offset(0, -8));
        await tester.pump();
        expect(position.pixels, 0);
        await gesture.moveBy(const Offset(0, -18));
        await tester.pump();
        expect(position.pixels, 0);
        await gesture.moveBy(const Offset(0, -20));
        await tester.pump();
        expect(position.pixels, 20);
        await gesture.moveBy(const Offset(0, 10));
        await tester.pump();
        expect(position.pixels, 10);
        await gesture.cancel();
        position.jumpTo(0);
        await tester.pumpAndSettle();
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Android gallery follows the native OverScroller fling trajectory',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final scroll = find.ancestor(
        of: find.byKey(const ValueKey('catalog-accordion')),
        matching: find.byType(Scrollable),
      );
      final position =
          tester.state<ScrollableState>(scroll).position
              as ScrollPositionWithSingleContext;
      position.jumpTo(150);
      position.goBallistic(1000);
      await tester.pump();
      for (final displacement in [89, 142, 172, 187, 193]) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(position.pixels - 150, closeTo(displacement, 1));
      }
      await tester.pumpAndSettle();
      expect(position.pixels, 344);

      position.goBallistic(1000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final interruptedAt = position.pixels;
      final gesture = await tester.startGesture(const Offset(12, 490));
      await tester.pump();
      await gesture.moveBy(const Offset(0, -4));
      await tester.pump();
      expect(position.pixels, interruptedAt + 4);
      await gesture.cancel();
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'ScrollShadow consumes the platform threshold on either axis',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final entry = find.byKey(const ValueKey('catalog-scrollShadow'));
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pumpAndSettle();
      final pages = tester
          .widget<PageView>(find.byKey(const ValueKey('variant-pages')))
          .controller!;
      final android = defaultTargetPlatform == TargetPlatform.android;
      for (final (index, axis) in [Axis.vertical, Axis.horizontal].indexed) {
        pages.jumpToPage(index);
        await tester.pumpAndSettle();

        final scroll = find
            .descendant(
              of: find.byType(HeroScrollShadow),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    axisDirectionToAxis(widget.axisDirection) == axis,
              ),
            )
            .hitTestable();
        final position = tester.state<ScrollableState>(scroll).position;
        final gesture = await tester.startGesture(tester.getCenter(scroll));
        for (final (delta, expected) in [
          (-8.0, 0.0),
          (-18.0, android ? 0.0 : 16.0),
          (-20.0, android ? 20.0 : 36.0),
          (10.0, android ? 10.0 : 26.0),
        ]) {
          await gesture.moveBy(
            axis == Axis.horizontal ? Offset(delta, 0) : Offset(0, delta),
          );
          await tester.pump();
          expect(position.pixels, closeTo(expected, .001), reason: '$axis');
        }
        await gesture.cancel();
        await tester.pumpAndSettle();

        if (android && axis == Axis.horizontal) {
          for (final pause in [40, 41]) {
            position.jumpTo(100);
            await tester.pumpAndSettle();
            final swipe = await tester.startGesture(tester.getCenter(scroll));
            for (var sample = 1; sample <= 8; sample++) {
              await tester.pump(const Duration(milliseconds: 30));
              await swipe.moveBy(
                const Offset(-5, 0),
                timeStamp: Duration(milliseconds: sample * 30),
              );
            }
            final held = position.pixels;
            await tester.pump(Duration(milliseconds: pause));
            await swipe.up(timeStamp: Duration(milliseconds: 240 + pause));
            await tester.pumpAndSettle();
            expect(
              position.pixels - held,
              pause == 40 ? closeTo(8, 1) : 0,
              reason: 'release after $pause ms',
            );
          }
        }
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Android ScrollShadow uses platform paragraph breaks', (
    tester,
  ) async {
    const channel = MethodChannel('dev.heroui/paragraph_layout');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final measurements = <(Object?, Object?)>[];
    late String paragraph;
    late String wrapped;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'wrap');
      final args = call.arguments as Map;
      final paragraphs = (args['paragraphs'] as List).cast<String>();
      expect(paragraphs, hasLength(12));
      paragraph = paragraphs.first;
      wrapped = paragraph.replaceFirst(' consectetur', '\nconsectetur');
      measurements.add((args['width'], args['fontSize']));
      return [wrapped, ...paragraphs.skip(1)];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await _openBooleanPreview(tester, Demo.scrollShadow, variant: 'Vertical');
    expect(measurements, [(338, 16)]);
    final body = tester.widget<Text>(find.text(wrapped));
    expect(body.softWrap, isFalse);
    expect(body.semanticsLabel, paragraph);

    tester.view.devicePixelRatio = 2.625;
    tester.view.physicalSize = const Size(1080, 2424);
    await tester.pumpAndSettle();
    expect(measurements, [(338, 16), (912, 42)]);
    expect(find.text(wrapped), findsOneWidget);

    final platform = tester.platformDispatcher;
    addTearDown(platform.clearTextScaleFactorTestValue);
    platform.textScaleFactorTestValue = 1.55;
    await tester.pumpAndSettle();
    final wrappedBody = find.text(wrapped);
    final scaler = MediaQuery.textScalerOf(tester.element(wrappedBody));
    const density = 2.625;
    final lineHeight = (scaler.scale(24) * density).ceil();
    expect(measurements.last, (912, (scaler.scale(16) * density).ceil()));
    expect(
      tester.getRect(wrappedBody).height * density,
      closeTo(lineHeight * 2, .03),
    );
    platform.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();

    final laterHeading = find.text('Ut Enim Ad Minima Veniam');
    final article = find.descendant(
      of: find.byType(HeroScrollShadow),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(laterHeading, 240, scrollable: article);
    await tester.pumpAndSettle();
    final laterParagraph = find.textContaining(
      RegExp(r'^Ut enim ad minima veniam, quis nostrum'),
    );
    expect(
      tester.getTopLeft(laterParagraph).dy -
          tester.getBottomLeft(laterHeading).dy,
      closeTo(12, .001),
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS ScrollShadow follows Native Dynamic Type', (tester) async {
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearTextScaleFactorTestValue);
    await _openBooleanPreview(tester, Demo.scrollShadow, variant: 'Vertical');

    final title = find.text('Lorem Ipsum Dolor Sit Amet');
    final before = tester.getSize(title).height;
    platform.textScaleFactorTestValue = 28 / 17;
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(title).textScaler?.scale(30),
      closeTo(53.58, .01),
    );
    expect(tester.getSize(title).height, greaterThan(before));
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'long Dialog fades in and scrolls its body independently',
    (tester) async {
      const channel = MethodChannel('dev.heroui/paragraph_layout');
      final messenger = tester.binding.defaultBinaryMessenger;
      final measured = <(int, int)>[];
      String? text;
      String? wrapped;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'wrap');
        final args = call.arguments as Map;
        final paragraphs = (args['paragraphs'] as List).cast<String>();
        expect(paragraphs, hasLength(4));
        measured.add((args['width'] as int, args['fontSize'] as int));
        final lines = [
          for (final paragraph in paragraphs)
            RegExp(r'[^ ]+(?: [^ ]+){0,5}')
                .allMatches(paragraph)
                .map((match) => match.group(0)!)
                .join('\n'),
        ];
        text = [...paragraphs, ...paragraphs].join('\n\n');
        wrapped = [...lines, ...lines].join('\n\n');
        return lines;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      const variant = 'Dialog with long content';
      await _openBooleanPreview(tester, Demo.dialog, variant: variant);
      await tester.tap(find.text(variant).hitTestable());
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final backdrop = find.byWidgetPredicate(
        (widget) => switch (widget) {
          FadeTransition(child: ColoredBox(:final color)) =>
            color == const Color(0xfff5f5f4),
          _ => false,
        },
      );
      expect(tester.widget<FadeTransition>(backdrop).opacity.value, .125);
      await tester.pumpAndSettle();
      if (defaultTargetPlatform == TargetPlatform.android) {
        expect(measured, [(314, 14)]);
        final copy = tester.widget<Text>(find.text(wrapped!));
        expect(copy.softWrap, isFalse);
        expect(copy.semanticsLabel, text);

        final thumb = find.descendant(
          of: find.byType(HeroScrollShadow),
          matching: find.byType(AndroidScrollIndicator),
        );
        expect(thumb, findsOneWidget);
        final paint = tester.widget<CustomPaint>(
          find.descendant(
            of: thumb,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is CustomPaint &&
                  widget.foregroundPainter is ScrollbarPainter,
            ),
          ),
        );
        final painter = paint.foregroundPainter! as ScrollbarPainter;
        final opacity = painter.fadeoutOpacityAnimation;
        expect(painter.color, const Color(0x4f000000));
        expect(opacity.value, 1);
        await tester.pump(const Duration(milliseconds: 1200));
        expect(opacity.value, 1);
        for (var tick = 0; tick < 80 && opacity.value == 1; tick++) {
          await tester.pump(const Duration(milliseconds: 5));
        }
        final firstFade = opacity.value;
        expect(firstFade, inExclusiveRange(.95, 1));
        await tester.pump(const Duration(milliseconds: 125));
        expect(opacity.value, closeTo(firstFade - .5, .001));
        await tester.pump(const Duration(milliseconds: 125));
        expect(opacity.value, 0);
      } else {
        expect(measured, isEmpty);
      }

      final title = find.text('Upload Audio').hitTestable();
      final agree = find.text('Agree to Terms').hitTestable();
      final header = tester.getRect(title);
      final footer = tester.getRect(agree);
      final shadow = find.byType(HeroScrollShadow);
      final surface = tester
          .element(shadow)
          .findAncestorWidgetOfExactType<Material>()!;
      expect(
        tester.getSize(shadow).width,
        tester.getSize(find.byWidget(surface)).width,
      );
      final scrollable = find.descendant(
        of: shadow,
        matching: find.byType(Scrollable),
      );
      await tester.drag(scrollable, const Offset(0, -210));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(scrollable).position.pixels,
        greaterThan(120),
      );
      expect(tester.getRect(title), header);
      expect(tester.getRect(agree), footer);
      await tester.tap(agree);
      await tester.pumpAndSettle();
      expect(title, findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Android gallery flings after a hold at the end of a drag', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();

    final scroll = find.ancestor(
      of: find.byKey(const ValueKey('catalog-accordion')),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scroll).position;
    final gesture = await tester.startGesture(const Offset(12, 490));
    for (var frame = 1; frame <= 8; frame++) {
      await tester.pump(const Duration(milliseconds: 30));
      await gesture.moveBy(
        const Offset(0, -5),
        timeStamp: Duration(milliseconds: frame * 30),
      );
    }
    final held = position.pixels;
    await tester.pump(const Duration(milliseconds: 550));
    expect(position.pixels, held);

    await gesture.up(timeStamp: const Duration(milliseconds: 790));
    await tester.pumpAndSettle();
    expect(position.pixels - held, closeTo(8, 1));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'iOS gallery keeps drag travel beyond the native touch threshold',
    (tester) async {
      _usePhoneViewport(tester);
      tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final scroll = find.ancestor(
        of: find.byKey(const ValueKey('catalog-accordion')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll).position;
      for (final samples in const [
        [6.0, 4.0, 14.0, 32.0],
        [24.0, 32.0],
        [-6.0, -18.0, -32.0],
      ]) {
        position.jumpTo(150);
        await tester.pumpAndSettle();
        final gesture = await tester.startGesture(const Offset(240, 480));
        var travel = 0.0;
        for (final delta in samples) {
          await gesture.moveBy(Offset(0, -delta));
          travel += delta;
          await tester.pump();
          final moved = (travel.abs() - 10).clamp(0.0, double.infinity);
          expect(position.pixels, closeTo(150 + travel.sign * moved, .01));
        }
        await gesture.cancel();
        await tester.pumpAndSettle();
      }

      for (final speed in [300.0, 400.0]) {
        position.jumpTo(150);
        await tester.pumpAndSettle();
        await tester.flingFrom(
          const Offset(240, 480),
          const Offset(0, -96),
          speed,
        );
        await tester.pumpAndSettle();
        if (speed == 300) {
          expect(position.pixels, closeTo(236, .1));
        } else {
          expect(position.pixels, greaterThan(300));
        }
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'iOS gallery retains held momentum until new touch samples change it',
    (tester) async {
      _usePhoneViewport(tester);
      tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final scroll = find.ancestor(
        of: find.byKey(const ValueKey('catalog-accordion')),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll).position;
      const step = Duration(milliseconds: 16);
      for (final (hold, brake) in const [
        (Duration(milliseconds: 150), false),
        (Duration(milliseconds: 1500), false),
        (Duration(milliseconds: 150), true),
      ]) {
        position.jumpTo(150);
        await tester.pumpAndSettle();
        final gesture = await tester.startGesture(const Offset(240, 500));
        var time = Duration.zero;
        for (var sample = 0; sample < 12; sample++) {
          time += step;
          await tester.pump(step);
          await gesture.moveBy(const Offset(0, -8), timeStamp: time);
        }
        if (brake) {
          for (var sample = 0; sample < 4; sample++) {
            time += step;
            await tester.pump(step);
            await gesture.moveBy(const Offset(0, -1), timeStamp: time);
          }
        }
        final dragged = position.pixels;
        await tester.pump(hold);
        await gesture.up(timeStamp: time + hold);
        await tester.pumpAndSettle();
        if (brake) {
          expect(position.pixels, closeTo(dragged, .1));
        } else {
          expect(position.pixels, greaterThan(dragged + 100));
        }
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'iOS gallery uses reversible rubber banding at both scroll boundaries',
    (tester) async {
      _usePhoneViewport(tester);
      tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final scroll = find.byType(CustomScrollView);
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: scroll, matching: find.byType(Scrollable)),
          )
          .position;
      for (final direction in const [-1.0, 1.0]) {
        final edge = direction < 0
            ? position.minScrollExtent
            : position.maxScrollExtent;
        for (final samples in const [
          [210.0],
          [52.0, 38.0, 120.0],
        ]) {
          position.jumpTo(edge);
          await tester.pumpAndSettle();
          final gesture = await tester.startGesture(const Offset(240, 480));
          for (final distance in samples) {
            await gesture.moveBy(Offset(0, -direction * distance));
            await tester.pump();
          }
          expect(direction * (position.pixels - edge), closeTo(97.7, .1));

          await gesture.moveBy(Offset(0, direction * 80));
          await tester.pump();
          expect(direction * (position.pixels - edge), closeTo(61.37, .1));

          await gesture.cancel();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          expect(direction * (position.pixels - edge), closeTo(10.15, .5));
          await tester.pumpAndSettle();
          expect(position.pixels, edge);
        }
      }

      final fastPull = position.physics.createBallisticSimulation(
        position.copyWith(pixels: -44.87),
        -750,
      )!;
      expect(fastPull.x(.033), closeTo(-49.27, .65));
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'iOS Themes indicator uses the native viewport and track insets',
    (tester) async {
      _usePhoneViewport(tester);
      tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      const presentation = MethodChannel(
        'dev.heroui.example/presentation_accessibility',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        presentation,
        (call) async => call.method == 'liquidGlassNavigation',
      );
      addTearDown(() => messenger.setMockMethodCallHandler(presentation, null));
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Themes'));
      await tester.pumpAndSettle();

      final scroll = find.ancestor(
        of: find.text('Mint'),
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scroll).position;
      final paint = tester.widget<CustomPaint>(
        find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint &&
              widget.foregroundPainter is ScrollbarPainter,
        ),
      );
      final painter = paint.foregroundPainter! as ScrollbarPainter;
      expect(painter.padding, const EdgeInsets.only(top: 116, bottom: 62));
      final contentLength =
          position.viewportDimension + position.maxScrollExtent;
      expect(
        painter.minLength,
        closeTo(690 * position.viewportDimension / contentLength, .01),
      );

      position.jumpTo(200);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      final grab = await tester.startGesture(const Offset(397, 330));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 100));
      expect(painter.thickness, 8);
      await grab.moveBy(const Offset(0, 60));
      await tester.pump();
      expect(position.pixels, greaterThan(250));
      await grab.cancel();
      await tester.pumpAndSettle();
      expect(painter.thickness, 3);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  for (final liquidGlass in [true, false]) {
    testWidgets(
      'iOS back history selects live routes in ${liquidGlass ? 'Liquid Glass' : 'compatibility mode'}',
      (tester) async {
        _usePhoneViewport(tester);
        const presentation = MethodChannel(
          'dev.heroui.example/presentation_accessibility',
        );
        const viewType = 'dev.heroui.example/toolbar_glass_action';
        final messenger = tester.binding.defaultBinaryMessenger;
        final channels = <MethodChannel>[];
        final menus = <int, List<Map<Object?, Object?>>>{};
        messenger.setMockMethodCallHandler(
          presentation,
          (call) async =>
              (liquidGlass && call.method == 'liquidGlassNavigation') ||
              call.method == 'nativeBackHistory',
        );
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
          call,
        ) async {
          if (call.method == 'dispose') menus.remove(call.arguments);
          if (call.method != 'create') return null;
          final args = call.arguments as Map;
          final id = args['id'] as int;
          final channel = MethodChannel('${args['viewType']}/$id');
          channels.add(channel);
          messenger.setMockMethodCallHandler(channel, (_) async => null);
          if (args['viewType'] == viewType) {
            final params = const StandardMessageCodec().decodeMessage(
              ByteData.sublistView(args['params'] as Uint8List),
            ) as Map;
            if (params['history'] case final List entries) {
              menus[id] = entries.cast<Map<Object?, Object?>>();
            }
          }
          return null;
        });
        addTearDown(() {
          messenger.setMockMethodCallHandler(presentation, null);
          for (final channel in channels) {
            messenger.setMockMethodCallHandler(channel, null);
          }
        });

        Future<void> select(int viewId, int routeId) async {
          await messenger.handlePlatformMessage(
            '$viewType/$viewId',
            const StandardMethodCodec().encodeMethodCall(
              MethodCall('selectHistory', routeId),
            ),
            (_) {},
          );
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(const GalleryApp(useNativePreview: true));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Components'));
        await tester.pumpAndSettle();
        expect(menus.values.single.map((item) => item['title']), ['index']);

        final accordion = find.text('Accordion').hitTestable();
        await tester.tap(accordion);
        await tester.pumpAndSettle();
        final nested = menus.entries.singleWhere(
          (entry) => entry.value.length == 2,
        );
        expect(nested.value.map((item) => item['title']), [
          'Components',
          'index',
        ]);
        final catalogId = nested.value.first['id'] as int;
        await select(nested.key, catalogId);
        expect(find.text('Alert').hitTestable(), findsOneWidget);

        await tester.tap(accordion);
        await tester.pumpAndSettle();
        final current = menus.entries.singleWhere(
          (entry) => entry.value.length == 2,
        );
        await select(current.key, current.value.last['id'] as int);
        expect(
          find.text('View components in action').hitTestable(),
          findsOneWidget,
        );

        await tester.tap(find.text('Components'));
        await tester.pumpAndSettle();
        await tester.tap(accordion);
        await tester.pumpAndSettle();
        final reopened = menus.entries.singleWhere(
          (entry) => entry.value.length == 2,
        );
        await select(reopened.key, catalogId);
        expect(find.text('Alert').hitTestable(), findsNothing);
      },
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );
  }

  testWidgets(
    'iOS stack keeps toolbar buttons in place as the page follows a back swipe',
    (tester) async {
      _usePhoneViewport(tester);
      const presentation = MethodChannel(
        'dev.heroui.example/presentation_accessibility',
      );
      const backSwipe = MethodChannel('dev.heroui.example/back_swipe');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        presentation,
        (call) async => call.method == 'liquidGlassNavigation',
      );
      messenger.setMockMethodCallHandler(backSwipe, (_) async => null);
      addTearDown(() {
        messenger.setMockMethodCallHandler(presentation, null);
        messenger.setMockMethodCallHandler(backSwipe, null);
      });
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      final homeText = find.text(
        'View components in action',
        skipOffstage: false,
      );
      final homeOrigin = tester.getTopLeft(homeText);
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final back = find.byTooltip('Back');
      final appearance = find.byTooltip('Dark appearance');
      final glass = find.descendant(
        of: appearance,
        matching: find.byType(UiKitView),
      );
      final blurredGlyph = find.descendant(
        of: appearance,
        matching: find.byType(ImageFiltered),
      );
      final flightGlyph = find.descendant(
        of: appearance,
        matching: find.byType(Icon),
      );
      final beforeSwipe = tester.state(glass);
      final row = find.text('Accordion');
      final roundedPage = find.ancestor(
        of: row,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is ClipRSuperellipse &&
              widget.clipBehavior == Clip.antiAlias,
        ),
      );
      expect(roundedPage, findsNothing);
      final backOrigin = tester.getCenter(back);
      final appearanceOrigin = tester.getCenter(appearance);
      final rowOrigin = tester.getTopLeft(row);

      final swipe = await tester.startGesture(const Offset(3, 395));
      await swipe.moveBy(const Offset(28, 0));
      await tester.pump();
      await swipe.moveBy(const Offset(97, 0));
      await tester.pump();
      final travel = tester.getTopLeft(row).dx - rowOrigin.dx;
      expect(travel, closeTo(113, 1));
      expect(roundedPage, findsOneWidget);
      expect(blurredGlyph, findsNothing);
      expect(flightGlyph, findsOneWidget);
      expect(
        tester.getTopLeft(homeText).dx,
        closeTo(homeOrigin.dx - .3 * (402 - travel), 1),
      );
      for (final (button, origin) in [
        (back, backOrigin),
        (appearance, appearanceOrigin),
      ]) {
        expect([
          for (var i = 0; i < button.evaluate().length; i++)
            tester.getCenter(button.at(i)),
        ], contains(offsetMoreOrLessEquals(origin, epsilon: 1)));
      }

      await swipe.cancel();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final remaining = tester.getTopLeft(row).dx - rowOrigin.dx;
      expect(remaining / travel, closeTo(.33, .03));
      expect(roundedPage, findsOneWidget);
      expect(blurredGlyph, findsNothing);
      expect(flightGlyph, findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row), rowOrigin);
      expect(roundedPage, findsNothing);
      expect(tester.getCenter(back), backOrigin);
      expect(tester.getCenter(appearance), appearanceOrigin);
      expect(tester.state(glass), same(beforeSwipe));

      final popSwipe = await tester.startGesture(const Offset(3, 395));
      await popSwipe.moveBy(const Offset(28, 0));
      await tester.pump();
      await popSwipe.moveBy(const Offset(254, 0));
      await tester.pump();
      final heldOffset = homeOrigin.dx - tester.getTopLeft(homeText).dx;
      expect(heldOffset, greaterThan(1));
      await popSwipe.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final remainingOffset = homeOrigin.dx - tester.getTopLeft(homeText).dx;
      expect(remainingOffset / heldOffset, closeTo(.33, .04));
      await tester.pumpAndSettle();
      expect(homeText.hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('iOS edge swipe uses distance and release speed together', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    const presentation = MethodChannel(
      'dev.heroui.example/presentation_accessibility',
    );
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      presentation,
      (call) async => call.method == 'liquidGlassNavigation',
    );
    addTearDown(() => messenger.setMockMethodCallHandler(presentation, null));
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();

    Future<void> swipe({
      required double distance,
      required double speed,
      Duration pause = Duration.zero,
    }) async {
      final touch = await tester.startGesture(const Offset(3, 395));
      const frames = 12;
      final frameDuration = Duration(
        microseconds:
            (distance / speed * Duration.microsecondsPerSecond / frames)
                .round(),
      );
      for (var frame = 1; frame <= frames; frame++) {
        await tester.pump(frameDuration);
        await touch.moveBy(
          Offset(distance / frames, 0),
          timeStamp: frameDuration * frame,
        );
      }
      if (pause > Duration.zero) await tester.pump(pause);
      await touch.up(timeStamp: frameDuration * frames + pause);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    await swipe(distance: 45, speed: 530);
    expect(find.text('Accordion').hitTestable(), findsOneWidget);

    await swipe(
      distance: 165,
      speed: 400,
      pause: const Duration(milliseconds: 200),
    );
    expect(find.text('Accordion').hitTestable(), findsOneWidget);

    await swipe(distance: 135, speed: 350);
    expect(find.text('Explore all components').hitTestable(), findsOneWidget);

    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    // A recorded swipe can arrive as just two move events.
    final coalesced = await tester.startGesture(const Offset(3, 395));
    await tester.pump(const Duration(milliseconds: 150));
    await coalesced.moveBy(
      const Offset(42.67, 0),
      timeStamp: const Duration(milliseconds: 150),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await coalesced.moveBy(
      const Offset(46.33, 0),
      timeStamp: const Duration(milliseconds: 250),
    );
    await coalesced.up(timeStamp: const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.text('Explore all components').hitTestable(), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('iOS edge swipe follows UIKit’s decision for the same touch', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    const presentation = MethodChannel(
      'dev.heroui.example/presentation_accessibility',
    );
    const backSwipe = MethodChannel('dev.heroui.example/back_swipe');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      presentation,
      (call) async => call.method == 'liquidGlassNavigation',
    );
    final releases = <int>[];
    messenger.setMockMethodCallHandler(backSwipe, (call) async {
      expect(call.method, 'decision');
      final args = call.arguments as Map;
      expect(args['rightToLeft'], isFalse);
      final start = args['startedAt'] as int;
      releases.add(start);
      return start == 2000000;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(presentation, null);
      messenger.setMockMethodCallHandler(backSwipe, null);
    });
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();

    Future<void> swipe(double distance, Duration start) async {
      final gesture = await tester.createGesture();
      await gesture.down(const Offset(3, 395), timeStamp: start);
      final movement = start + const Duration(milliseconds: 500);
      await gesture.moveBy(Offset(distance, 0), timeStamp: movement);
      await tester.pump();
      await gesture.up(timeStamp: movement + const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
    }

    await swipe(270, const Duration(milliseconds: 700));
    expect(find.text('Accordion').hitTestable(), findsOneWidget);
    await swipe(42, const Duration(seconds: 2));
    expect(find.text('Explore all components').hitTestable(), findsOneWidget);
    expect(releases, [700000, 2000000]);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'iOS gallery scrolls behind the title bar without moving the first row',
    (tester) async {
      _usePhoneViewport(tester);
      tester.view.padding = const FakeViewPadding(top: 62, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final header = find.byType(AppBar);
      final firstRow = find.byKey(const ValueKey('catalog-accordion'));
      final scroll = find.ancestor(
        of: firstRow,
        matching: find.byType(CustomScrollView),
      );
      final headerRect = tester.getRect(header);
      expect(tester.getTopLeft(scroll).dy, headerRect.top);
      expect(tester.getTopLeft(firstRow).dy, headerRect.bottom + 20);
      final headerGlass = find.descendant(
        of: header,
        matching: find.byType(HeroGlassView),
      );
      expect(headerGlass, findsOneWidget);

      final gesture = await tester.startGesture(const Offset(240, 330));
      await gesture.moveBy(const Offset(0, -24));
      await gesture.moveBy(const Offset(0, -63));
      await tester.pump();
      expect(tester.getTopLeft(firstRow).dy, lessThan(headerRect.bottom));
      expect(tester.getRect(header), headerRect);
      expect(
        tester.getCenter(find.byTooltip('Back')).dy,
        lessThan(headerRect.bottom),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      final link = find.byKey(const ValueKey('catalog-linkButton'));
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(link).dy,
        greaterThanOrEqualTo(headerRect.bottom),
      );
      expect(link.hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Explore all components'), findsOneWidget);

      await tester.tap(find.text('Themes'));
      await tester.pumpAndSettle();
      final mint = find.text('Mint');
      final themeScroll = find.ancestor(
        of: mint,
        matching: find.byType(CustomScrollView),
      );
      final initialMintTop = tester.getTopLeft(mint).dy;
      await tester.drag(themeScroll, const Offset(0, -260));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(mint).dy, lessThan(initialMintTop));
      await tester.tap(find.byTooltip('Dark appearance'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Light appearance'), findsOneWidget);
      expect(tester.getTopLeft(mint).dy, initialMintTop);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('Themes follows the notification and form interactions', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Themes'));
    await tester.pumpAndSettle();

    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    final daily = find.widgetWithText(HeroRadio<String>, 'Daily');
    final weekly = find.widgetWithText(HeroRadio<String>, 'Weekly');
    bool checked(Finder radio) =>
        tester.getSemantics(radio).flagsCollection.isChecked ==
        CheckedState.isTrue;
    await tester.ensureVisible(daily);
    await tester.pumpAndSettle();
    expect(checked(daily), isTrue);
    await tap(weekly);
    expect(checked(daily), isFalse);
    expect(checked(weekly), isTrue);

    final update = find.text('Update');
    final emailError = find.text('Please enter a valid email address');
    final passwordError = find.text(
      'Password must be at least 6 characters long',
    );
    final editors = find.byType(EditableText);
    await tap(update);
    expect(emailError, findsOneWidget);
    expect(passwordError, findsOneWidget);

    await tester.enterText(editors.at(0), 'person@example.com');
    await tester.pumpAndSettle();
    expect(emailError, findsNothing);
    expect(passwordError, findsOneWidget);

    await tester.enterText(editors.at(1), 'secret');
    await tester.pumpAndSettle();
    expect(passwordError, findsNothing);
    expect(tester.widget<EditableText>(editors.at(1)).obscureText, isTrue);
    await tap(find.bySemanticsLabel('Show password'));
    expect(tester.widget<EditableText>(editors.at(1)).obscureText, isFalse);
    expect(
      tester.widget<EditableText>(editors.at(1)).controller.text,
      'secret',
    );
    await tap(update);
    expect(emailError, findsNothing);
    expect(passwordError, findsNothing);

    await tap(find.text('Delete Account'));
    final dialog = find.byType(HeroDialogSurface);
    final confirm = find.descendant(
      of: dialog,
      matching: find.widgetWithText(HeroButton, 'Delete Account'),
    );
    final cancel = find.descendant(of: dialog, matching: find.text('Cancel'));
    expect(
      tester.getBottomLeft(confirm).dy,
      lessThan(tester.getTopLeft(cancel).dy),
    );
    await tap(cancel);
    expect(dialog, findsNothing);
  });

  testWidgets('Themes leaves room for field descriptions above the keyboard', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Themes'));
    await tester.pumpAndSettle();

    final password = find.byType(EditableText).last;
    await tester.ensureVisible(password);
    await tester.pumpAndSettle();
    await tester.enterText(password, 'example pass');
    await tester.pumpAndSettle();

    const keyboardHeight = 360.0;
    final keyboardTop = tester.view.physicalSize.height - keyboardHeight;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight);
    await tester.pumpAndSettle();

    final visibilityButton = find.bySemanticsLabel('Show password');
    final caption = find.text('Password must be at least 6 characters');
    expect(
      keyboardTop - tester.getBottomLeft(visibilityButton).dy,
      closeTo(53, 3),
    );
    expect(tester.getBottomLeft(caption).dy, lessThan(keyboardTop));
    final editor = tester.widget<EditableText>(password);
    expect(editor.focusNode.hasPrimaryFocus, isTrue);
    expect(editor.controller.text, 'example pass');
    expect(editor.obscureText, isTrue);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'Menu Sections leaves the selected alignment open',
    (tester) async {
      await _openBooleanPreview(tester, Demo.menu, variant: 'Sections');
      await tester.tap(find.text('Should Close On Select').hitTestable());
      await tester.pumpAndSettle();

      final styles = find.text('Styles').hitTestable();
      final left = find.text('Left').hitTestable();
      final center = find.text('Center').hitTestable();
      await tester.tap(styles);
      await tester.pumpAndSettle();
      await tester.tap(left);
      await tester.pumpAndSettle();
      expect(center, findsOneWidget);

      await tester.tap(center);
      await tester.pumpAndSettle();
      expect(center, findsNothing);

      await tester.tap(styles);
      await tester.pumpAndSettle();
      await tester.tap(center);
      await tester.pumpAndSettle();
      expect(left, findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Select examples keep each trigger choice and rotate the field indicator',
    (tester) async {
      await _openBooleanPreview(
        tester,
        Demo.select,
        variant: 'Alignment options',
      );

      await tester.tap(find.text('Start').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('California').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('End').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Texas').hitTestable());
      await tester.pumpAndSettle();

      final pages = tester.widget<PageView>(
        find.byKey(const ValueKey('variant-pages')),
      );
      pages.controller!.jumpToPage(0);
      await tester.pumpAndSettle();
      expect(find.text('Select one').hitTestable(), findsOneWidget);
      final indicator = find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is HeroSelect<String> && widget.label == 'State',
        ),
        matching: find.byType(RotationTransition),
      );
      double turns() =>
          tester.widget<RotationTransition>(indicator).turns.value;
      expect(turns(), 0);
      await tester.tap(find.text('Select one').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(turns(), inExclusiveRange(-.5, 0));
      await tester.pumpAndSettle();
      expect(turns(), -.5);
      final listOpacity = find
          .descendant(
            of: find.byType(HeroPopoverPanel),
            matching: find.byType(Opacity),
          )
          .first;
      await tester.tap(find.text('Texas').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(turns(), inExclusiveRange(-.5, 0));
      expect(tester.widget<Opacity>(listOpacity).opacity, 1);
      await tester.pumpAndSettle();
      expect(turns(), 0);
      expect(find.text('Texas').hitTestable(), findsOneWidget);

      pages.controller!.jumpToPage(4);
      await tester.pumpAndSettle();
      expect(find.text('California').hitTestable(), findsOneWidget);
      expect(find.text('Center').hitTestable(), findsOneWidget);
      expect(find.text('Texas').hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Select country sheet remembers its choice after a native dismissal',
    (tester) async {
      await _openBooleanPreview(
        tester,
        Demo.select,
        variant: 'Presentation variants',
      );
      final country = find.text('United Kingdom').hitTestable();
      await tester.tap(find.text('Sheet').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(country);
      await tester.pumpAndSettle();
      expect(country, findsNothing);
      final chosen = find.widgetWithText(HeroButton, '+44').hitTestable();
      expect(chosen, findsOneWidget);
      expect(find.text('Popover').hitTestable(), findsOneWidget);

      await tester.tap(chosen);
      await tester.pumpAndSettle();
      expect(country, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(country, findsNothing);
      await tester.tap(chosen);
      await tester.pumpAndSettle();
      expect(country, findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Select country search scrolls and retains a filtered choice',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final entry = find.byKey(const ValueKey('catalog-select'));
      await tester.scrollUntilVisible(
        entry.hitTestable(),
        380,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(entry.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Presentation variants').hitTestable());
      await tester.pumpAndSettle();
      final variantPicker = find.byTooltip('Show variants');
      final pickerPosition = tester.getCenter(variantPicker);
      await tester.tap(find.text('Dialog'));
      await tester.pump();
      final backdrop = find.byKey(const ValueKey('country-search-backdrop'));
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final glass = tester.widget<HeroGlassView>(backdrop);
        expect(glass.tint, HeroGlassTint.light);
        expect(glass.intensity, 50);
      } else {
        expect(
          tester.widget<ColoredBox>(backdrop).color,
          const Color(0x63f9f9f9),
        );
      }
      await tester.pumpAndSettle();

      final search = find.byType(EditableText);
      expect(
        tester.widget<EditableText>(search).focusNode.hasPrimaryFocus,
        isTrue,
      );
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getCenter(variantPicker), pickerPosition);
      final canada = find.text('Canada');
      final initialRow = tester.getCenter(canada);
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final flag = find.text('🇨🇦').hitTestable();
        final layout = find.ancestor(
          of: flag,
          matching: find.byType(IosTextLayout),
        );
        expect(
          tester.getSize(layout).height,
          tester.getSize(flag).height.floor() + 1,
        );
      }
      final scroll = await tester.startGesture(initialRow);
      for (var sample = 1; sample <= 17; sample++) {
        await scroll.moveBy(
          const Offset(0, -4),
          timeStamp: Duration(milliseconds: 20 * sample),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      final travel = initialRow.dy - tester.getCenter(canada).dy;
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        expect(travel, closeTo(58, .3));
      } else {
        expect(travel, greaterThan(25));
      }
      await scroll.up(timeStamp: const Duration(milliseconds: 710));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(search).focusNode.hasPrimaryFocus,
        isTrue,
      );

      await tester.enterText(search, 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('No countries found'), findsOneWidget);
      await tester.enterText(search, '');
      await tester.pumpAndSettle();
      expect(find.text('United States').hitTestable(), findsOneWidget);

      await tester.enterText(search, 'United S');
      await tester.pumpAndSettle();
      final stalePress = await tester.startGesture(
        tester.getCenter(find.text('United States').hitTestable()),
      );
      await tester.pump();
      await tester.enterText(search, 'Ger');
      await tester.pump();
      await stalePress.up();
      await tester.pumpAndSettle();
      expect(backdrop, findsOneWidget);
      expect(find.text('United States'), findsNothing);
      if (defaultTargetPlatform == TargetPlatform.android) {
        final thumb = find.descendant(
          of: find.byType(HeroScrollShadow),
          matching: find.byType(AndroidScrollIndicator),
        );
        expect(thumb, findsOneWidget);
        expect(
          tester
              .widget<AndroidScrollIndicator>(thumb)
              .controller
              .position
              .maxScrollExtent,
          0,
        );
      }
      final germany = find.text('Germany').hitTestable();
      final press = await tester.startGesture(tester.getCenter(germany));
      await press.moveBy(const Offset(48, 0));
      await press.up();
      await tester.pump();
      expect(backdrop, findsNothing);
      expect(search, findsOneWidget);
      expect(tester.widget<EditableText>(search).controller.text, isEmpty);
      expect(find.text('United States'), findsOneWidget);
      expect(find.text('Germany'), findsOneWidget);
      final hintFade = find
          .ancestor(
            of: find.text('Search country...'),
            matching: find.byType(FadeTransition),
          )
          .first;
      expect(tester.widget<FadeTransition>(hintFade).opacity.value, 1);
      await tester.pumpAndSettle();
      expect(find.text('+49'), findsOneWidget);
      expect(find.text('🇩🇪'), findsOneWidget);
      expect(search, findsNothing);

      await tester.tap(find.text('+49').hitTestable());
      await tester.pumpAndSettle();
      await tester.enterText(search, 'gER');
      await tester.pumpAndSettle();
      final selectedRow = find
          .ancestor(of: germany, matching: find.byType(HeroPressableFeedback))
          .first;
      final check = find.descendant(
        of: selectedRow,
        matching: find.byType(HeroCheckMark),
      );
      expect(check, findsOneWidget);
      expect(tester.getSize(check), const Size.square(16));
      expect(
        tester.getRect(selectedRow).right - tester.getCenter(check).dx,
        closeTo(18, .01),
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Select can finish a country search above a tall keyboard',
    (tester) async {
      await _openBooleanPreview(
        tester,
        Demo.select,
        variant: 'Presentation variants',
      );
      final dispatcher = tester.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 2;
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dialog').hitTestable());
      await tester.pumpAndSettle();

      final editor = find.byType(EditableText);
      final state = tester.state<EditableTextState>(editor);
      await tester.enterText(editor, 'Ger');
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 708);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.state<EditableTextState>(editor), same(state));
      expect(state.widget.controller.text, 'Ger');
      expect(state.widget.focusNode.hasPrimaryFocus, isTrue);
      expect(
        MediaQuery.textScalerOf(tester.element(find.text('Country'))).scale(14),
        14,
      );

      await tester.enterText(editor, 'zz');
      await tester.pumpAndSettle();
      final empty = find.text('No countries found');
      expect(MediaQuery.textScalerOf(tester.element(empty)).scale(14), 14);
      await tester.enterText(editor, 'Ger');
      await tester.pumpAndSettle();
      final germany = find.text('Germany');
      await tester.ensureVisible(germany);
      await tester.pumpAndSettle();
      expect(germany.hitTestable(), findsOneWidget);
      expect(state.widget.focusNode.hasPrimaryFocus, isTrue);
      await tester.tap(germany.hitTestable());
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(editor, findsNothing);
      expect(find.text('+49'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('iOS TextArea scrolls its contents before the variant pager', (
    tester,
  ) async {
    await _openBooleanPreview(
      tester,
      Demo.textArea,
      variant: 'With Label & Description',
    );
    final editor = find.byType(EditableText).hitTestable().first;
    await tester.enterText(
      editor,
      List.generate(12, (index) => 'Row ${index + 1} note').join('\n'),
    );
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    final scroller = find.descendant(
      of: editor,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scroller).position;
    final end = position.maxScrollExtent;
    expect(end, greaterThan(0));
    position.jumpTo(end);
    await tester.pump();
    final field = tester.getRect(
      find.byType(InputDecorator).hitTestable().first,
    );
    final start = field.topRight + const Offset(-72, 18);
    final drag = await tester.startGesture(start);
    for (var i = 1; i <= 12; i++) {
      await drag.moveBy(
        const Offset(0, 7.5),
        timeStamp: Duration(milliseconds: 20 * i),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await drag.up(timeStamp: const Duration(milliseconds: 285));
    await tester.pumpAndSettle();
    expect(position.pixels, lessThan(end));
    final pages = tester.widget<PageView>(
      find.byKey(const ValueKey('variant-pages')),
    );
    expect(pages.controller!.page, 1);
    expect(tester.testTextInput.isVisible, isTrue);

    position.jumpTo(position.minScrollExtent);
    await tester.pump();
    await tester.flingFrom(
      start,
      const Offset(0, 91),
      950,
      frameInterval: const Duration(milliseconds: 8),
    );
    await tester.pumpAndSettle();
    expect(pages.controller!.page, 0);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Android TextArea scrolls from touch down and keeps focus', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('catalog-textArea'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();

    final editor = find.byType(EditableText);
    await tester.tap(editor);
    await tester.enterText(
      editor,
      List.generate(7, (index) => 'Line ${index + 1}').join('\n'),
    );
    await tester.pumpAndSettle();
    final editable = tester.widget<EditableText>(editor);
    final scroller = find.descendant(
      of: editor,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scroller).position;
    final end = position.maxScrollExtent;
    expect(end, greaterThan(0));
    position.jumpTo(end);
    await tester.pump();
    final field = tester.getRect(find.byType(InputDecorator).first);
    final start = field.topCenter + const Offset(0, 17);
    final drag = await tester.startGesture(start);
    await drag.moveBy(
      const Offset(0, 74),
      timeStamp: const Duration(milliseconds: 140),
    );
    await tester.pump(const Duration(milliseconds: 140));
    await drag.moveBy(
      const Offset(0, 21),
      timeStamp: const Duration(milliseconds: 380),
    );
    await tester.pump(const Duration(milliseconds: 240));
    await drag.up(timeStamp: const Duration(milliseconds: 465));
    await tester.pumpAndSettle();
    expect(position.pixels, closeTo(position.minScrollExtent, .01));
    expect(editable.focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    final pages = tester.widget<PageView>(
      find.byKey(const ValueKey('variant-pages')),
    );
    expect(pages.controller!.page, 0);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  for (final (demo, variant) in [
    (Demo.textArea, 'With Label & Description'),
    (Demo.textField, 'Basic TextField'),
  ]) {
    testWidgets(
      '${demo.name} label taps preserve the editor focus',
      (tester) async {
        await _openBooleanPreview(tester, demo, variant: variant);
        final label = find.byType(HeroLabel).hitTestable().first;
        final editor = find.byType(EditableText).hitTestable().first;
        final focus = tester.widget<EditableText>(editor).focusNode;
        await tester.tap(label);
        await tester.pumpAndSettle();
        expect(focus.hasFocus, isFalse);

        await tester.tap(editor);
        addTearDown(tester.view.resetViewInsets);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);
        await tester.tap(label);
        await tester.pumpAndSettle();
        expect(focus.hasFocus, isTrue);
        expect(tester.testTextInput.isVisible, isTrue);

        await tester.tapAt(const Offset(320, 180));
        await tester.pumpAndSettle();
        expect(focus.hasFocus, isFalse);
        expect(tester.testTextInput.isVisible, isFalse);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }

  testWidgets('changing TextArea variants keeps a dismissed keyboard closed', (
    tester,
  ) async {
    await _openBooleanPreview(
      tester,
      Demo.textArea,
      variant: 'With Label & Description',
    );
    final editor = find.byType(EditableText).hitTestable().first;
    await tester.enterText(editor, 'First line\nSecond line');
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    tester.testTextInput.hide();
    final focus = tester.widget<EditableText>(editor).focusNode;
    expect(focus.hasFocus, isTrue);

    Future<void> choose(String variant) async {
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(variant).hitTestable().last);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(focus.hasFocus, isTrue);

    await choose('With Label & Description');
    expect(tester.testTextInput.isVisible, isFalse);
    expect(focus.hasFocus, isTrue);

    await choose('States');
    expect(tester.testTextInput.isVisible, isFalse);
    expect(focus.hasFocus, isFalse);
    await choose('With Label & Description');
    expect(find.text('First line\nSecond line').hitTestable(), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'Label preview separates required, invalid, and disabled states',
    (tester) async {
      _usePhoneViewport(tester);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('catalog-label'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();

      final editors = find.byType(EditableText).hitTestable();
      final username = tester.widget<EditableText>(editors.first);
      final password = tester.widget<EditableText>(editors.last);
      expect(password.obscureText, isTrue);
      expect(find.text('Password *'), findsOneWidget);
      final input = find.ancestor(
        of: editors.last,
        matching: find.byType(HeroInput),
      );
      expect(tester.widget<HeroInput>(input.first).requiredField, isFalse);
      await tester.tap(find.text('Username'));
      await tester.pumpAndSettle();
      expect(username.focusNode.hasFocus, isFalse);

      final field = find.byType(InputDecorator).hitTestable().first;
      final resting = tester.getRect(field);
      await tester.tap(editors.first);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(username.focusNode.hasFocus, isTrue);
      expect(tester.getRect(field), resting);
      username.focusNode.unfocus();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invalid & Disabled').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(find.byTooltip('Read only'), findsNothing);
      final confirmation = find.byWidgetPredicate(
        (widget) =>
            widget is EditableText && widget.controller.text == 'different',
      );
      expect(confirmation, findsOneWidget);
      await tester.tap(find.text('Confirm password'));
      await tester.tap(confirmation, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(confirmation).focusNode.hasFocus,
        isFalse,
      );
      final subscription = find.byWidgetPredicate(
        (widget) =>
            widget is EditableText && widget.controller.text == 'Premium',
      );
      await tester.tap(subscription, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(subscription).focusNode.hasFocus,
        isFalse,
      );
      expect(tester.testTextInput.isVisible, isFalse);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'Description fields keep their positions with the keyboard open',
    (tester) async {
      _usePhoneViewport(tester);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('catalog-description'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();

      final picker = find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == 'Show variants',
      );
      expect(tester.widget<IconButton>(picker).onPressed, isNull);
      expect(
        tester
            .widgetList<Opacity>(
              find.ancestor(of: picker, matching: find.byType(Opacity)),
            )
            .map((widget) => widget.opacity),
        contains(.5),
      );
      final editors = find.byType(EditableText);
      final email = tester.widget<EditableText>(editors.first);
      final password = tester.widget<EditableText>(editors.last);
      final fields = find.byType(InputDecorator);
      final emailFrame = tester.getRect(fields.first);
      final passwordFrame = tester.getRect(fields.last);

      await tester.tap(find.text('Email address'));
      await tester.pumpAndSettle();
      expect(email.focusNode.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.enterText(editors.first, 'sample@example.com');
      expect(tester.testTextInput.setClientArgs?['fields'], hasLength(2));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(fields.first), emailFrame);
      expect(tester.getRect(fields.last), passwordFrame);

      await tester.tapAt(const Offset(200, 200));
      await tester.pumpAndSettle();
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      expect(email.focusNode.hasFocus, ios);
      expect(tester.testTextInput.isVisible, ios);
      await tester.enterText(editors.last, 'my-example9');
      expect(password.obscureText, isTrue);
      expect(password.focusNode.hasFocus, isTrue);
      expect(email.controller.text, 'sample@example.com');
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('TextField variants follow the native editing behavior', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('catalog-textField'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();

    final pages = tester.widget<PageView>(
      find.byKey(const ValueKey('variant-pages')),
    );
    final editors = find.byType(EditableText).hitTestable();
    EditableText field() => tester.widget<EditableText>(editors.first);

    await tester.tap(find.text('Email *'));
    await tester.pump();
    expect(field().focusNode.hasFocus, isFalse);

    pages.controller!.jumpToPage(2);
    await tester.pumpAndSettle();
    final role = find.byWidgetPredicate(
      (widget) =>
          widget is EditableText && widget.controller.text == 'Administrator',
    );
    await tester.tap(role, warnIfMissed: false);
    await tester.pump();
    expect(tester.widget<EditableText>(role).focusNode.hasFocus, isFalse);
    await tester.enterText(editors.first, 'ACC-2024-12345XYZ');
    expect(field().focusNode.hasFocus, isTrue);
    expect(field().controller.text, 'ACC-2024-12345');

    pages.controller!.jumpToPage(3);
    await tester.pumpAndSettle();
    await tester.enterText(editors.first, 'Example9');
    expect(field().textCapitalization, TextCapitalization.characters);
    await tester.tap(
      find.bySemanticsLabel('Simulate Error', skipOffstage: true),
    );
    await tester.pumpAndSettle();
    expect(field().focusNode.hasFocus, isTrue);
    expect(field().controller.text, 'Example9');
    expect(
      find.text('This promo code is invalid or has expired'),
      findsOneWidget,
    );

    pages.controller!.jumpToPage(4);
    await tester.pumpAndSettle();
    await tester.enterText(editors.first, '12AB34567890123456789');
    expect(field().keyboardType, TextInputType.number);
    expect(field().controller.text, '12AB345678901234');

    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    pages.controller!.jumpToPage(3);
    await tester.pumpAndSettle();
    final toggle = find.byType(HeroControlField).hitTestable();
    expect(MediaQuery.textScalerOf(tester.element(toggle)).scale(10), 12);
    expect(
      MediaQuery.textScalerOf(tester.element(editors.first)).scale(10),
      16,
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS password preview replaces the first masked edit', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('catalog-textField'));
    await tester.ensureVisible(row);
    await tester.pump();
    await tester.tap(row);
    await tester.pumpAndSettle();
    final pages = tester.widget<PageView>(
      find.byKey(const ValueKey('variant-pages')),
    );
    pages.controller!.jumpToPage(1);
    await tester.pumpAndSettle();

    final editor = find.byType(EditableText).hitTestable();
    EditableText field() => tester.widget<EditableText>(editor);
    Future<void> toggle(String label) async {
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pumpAndSettle();
      expect(field().focusNode.hasFocus, isTrue);
    }

    await tester.enterText(editor, '24');
    await toggle('Show password');
    await toggle('Hide password');
    expect(field().controller.text, '24');
    await toggle('Show password');
    expect(field().controller.text, '24');
    await toggle('Hide password');

    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '246',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    await tester.pump();
    expect(field().controller.text, '6');
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '68',
        selection: TextSelection.collapsed(offset: 2),
      ),
    );
    await tester.pump();
    await toggle('Show password');
    expect(field().controller.text, '68');

    await toggle('Hide password');
    field().controller.selection = const TextSelection.collapsed(offset: 0);
    await tester.pump();
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '768',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await tester.pump();
    expect(field().controller.text, '7');

    await toggle('Show password');
    await tester.enterText(editor, '24');
    await toggle('Hide password');
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '2',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await tester.pump();
    expect(field().controller.text, isEmpty);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Range preview drags the front thumb when the values meet', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('catalog-slider'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    final pages = tester.widget<PageView>(
      find.byKey(const ValueKey('variant-pages')),
    );
    pages.controller!.jumpToPage(2);
    await tester.pumpAndSettle();

    final range = find.byType(HeroRangeSlider).first;
    final rect = tester.getRect(range);
    final travel = rect.width - 28;
    final initialLower = Offset(rect.left + 14 + travel * .2, rect.bottom - 10);
    final shared = initialLower + Offset(travel * .55, 0);
    await tester.dragFrom(initialLower, Offset(travel * .7, 0));
    await tester.pumpAndSettle();
    expect(find.text('75% – 75%'), findsOneWidget);

    await tester.dragFrom(shared, const Offset(-85, 0));
    await tester.pumpAndSettle();
    expect(find.text('75% – 75%'), findsOneWidget);

    await tester.dragFrom(shared, const Offset(55, 0));
    await tester.pumpAndSettle();
    String thumbValue(String label) => tester
        .getSemantics(find.bySemanticsLabel(label))
        .getSemanticsData()
        .value;
    expect(thumbValue('Discount, lower value'), '75%');
    final upper = thumbValue('Discount, upper value');
    expect(int.parse(upper.replaceAll('%', '').trim()), greaterThan(75));

    pages.controller!.jumpToPage(0);
    await tester.pumpAndSettle();
    expect(thumbValue('Volume'), '30');
    pages.controller!.jumpToPage(2);
    await tester.pumpAndSettle();
    expect(thumbValue('Discount, lower value'), '75%');
    expect(thumbValue('Discount, upper value'), upper);

    const channel = MethodChannel('dev.heroui.example/slider_number_format');
    final messenger = tester.binding.defaultBinaryMessenger;
    final formats = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'format');
      expect(call.arguments['locale'], 'fr-FR');
      final format = call.arguments['format'] as String;
      formats.add(format);
      final values = (call.arguments['values'] as List).cast<double>();
      return [
        for (final value in values)
          switch (format) {
            'percent' => '${(value * 100).round()}\u00a0%',
            'currency' => '${value.round()},00\u00a0\$US',
            'celsius' => '${value.round()}\u202f°C',
            _ => throw ArgumentError.value(format),
          },
      ];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpAndSettle();
    expect(formats, unorderedEquals(['percent', 'currency', 'celsius']));
    expect(find.text('200,00\u00a0\$US – 800,00\u00a0\$US'), findsOneWidget);
    expect(find.text('18\u202f°C – 24\u202f°C'), findsOneWidget);
    expect(find.textContaining('75\u00a0% – '), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('tabs variants keep independent profile form state', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('catalog-tabs'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();

    final profile = find.text('Profile');
    await tester.ensureVisible(profile);
    await tester.pumpAndSettle();
    await tester.tap(profile.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(HeroButton, 'Update profile').hitTestable(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Name is required').hitTestable(), findsOneWidget);

    final pages = tester.widget<PageView>(
      find.byKey(const ValueKey('variant-pages')),
    );
    pages.controller!.jumpToPage(1);
    await tester.pumpAndSettle();
    expect(find.text('Homepage').hitTestable(), findsOneWidget);
    expect(find.text('Name is required').hitTestable(), findsNothing);
    pages.controller!.jumpToPage(0);
    await tester.pumpAndSettle();
    expect(find.text('Name is required').hitTestable(), findsOneWidget);
  });

  testWidgets(
    'variant pages dismiss editors on blank taps and keep handled taps',
    (tester) async {
      for (final (demo, variant, action) in [
        (Demo.tabs, 'Primary variant', 'Update profile'),
        (Demo.inputOtp, 'Basic', 'Resend code'),
      ]) {
        await _openBooleanPreview(tester, demo, variant: variant);
        if (demo == Demo.tabs) {
          final profile = find.text('Profile');
          await tester.ensureVisible(profile);
          await tester.pumpAndSettle();
          await tester.tap(profile.hitTestable());
          await tester.pumpAndSettle();
        }

        final input = find.byType(EditableText).first;
        await tester.enterText(input, '1');
        await tester.pump();
        final editor = tester.widget<EditableText>(input);
        expect(tester.testTextInput.isVisible, isTrue, reason: demo.title);

        await tester.tap(find.widgetWithText(HeroButton, action).hitTestable());
        await tester.pump(const Duration(milliseconds: 350));
        expect(editor.focusNode.hasFocus, isTrue, reason: demo.title);
        expect(tester.testTextInput.isVisible, isTrue, reason: demo.title);

        await tester.tapAt(const Offset(12, 330));
        await tester.pump();
        expect(editor.focusNode.hasFocus, isFalse, reason: demo.title);
        expect(tester.testTextInput.isVisible, isFalse, reason: demo.title);
        expect(editor.controller.text, '1', reason: demo.title);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'tabs keep settings captions within the native font size limit',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openBooleanPreview(tester, Demo.tabs, variant: 'Primary variant');

      void expectLimited(String label) {
        final text = find.text(label).hitTestable();
        final scaler = MediaQuery.textScalerOf(tester.element(text));
        expect(scaler.scale(10), closeTo(14, .01));
      }

      expectLimited('Homepage');
      expectLimited('Display the sidebar navigation panel');
      final appearance = find.text('Appearance');
      await tester.ensureVisible(appearance);
      await tester.pumpAndSettle();
      await tester.tap(appearance.hitTestable());
      await tester.pumpAndSettle();
      expectLimited('Select your preferred color theme');
      expectLimited('Dark');

      final tabs = tester.widget<HeroTabs<int>>(find.byType(HeroTabs<int>));
      tabs.onChanged!(3);
      await tester.pumpAndSettle();
      expectLimited('Name *');
      expectLimited('Username *');
      expectLimited('3-20 characters, letters, numbers only');
      final update = find.widgetWithText(HeroButton, 'Update profile');
      await tester.ensureVisible(update);
      await tester.pumpAndSettle();
      await tester.tap(update.hitTestable());
      await tester.pumpAndSettle();
      final error = find.text('Username is required');
      expect(MediaQuery.textScalerOf(tester.element(error)).scale(10), 20);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'agreement links open separate alerts without changing consent',
    (tester) async {
      _usePhoneViewport(tester);
      const alert = MethodChannel('dev.heroui.example/system_alert');
      final calls = <MethodCall>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(alert, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(alert, null));

      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final entry = find.byKey(const ValueKey('catalog-linkButton'));
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      await tester.pumpAndSettle();
      final signUp = find.widgetWithText(HeroButton, 'Sign up');
      final checkbox = find.byType(HeroCheckbox);
      expect(tester.getSize(checkbox), const Size.square(24));
      expect(tester.widget<HeroButton>(signUp).onPressed, isNull);

      await tester.tap(find.widgetWithText(HeroLinkButton, 'Terms of Service'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(HeroLinkButton, 'Privacy Policy'));
      await tester.pumpAndSettle();
      expect(calls.map((call) => call.method), ['show', 'show']);
      expect(calls.map((call) => call.arguments), [
        {'title': 'Terms', 'message': 'Navigate to Terms'},
        {'title': 'Privacy', 'message': 'Navigate to Privacy Policy'},
      ]);
      expect(tester.widget<HeroButton>(signUp).onPressed, isNull);

      await tester.tap(find.text('I agree to the '));
      await tester.pumpAndSettle();
      expect(tester.widget<HeroButton>(signUp).onPressed, isNotNull);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(tester.widget<HeroButton>(signUp).onPressed, isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('the ListGroup Dark mode row toggles from its label and switch', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('catalog-listGroup'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom suffix').hitTestable());
    await tester.pumpAndSettle();

    final row = find.bySemanticsLabel('Dark mode');
    final indicator = find.byType(HeroSwitchIndicator);
    expect(row, findsOneWidget);
    expect(tester.widget<HeroSwitchIndicator>(indicator).value, isFalse);
    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();
    expect(tester.widget<HeroSwitchIndicator>(indicator).value, isTrue);
    await tester.tap(indicator);
    await tester.pumpAndSettle();
    expect(tester.widget<HeroSwitchIndicator>(indicator).value, isFalse);
  });

  testWidgets(
    'Dialog validates, clears individual errors and resets on success',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('catalog-dialog'));
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      final pages = tester.widget<PageView>(
        find.byKey(const ValueKey('variant-pages')),
      );
      pages.controller!.jumpToPage(1);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(HeroButton, 'Dialog with text input'),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final scrim = find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox &&
            widget.color.withValues(alpha: 1) == const Color(0xff252525),
      );
      expect(
        tester.widget<ColoredBox>(scrim).color.a,
        closeTo(70 / 255 * .125, .001),
      );
      final editors = find.byType(EditableText);
      final enteringNameY = tester.getCenter(editors.first).dy;
      await tester.pumpAndSettle();

      final submit = find.widgetWithText(HeroButton, 'Update Profile');
      final variants = find.byTooltip('Show variants');
      final variantsPosition = tester.getCenter(variants);
      final namePosition = tester.getCenter(editors.first);
      expect(
        enteringNameY - namePosition.dy,
        closeTo(25 * (1 - Curves.easeOut.transform(.25)), .01),
      );
      expect(
        tester.widget<EditableText>(editors.first).focusNode.hasFocus,
        isTrue,
      );
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getCenter(variants), variantsPosition);
      expect(tester.getCenter(editors.first), namePosition);

      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Name is required'), findsOneWidget);
      expect(find.text('Email is required'), findsOneWidget);
      await tester.enterText(editors.first, 'Sample Name');
      await tester.pumpAndSettle();
      expect(find.text('Name is required'), findsNothing);
      expect(find.text('Email is required'), findsOneWidget);
      await tester.enterText(editors.last, 'sample@example.com');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(submit, findsOneWidget);
      for (final editor in tester.widgetList<EditableText>(editors)) {
        expect(editor.controller.text, isEmpty);
      }
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(microseconds: 37500));
      expect(
        tester.widget<ColoredBox>(scrim).color.a,
        closeTo(70 / 255 * .875, .001),
      );
      expect(
        tester.getCenter(editors.first).dy - namePosition.dy,
        closeTo(25 * (1 - Curves.easeOut.transform(.75)), .01),
      );
      await tester.pumpAndSettle();
      expect(submit, findsNothing);

      await tester.tap(
        find.widgetWithText(HeroButton, 'Dialog with text input'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(editors.first, 'Another name');
      await tester.tap(find.widgetWithText(HeroButton, 'Cancel'));
      await tester.pump();
      expect(
        tester.widget<EditableText>(editors.first).controller.text,
        isEmpty,
      );
      await tester.pumpAndSettle();
      expect(submit, findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Profile dialog keeps its fields and actions above a tall keyboard',
    (tester) async {
      const variant = 'Dialog with text input';
      await _openBooleanPreview(tester, Demo.dialog, variant: variant);
      final dispatcher = tester.platformDispatcher;
      dispatcher.textScaleFactorTestValue = 2;
      addTearDown(dispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(HeroButton, variant));
      await tester.pumpAndSettle();

      final editors = find.byType(EditableText);
      final name = editors.first;
      final email = editors.last;
      final update = find.widgetWithText(HeroButton, 'Update Profile');
      await tester.enterText(name, 'Ada Lovelace');
      final nameState = tester.state<EditableTextState>(name);
      const selection = TextSelection(baseOffset: 0, extentOffset: 3);
      nameState.widget.controller.selection = selection;
      await tester.pump();

      tester.view.viewInsets = const FakeViewPadding(bottom: 705);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.state<EditableTextState>(name), same(nameState));
      expect(nameState.widget.focusNode.hasPrimaryFocus, isTrue);
      expect(nameState.widget.controller.selection, selection);

      await tester.ensureVisible(email);
      await tester.pumpAndSettle();
      await tester.enterText(email, 'ada@example.com');
      await tester.pumpAndSettle();
      await tester.ensureVisible(update);
      await tester.pumpAndSettle();
      final action = find.descendant(
        of: update,
        matching: find.text('Update Profile'),
      );
      expect(
        MediaQuery.textScalerOf(tester.element(action)).scale(14),
        closeTo(19.6, .001),
      );
      expect(update.hitTestable(), findsOneWidget);
      await tester.tap(update.hitTestable());
      await tester.pumpAndSettle();
      expect(nameState.widget.controller.text, isEmpty);
      expect(tester.widget<EditableText>(email).controller.text, isEmpty);
      expect(find.text('Email is required'), findsNothing);
      expect(
        tester.widget<EditableText>(email).focusNode.hasPrimaryFocus,
        isTrue,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'InputGroup retains edits while revealing a password and picking a country',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('catalog-inputGroup'));
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();

      final editor = find.byType(EditableText).hitTestable();
      EditableText field() => tester.widget<EditableText>(editor);
      expect(field().obscureText, isTrue);
      await tester.enterText(editor, 'Example123');
      const selection = TextSelection(baseOffset: 1, extentOffset: 4);
      field().controller.selection = selection;
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Show password'));
      await tester.pumpAndSettle();
      expect(field().obscureText, isFalse);
      expect(field().controller.text, 'Example123');
      expect(field().controller.selection, selection);
      expect(field().focusNode.hasFocus, isTrue);
      await tester.tap(find.bySemanticsLabel('Hide password'));
      await tester.pumpAndSettle();
      expect(field().obscureText, isTrue);

      final pages = tester.widget<PageView>(
        find.byKey(const ValueKey('variant-pages')),
      );
      pages.controller!.jumpToPage(3);
      await tester.pumpAndSettle();
      expect(field().keyboardType, TextInputType.phone);
      await tester.enterText(editor, '5551234');
      await tester.tap(
        find.bySemanticsLabel('Select country, United States, +1'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Select country'), findsOneWidget);
      expect(find.text('Mexico'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('United Kingdom, +44'));
      await tester.pumpAndSettle();
      expect(find.text('Select country'), findsNothing);
      expect(
        find.bySemanticsLabel('Select country, United Kingdom, +44'),
        findsOneWidget,
      );
      expect(field().controller.text, '5551234');
    },
  );

  testWidgets(
    'Download morphs the painted button and delays the loading indicator',
    (tester) async {
      await _openDownloadPreview(tester);

      final button = find.byKey(const ValueKey('download-demo-action'));
      final label = find.text('Download now');
      expect(
        tester.widget<Text>(label).style?.color,
        HeroTheme.of(tester.element(label)).accentForeground,
      );
      final original = tester.getRect(button);
      await tester.tap(button);
      await tester.pump();
      final faded = find.descendant(
        of: button,
        matching: find.byType(FadeTransition),
      );
      double visibility() =>
          tester.widget<FadeTransition>(faded.first).opacity.value;
      await tester.pump(const Duration(milliseconds: 35));
      expect(
        tester.getRect(button).width,
        inExclusiveRange(48, original.width),
      );
      expect(tester.getRect(button).center, original.center);
      final surface = find.descendant(
        of: button,
        matching: find.byType(TextButton),
      );
      expect(
        button,
        paints..something(
          (call, args) =>
              call == #clipRect &&
              args.whereType<Rect>().contains(
                const Rect.fromLTWH(0, 0, 48, 48),
              ),
        ),
      );
      final painted = tester.getRect(surface);
      final scale = painted.width / tester.getSize(surface).width;
      expect(scale, lessThan(1));
      expect(
        tester.getCenter(find.byType(HeroSpinner)).dx,
        closeTo(painted.left + 24 * scale, .01),
      );
      expect(visibility(), 0);
      for (var frame = 0; frame < 2; frame++) {
        await tester.pump(const Duration(milliseconds: 45));
      }
      expect(visibility(), closeTo(.125, .0001));
      await tester.pump(const Duration(milliseconds: 40));
      expect(visibility(), inExclusiveRange(0, 1));
      for (var frame = 0; frame < 13; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.getSize(button).width, inExclusiveRange(48, 48.02));
      await tester.pump(const Duration(milliseconds: 25));
      expect(tester.getSize(button), const Size.square(48));
      expect(visibility(), 1);
      final loadingAction = tester.getSemantics(surface).getSemanticsData();
      expect(loadingAction.label, isEmpty);
      expect(loadingAction.hasAction(SemanticsAction.tap), isTrue);

      await tester.pump(const Duration(milliseconds: 2195));
      expect(find.text('Download now'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 25));
      expect(visibility(), closeTo(.875, .0001));
      await tester.pump(const Duration(milliseconds: 95));
      expect(
        tester.getRect(button).width,
        inExclusiveRange(48, original.width),
      );
      expect(
        tester.getTopLeft(label).dx,
        closeTo(tester.getRect(button).left + 16, .01),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(button), original);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('download-spinner')),
          matching: find.byType(RotationTransition),
        ),
        findsNothing,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Download keeps the native completion time for each activation',
    (tester) async {
      await _openDownloadPreview(tester);
      final button = find.byKey(const ValueKey('download-demo-action'));
      final label = find.text('Download now');

      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1100));
      expect(label, findsNothing);
      await tester.tap(button);
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 1900));
      expect(label, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 450));
      await tester.tap(button);
      await tester.pump();
      expect(label, findsNothing);

      await tester.pump(const Duration(milliseconds: 649));
      expect(label, findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(label, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(button, findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('the Download layout spring caps a delayed frame at 64 ms', (
    tester,
  ) async {
    await _openDownloadPreview(tester);
    final button = find.byKey(const ValueKey('download-demo-action'));
    final initialWidth = tester.getSize(button).width;
    await tester.tap(button);
    await tester.pump();

    double nativeWidthAfter(int elapsedMilliseconds) {
      final phase = 15 * elapsedMilliseconds / 1000;
      return 48 + (initialWidth - 48) * (1 + phase) * math.exp(-phase);
    }

    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getSize(button).width, closeTo(nativeWidthAfter(64), .01));
    await tester.pump(const Duration(milliseconds: 180));
    expect(tester.getSize(button).width, closeTo(nativeWidthAfter(128), .01));

    await tester.pump(const Duration(milliseconds: 2670));
    expect(find.text('Download now'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 60));
    final returningWidth = tester.getSize(button).width;
    expect(returningWidth, inExclusiveRange(48, initialWidth));
    await tester.tap(button);
    await tester.pump();
    expect(find.text('Download now'), findsNothing);
    expect(tester.getSize(button).width, closeTo(returningWidth, .01));
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      tester.getSize(button).width,
      closeTo(48 + (returningWidth - 48) * 1.96 * math.exp(-.96), .01),
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('Download finishes its width transition on another variant', (
    tester,
  ) async {
    await _openDownloadPreview(tester);
    final button = find.byKey(const ValueKey('download-demo-action'));
    final label = find.text('Download now');
    final originalWidth = tester.getSize(button).width;
    final pages = tester
        .widget<PageView>(find.byKey(const ValueKey('variant-pages')))
        .controller!;
    final downloadPage = pages.page!.round();

    await tester.tap(button);
    await tester.pump();
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 80));
    expect(tester.getSize(button).width, inExclusiveRange(48, originalWidth));
    pages.jumpToPage(0);
    await tester.pump();
    expect(button, findsNothing);
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 780));

    pages.jumpToPage(downloadPage);
    await tester.pump();
    expect(label, findsNothing);
    expect(tester.getSize(button).width, 48);

    await tester.tap(button);
    await tester.pump();
    pages.jumpToPage(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2250));
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 880));

    pages.jumpToPage(downloadPage);
    await tester.pump();
    expect(label, findsOneWidget);
    expect(tester.getSize(button).width, originalWidth);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('the Arabic Download transition keeps its spinner on the left', (
    tester,
  ) async {
    await _openDownloadPreview(tester, arabic: true);
    final label = find.text('تنزيل الآن');
    expect(Directionality.of(tester.element(label)), TextDirection.rtl);
    final button = find.byKey(const ValueKey('download-demo-action'));
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    final surface = find.descendant(
      of: button,
      matching: find.byType(TextButton),
    );
    final painted = tester.getRect(surface);
    final scale = painted.width / tester.getSize(surface).width;
    expect(
      tester.getCenter(find.byType(HeroSpinner)).dx,
      closeTo(painted.left + 24 * scale, .01),
    );
    expect(
      button,
      paints..something(
        (call, args) =>
            call == #clipRect &&
            args.whereType<Rect>().contains(const Rect.fromLTWH(0, 0, 48, 48)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2820));
    await tester.pumpAndSettle();
    expect(label, findsOneWidget);
  });

  testWidgets('the default Accordion scales only its title on press', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('catalog-accordion')));
    await tester.pumpAndSettle();

    final title = find.text('How do I place an order?');
    final trigger = find.ancestor(of: title, matching: find.byType(TextButton));
    final chevron = find.descendant(
      of: trigger,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.size == const Size.square(16),
      ),
    );
    final restingTitle = tester.getRect(title);
    final restingChevron = tester.getRect(chevron);
    final triggerWidth = tester.getSize(trigger).width;
    final press = await tester.startGesture(tester.getCenter(trigger));
    await tester.pump();
    final pressedRatio = 1 - 4.5 / triggerWidth;
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.getRect(title).width / restingTitle.width,
      inExclusiveRange(pressedRatio, 1),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.getRect(title).width / restingTitle.width,
      closeTo(pressedRatio, .0001),
    );
    expect(
      trigger,
      paints..something(
        (call, args) =>
            call == #drawRect &&
            args.whereType<Paint>().any(
              (paint) =>
                  paint.color.toARGB32() ==
                  const Color(0xff3f3f46).withValues(alpha: .05).toARGB32(),
            ),
      ),
    );
    expect(tester.getRect(chevron), restingChevron);
    expect(find.textContaining('Add items to your cart'), findsNothing);
    await press.up();
    await tester.pumpAndSettle();
    expect(find.textContaining('Add items to your cart'), findsOneWidget);
  });

  testWidgets(
    'custom avatar fallbacks match the native glyphs and type',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('catalog-avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Custom fallback').hitTestable());
      await tester.pumpAndSettle();

      for (final (label, glyph, tint) in [
        ('John Doe', 'chip-star-fill', HeroTokens.light.warning),
        ('Generic profile', 'menu-person-fill', HeroTokens.light.muted),
      ]) {
        final icon = find.descendant(
          of: find.bySemanticsLabel(label),
          matching: find.byType(Image),
        );
        expect(icon, findsOneWidget);
        expect(
          tester.widget<Image>(icon).image,
          AssetImage('assets/native/$glyph.png'),
        );
        expect(tester.getSize(icon), const Size.square(20));
        expect(tester.widget<Image>(icon).color, tint);
      }
      final initials = tester.widget<Text>(find.text('GB')).style!;
      expect(initials.fontSize, 14);
      expect(
        initials.fontWeight,
        defaultTargetPlatform == TargetPlatform.android
            ? FontWeight.w400
            : FontWeight.w500,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'custom avatars render the original portraits from local assets',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('catalog-avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Custom styles').hitTestable());
      await tester.pumpAndSettle();

      const photos = [
        ('Extra large avatar', 'avatar-portrait-3.jpg', 64.0),
        ('Square avatar', 'avatar-portrait-5.jpg', 48.0),
        ('Gradient border avatar', 'avatar-portrait-20.jpg', 59.0),
        ('Online avatar', 'avatar-portrait-23.jpg', 64.0),
      ];
      for (final (label, filename, _) in photos) {
        final avatar = find.bySemanticsLabel(label);
        final portrait = find.descendant(
          of: avatar,
          matching: find.byType(Image),
        );
        expect(
          tester.widget<Image>(portrait).image,
          AssetImage('assets/native/$filename'),
        );
      }
      await tester.runAsync(() async {
        for (final (label, filename, _) in photos) {
          await precacheImage(
            AssetImage('assets/native/$filename'),
            tester.element(find.bySemanticsLabel(label)),
          );
        }
      });
      await tester.pumpAndSettle();
      for (final (label, _, dimension) in photos) {
        final avatar = find.bySemanticsLabel(label);
        final photo = find.descendant(
          of: avatar,
          matching: find.byType(RawImage),
        );
        expect(tester.getSize(photo), Size.square(dimension));
        expect(tester.widget<RawImage>(photo).image, isNotNull);
      }
      final online = tester.widget<HeroAvatar>(
        find.byWidgetPredicate(
          (widget) =>
              widget is HeroAvatar && widget.semanticLabel == 'Online avatar',
        ),
      );
      expect(online.applyImageOpacity, isFalse);
      final animatedPhoto = find.descendant(
        of: find.bySemanticsLabel('Extra large avatar'),
        matching: find.byType(FadeTransition),
      );
      expect(tester.widget<FadeTransition>(animatedPhoto).opacity.value, 1);
      expect(
        find.descendant(
          of: find.bySemanticsLabel('Online avatar'),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
      final gradientPortraitBorder = find.descendant(
        of: find.bySemanticsLabel('Gradient border avatar'),
        matching: find.byWidgetPredicate(
          (widget) => switch (widget) {
            DecoratedBox(decoration: ShapeDecoration(shape: CircleBorder())) =>
              true,
            _ => false,
          },
        ),
      );
      expect(gradientPortraitBorder, findsOneWidget);
    },
  );

  testWidgets(
    'text skeletons complete their rightward exit on a quick toggle',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final skeleton = find.byKey(const ValueKey('catalog-skeleton'));
      await tester.ensureVisible(skeleton);
      await tester.pumpAndSettle();
      await tester.tap(skeleton);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      await tester.tap(find.text('Text skeletons').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      await tester.tap(find.text('None').hitTestable());
      await tester.pumpAndSettle();

      final paragraph = find.textContaining('The new productivity dashboard');
      final loading = find.text('Loading').hitTestable();
      Future<void> toggle() async {
        await tester.tap(loading);
        await tester.pump();
      }

      double opacity() => tester
          .widgetList<FadeTransition>(
            find.ancestor(of: paragraph, matching: find.byType(FadeTransition)),
          )
          .map((fade) => fade.opacity.value)
          .followedBy(
            tester
                .widgetList<Opacity>(
                  find.ancestor(of: paragraph, matching: find.byType(Opacity)),
                )
                .map((fade) => fade.opacity),
          )
          .fold(1.0, (total, alpha) => total * alpha);

      await toggle();
      await tester.pumpAndSettle();
      final restingX = tester.getTopLeft(paragraph).dx;
      await toggle();
      await tester.pumpAndSettle();
      expect(paragraph, findsNothing);

      await toggle();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getTopLeft(paragraph).dx, lessThan(restingX - 10));
      expect(opacity(), inExclusiveRange(0, .5));
      await toggle();
      expect(tester.getTopLeft(paragraph).dx, closeTo(restingX, .01));
      expect(opacity(), 1);
      expect(paragraph.hitTestable(), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getTopLeft(paragraph).dx, closeTo(restingX + 12.5, .01));
      expect(opacity(), closeTo(.5, .01));
      await tester.pump(const Duration(milliseconds: 101));
      expect(paragraph, findsNothing);
    },
  );

  testWidgets('skeleton photos are revealed from local assets after loading', (
    tester,
  ) async {
    final dispatcher = tester.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final skeleton = find.byKey(const ValueKey('catalog-skeleton'));
    await tester.ensureVisible(skeleton);
    await tester.pumpAndSettle();
    await tester.tap(skeleton);
    await tester.pumpAndSettle();

    Finder photo(String name) => find.byWidgetPredicate(
      (widget) =>
          widget is Image && widget.image == AssetImage('assets/native/$name'),
    );

    Future<void> revealPhotos(List<String> names) async {
      for (final name in names) {
        expect(photo(name), findsNothing);
      }
      await tester.tap(find.text('Loading'));
      await tester.pumpAndSettle();
      for (final name in names) {
        expect(photo(name), findsOneWidget);
      }
      await tester.runAsync(() async {
        for (final name in names) {
          final image = photo(name);
          await precacheImage(
            tester.widget<Image>(image).image,
            tester.element(image),
          );
        }
      });
      await tester.pumpAndSettle();
      for (final name in names) {
        final pixels = find.descendant(
          of: photo(name),
          matching: find.byType(RawImage),
        );
        expect(tester.widget<RawImage>(pixels).image, isNotNull);
      }
    }

    await revealPhotos(['avatar-portrait-4.jpg', 'robot1.jpeg']);
    expect(
      tester.widget<Text>(find.text('Sarah Mitchell')).style!.fontSize,
      14,
    );
    expect(find.bySemanticsLabel('Bridging the Future'), findsOneWidget);
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Circular skeletons').hitTestable());
    await tester.pumpAndSettle();
    await revealPhotos([
      'avatar-portrait-3.jpg',
      'avatar-portrait-5.jpg',
      'avatar-portrait-20.jpg',
    ]);
  });

  testWidgets('iOS Skeleton samples use system text for the loaded labels', (
    tester,
  ) async {
    final dispatcher = tester.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    await _openBooleanPreview(tester, Demo.skeleton, variant: 'List skeleton');
    await tester.tap(find.text('Loading').hitTestable());
    await tester.pumpAndSettle();

    final empty = tester.widget<Text>(find.text('No Data').hitTestable());
    expect(empty.style!.fontFamily, 'CupertinoSystemText');
    expect(empty.style!.fontSize, 18);
    expect(empty.style!.letterSpacing, -.5);

    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom pulse configuration').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Loading').hitTestable());
    await tester.pumpAndSettle();

    final pulse = tester.widget<Text>(find.text('Fast Pulse').hitTestable());
    expect(pulse.style!.fontFamily, 'CupertinoSystemText');
    expect(pulse.style!.fontSize, 14);
    expect(pulse.style!.letterSpacing, -.2);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Image card variants size their photos and bottom actions', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('catalog-card')));
    await tester.pumpAndSettle();

    Future<void> showVariant(String label) async {
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).hitTestable());
      await tester.pumpAndSettle();
    }

    Finder asset(String name) => find.byWidgetPredicate((widget) {
      if (widget case Image(image: AssetImage(:final assetName))) {
        return assetName == 'assets/native/$name';
      }
      return false;
    });
    Finder cardFor(Finder photo) =>
        find.ancestor(of: photo, matching: find.byType(HeroCard));

    await showVariant('Card with image');
    final communityPhoto = asset('demo1.jpg');
    expect(tester.getSize(communityPhoto), const Size.square(64));
    final community = tester.getRect(cardFor(communityPhoto));
    expect(community.height, closeTo(community.width * 1.3, .01));
    expect(
      community.bottom - tester.getRect(find.text('@indiehackers')).bottom,
      closeTo(16, .01),
    );
    tester.view.physicalSize = const Size(320, 874);
    await tester.pumpAndSettle();
    final narrow = tester.getRect(cardFor(communityPhoto));
    expect(narrow.height, closeTo(narrow.width * 1.3, .01));
    final members = find.text('148 members');
    final title = find.text('Indie Hackers');
    final handle = find.text('@indiehackers');
    expect(find.bySemanticsLabel('148 members'), findsOneWidget);
    expect(
      tester.getRect(members).top,
      closeTo(tester.getRect(title).bottom, .01),
    );
    expect(
      tester.getRect(members).top,
      closeTo(tester.getRect(handle).top - 16, .01),
    );
    expect(tester.getRect(handle).right, greaterThan(narrow.right - 16));
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(402, 874);
    await tester.pumpAndSettle();

    await showVariant('Horizontal card with image');
    final eventPhoto = asset('avocado.jpeg');
    final event = cardFor(eventPhoto);
    final details = find.descendant(
      of: event,
      matching: find.text('View Details'),
    );
    expect(tester.getSize(eventPhoto), const Size.square(112));
    expect(
      tester.getRect(event).bottom - tester.getRect(details).bottom,
      closeTo(16, .01),
    );

    await showVariant('Background image card');
    final background = asset('neo2.jpeg');
    final robot = cardFor(background);
    expect(tester.getRect(background), tester.getRect(robot));
    final button = find.text('Notify me');
    final resting = tester.getSize(button).width;
    final press = await tester.startGesture(tester.getCenter(button));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 170));
    expect(tester.getRect(button).width, lessThan(resting));
    expect(tester.getRect(background), tester.getRect(robot));
    await press.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(button).width, closeTo(resting, .01));
  });

  testWidgets(
    'native card copy uses the platform preview typeface',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('catalog-card'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();

      final copy = find.text(
        'This sofa is perfect for modern tropical spaces, baroque inspired spaces.',
      );
      final text = tester.renderObject<RenderParagraph>(copy);
      expect(
        text.text.style?.fontFamily,
        Theme.of(tester.element(copy)).platform == TargetPlatform.android
            ? 'Roboto'
            : 'Inter',
      );
      expect(text.text.style?.fontSize, 16);
      expect(text.text.style?.height, 1.5);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Card photos fade over 300 ms on Android', (tester) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('catalog-card')));
    await tester.pumpAndSettle();

    const image = AssetImage('assets/native/demo1.jpg');
    final pages = find.byKey(const ValueKey('variant-pages'));
    final context = tester.element(pages);
    await tester.runAsync(() => precacheImage(image, context));
    await tester.pump();
    tester.widget<PageView>(pages).controller!.jumpToPage(1);
    await tester.pump();

    final photo = find.byWidgetPredicate(
      (widget) => widget is Image && widget.image == image,
    );
    final opacity = find.descendant(of: photo, matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(opacity).opacity, 0);
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.widget<Opacity>(opacity).opacity, closeTo(.5, .01));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.widget<Opacity>(opacity).opacity, 1);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('the Clear chip keeps the large chip end inset', (tester) async {
    await _openBooleanPreview(tester, Demo.chip, variant: 'With end content');
    final clear = find.widgetWithText(HeroChip, 'Clear');
    final trailing = tester.widget<HeroChip>(clear).trailing!;
    expect(
      tester.getTopRight(clear).dx -
          tester.getTopRight(find.byWidget(trailing)).dx,
      closeTo(16, .01),
    );
  });

  testWidgets('Surface retains Android font padding and paragraph baselines', (
    tester,
  ) async {
    const density = 2.625;
    const channel = MethodChannel('dev.heroui/paragraph_layout');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final dispatcher = tester.platformDispatcher;
    const description =
        'This is a default surface variant. It uses bg-surface styling.';
    const first = 'This is a default surface variant. It uses';
    final measurements = <int>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'layoutParagraphs');
      final args = call.arguments as Map;
      final fontSize = args['fontSize'] as int;
      final paragraph = (args['paragraphs'] as List).single as String;
      final large = fontSize == 45;
      if (paragraph == description) {
        expect(args['width'], 891);
        measurements.add(fontSize);
      }
      return [
        {
          'text': paragraph != description
              ? paragraph
              : large
              ? '$first\nbg-surface styling.'
              : '$first bg-surface\nstyling.',
          'height': large ? 114 : 94,
          'baselines': large ? [48, 101] : [40, 83],
        },
      ];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    addTearDown(dispatcher.clearTextScaleFactorTestValue);
    tester.view
      ..devicePixelRatio = density
      ..physicalSize = const Size(1080, 2424);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('catalog-surface'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    final surface = find.widgetWithText(HeroSurface, 'Surface Content').first;
    final copy = find.bySemanticsLabel(description, skipOffstage: true);
    final topInset = tester.getTopLeft(copy).dy - tester.getTopLeft(surface).dy;
    // 42px content padding, the 51px Android line box, and a 21px gap.
    expect(topInset * density, closeTo(114, .1));
    double baseline(String line) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(line));
      final offset = paragraph.getDryBaseline(
        paragraph.constraints,
        TextBaseline.alphabetic,
      );
      return paragraph.localToGlobal(Offset(0, offset!)).dy;
    }

    expect(measurements, [37]);
    expect(tester.getRect(copy).height * density, closeTo(94, .1));
    expect(
      (baseline('styling.') - baseline('$first bg-surface')) * density,
      closeTo(43, .1),
    );

    dispatcher.textScaleFactorTestValue = 1.55;
    await tester.pumpAndSettle();
    expect(measurements, [37, 45]);
    expect(tester.getRect(copy).height * density, closeTo(114, .1));
    expect(
      (baseline('bg-surface styling.') - baseline(first)) * density,
      closeTo(53, .1),
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('TagGroup fades between its validation error and description', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('catalog-tagGroup'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('With error message').hitTestable());
    await tester.pumpAndSettle();

    final error = find.text('Please select at least one category');
    final laundry = find.text('Laundry');
    final group = find.ancestor(
      of: laundry,
      matching: find.byType(HeroTagGroup<String>),
    );
    final tags = find.descendant(
      of: group,
      matching: find.byType(HeroAnimatedWrap),
    );
    Offset captionPosition() =>
        tester.getBottomLeft(tags) + const Offset(0, 12);
    expect(tester.getTopLeft(error), captionPosition());
    final firstSelection = find.text('Selected: laundry');
    double fade(Finder text) => tester
        .widgetList<FadeTransition>(
          find.ancestor(of: text, matching: find.byType(FadeTransition)),
        )
        .fold(1.0, (alpha, layer) => alpha * layer.opacity.value);

    await tester.tap(laundry);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getTopLeft(error), captionPosition());
    expect(tester.getTopLeft(firstSelection), captionPosition());
    expect(fade(firstSelection), closeTo(Curves.easeOut.transform(1 / 3), .02));
    expect(fade(error), closeTo(1 - Curves.easeOut.transform(.5), .02));
    await tester.pumpAndSettle();
    expect(error, findsNothing);

    await tester.tap(find.text('Parking'));
    await tester.pump();
    final both = find.text('Selected: laundry, parking');
    expect(firstSelection, findsNothing);
    expect(fade(both), 1);
    expect(tester.getTopLeft(both), captionPosition());

    await tester.tap(find.text('Parking'));
    await tester.pumpAndSettle();
    await tester.tap(laundry);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      fade(firstSelection),
      closeTo(1 - Curves.easeOut.transform(1 / 3), .02),
    );
    expect(fade(error), closeTo(Curves.easeOut.transform(1 / 3), .02));
    await tester.pumpAndSettle();
    expect(firstSelection, findsNothing);
    expect(tester.getTopLeft(error), captionPosition());
  });

  for (final rtl in [false, true]) {
    testWidgets(
      'team tags can be removed during reflow and clear selected chips in ${rtl ? 'RTL' : 'LTR'}',
      (tester) async {
        _usePhoneViewport(tester);
        // Leave one member on the second line with the widget test font.
        tester.view.physicalSize = const Size(550, 874);
        await tester.pumpWidget(const GalleryApp(useNativePreview: true));
        await tester.pumpAndSettle();
        if (rtl) {
          await tester.tap(find.byTooltip('Open settings'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('العربية'));
          await tester.pumpAndSettle();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text(rtl ? 'المكوّنات' : 'Components'));
        await tester.pumpAndSettle();
        final row = find.byKey(const ValueKey('catalog-tagGroup'));
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await tester.tap(row);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Show variants'));
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .text(
                rtl
                    ? 'مع صورة رمزية وزر إزالة'
                    : 'With avatar and remove button',
              )
              .hitTestable(),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fred'), findsNWidgets(2));
        expect(find.text('Michael'), findsNWidgets(2));
        expect(find.byType(HeroChip), findsNWidgets(2));
        await tester.tap(find.bySemanticsLabel('Remove Fred'));
        await tester.pump();
        expect(find.text('Fred'), findsNothing);
        expect(find.byType(HeroChip), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 16));
        final movingBob = tester.getCenter(find.bySemanticsLabel('Remove Bob'));
        final teamWrap = tester.getRect(find.byType(HeroAnimatedWrap).first);
        expect(movingBob.dy, greaterThan(teamWrap.bottom));
        await tester.tapAt(movingBob);
        await tester.pump();
        expect(find.text('Bob'), findsNothing);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Jane'));
        await tester.pumpAndSettle();
        expect(find.text('Jane'), findsNWidgets(2));
        await tester.tap(find.bySemanticsLabel('Remove Michael'));
        await tester.pumpAndSettle();
        expect(find.text('Michael'), findsNothing);
        expect(find.byType(HeroChip), findsOneWidget);
        expect(tester.widget<HeroChip>(find.byType(HeroChip)).label, 'Jane');
        expect(tester.takeException(), isNull);
      },
      variant: const TargetPlatformVariant({TargetPlatform.android}),
    );
  }

  testWidgets(
    'accordion minus zooms out from full size when its entrance is interrupted',
    (tester) async {
      await _openBooleanPreview(
        tester,
        Demo.accordion,
        variant: 'Custom indicator',
      );
      final trigger = find.text('How do I place an order?').hitTestable();
      final minus = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image ==
                const AssetImage('assets/native/accordion-minus.png'),
      );
      double scale() => tester
          .widget<ScaleTransition>(
            find
                .ancestor(of: minus, matching: find.byType(ScaleTransition))
                .first,
          )
          .scale
          .value;

      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(scale(), inExclusiveRange(0, .5));
      await tester.tap(trigger);
      await tester.pump();
      expect(scale(), 1);
      await tester.pump(const Duration(milliseconds: 100));
      expect(scale(), closeTo(.5, .01));
      await tester.pump(const Duration(milliseconds: 101));
      expect(minus, findsNothing);
    },
  );

  testWidgets(
    'accordion depth cross rotates from selection and holds its angle on exit',
    (tester) async {
      await _openBooleanPreview(
        tester,
        Demo.accordion,
        variant: 'With depth effect',
      );
      final trigger = find.text('What is design engineering?').hitTestable();
      final header = find.ancestor(
        of: trigger,
        matching: find.byType(HeroPressableFeedback),
      );
      final cross = find.descendant(
        of: header,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image == const AssetImage('assets/native/chip-x-mark.png'),
        ),
      );
      Transform rotation() => tester.widget<Transform>(
        find.ancestor(of: cross, matching: find.byType(Transform)).first,
      );
      double scale() => tester
          .widget<ScaleTransition>(
            find
                .ancestor(of: cross, matching: find.byType(ScaleTransition))
                .first,
          )
          .scale
          .value;

      await tester.tap(trigger);
      await tester.pump(const Duration(milliseconds: 16));
      final startAngle = rotation().transform.clone();
      final firstFrameAngle = math.atan2(
        startAngle.entry(1, 0),
        startAngle.entry(0, 0),
      );
      final firstFrameProgress = Curves.easeIn.transform(2 * 16 / 250) / 2;
      expect(
        firstFrameAngle,
        closeTo((150 + firstFrameProgress * 210) * math.pi / 180, .001),
      );
      await tester.pump(const Duration(milliseconds: 64));
      final interruptedAngle = rotation().transform.clone();
      expect(interruptedAngle, isNot(startAngle));
      await tester.tap(trigger);
      await tester.pump();
      expect(scale(), 1);
      await tester.pump(const Duration(milliseconds: 100));
      expect(rotation().transform, interruptedAngle);
      expect(scale(), closeTo(.5, .01));
      await tester.pump(const Duration(milliseconds: 101));
      expect(cross, findsNothing);
    },
  );

  testWidgets(
    'Accordion depth spacing carries spring velocity toward a farther target',
    (tester) async {
      await _openBooleanPreview(
        tester,
        Demo.accordion,
        variant: 'With depth effect',
      );
      final trigger = find
          .text('Why is craftsmanship important?')
          .hitTestable();
      final row = find.ancestor(
        of: trigger,
        matching: find.byKey(const ValueKey('accordion-depth-scale')),
      );
      double spacing() => tester
          .widget<Padding>(
            find.descendant(of: row, matching: find.byType(Padding)).first,
          )
          .padding
          .resolve(TextDirection.ltr)
          .top;
      const spring = SpringDescription(mass: 2, stiffness: 1000, damping: 70);
      final opening = SpringSimulation(spring, 0, 16, 0);

      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(spacing(), closeTo(opening.x(.032), .02));

      await tester.tap(find.text('Depth'));
      await tester.pump();
      expect(spacing(), closeTo(opening.x(.032), .02));
      await tester.pump(const Duration(milliseconds: 16));
      final extending = SpringSimulation(
        spring,
        opening.x(.032),
        24,
        opening.dx(.032),
      );
      expect(spacing(), closeTo(extending.x(.016), .02));

      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final closing = SpringSimulation(spring, extending.x(.016), 0, 0);
      expect(spacing(), closeTo(closing.x(.016), .02));
    },
  );

  testWidgets('Accordion depth scale shortens interrupted reversals', (
    tester,
  ) async {
    await _openBooleanPreview(
      tester,
      Demo.accordion,
      variant: 'With depth effect',
    );
    final trigger = find.text('Why is craftsmanship important?').hitTestable();
    final depth = find.text('Depth');
    double width() => tester.getRect(trigger).width;

    final collapsedWidth = width();
    final fullWidth = collapsedWidth / .9;
    const base = 200.0;
    const outwardTime = Duration(milliseconds: 60);
    final firstFactor = Curves.easeOut.transform(
      outwardTime.inMilliseconds / base,
    );
    final firstWidth =
        collapsedWidth + (fullWidth - collapsedWidth) * firstFactor;
    await tester.tap(depth);
    await tester.pump();
    await tester.pump(outwardTime);
    expect(width(), closeTo(firstWidth, .02));

    await tester.tap(depth);
    await tester.pump();
    expect(width(), closeTo(firstWidth, .02));
    await tester.pump(const Duration(milliseconds: 40));
    final returnProgress = Curves.easeOut.transform(40 / (base * firstFactor));
    final returnWidth =
        firstWidth + (collapsedWidth - firstWidth) * returnProgress;
    expect(width(), closeTo(returnWidth, .02));

    await tester.tap(depth);
    await tester.pump();
    expect(width(), closeTo(returnWidth, .02));
    final secondFactor = 1 - firstFactor + firstFactor * returnProgress;
    await tester.pump(Duration(milliseconds: (base * secondFactor).ceil()));
    expect(width(), closeTo(fullWidth, .02));

    await tester.tap(depth);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      width(),
      closeTo(
        fullWidth - (fullWidth - collapsedWidth) * Curves.easeOut.transform(.5),
        .02,
      ),
    );
    await tester.pumpAndSettle();
    expect(width(), closeTo(collapsedWidth, .02));
  });

  testWidgets(
    'Accordion depth separators replay the fade when a row becomes adjacent',
    (tester) async {
      await _openBooleanPreview(
        tester,
        Demo.accordion,
        variant: 'With depth effect',
      );
      final target = find.text('Why is craftsmanship important?').hitTestable();
      final accordion = find.ancestor(
        of: target,
        matching: find.byType(HeroAccordion<int>),
      );
      final dividers = find.descendant(
        of: accordion,
        matching: find.byKey(const ValueKey('accordion-depth-divider')),
      );
      void expectOpacity(double opacity) {
        if (defaultTargetPlatform == TargetPlatform.android) {
          final filter = find.ancestor(
            of: dividers,
            matching: find.byType(ColorFiltered),
          );
          if (opacity == 1) {
            expect(filter, findsNothing);
          } else {
            expect(
              tester.widget<ColorFiltered>(filter).colorFilter,
              ColorFilter.mode(
                Colors.white.withValues(alpha: opacity),
                BlendMode.dstIn,
              ),
            );
          }
        } else {
          final fade = find.ancestor(
            of: dividers,
            matching: find.byType(Opacity),
          );
          expect(
            tester.widget<Opacity>(fade.first).opacity,
            closeTo(opacity, .02),
          );
        }
      }

      expect(dividers, findsOneWidget);
      await tester.tap(target);
      await tester.pump();
      expect(dividers, findsOneWidget);
      expectOpacity(0);
      await tester.pump(const Duration(milliseconds: 100));
      expectOpacity(.5);

      await tester.tap(
        find.text('What defines UI craftsmanship?').hitTestable(),
      );
      await tester.pump();
      expect(dividers, findsOneWidget);
      expectOpacity(0);
      await tester.pumpAndSettle();
      expectOpacity(1);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Android Accordion wraps answers at the platform break positions', (
    tester,
  ) async {
    const channel = MethodChannel('dev.heroui/paragraph_layout');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const shipping =
        r"Standard delivery is free on orders over $50. Below that it's a flat $4.99.";
    const wrappedShipping =
        'Standard delivery is free\n'
        r"on orders over $50. Below that it's a flat $4.99.";
    final measured = <(Object?, Object?, int)>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'wrap');
      final args = call.arguments as Map;
      final answers = (args['paragraphs'] as List).cast<String>();
      measured.add((args['width'], args['fontSize'], answers.length));
      return [
        for (final answer in answers)
          if (answer == shipping) wrappedShipping else answer,
      ];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await _openBooleanPreview(
      tester,
      Demo.accordion,
      variant: 'Default variant',
    );
    expect(measured, [(282, 16, 4)]);

    const density = 2.625;
    tester.view.devicePixelRatio = density;
    tester.view.physicalSize = const Size(1080, 2424);
    await tester.pumpAndSettle();
    expect(measured, [(282, 16, 4), (766, 42, 4)]);

    await tester.tap(find.text('How much does shipping cost?').hitTestable());
    await tester.pumpAndSettle();

    final wrapped = find.text(wrappedShipping);
    expect(tester.widget<Text>(wrapped).softWrap, isFalse);
    expect(tester.getRect(wrapped).height * density, closeTo(2 * 69, .01));
    expect(find.bySemanticsLabel(shipping), findsOneWidget);
    expect(measured, [(282, 16, 4), (766, 42, 4)]);

    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Multiple selection').hitTestable());
    await tester.pumpAndSettle();
    expect(measured.last, (720, 42, 3));
    expect(find.text(wrappedShipping).hitTestable(), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'Accordion restarts the interrupted zoom delay and keeps the outgoing motion',
    (tester) async {
      await _openBooleanPreview(
        tester,
        Demo.accordion,
        variant: 'Custom entering animation',
      );
      final trigger = find.text('How much does shipping cost?');
      final answer = find.textContaining('Standard delivery is free');

      Animation<double> zoomOf(Finder content) => tester
          .widget<ScaleTransition>(
            find
                .ancestor(of: content, matching: find.byType(ScaleTransition))
                .first,
          )
          .scale;

      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final beforeClose = zoomOf(answer).value;
      expect(beforeClose, inExclusiveRange(0, 1));

      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(zoomOf(answer).value, closeTo(beforeClose, .001));
      await tester.pump(const Duration(milliseconds: 60));
      final atReopen = zoomOf(answer).value;
      expect(atReopen, greaterThan(beforeClose));

      await tester.tap(trigger);
      await tester.pump();
      final image = find.byWidgetPredicate(
        (widget) => widget is RawImage && widget.fit == BoxFit.fill,
      );
      expect(image, findsOneWidget);
      expect(zoomOf(image).value, closeTo(atReopen, .001));
      expect(zoomOf(answer).value, 0);
      await tester.pump(const Duration(milliseconds: 45));
      expect(zoomOf(image).value, greaterThan(atReopen));
      expect(zoomOf(answer).value, 0);

      await tester.pumpAndSettle();
      expect(image, findsNothing);
      expect(zoomOf(answer).value, 1);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Android Popover caps description glyphs without capping the line height',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openBooleanPreview(
        tester,
        Demo.popover,
        variant: 'With title & description',
      );
      await tester.tap(find.text('Did you know?').hitTestable());
      await tester.pumpAndSettle();

      final description = find.textContaining('The first computer bug');
      final text = tester.widget<Text>(description);
      final scaler =
          text.textScaler ??
          MediaQuery.textScalerOf(tester.element(description));
      final fontSize = scaler.scale(text.style!.fontSize!);
      expect(fontSize, 23);
      expect(fontSize * text.style!.height!, closeTo(40, .01));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('Popover presentation examples reopen after either dismissal', (
    tester,
  ) async {
    await _openBooleanPreview(
      tester,
      Demo.popover,
      variant: 'Presentation variants',
    );
    for (final (trigger, title, close) in [
      ('Quick Notification', 'Payment Successful', 'Dismiss'),
      ('More Options', 'Share Options', 'Cancel'),
    ]) {
      await tester.tap(find.text(trigger).hitTestable());
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      await tester.tapAt(const Offset(12, 200));
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);

      await tester.tap(find.text(trigger).hitTestable());
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      await tester.tap(find.text(close).hitTestable());
      if (trigger == 'Quick Notification') {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.text(title), findsOneWidget);
        await tester.tapAt(tester.getCenter(find.text(trigger)));
      }
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);
    }
  });

  testWidgets(
    'Accordion uses the native line height while keeping its glyphs unscaled',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openBooleanPreview(
        tester,
        Demo.accordion,
        variant: 'Default variant',
      );
      final android = defaultTargetPlatform == TargetPlatform.android;

      void expectTextSize(String label, double size, double lineHeight) {
        final finder = find.textContaining(label).hitTestable();
        final text = tester.widget<Text>(finder);
        final scaler =
            text.textScaler ?? MediaQuery.textScalerOf(tester.element(finder));
        final scaledSize = scaler.scale(text.style!.fontSize!);
        expect(scaledSize, closeTo(size, .01));
        expect(scaledSize * text.style!.height!, closeTo(lineHeight, .01));
      }

      expectTextSize('Can I modify or cancel my order?', 16, android ? 48 : 24);
      expectTextSize(
        'You can change or cancel an order free of charge',
        16,
        android ? 52 : 26,
      );
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('With depth effect').hitTestable());
      await tester.pumpAndSettle();
      expectTextSize(
        'Enable depth effect for the accordion',
        android ? 17 : 16.8,
        android ? 40 : 24,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'checkbox states align captions and keep the six-point hit slop',
    (tester) async {
      await _openBooleanPreview(tester, Demo.checkbox, variant: 'States');
      Finder checkbox(String label) => find.byWidgetPredicate(
        (widget) => widget is HeroCheckbox && widget.semanticLabel == label,
      );
      Rect visual(String label) => tester.getRect(
        find.descendant(
          of: checkbox(label),
          matching: find.byType(HeroCheckboxIndicator),
        ),
      );

      Rect? previous;
      for (final label in ['Default', 'Invalid', 'Disabled']) {
        final control = visual(label);
        final caption = tester.getRect(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(IosTextLayout),
          ),
        );
        expect(control.size, const Size.square(24));
        expect(caption.top - control.bottom, closeTo(8, .01));
        expect(caption.center.dx, closeTo(control.center.dx, .01));
        final column = control.expandToInclude(caption);
        if (previous != null) {
          expect(column.left - previous.right, closeTo(32, .01));
        }
        previous = column;
      }

      final choice = checkbox('Default');
      final center = visual('Default').center;
      await tester.tapAt(center.translate(0, -20));
      await tester.pumpAndSettle();
      expect(tester.widget<HeroCheckbox>(choice).value, isTrue);

      await tester.tapAt(center.translate(0, -16));
      await tester.pumpAndSettle();
      expect(tester.widget<HeroCheckbox>(choice).value, isFalse);

      await tester.tapAt(center.translate(16, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<HeroCheckbox>(choice).value, isTrue);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'choice examples preserve native limits at large system text sizes',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final android = defaultTargetPlatform == TargetPlatform.android;

      void expectScaledText(Finder text, double fontSize, double lineHeight) {
        final widget = tester.widget<Text>(text);
        final mediaScaler = MediaQuery.textScalerOf(tester.element(text));
        final font = (widget.textScaler ?? mediaScaler).scale(
          widget.style!.fontSize!,
        );
        expect(
          font,
          closeTo(android ? fontSize.ceilToDouble() : fontSize, .01),
        );
        expect(font * widget.style!.height!, closeTo(lineHeight, .01));
      }

      for (final (demo, variant, description, maximum, baseSize, lineHeight)
          in <(Demo, String, String, double, double, double)>[
            (
              Demo.toggleSwitch,
              'States',
              'Receive notifications via email',
              1.4,
              14,
              20,
            ),
            (
              Demo.checkbox,
              'Basic usage',
              'Get weekly updates about new features and tips',
              1.2,
              16,
              24,
            ),
            (
              Demo.controlField,
              'Switch ControlField set',
              'Receive push notifications about your account activity',
              1.2,
              14,
              20,
            ),
            (
              Demo.controlField,
              'Checkbox ControlField set',
              'Get weekly updates about new features and tips',
              1.2,
              14,
              20,
            ),
            (
              Demo.radio,
              'RadioGroup States',
              r'Perfect for individuals - $9/month',
              1.4,
              14,
              20,
            ),
          ]) {
        await tester.pumpWidget(const SizedBox());
        await _openBooleanPreview(tester, demo, variant: variant);
        final caption = find.text(description).hitTestable();
        final mediaScaler = MediaQuery.textScalerOf(tester.element(caption));
        expect(mediaScaler.scale(10), closeTo(10 * maximum, .01));

        expectScaledText(
          caption,
          baseSize * maximum,
          lineHeight * (android ? 2 : maximum),
        );
        if (demo == Demo.checkbox) {
          final field = find.ancestor(
            of: caption,
            matching: find.byType(HeroControlField),
          );
          final indicator = find.descendant(
            of: field,
            matching: find.byType(HeroCheckboxIndicator),
          );
          expect(
            tester.getTopLeft(indicator).dy - tester.getTopLeft(field).dy,
            closeTo(2, .01),
          );
        } else if (demo == Demo.radio) {
          await tester.tap(find.text('Enterprise Plan').hitTestable());
          await tester.pumpAndSettle();
          expectScaledText(
            find.text('Enterprise plan is not available in your region!'),
            14 * maximum,
            20 * (android ? 2 : maximum),
          );
        }
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Alert keeps the native font limits separate from its actions',
    (tester) async {
      const systemScale = 2.5;
      tester.platformDispatcher.textScaleFactorTestValue = systemScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final android = defaultTargetPlatform == TargetPlatform.android;
      await _openBooleanPreview(
        tester,
        Demo.alert,
        variant: 'Default & Accent',
      );

      RenderParagraph paragraph(String value) =>
          tester.renderObject<RenderParagraph>(find.text(value).hitTestable());

      void expectTextSize(String value, double baseSize, double cap) {
        final text = paragraph(value);
        final style = (text.text as TextSpan).style!;
        final actualSize = text.textScaler.scale(style.fontSize!);
        final glyphSize = baseSize * cap;
        expect(
          actualSize,
          closeTo(android ? glyphSize.ceilToDouble() : glyphSize, .01),
        );
        final lineHeight = baseSize == 16 ? 24 : 20;
        expect(
          actualSize * style.height!,
          closeTo(lineHeight * (android ? systemScale : cap), .01),
        );
      }

      Future<void> selectVariant(String label) async {
        await tester.tap(find.byTooltip('Show variants'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump(const Duration(milliseconds: 700));
      }

      expectTextSize('New features available', 16, 1.4);
      expectTextSize(
        'Check out our latest updates including dark mode support and improved accessibility features.',
        14,
        1.4,
      );

      await selectVariant('Success, Warning, Danger');
      expectTextSize('Scheduled maintenance', 16, 1);
      expectTextSize(
        'Our services will be unavailable on Sunday, March 15th from 2:00 AM to 6:00 AM UTC for scheduled maintenance.',
        14,
        1,
      );

      await selectVariant('With buttons');
      expectTextSize('Update available', 16, 1);
      final refresh = paragraph('Refresh');
      final refreshFont = (refresh.text as TextSpan).style!.fontSize!;
      expect(refresh.textScaler.scale(refreshFont), 28);
      expect(find.text('Profile updated successfully'), findsOneWidget);

      await selectVariant('With custom indicator');
      expectTextSize('Processing your request', 16, 2);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Slider keeps its large-text headings within the native limits',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final android = defaultTargetPlatform == TargetPlatform.android;
      await _openBooleanPreview(tester, Demo.slider, variant: 'Basic');

      void expectTextSize(String value, double fontSize, double lineHeight) {
        final finder = find.text(value).hitTestable();
        final text = tester.widget<Text>(finder);
        final scaler =
            text.textScaler ?? MediaQuery.textScalerOf(tester.element(finder));
        final actualSize = scaler.scale(text.style!.fontSize!);
        expect(
          actualSize,
          closeTo(android ? fontSize.ceilToDouble() : fontSize, .01),
        );
        expect(actualSize * text.style!.height!, closeTo(lineHeight, .01));
      }

      expectTextSize('Volume', 32, android ? 72 : 48);
      expectTextSize('30', 28, android ? 60 : 40);
      final track = tester.getRect(find.byType(HeroSlider));
      final thumb = tester.getCenter(find.bySemanticsLabel('Volume'));
      await tester.tapAt(
        Offset(track.left + 14 + (track.width - 28) * .8, thumb.dy),
      );
      await tester.pumpAndSettle();
      expectTextSize('80', 28, android ? 60 : 40);

      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Range').hitTestable());
      await tester.pumpAndSettle();
      expectTextSize('Discount', 16 * 1.4, android ? 72 : 24 * 1.4);
      expectTextSize('20% – 75%', 14 * 1.2, android ? 60 : 20 * 1.2);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Android variants page after a quick reversal at the first edge',
    (tester) async {
      await _openBooleanPreview(tester, Demo.slider, variant: 'Basic');
      final pager = find.byKey(const ValueKey('variant-pages'));
      final pages = tester.widget<PageView>(pager).controller!;
      final start = tester.getTopLeft(pager) + const Offset(230, 325);

      Future<void> reverse(Duration step, {Duration? hold}) async {
        const distance = 24.0;
        final gesture = await tester.startGesture(start);
        await tester.pump(step);
        await gesture.moveBy(const Offset(0, distance), timeStamp: step);
        expect(pages.offset, 0);
        await tester.pump(step);
        await gesture.moveTo(start, timeStamp: step * 2);
        expect(pages.offset, distance);
        final pause = hold ?? step;
        await tester.pump(pause);
        await gesture.up(timeStamp: step * 2 + pause);
        await tester.pumpAndSettle();
      }

      await reverse(const Duration(milliseconds: 120));
      expect(pages.page, 0);
      await reverse(const Duration(milliseconds: 35));
      expect(pages.page, 1);
      pages.jumpToPage(0);
      await tester.pumpAndSettle();
      await reverse(
        const Duration(milliseconds: 35),
        hold: const Duration(milliseconds: 600),
      );
      expect(pages.page, 1);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('Android variants discard the move that starts the drag', (
    tester,
  ) async {
    await _openBooleanPreview(tester, Demo.slider, variant: 'Basic');
    final pager = find.byKey(const ValueKey('variant-pages'));
    final pages = tester.widget<PageView>(pager).controller!;
    final start = tester.getTopLeft(pager) + const Offset(340, 705);
    final gesture = await tester.startGesture(start);

    for (final (delta, offset) in [(-6.0, 0.0), (-6.0, 0.0), (-24.0, 24.0)]) {
      await gesture.moveBy(Offset(0, delta));
      await tester.pump();
      expect(pages.offset, offset);
    }

    await gesture.cancel();
    await tester.pumpAndSettle();
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Android variants retain a fast finish from two recent moves', (
    tester,
  ) async {
    await _openBooleanPreview(tester, Demo.slider, variant: 'Basic');
    final pager = find.byKey(const ValueKey('variant-pages'));
    final pages = tester.widget<PageView>(pager).controller!;
    final start = tester.getTopLeft(pager) + const Offset(340, 705);
    final gesture = await tester.startGesture(start);
    var elapsed = Duration.zero;
    for (final (delay, distance) in [
      (25, 32.0),
      (25, 24.0),
      (85, 14.0),
      (16, 18.0),
    ]) {
      final step = Duration(milliseconds: delay);
      elapsed += step;
      await tester.pump(step);
      await gesture.moveBy(Offset(0, -distance), timeStamp: elapsed);
    }
    expect(pages.page, inExclusiveRange(0, .5));
    final release = const Duration(milliseconds: 5);
    await tester.pump(release);
    await gesture.up(timeStamp: elapsed + release);
    await tester.pumpAndSettle();

    expect(pages.page, 1);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Android variants use the native cubic return from rest', (
    tester,
  ) async {
    await _openBooleanPreview(tester, Demo.slider, variant: 'Basic');
    final pager = tester.widget<PageView>(
      find.byKey(const ValueKey('variant-pages')),
    );
    const density = 2.625;
    final metrics = FixedScrollMetrics(
      minScrollExtent: 0,
      maxScrollExtent: 2424 * 4 / density,
      pixels: 400 / density,
      viewportDimension: 2424 / density,
      axisDirection: AxisDirection.down,
      devicePixelRatio: density,
    );
    final snap = pager.physics!.createBallisticSimulation(metrics, 0)!;

    expect(snap.x(.019) * density, 400);
    for (final (elapsed, offset) in [(.12, 373), (.27, 262), (.42, 122)]) {
      expect(snap.x(elapsed) * density, closeTo(offset, 1));
    }
    expect(snap.x(.66), 0);
    expect(snap.isDone(.66), isTrue);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'ControlField validation keeps its anchor and scales the required marker separately',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openBooleanPreview(
        tester,
        Demo.controlField,
        variant: 'Validation & error states',
      );
      tester.view.physicalSize = const Size(402, 1080);
      await tester.pumpAndSettle();
      const title = 'I agree to the terms and conditions';
      final terms = find.byWidgetPredicate(
        (widget) => widget is HeroControlField && widget.label == title,
      );
      final sharing = find.text('Share usage data').hitTestable();
      final warning = find.text('Warning: This will share your usage patterns');
      final scrollable = find
          .ancestor(of: terms, matching: find.byType(Scrollable))
          .first;
      final position = tester.state<ScrollableState>(scrollable).position;
      final initialScrollOffset = position.pixels;
      final initialTop = tester.getTopLeft(terms).dy;
      await tester.tap(sharing);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      expect(tester.getTopLeft(terms).dy, closeTo(initialTop, .01));
      await tester.pumpAndSettle();
      expect(warning, findsOneWidget);
      expect(tester.getTopLeft(terms).dy, closeTo(initialTop, .01));
      await tester.ensureVisible(warning);
      await tester.pumpAndSettle();
      await tester.tap(warning.hitTestable());
      await tester.pumpAndSettle();
      expect(warning, findsNothing);
      position.jumpTo(initialScrollOffset);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(terms).dy, closeTo(initialTop, .01));

      final label = find.descendant(
        of: terms,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Text && widget.textSpan?.toPlainText() == '$title *',
        ),
      );
      final text = tester.widget<Text>(label);
      final labelSpan = text.textSpan! as TextSpan;
      final marker = labelSpan.children!.single as TextSpan;
      final scaler =
          text.textScaler ?? MediaQuery.textScalerOf(tester.element(label));
      final android = defaultTargetPlatform == TargetPlatform.android;
      expect(
        scaler.scale(text.style!.fontSize!),
        closeTo(android ? 20 : 19.2, .01),
      );
      expect(scaler.scale(marker.style!.fontSize!), closeTo(36, .01));
      if (!android) {
        final lineHeight = text.style!.fontSize! * text.style!.height!;
        final lines = tester.getSize(label).height / lineHeight;
        expect(lines, closeTo(lines.round(), .08));
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('custom checkbox moves its face on hold and resets on cancel', (
    tester,
  ) async {
    await _openBooleanPreview(tester, Demo.checkbox);
    final square = find.byWidgetPredicate(
      (widget) =>
          widget is HeroCheckbox &&
          widget.semanticLabel == 'Custom square checkbox',
    );
    final face = find.descendant(of: square, matching: find.byType(Positioned));
    double start() => tester.widget<Positioned>(face).left!;
    expect(start(), 3);
    final gesture = await tester.startGesture(tester.getCenter(square));
    await tester.pump(const Duration(milliseconds: 130));
    await tester.pump(const Duration(milliseconds: 50));
    expect(start(), closeTo(1.5, .01));
    await tester.pump(const Duration(milliseconds: 50));
    expect(start(), 0);
    expect(tester.widget<HeroCheckbox>(square).value, isTrue);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(start(), 3);
    expect(tester.widget<HeroCheckbox>(square).value, isTrue);
    await tester.tap(square);
    await tester.pumpAndSettle();
    expect(tester.widget<HeroCheckbox>(square).value, isFalse);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('the day and night checkbox clips its sliding background', (
    tester,
  ) async {
    await _openBooleanPreview(tester, Demo.checkbox);
    final round = find.bySemanticsLabel('Day or night');
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.ancestor(of: round, matching: find.byType(RepaintBoundary)).first,
    );
    final center = boundary.globalToLocal(tester.getCenter(round));

    Future<({int inside, int outside})> sample() async {
      final image = boundary.toImageSync();
      final bytes = (await tester.runAsync(
        () => image.toByteData(format: ImageByteFormat.rawRgba),
      ))!;
      int redAt(int dx) => bytes.getUint8(
        4 * (center.dy.floor() * image.width + center.dx.floor() + dx),
      );
      final colors = (inside: redAt(17), outside: redAt(27));
      image.dispose();
      return colors;
    }

    final resting = await sample();
    await tester.tap(round);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 135));
    final delayed = await sample();
    expect(
      delayed.inside,
      inExclusiveRange(resting.inside - 35, resting.inside),
    );
    expect(delayed.outside, closeTo(resting.outside, 8));
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 71));
    final switching = await sample();
    expect(switching.inside, lessThan(resting.inside - 35));
    expect(switching.outside, closeTo(resting.outside, 8));
    await tester.pumpAndSettle();
    expect((await sample()).inside, lessThan(switching.inside));
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('custom Switch sun and moon each restart their entrance', (
    tester,
  ) async {
    await _openBooleanPreview(tester, Demo.toggleSwitch);
    final toggle = find.byWidgetPredicate(
      (widget) =>
          widget is HeroSwitch && widget.semanticLabel == 'Day or night',
    );
    final glyph = find.descendant(of: toggle, matching: find.byType(Icon));
    final sun = tester.widget<Icon>(glyph).icon;
    final restingWidth = tester.getRect(glyph).width;
    final zoom = find
        .ancestor(of: glyph, matching: find.byType(Transform))
        .first;
    double scale() => tester.widget<Transform>(zoom).transform.storage[0];

    await tester.tap(toggle);
    await tester.pump();
    expect(tester.widget<Icon>(glyph).icon, isNot(sun));
    expect(tester.getRect(glyph).width, closeTo(0, .01));
    await tester.pump(const Duration(milliseconds: 80));
    expect(scale(), closeTo(.24952994, .00001));
    await tester.pump(const Duration(milliseconds: 900));
    expect(scale(), closeTo(.57190767, .00001));

    await tester.tap(toggle);
    await tester.pump();
    expect(tester.widget<Icon>(glyph).icon, sun);
    expect(tester.getRect(glyph).width, closeTo(0, .01));
    await tester.pump(const Duration(milliseconds: 80));
    expect(scale(), closeTo(.24952994, .00001));
    await tester.pumpAndSettle();
    expect(tester.getRect(glyph).width, closeTo(restingWidth, .01));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  for (final arabic in [false, true]) {
    testWidgets(
      'custom Switch labels enter from the thumb in ${arabic ? 'RTL' : 'LTR'}',
      (tester) async {
        await _openBooleanPreview(tester, Demo.toggleSwitch, arabic: arabic);
        final toggle = find.byWidgetPredicate(
          (widget) =>
              widget is HeroSwitch &&
              widget.semanticLabel == 'Switch with on and off labels',
        );
        final on = find.text(arabic ? 'تشغيل' : 'ON');
        final off = find.text(arabic ? 'إيقاف' : 'OFF');
        final onRest = tester.getCenter(on).dx;

        await tester.tap(toggle);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 22));
        expect(on, findsNothing);
        final offEntering = tester.getCenter(off).dx;
        await tester.pump(const Duration(milliseconds: 150));
        final fade = find
            .ancestor(of: off, matching: find.byType(Opacity))
            .first;
        expect(
          tester.widget<Opacity>(fade).opacity,
          closeTo(.89646812, .00001),
        );
        await tester.pumpAndSettle();
        final offRest = tester.getCenter(off).dx;
        expect(
          offEntering,
          arabic ? greaterThan(offRest + 10) : lessThan(offRest - 10),
        );

        await tester.tap(toggle);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 22));
        expect(off, findsNothing);
        final onEntering = tester.getCenter(on).dx;
        expect(
          onEntering,
          arabic ? lessThan(onRest - 10) : greaterThan(onRest + 10),
        );
        await tester.pumpAndSettle();
        expect(tester.getCenter(on).dx, closeTo(onRest, .01));
      },
      variant: const TargetPlatformVariant({TargetPlatform.android}),
    );
  }

  testWidgets('Native preview navigates and selects a Button variant', (
    tester,
  ) async {
    _usePhoneViewport(tester);

    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    expect(find.text('Accordion'), findsOneWidget);
    expect(
      tester.getCenter(find.text('Accordion')).dy,
      lessThan(tester.getCenter(find.text('Button')).dy),
    );

    await tester.tap(find.byKey(const ValueKey('catalog-button')));
    await tester.pumpAndSettle();
    expect(find.text('Small Button').hitTestable(), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('variant-pages')),
      const Offset(0, -660),
    );
    await tester.pumpAndSettle();
    expect(find.text('Danger Soft').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Icon only').hitTestable());
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Attach file').hitTestable(), findsWidgets);

    await tester.tap(find.byTooltip('Dark appearance'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Light appearance'), findsOneWidget);
    expect(find.bySemanticsLabel('Attach file').hitTestable(), findsWidgets);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('catalog-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'the variant picker trigger fades in and reverses smoothly on dismissal',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final trigger = find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == 'Show variants',
        skipOffstage: false,
      );
      double opacity() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: trigger,
                  matching: find.byType(Opacity, skipOffstage: false),
                )
                .first,
          )
          .opacity;

      await tester.tap(find.byKey(const ValueKey('catalog-button')));
      await tester.pump();
      expect(trigger, findsOneWidget);
      expect(opacity(), 0);
      await tester.pump(const Duration(milliseconds: 50));
      expect(opacity(), closeTo(const Cubic(0, 0, .58, 1).transform(.25), .01));
      await tester.pump(const Duration(milliseconds: 150));
      expect(opacity(), 1);
      await tester.pumpAndSettle();

      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final duringEntrance = opacity();
      expect(duringEntrance, inExclusiveRange(0, 1));

      await tester.tap(find.byTooltip('Close variants'));
      await tester.pump();
      expect(opacity(), closeTo(duringEntrance, .01));
      await tester.pump(const Duration(milliseconds: 50));
      expect(opacity(), inExclusiveRange(duringEntrance, 1));
      await tester.pumpAndSettle();
      expect(opacity(), 1);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Variant picker settles its entrance and dismisses from above the list',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('catalog-button')));
      await tester.pumpAndSettle();

      final pager = tester.widget<PageView>(
        find.byKey(const ValueKey('variant-pages')),
      );
      final fling = pager.physics!.createBallisticSimulation(
        FixedScrollMetrics(
          minScrollExtent: 0,
          maxScrollExtent: 874 * 8,
          pixels: 480,
          viewportDimension: 874,
          axisDirection: AxisDirection.down,
          devicePixelRatio: 2.625,
        ),
        890,
      )!;
      expect(fling.x(.03), inExclusiveRange(480, 874));
      expect(fling.x(.22), 874);

      await tester.tap(find.byTooltip('Show variants'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 55));
      final option = find.text('Disabled state').hitTestable();
      final entering = tester.getTopLeft(option).dy;
      await tester.pumpAndSettle();
      expect(entering, greaterThan(tester.getTopLeft(option).dy + 25));
      expect(find.byTooltip('Close variants'), findsOneWidget);

      await tester.tapAt(const Offset(180, 135));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close variants'), findsNothing);
      expect(find.text('Small Button').hitTestable(), findsOneWidget);

      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close variants'));
      await tester.pumpAndSettle();
      expect(find.text('Small Button').hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('Android variant picker retains momentum after a held drag', (
    tester,
  ) async {
    await _openBooleanPreview(
      tester,
      Demo.bottomSheet,
      variant: 'Basic bottom sheet',
    );
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    final panel = find.byKey(const ValueKey('variant-picker-panel'));
    final scrollable = find.descendant(
      of: panel,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    final gesture = await tester.startGesture(const Offset(220, 565));
    const step = Duration(milliseconds: 26);
    for (var index = 1; index <= 16; index++) {
      await tester.pump(step);
      await gesture.moveBy(const Offset(0, -4), timeStamp: step * index);
    }
    final dragged = position.pixels;
    expect(dragged, greaterThan(0));
    const hold = Duration(milliseconds: 780);
    await tester.pump(hold);
    expect(position.pixels, dragged);
    await gesture.up(timeStamp: step * 16 + hold);
    await tester.pumpAndSettle();
    expect(position.pixels - dragged, inExclusiveRange(3.0, 15.0));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'iOS variant picker keeps a held flick and returns from its edge',
    (tester) async {
      await _openBooleanPreview(
        tester,
        Demo.bottomSheet,
        variant: 'Basic bottom sheet',
      );
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      final position = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byKey(const ValueKey('variant-picker-panel')),
              matching: find.byType(Scrollable),
            ),
          )
          .position;

      Future<double> dragAndHold(List<(double, Duration)> samples) async {
        final gesture = await tester.startGesture(const Offset(220, 565));
        var time = Duration.zero;
        for (final (delta, step) in samples) {
          time += step;
          await tester.pump(step);
          await gesture.moveBy(Offset(0, delta), timeStamp: time);
        }
        const hold = Duration(milliseconds: 800);
        await tester.pump(hold);
        final held = position.pixels;
        await gesture.up(timeStamp: time + hold);
        await tester.pumpAndSettle();
        return held;
      }

      const frame = Duration(microseconds: 16667);
      final held = await dragAndHold([
        ...List.filled(10, (-9.0, frame * 2)),
        (-7.667, frame),
        (-1.333, frame),
        (-7.667, frame),
        (-1.333, frame * 2),
      ]);
      expect(held, closeTo(98, .05));
      expect(position.pixels - held, inExclusiveRange(95.0, 116.0));

      position.jumpTo(0);
      await tester.pumpAndSettle();
      final slow = await dragAndHold(
        List.filled(12, (-5.0, const Duration(milliseconds: 35))),
      );
      expect(slow, closeTo(50, .05));
      expect(position.pixels, closeTo(slow, .05));

      position.jumpTo(0);
      await tester.pumpAndSettle();
      final pulled = await dragAndHold(
        List.filled(12, (7.5, const Duration(milliseconds: 30))),
      );
      expect(pulled, closeTo(-41.9, .2));
      expect(position.pixels, closeTo(0, .1));
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'Android variant picker finishes an interrupted entrance with a full fade',
    (tester) async {
      await _openBooleanPreview(tester, Demo.slider, variant: 'Basic');
      final panel = find.byKey(const ValueKey('variant-picker-panel'));
      final backdrop = find.byKey(const ValueKey('variant-picker-backdrop'));
      final close = find.byTooltip('Close variants');
      final options = find.descendant(
        of: panel,
        matching: find.byType(ListView),
      );
      final translation = find
          .ancestor(of: options, matching: find.byType(Transform))
          .first;
      double slideOffset() =>
          tester.widget<Transform>(translation).transform.storage[13];
      final buttonScale = find.descendant(
        of: close,
        matching: find.byWidgetPredicate(
          (widget) => widget is Transform && widget.child is DecoratedBox,
        ),
      );

      await tester.tap(find.byTooltip('Show variants'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final openingOpacity = tester.widget<Opacity>(panel).opacity;
      expect(openingOpacity, inExclusiveRange(.35, .45));
      expect(tester.widget<Opacity>(backdrop).opacity, closeTo(.125, .001));
      final openingScale = tester.widget<Transform>(buttonScale).transform[0];
      expect(slideOffset(), closeTo(78.09794, .001));

      await tester.tapAt(const Offset(140, 170));
      await tester.pump();
      expect(slideOffset(), closeTo(78.09794, .001));
      await tester.pump(const Duration(milliseconds: 75));
      expect(
        tester.widget<Opacity>(panel).opacity,
        closeTo(openingOpacity / 4, .001),
      );
      expect(tester.widget<Transform>(buttonScale).transform[0], openingScale);
      // The exit fade advances 75 ms while its list spring advances 64 ms.
      expect(slideOffset(), closeTo(31.27146, .001));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      expect(find.text('30'), findsOneWidget);

      await tester.tap(find.byTooltip('Show variants'));
      await tester.pump();
      await tester.pump();
      expect(slideOffset(), 100);
      await tester.pump(const Duration(milliseconds: 150));
      expect(slideOffset(), closeTo(67.73905, .001));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  for (final copy in const [
    (
      language: 'العربية',
      catalog: 'المكوّنات',
      button: 'زر صغير',
      checkbox: 'الاشتراك في النشرة الإخبارية',
      placeholder: 'اختر واحدًا',
      options: 'اختر ولاية',
      email: 'أدخل بريدك الإلكتروني',
      fieldVariant: 'TextField أساسي',
    ),
    (
      language: 'עברית',
      catalog: 'קומפוננטות',
      button: 'כפתור קטן',
      checkbox: 'הרשמה לניוזלטר',
      placeholder: 'בחרו אחת',
      options: 'בחרו מדינה',
      email: 'הזינו את האימייל שלכם',
      fieldVariant: 'TextField בסיסי',
    ),
  ]) {
    testWidgets(
      'the preview localizes its controls in ${copy.language}',
      (tester) async {
        _usePhoneViewport(tester);
        await tester.pumpWidget(const GalleryApp(useNativePreview: true));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Open settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(copy.language));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.text(copy.catalog));
        await tester.pumpAndSettle();

        Future<void> open(Demo demo) async {
          final row = find.byKey(ValueKey('catalog-${demo.name}'));
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          await tester.tap(row);
          await tester.pumpAndSettle();
          expect(find.text(demo.title), findsOneWidget);
        }

        Future<void> back() async {
          await tester.tap(find.byTooltip('Back'));
          await tester.pumpAndSettle();
        }

        await open(Demo.button);
        final small = find.text(copy.button).hitTestable();
        expect(small, findsOneWidget);
        expect(Directionality.of(tester.element(small)), TextDirection.rtl);
        expect(tester.getCenter(find.byTooltip('Back')).dx, lessThan(201));
        await back();

        await open(Demo.checkbox);
        final caption = find.text(copy.checkbox).hitTestable();
        expect(caption, findsOneWidget);
        final indicator = find.byType(HeroCheckboxIndicator).first;
        expect(
          tester.getCenter(indicator).dx,
          greaterThan(tester.getCenter(caption).dx),
        );
        await back();

        await open(Demo.select);
        await tester.tap(find.text(copy.placeholder).hitTestable());
        await tester.pumpAndSettle();
        final options = find.text(copy.options).hitTestable();
        expect(options, findsOneWidget);
        expect(Directionality.of(tester.element(options)), TextDirection.rtl);
        await tester.tap(find.text('California').hitTestable());
        await tester.pumpAndSettle();
        expect(options, findsNothing);
        expect(find.text('California').hitTestable(), findsOneWidget);
        await back();

        await open(Demo.textField);
        final field = find.byType(HeroTextField).hitTestable();
        expect(tester.widget<HeroTextField>(field).placeholder, copy.email);
        expect(Directionality.of(tester.element(field)), TextDirection.rtl);
        final variant = tester.widget<Text>(find.text(copy.fieldVariant));
        expect(variant.textDirection, TextDirection.ltr);
        expect(variant.textAlign, TextAlign.right);
        expect(tester.takeException(), isNull);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }

  testWidgets(
    'the language sheet mirrors the preview and restores English',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open settings'));
      await tester.pumpAndSettle();
      final titleStyle = tester.widget<Text>(find.text('Settings')).style!;
      expect(titleStyle.fontSize! * titleStyle.height!, closeTo(28, .01));
      final introduction = find.text(
        'Preview the component library in a different layout direction and language.',
      );
      final introductionStyle = tester.widget<Text>(introduction).style!;
      expect(introductionStyle.fontSize, 16);
      expect(
        introductionStyle.fontSize! * introductionStyle.height!,
        closeTo(24, .01),
      );

      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      final localizedSettings = find.text('الإعدادات');
      expect(localizedSettings, findsOneWidget);
      expect(find.text('تخطيط من اليمين إلى اليسار'), findsNWidgets(2));
      expect(
        Directionality.of(tester.element(localizedSettings)),
        TextDirection.rtl,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(localizedSettings, findsNothing);
      await tester.tap(find.byTooltip('فتح الإعدادات'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<HeroRadioGroup<String>>(find.byType(HeroRadioGroup<String>))
            .value,
        'ar',
      );
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.text('Settings'))),
        TextDirection.ltr,
      );
      expect(tester.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'the phone catalog renders every usage variant',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final rows = tester.widgetList<HeroPressableFeedback>(
        find.byWidgetPredicate((widget) {
          final key = widget.key;
          return widget is HeroPressableFeedback &&
              key is ValueKey<String> &&
              key.value.startsWith('catalog-');
        }),
      );
      expect(
        rows.map((row) => row.key),
        orderedEquals([
          for (final demo in nativeCatalogVariants.keys)
            ValueKey('catalog-${demo.name}'),
        ]),
      );
      for (final MapEntry(key: demo, value: labels)
          in nativeCatalogVariants.entries) {
        final expectedLabels = defaultTargetPlatform == TargetPlatform.iOS
            ? labels
            : labels.where((label) {
                return nativeIosOnlyVariants[demo]?.contains(label) != true;
              }).toList();
        final row = find.byKey(ValueKey('catalog-${demo.name}'));
        await tester.ensureVisible(row);
        await tester.pump();
        await tester.tap(row);
        // Some component previews continuously animate.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 550));
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(demo.title),
          ),
          findsOneWidget,
          reason: demo.title,
        );
        expect(tester.takeException(), isNull, reason: demo.title);
        final pages = tester.widget<PageView>(
          find.byKey(const ValueKey('variant-pages')),
        );
        expect(
          pages.childrenDelegate.estimatedChildCount,
          expectedLabels.length,
          reason: demo.title,
        );
        for (final (index, label) in expectedLabels.indexed) {
          pages.controller!.jumpToPage(index);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.descendant(
              of: find.byKey(const ValueKey('variant-indicator')),
              matching: find.text(label),
            ),
            findsOneWidget,
            reason: '${demo.title} page ${index + 1}',
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '${demo.title} page ${index + 1}',
          );
        }
        await tester.tap(find.byTooltip('Back'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 550));
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('the wide Android catalog and examples use the available width', (
    tester,
  ) async {
    const width = 800.0;
    tester.view.physicalSize = const Size(width, 1020);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();

    final alertRow = find.byKey(const ValueKey('catalog-alert'));
    expect(tester.getSize(alertRow).width, width - 32);

    for (final (demo, variant, sampleType, expectedWidth) in [
      (Demo.alert, null, HeroAlert, width - 40),
      (Demo.button, null, HeroButton, width - 64),
      (Demo.tabs, null, HeroTabs<int>, width - 40),
      (Demo.card, 'Card with image', HeroCard, (width - 56) / 2),
      (Demo.accordion, 'With depth effect', HeroControlField, width - 48),
    ]) {
      final row = find.byKey(ValueKey('catalog-${demo.name}'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      if (variant != null) {
        await tester.tap(find.byTooltip('Show variants'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(variant).hitTestable());
        await tester.pumpAndSettle();
      }
      final sample = find
          .descendant(
            of: find.byKey(const ValueKey('variant-pages')),
            matching: find.byType(sampleType),
          )
          .hitTestable()
          .first;
      expect(tester.getSize(sample).width, expectedWidth, reason: demo.title);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'switch variants preserve edits until the component closes',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();

      final entry = find.byKey(const ValueKey('catalog-toggleSwitch'));
      Future<void> openSwitch() async {
        await tester.ensureVisible(entry);
        await tester.pump();
        await tester.tap(entry.hitTestable());
        await tester.pumpAndSettle();
      }

      Future<void> chooseVariant(String label) async {
        await tester.tap(find.byTooltip('Show variants'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).hitTestable());
        await tester.pumpAndSettle();
      }

      bool valueOf(String label) => tester
          .widget<HeroControlField>(
            find.widgetWithText(HeroControlField, label).hitTestable(),
          )
          .value;

      await openSwitch();
      expect(valueOf('Auto-update'), isTrue);
      await tester.tap(find.text('Auto-update').hitTestable());
      await tester.pumpAndSettle();
      expect(valueOf('Auto-update'), isFalse);

      await chooseVariant('States');
      expect(valueOf('Email notifications'), isTrue);
      await tester.tap(find.text('Email notifications').hitTestable());
      await tester.pumpAndSettle();
      expect(valueOf('Email notifications'), isFalse);

      await chooseVariant('Default');
      expect(valueOf('Auto-update'), isFalse);
      await chooseVariant('States');
      expect(valueOf('Email notifications'), isFalse);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await openSwitch();
      expect(valueOf('Auto-update'), isTrue);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Input states caps its labels and captions at the native size', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 1.7;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('catalog-input'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    final pages = tester.widget<PageView>(
      find.byKey(const ValueKey('variant-pages')),
    );
    pages.controller!.jumpToPage(3);
    await tester.pumpAndSettle();

    final label = tester.widget<Text>(find.text('Default State'));
    final description = tester.widget<Text>(find.text('Normal input state'));
    final error = tester.widget<Text>(
      find.text('Please enter a valid email address'),
    );
    expect(label.style!.fontSize, (16 * 1.4).ceil());
    expect(description.style!.fontSize, (14 * 1.4).ceil());
    expect(error.style!.fontSize, (14 * 1.4).ceil());
    final editor = find.byType(EditableText).hitTestable().first;
    final textScaler = MediaQuery.textScalerOf(tester.element(editor));
    expect(textScaler.scale(14), (14 * 1.7).ceil());
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('returning to an input variant restores its unfocused draft', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('catalog-input'));
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry.hitTestable());
    await tester.pumpAndSettle();

    const draft = 'draft@example.test';
    final editor = find.byType(EditableText).hitTestable();
    await tester.enterText(editor, draft);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(320, 218));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isFalse);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();

    for (final label in ['States', 'Basic Input']) {
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).hitTestable());
      await tester.pumpAndSettle();
    }
    final restored = tester.widget<EditableText>(editor);
    expect(restored.controller.text, draft);
    expect(restored.focusNode.hasFocus, isFalse);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Showcases close includes its outer touch area', (tester) async {
    await _openShowcaseGallery(tester);
    final close = find.bySemanticsLabel('Close showcases');
    final bounds = tester.getRect(close);
    expect(bounds.size, const Size.square(64));
    expect(bounds.right, 402);

    await tester.tapAt(bounds.bottomRight + const Offset(-4, 12));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('showcase-pages')), findsOneWidget);
    expect(close, findsOneWidget);

    await tester.tapAt(bounds.topRight + const Offset(-4, 4));
    await tester.pumpAndSettle();
    expect(close, findsNothing);
    expect(find.text('Showcases').hitTestable(), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS Showcases uses the interactive glass close view', (
    tester,
  ) async {
    const presentation = MethodChannel(
      'dev.heroui.example/presentation_accessibility',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      presentation,
      (call) async => call.method == 'liquidGlassNavigation',
    );
    addTearDown(() => messenger.setMockMethodCallHandler(presentation, null));

    await _openShowcaseGallery(tester);
    final close = find.bySemanticsLabel('Close showcases');
    final glass = tester.widget<UiKitView>(
      find.descendant(of: close, matching: find.byType(UiKitView)),
    );
    expect(glass.viewType, 'dev.heroui.example/showcase_glass_close');
    expect(tester.getSize(close), const Size.square(40));
    expect(tester.getTopRight(close).dx, 386);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'Showcases exposes its component chip as one accessible action',
    (tester) async {
      await _openShowcaseGallery(tester);

      final chip = find.bySemanticsLabel('Select').hitTestable();
      expect(chip, findsOneWidget);
      final node = tester.getSemantics(chip);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey(Demo.select)), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Raycast Model Select').hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'Showcases blends decoded covers when the system theme changes',
    (tester) async {
      _usePhoneViewport(tester);
      final dispatcher = tester.platformDispatcher;
      dispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(dispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      final entry = find.text('Showcases');
      final context = tester.element(entry);
      await tester.runAsync(() async {
        await precacheImage(
          const AssetImage('assets/native/super-app-paywall-light.png'),
          context,
        );
        await precacheImage(
          const AssetImage('assets/native/super-app-paywall-dark.png'),
          context,
        );
      });
      await tester.tap(entry);
      await tester.pumpAndSettle();

      final cover = find.descendant(
        of: find.bySemanticsLabel('Open Super App Paywall'),
        matching: find.byType(RawImage),
      );
      List<RawImage> frames() => tester.widgetList<RawImage>(cover).toList();
      expect(frames().single.debugImageLabel, contains('paywall-light.png'));

      dispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 75));
      final inFlight = frames();
      expect(inFlight, hasLength(2));
      expect(inFlight.first.debugImageLabel, contains('paywall-light.png'));
      expect(inFlight.last.debugImageLabel, contains('paywall-dark.png'));
      final android = defaultTargetPlatform == TargetPlatform.android;
      final forward = android
          ? (1 - math.cos(math.pi * 75 / 200)) / 2
          : Curves.easeInOut.transform(75 / 200);
      expect(
        inFlight.first.opacity?.value ?? 1,
        closeTo(android ? 1 - forward : 1, .01),
      );
      expect(inFlight.last.opacity!.value, closeTo(forward, .01));

      dispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pump();
      expect(frames().last.debugImageLabel, contains('paywall-light.png'));
      expect(frames().last.opacity!.value, closeTo(1 - forward, .01));
      await tester.pumpAndSettle();
      expect(frames().single.debugImageLabel, contains('paywall-light.png'));
      expect(frames().single.opacity!.value, 1);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('iOS Showcases uses the native bottom slide in both directions', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    final gallery = find.byKey(const ValueKey('showcase-pages'));
    final close = find.bySemanticsLabel('Close showcases');

    await tester.tap(find.text('Showcases'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    final opened = 1 - Curves.easeInOut.transform(.25);
    expect(tester.getTopLeft(gallery).dy, closeTo(874 * opened, 1));
    await tester.pumpAndSettle();

    await tester.tap(close);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    final closed = 1 - Curves.easeInOut.transform(.75);
    expect(tester.getTopLeft(gallery).dy, closeTo(874 * closed, 1));
    await tester.pumpAndSettle();
    expect(gallery, findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  for (final liquidGlass in [true, false]) {
    testWidgets(
      'iOS showcase gallery follows a ${liquidGlass ? 'left edge' : 'full-screen'} back swipe',
      (tester) async {
        const presentation = MethodChannel(
          'dev.heroui.example/presentation_accessibility',
        );
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          presentation,
          (call) async => call.method == 'liquidGlassNavigation' && liquidGlass,
        );
        addTearDown(
          () => messenger.setMockMethodCallHandler(presentation, null),
        );

        await _openShowcaseGallery(tester);
        final pages = find.byKey(const ValueKey('showcase-pages'));
        final home = find.text(
          'View components in action',
          skipOffstage: false,
        );
        final appearance = find.byTooltip(
          'Dark appearance',
          skipOffstage: false,
        );
        final card = find.text('Raycast Model Select').hitTestable();
        final homeOrigin = tester.getTopLeft(home);
        final appearanceOrigin = tester.getCenter(appearance);
        final galleryOrigin = tester.getTopLeft(pages);
        expect(card, findsOneWidget);

        if (liquidGlass) {
          await tester.dragFrom(const Offset(140, 395), const Offset(240, 0));
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(pages), galleryOrigin);
        }

        final start = Offset(liquidGlass ? 3 : 140, 395);
        final drag = await tester.startGesture(start);
        await drag.moveBy(const Offset(25, 0));
        await tester.pump();
        final afterSlop = tester.getTopLeft(pages);
        expect(
          afterSlop.dx,
          closeTo(galleryOrigin.dx + (liquidGlass ? 9 : 25), 1),
        );
        await drag.moveBy(const Offset(100, 0));
        await tester.pump();
        final dragged = tester.getTopLeft(pages);
        expect(dragged.dx, closeTo(afterSlop.dx + 100, 1));
        expect(dragged.dy, galleryOrigin.dy);
        final remainingWidth =
            tester.getSize(pages).width - (dragged.dx - galleryOrigin.dx);
        expect(
          tester.getTopLeft(home).dx,
          closeTo(homeOrigin.dx - .3 * remainingWidth, 1),
        );
        expect(
          tester.getCenter(appearance),
          offsetMoreOrLessEquals(appearanceOrigin - Offset(remainingWidth, 0)),
        );

        await tester.pump(const Duration(milliseconds: 250));
        await drag.up();
        await tester.pumpAndSettle();
        expect(card, findsOneWidget);
        expect(tester.getTopLeft(pages), galleryOrigin);
        expect(tester.getCenter(appearance), appearanceOrigin);

        await tester.timedDragFrom(
          start,
          const Offset(245, 0),
          const Duration(milliseconds: 430),
        );
        await tester.pumpAndSettle();
        expect(pages, findsNothing);
        expect(home.hitTestable(), findsOneWidget);
        expect(tester.getTopLeft(home), homeOrigin);
        expect(appearance.hitTestable(), findsOneWidget);
        expect(tester.getCenter(appearance), appearanceOrigin);
      },
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );
  }

  testWidgets('showcase detail and gallery crossfade on Android', (
    tester,
  ) async {
    await _openShowcaseGallery(tester);
    final gallery = find.byKey(const ValueKey('showcase-pages'));
    final title = find.text('Raycast Model Select').hitTestable();
    final detail = find.byKey(const ValueKey('showcase-Raycast Model Select'));

    double opacityOf(Finder page) => tester
        .widget<FadeTransition>(
          find.ancestor(of: page, matching: find.byType(FadeTransition)).first,
        )
        .opacity
        .value;

    await tester.tap(title);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(opacityOf(gallery), closeTo(.5, .01));
    expect(opacityOf(detail), closeTo(.5, .01));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(opacityOf(gallery), closeTo(.5, .01));
    expect(opacityOf(detail), closeTo(.5, .01));
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Liquid Glass showcase detail responds to an iOS edge swipe', (
    tester,
  ) async {
    const presentation = MethodChannel(
      'dev.heroui.example/presentation_accessibility',
    );
    const backSwipe = MethodChannel('dev.heroui.example/back_swipe');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      presentation,
      (call) async => call.method == 'liquidGlassNavigation',
    );
    var nativePop = false;
    var nativeDecisions = 0;
    messenger.setMockMethodCallHandler(backSwipe, (call) async {
      expect(call.method, 'decision');
      nativeDecisions++;
      return nativePop;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(presentation, null);
      messenger.setMockMethodCallHandler(backSwipe, null);
    });

    await _openShowcaseGallery(tester);
    final gallery = find.byKey(const ValueKey('showcase-pages'));
    final detail = find.byKey(const ValueKey('showcase-Raycast Model Select'));
    final galleryOrigin = tester.getTopLeft(gallery);
    await tester.tap(find.text('Raycast Model Select').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.getTopLeft(gallery), galleryOrigin);
    await tester.pumpAndSettle();

    final origin = tester.getTopLeft(detail);
    await tester.dragFrom(const Offset(140, 395), const Offset(240, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(detail), origin);
    expect(nativeDecisions, 0);

    final drag = await tester.startGesture(const Offset(3, 395));
    await drag.moveBy(const Offset(25, 0));
    await drag.moveBy(const Offset(110, 0));
    await tester.pump();
    expect(tester.getTopLeft(detail).dx, closeTo(origin.dx + 121, 1));
    expect(tester.getTopLeft(gallery).dx, closeTo(galleryOrigin.dx - 84.3, 1));

    await tester.pump(const Duration(milliseconds: 250));
    await drag.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(detail), origin);
    expect(nativeDecisions, 1);
    await tester.tap(find.bySemanticsLabel('Back').hitTestable().first);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(gallery), galleryOrigin);

    await tester.tap(find.text('Raycast Model Select').hitTestable());
    await tester.pumpAndSettle();
    nativePop = true;
    await tester.dragFrom(const Offset(3, 395), const Offset(42, 0));
    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(tester.getTopLeft(gallery), galleryOrigin);
    expect(nativeDecisions, 2);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('iOS Cooking keeps its tip in place through an edge swipe', (
    tester,
  ) async {
    const presentation = MethodChannel(
      'dev.heroui.example/presentation_accessibility',
    );
    const backSwipe = MethodChannel('dev.heroui.example/back_swipe');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      presentation,
      (call) async => call.method == 'liquidGlassNavigation',
    );
    var nativePop = false;
    messenger.setMockMethodCallHandler(backSwipe, (_) async => nativePop);
    addTearDown(() {
      messenger.setMockMethodCallHandler(presentation, null);
      messenger.setMockMethodCallHandler(backSwipe, null);
    });

    await _openShowcaseGallery(tester);
    await tester.drag(
      find.byKey(const ValueKey('showcase-pages')),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    final card = find.text('Cooking Onboarding').hitTestable();
    await tester.tap(card);
    await tester.pumpAndSettle();
    final detail = find.byKey(const ValueKey('showcase-Cooking Onboarding'));
    expect(
      ModalRoute.of(tester.element(detail))!.transitionDuration,
      Duration.zero,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    final tip = find.text('Share your recipes with friends and family');
    final tipOrigin = tester.getTopLeft(tip);

    final partial = await tester.startGesture(const Offset(3, 395));
    await partial.moveBy(const Offset(123, 0));
    await tester.pump();
    expect(tester.getTopLeft(detail).dx, greaterThan(100));
    expect(tester.getTopLeft(tip), tipOrigin);
    await partial.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(detail).dx, 0);
    expect(tester.getTopLeft(tip), tipOrigin);

    nativePop = true;
    final drag = await tester.startGesture(const Offset(3, 395));
    await drag.moveBy(const Offset(280, 0));
    await tester.pump();
    final held = tester.getTopLeft(detail).dx;
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(detail).dx, inExclusiveRange(held, 402));
    await tester.pump(const Duration(milliseconds: 170));
    await tester.pump();
    expect(detail, findsNothing);
    expect(card, findsOneWidget);
    expect(tester.getTopLeft(tip), tipOrigin);
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getTopLeft(tip), tipOrigin);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getTopLeft(tip).dy, lessThan(tipOrigin.dy));
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pumpAndSettle();
    expect(tip, findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('iOS showcase detail tracks a full-screen swipe without glass', (
    tester,
  ) async {
    await _openShowcaseGallery(tester);
    final gallery = find.byKey(const ValueKey('showcase-pages'));
    final detail = find.byKey(const ValueKey('showcase-Raycast Model Select'));
    final card = find.text('Raycast Model Select').hitTestable();
    final galleryOrigin = tester.getTopLeft(gallery);
    await tester.tap(card);
    await tester.pumpAndSettle();

    final origin = tester.getTopLeft(detail);
    final drag = await tester.startGesture(const Offset(140, 395));
    await drag.moveBy(const Offset(30, 0));
    await drag.moveBy(const Offset(90, 0));
    await tester.pump();
    expect(tester.getTopLeft(detail).dx, closeTo(origin.dx + 120, 1));
    expect(tester.getTopLeft(gallery).dx, closeTo(galleryOrigin.dx - 84.6, 1));
    await drag.moveBy(const Offset(110, 0));
    await drag.cancel();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(detail), origin);

    await tester.timedDragFrom(
      const Offset(140, 395),
      const Offset(70, 0),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(detail), origin);

    await tester.timedDragFrom(
      const Offset(140, 395),
      const Offset(160, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(card, findsOneWidget);
    expect(tester.getTopLeft(gallery), galleryOrigin);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Android Back dismisses the Cooking tip before its page', (
    tester,
  ) async {
    await _openShowcaseGallery(tester);
    await tester.drag(
      find.byKey(const ValueKey('showcase-pages')),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cooking Onboarding').hitTestable());
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 220));
    final tip = find.text('Share your recipes with friends and family');
    final detail = find.byKey(const ValueKey('showcase-Cooking Onboarding'));
    expect(tip, findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tip, findsNothing);
    expect(detail, findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(detail, findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS Cooking waits for the guide scrim before advancing', (
    tester,
  ) async {
    await _openCookingShowcase(tester);
    final guide = find.bySemanticsLabel('Continue cooking guide').hitTestable();
    final share = find.text('Share your recipes with friends and family');
    final save = find.text('Save your favorite recipes to your collection');
    const background = Offset(350, 355);

    await _pumpDisplayFrames(tester, const Duration(milliseconds: 550));
    await tester.tapAt(background);
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 570));
    expect(share, findsOneWidget);
    expect(save, findsNothing);
    expect(guide, findsOneWidget);

    await tester.tapAt(background);
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 730));
    expect(share, findsNothing);
    expect(save, findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Cooking tips keep their last entrance frame when advanced', (
    tester,
  ) async {
    await _openCookingShowcase(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final share = find.text('Share your recipes with friends and family');
    final save = find.text('Save your favorite recipes to your collection');
    double opacity() => tester
        .widget<Opacity>(
          find.ancestor(of: share, matching: find.byType(Opacity)).first,
        )
        .opacity;
    final lastOpacity = opacity();
    final lastPosition = tester.getTopLeft(share);
    expect(lastOpacity, inExclusiveRange(0, 1));

    await tester.tapAt(const Offset(350, 330));
    await tester.pump();
    expect(opacity(), closeTo(lastOpacity, .001));
    expect(tester.getTopLeft(share), lastPosition);
    await tester.pump(const Duration(milliseconds: 80));
    expect(
      opacity(),
      closeTo(lastOpacity * (1 - Curves.easeOut.transform(80 / 150)), .01),
    );
    expect(tester.getTopLeft(share).dy, lessThan(lastPosition.dy));
    expect(save, findsNothing);

    await tester.pump(const Duration(milliseconds: 75));
    await tester.pump();
    expect(share, findsNothing);
    expect(save, findsNothing);
    await tester.pump(const Duration(milliseconds: 345));
    await tester.pumpAndSettle();
    expect(save, findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Cooking plays the full scrim exit after rapid advances', (
    tester,
  ) async {
    await _openCookingShowcase(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 85));
    final scrim = find.byWidgetPredicate(
      (widget) =>
          widget is FadeTransition &&
          widget.child is ColoredBox &&
          (widget.child as ColoredBox).color == const Color(0x40000000),
    );
    double opacity() => tester.widget<FadeTransition>(scrim).opacity.value;
    expect(opacity(), inExclusiveRange(0, .5));

    for (var step = 0; step < 5; step++) {
      await tester.tapAt(const Offset(350, 330));
      await tester.pump();
    }
    expect(
      find.bySemanticsLabel('Continue cooking guide').hitTestable(),
      findsNothing,
    );
    expect(opacity(), 1);
    await tester.pump(const Duration(milliseconds: 75));
    expect(opacity(), closeTo(.875, .001));
    await tester.pump(const Duration(milliseconds: 75));
    expect(opacity(), closeTo(.5, .001));
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    expect(find.byType(HeroPopoverPanel), findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Linear Issue opens from a static chip and eases the overlay', (
    tester,
  ) async {
    await _openLinearIssue(tester);
    final status = find.text('Done').hitTestable();
    final atRest = tester.getRect(status);
    final press = await tester.startGesture(atRest.center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 230));
    expect(tester.getRect(status), atRest);
    expect(find.text('Status'), findsNothing);

    final backdrop = find.byKey(const ValueKey('linear-issue-backdrop'));
    double alpha() => tester.widget<ColoredBox>(backdrop).color.a;
    const fullAlpha = 0x46 / 255;
    await press.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(alpha(), closeTo(fullAlpha * .125, .0001));
    await tester.pumpAndSettle();
    expect(find.text('Status').hitTestable(), findsOneWidget);
    expect(alpha(), closeTo(fullAlpha, .0001));

    await tester.tapAt(const Offset(8, 90));
    await tester.pump();
    await tester.pump(const Duration(microseconds: 37500));
    expect(alpha(), closeTo(fullAlpha * .875, .0001));
    await tester.pumpAndSettle();
    expect(backdrop, findsNothing);
    expect(tester.getRect(status), atRest);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'Linear Issue follows the Android keyboard throughout its transition',
    (tester) async {
      await _openLinearIssue(tester);
      await tester.tap(find.bySemanticsLabel('Labels, Feature').hitTestable());
      await tester.pumpAndSettle();
      final panel = find.byKey(const ValueKey('linear-issue-panel'));
      final resting = tester.getRect(panel);

      Future<void> keyboardFrame(List<double>? insets) async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'dev.heroui.example/keyboard_insets',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('animationFrame', insets),
          ),
          (_) {},
        );
        await tester.pump();
      }

      addTearDown(tester.view.resetViewInsets);
      await keyboardFrame([75, 300]);
      final early = tester.getRect(panel);
      expect(early.height, resting.height);
      expect(
        early.bottom,
        closeTo(resting.bottom - (resting.bottom - 550) / 7, .1),
      );

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await keyboardFrame([300, 300]);
      expect(tester.getBottomLeft(panel).dy, closeTo(550, .1));
      await keyboardFrame(null);
      expect(tester.getBottomLeft(panel).dy, closeTo(550, .1));

      tester.view.resetViewInsets();
      await keyboardFrame([150, 300]);
      expect(
        tester.getBottomLeft(panel).dy,
        closeTo(resting.bottom - (resting.bottom - 550) / 3, .1),
      );
      await keyboardFrame(null);
      expect(tester.getRect(panel), resting);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Linear Issue keeps the live search when the panel gets shorter',
    (tester) async {
      await _openLinearIssue(tester);
      await tester.tap(find.bySemanticsLabel('Labels, Feature').hitTestable());
      await tester.pumpAndSettle();
      addTearDown(tester.view.resetViewInsets);

      final search = find.byType(TextFormField);
      final editor = find.byType(EditableText);
      final panel = find.byKey(const ValueKey('linear-issue-panel'));
      await tester.enterText(search, 'BUG');
      await tester.pumpAndSettle();
      final state = tester.state<EditableTextState>(editor);
      const selection = TextSelection(baseOffset: 1, extentOffset: 2);
      state.widget.controller.selection = selection;
      await tester.pump();
      expect(find.text('Bug'), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 720);
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, lessThan(175));
      expect(tester.state<EditableTextState>(editor), same(state));
      expect(state.widget.focusNode.hasFocus, isTrue);
      expect(state.widget.controller.text, 'BUG');
      expect(state.widget.controller.selection, selection);

      await tester.enterText(search, 'Chore');
      await tester.pumpAndSettle();
      final result = find.bySemanticsLabel('Chore');
      await tester.ensureVisible(result);
      await tester.pumpAndSettle();
      expect(result.hitTestable(), findsOneWidget);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, greaterThan(175));
      expect(tester.state<EditableTextState>(editor), same(state));
      expect(state.widget.focusNode.hasFocus, isTrue);
      expect(state.widget.controller.text, 'Chore');
      expect(result.hitTestable(), findsOneWidget);
      expect(find.bySemanticsLabel('Bug'), findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Linear Issue starts moving as the iOS keyboard enters', (
    tester,
  ) async {
    await _openLinearIssue(tester);
    await tester.tap(find.bySemanticsLabel('Labels, Feature').hitTestable());
    await tester.pump();
    final editor = tester.widget<EditableText>(find.byType(EditableText));
    await tester.pump(const Duration(milliseconds: 48));
    expect(editor.focusNode.hasFocus, isFalse);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    expect(editor.focusNode.hasFocus, isTrue);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Bug')),
      isSemantics(label: 'Bug', isEnabled: true, hasTapAction: true),
    );
    final panel = find.byKey(const ValueKey('linear-issue-panel'));
    final resting = tester.getRect(panel);
    final search = find.byType(TextFormField);
    final searchWidget = tester.widget<TextFormField>(search);

    Future<void> keyboardTarget(double? inset) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'dev.heroui.example/keyboard_insets',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('targetInset', inset),
        ),
        (_) {},
      );
      await tester.pump();
    }

    addTearDown(tester.view.resetViewInsets);
    await keyboardTarget(300);
    expect(tester.getRect(panel), resting);
    tester.view.viewInsets = const FakeViewPadding(bottom: 75);
    await tester.pump();
    expect(tester.getSize(panel).height, resting.height);
    expect(tester.widget<TextFormField>(search), same(searchWidget));
    expect(
      tester.getBottomLeft(panel).dy,
      closeTo(resting.bottom - (resting.bottom - 550) / 7, .1),
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(tester.getBottomLeft(panel).dy, closeTo(550, .1));

    await keyboardTarget(240);
    expect(tester.getBottomLeft(panel).dy, closeTo(550, .1));
    tester.view.viewInsets = const FakeViewPadding(bottom: 270);
    await tester.pump();
    expect(tester.getBottomLeft(panel).dy, closeTo(580, .1));
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pump();
    expect(tester.getBottomLeft(panel).dy, closeTo(610, .1));

    tester.view.viewInsets = const FakeViewPadding(bottom: 120);
    await tester.pump();
    expect(
      tester.getBottomLeft(panel).dy,
      closeTo(resting.bottom - (resting.bottom - 610) / 3, .1),
    );
    tester.view.resetViewInsets();
    await keyboardTarget(null);
    expect(tester.getRect(panel), resting);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'Linear Issue keeps its labels still and animates the checkmark',
    (tester) async {
      await _openLinearIssue(tester);
      await tester.tap(find.bySemanticsLabel('Status, Done').hitTestable());
      await tester.pumpAndSettle();

      final backlog = find.text('Backlog').hitTestable();
      final restingStatus = tester.getRect(backlog);
      final statusPress = await tester.startGesture(restingStatus.center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      expect(tester.getRect(backlog), restingStatus);
      await statusPress.up();
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Status, Backlog').hitTestable(),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('Labels, Feature').hitTestable());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).hitTestable(), 'BUG');
      await tester.pumpAndSettle();
      final bug = find.text('Bug').hitTestable();
      final restingLabel = tester.getRect(bug);
      final row = find.ancestor(
        of: bug,
        matching: find.byType(HeroPressableFeedback),
      );
      final mark = find.descendant(of: row, matching: find.byType(Icon));

      await tester.tap(bug);
      await tester.pump();
      final enteringCheck = tester.getRect(mark);
      expect(enteringCheck.width, closeTo(14.4, .05));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getRect(mark).width, inExclusiveRange(14.4, 18));
      expect(tester.getRect(bug), restingLabel);

      await tester.pumpAndSettle();
      final restingCheck = tester.getRect(mark);
      expect(restingCheck.width, closeTo(18, .05));
      expect(restingCheck.center.dx - enteringCheck.center.dx, closeTo(4, .05));
      final labelPress = await tester.startGesture(restingLabel.center);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getRect(bug), restingLabel);
      expect(tester.getRect(mark).width, closeTo(18 * .96, .05));
      await labelPress.cancel();
      await tester.pumpAndSettle();
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Raycast Auto shows a title-only system alert',
    (tester) async {
      const channel = MethodChannel('dev.heroui.example/system_alert');
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await _openShowcaseGallery(tester);
      await tester.tap(find.text('Raycast Model Select').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Auto').hitTestable());
      await tester.pumpAndSettle();

      expect(calls.map((call) => call.method), ['show']);
      expect(calls.single.arguments, {'title': 'Coming soon!'});
      expect(find.text('Ask Raycast AI...').hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Android Raycast presets use the native text baseline', (
    tester,
  ) async {
    await _openShowcaseGallery(tester);
    tester.view.physicalSize = const Size(1080, 2424);
    tester.view.devicePixelRatio = 2.625;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Raycast Model Select').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('⚡  Raycast AI').hitTestable());
    await tester.pumpAndSettle();

    final row = find.bySemanticsLabel('Raycast AI').hitTestable();
    final label = find.descendant(of: row, matching: find.text('Raycast AI'));
    final textBox = tester.renderObject<RenderBox>(label);
    final baseline = textBox.getDryBaseline(
      BoxConstraints.tightFor(width: textBox.size.width),
      TextBaseline.alphabetic,
    )!;
    final rowOrigin = tester.getTopLeft(row);
    final baselineInRow = tester.getTopLeft(label).dy - rowOrigin.dy + baseline;
    expect(baselineInRow * 2.625, closeTo(101, .01));
    expect(rowOrigin.dx * 2.625, closeTo(53, .01));
    expect(tester.getSize(row).height * 2.625, closeTo(168, .01));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Raycast presets use iOS row measurements and list motion', (
    tester,
  ) async {
    await _openShowcaseGallery(tester);
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Raycast Model Select').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('⚡  Raycast AI').hitTestable());
    await tester.pumpAndSettle();

    final firstModel = find.descendant(
      of: find.byKey(const ValueKey('raycast-preset-list')),
      matching: find.text('Raycast AI'),
    );
    final header = find.text('Presets');
    final firstRow = find.bySemanticsLabel('Raycast AI').hitTestable();
    final secondRow = find.bySemanticsLabel('ChatGPT').hitTestable();
    final headerButton = find.ancestor(
      of: header,
      matching: find.byType(TextButton),
    );
    expect(tester.getSize(firstRow).height, closeTo(64 + 1 / 3, .01));
    expect(
      tester.getTopLeft(secondRow).dy - tester.getTopLeft(firstRow).dy,
      closeTo(72 + 1 / 3, .01),
    );
    expect(tester.getSize(headerButton).height, closeTo(28 + 1 / 3, .01));
    final firstOrigin = tester.getTopLeft(firstModel);
    final headerOrigin = tester.getTopLeft(header);
    final pull = await tester.startGesture(tester.getCenter(firstModel));
    for (var sample = 0; sample < 10; sample++) {
      await pull.moveBy(const Offset(0, 14));
      await tester.pump(const Duration(milliseconds: 43));
    }
    expect(tester.getTopLeft(firstModel).dy - firstOrigin.dy, closeTo(66, 1));
    expect(tester.getTopLeft(header), headerOrigin);
    await pull.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(firstModel), firstOrigin);

    final scroll = await tester.startGesture(tester.getCenter(firstModel));
    for (var sample = 0; sample < 10; sample++) {
      await scroll.moveBy(const Offset(0, -15));
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(firstOrigin.dy - tester.getTopLeft(firstModel).dy, closeTo(140, 1));
    expect(tester.getTopLeft(header), headerOrigin);
    await scroll.up();
    await tester.pumpAndSettle();
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'Raycast caps late frames during the list slide and header return',
    (tester) async {
      tester.view.gestureSettings = const GestureSettings(physicalTouchSlop: 8);
      addTearDown(tester.view.resetGestureSettings);
      await _openShowcaseGallery(tester);
      await tester.tap(find.text('Raycast Model Select').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('⚡  Raycast AI').hitTestable());
      await tester.pump();

      final list = find.byKey(const ValueKey('raycast-preset-list'));
      final slide = find
          .ancestor(of: list, matching: find.byType(Transform))
          .first;
      double slideOffset() =>
          tester.widget<Transform>(slide).transform.storage[13];
      expect(slideOffset(), 100);
      await tester.pump(const Duration(milliseconds: 150));
      expect(slideOffset(), closeTo(66.33724, .01));
      await tester.pumpAndSettle(const Duration(milliseconds: 16));
      expect(slideOffset(), 0);

      final title = find.text('Presets');
      final rest = tester.getCenter(title);
      final pull = await tester.startGesture(rest);
      await pull.moveBy(const Offset(0, 12));
      await tester.pump();
      expect(tester.getCenter(title), rest);
      await pull.moveBy(const Offset(0, 40));
      await tester.pump();
      final heldDistance = tester.getCenter(title).dy - rest.dy;
      final screenHeight = tester.view.physicalSize.height;
      final scaleAnchor = screenHeight / 2;
      final expectedTravel =
          40 * (1 + .05 * (scaleAnchor - rest.dy) / screenHeight);
      expect(heldDistance, closeTo(expectedTravel, .001));
      await pull.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final returned = tester.getCenter(title).dy - rest.dy;
      expect(returned / heldDistance, closeTo(.750470, .001));
      await tester.pumpAndSettle(const Duration(milliseconds: 16));
      expect(tester.getCenter(title), rest);

      final dismiss = await tester.startGesture(rest);
      await dismiss.moveBy(const Offset(0, 12));
      await dismiss.moveBy(const Offset(0, 170));
      await tester.pump();
      await dismiss.up();
      await tester.pump();
      final releaseLayer = find
          .ancestor(of: title, matching: find.byType(Opacity))
          .first;
      await tester.pump(const Duration(milliseconds: 299));
      expect(tester.widget<Opacity>(releaseLayer).opacity, greaterThan(0));
      await tester.pump(const Duration(milliseconds: 1));
      expect(tester.widget<Opacity>(releaseLayer).opacity, 0);
      await tester.pumpAndSettle();
      expect(title, findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'Raycast presets fade out in 150 milliseconds',
    (tester) async {
      await _openShowcaseGallery(tester);
      await tester.tap(find.text('Raycast Model Select').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('⚡  Raycast AI').hitTestable());
      await tester.pumpAndSettle();

      final presets = find.text('Presets');
      final content = find.ancestor(
        of: presets,
        matching: find.byType(Opacity),
      );
      final backdrop = find.byKey(const ValueKey('raycast-preset-backdrop'));
      final ios = defaultTargetPlatform == TargetPlatform.iOS;

      await tester.tap(find.text('ChatGPT').hitTestable());
      await tester.pump();
      if (ios) expect(backdrop, findsNothing);

      for (final (contentAlpha, backdropAlpha) in [
        (4 / 9, 7 / 9),
        (1 / 9, 2 / 9),
      ]) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          tester.widget<Opacity>(content).opacity,
          closeTo(contentAlpha, .001),
        );
        if (!ios) {
          expect(
            tester.widget<ColoredBox>(backdrop).color.a,
            closeTo(backdropAlpha, .001),
          );
        }
      }

      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.widget<Opacity>(content).opacity, 0);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(presets, findsNothing);
      expect(backdrop, findsNothing);
      expect(find.text('Ask ChatGPT...').hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Raycast presets keep their exit timing when closed during entrance',
    (tester) async {
      await _openShowcaseGallery(tester);
      await tester.tap(find.text('Raycast Model Select').hitTestable());
      await tester.pumpAndSettle();

      final trigger = find.bySemanticsLabel('⚡  Raycast AI').hitTestable();
      final title = find.text('Presets');
      final content = find.ancestor(of: title, matching: find.byType(Opacity));
      final backdrop = find.byKey(const ValueKey('raycast-preset-backdrop'));
      final model = find.descendant(
        of: find.byKey(const ValueKey('raycast-preset-list')),
        matching: find.text('Raycast AI'),
      );
      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.widget<Opacity>(content).opacity, lessThan(1));
      final titleOffset = tester.getTopLeft(title);
      final modelOffset = tester.getTopLeft(model);

      await tester.tap(find.bySemanticsLabel('Close').hitTestable());
      await tester.pump();
      expect(tester.widget<Opacity>(content).opacity, 1);
      expect(tester.getTopLeft(title), titleOffset);
      expect(tester.getTopLeft(model), modelOffset);
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        expect(backdrop, findsNothing);
      } else {
        expect(tester.widget<ColoredBox>(backdrop).color.a, 1);
      }
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<Opacity>(content).opacity, closeTo(1 / 9, .001));
      expect(tester.getTopLeft(title).dy, lessThan(titleOffset.dy));
      expect(tester.getTopLeft(model).dy, lessThan(modelOffset.dy - 10));
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(find.text('Ask Raycast AI...').hitTestable(), findsOneWidget);

      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(content).opacity, 1);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  for (final coalesced in [true, false]) {
    testWidgets(
      coalesced
          ? 'Raycast keeps a coalesced slow release at the dragged offset'
          : 'Raycast retains medium release momentum near the list end',
      (tester) async {
        await _openShowcaseGallery(tester);
        await tester.tap(find.text('Raycast Model Select').hitTestable());
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('⚡  Raycast AI').hitTestable());
        await tester.pumpAndSettle();

        final list = find.byKey(const ValueKey('raycast-preset-list'));
        final scrollable = find.descendant(
          of: list,
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(scrollable).position;
        if (!coalesced) {
          await tester.scrollUntilVisible(
            find.text('Qwen'),
            500,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();
          position.jumpTo(position.maxScrollExtent - 110);
          await tester.pumpAndSettle();
        }

        final gesture = await tester.startGesture(tester.getCenter(list));
        const frame = Duration(microseconds: 16667);
        var time = Duration.zero;
        Future<void> move(double distance, Duration elapsed) async {
          time += elapsed;
          await tester.pump(elapsed);
          await gesture.moveBy(Offset(0, -distance), timeStamp: time);
        }

        for (var sample = 0; sample < 16; sample++) {
          await move(6, frame);
        }
        final tail = coalesced
            ? [(6.0, frame), (10.0, frame * 2), (4.33, frame * 4)]
            : [(5.0, frame), (4.67, frame), (2.33, frame)];
        for (final (distance, elapsed) in tail) {
          await move(distance, elapsed);
        }

        final heldOffset = position.pixels;
        expect(heldOffset, lessThan(position.maxScrollExtent - 5));
        const hold = Duration(milliseconds: 220);
        await tester.pump(hold);
        await gesture.up(timeStamp: time + hold);
        await tester.pumpAndSettle();

        expect(
          position.pixels,
          closeTo(coalesced ? heldOffset : position.maxScrollExtent, .2),
        );
      },
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );
  }

  testWidgets('Raycast presets inherit the active Showcase palette', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    final dispatcher = tester.platformDispatcher;
    dispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Themes').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mint').hitTestable());
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    Future<void> openRaycast() async {
      await tester.tap(find.text('Showcases').hitTestable());
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('showcase-pages')),
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Raycast Model Select').hitTestable());
      await tester.pumpAndSettle();
    }

    final trigger = find.bySemanticsLabel('⚡  Raycast AI').hitTestable();
    await openRaycast();
    final detailTokens = HeroTheme.of(tester.element(trigger));
    expect(detailTokens.background, const Color(0xffeff8f2));
    final decorations = find.ancestor(
      of: trigger,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox && widget.decoration is ShapeDecoration,
      ),
    );
    final composer = tester.widget<DecoratedBox>(decorations.first);
    final composerShape = (composer.decoration as ShapeDecoration).shape;
    expect(
      (composerShape as RoundedSuperellipseBorder).borderRadius,
      BorderRadius.circular(12),
    );
    final favorite = tester.widget<DecoratedBox>(
      find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is ShapeDecoration &&
            (widget.decoration as ShapeDecoration).color ==
                const Color(0xff4d0218),
      ),
    );
    final favoriteShape = (favorite.decoration as ShapeDecoration).shape;
    expect(
      (favoriteShape as RoundedSuperellipseBorder).borderRadius,
      BorderRadius.circular(8),
    );
    final actions = tester.widgetList<HeroPressableFeedback>(
      find.byType(HeroPressableFeedback),
    );
    for (final (label, radius) in [('Search Raycast', 14.0), ('Voice', 16.0)]) {
      final action = actions.singleWhere(
        (widget) => widget.semanticLabel == label,
      );
      expect(
        action.style?.shape?.resolve({}),
        RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius)),
      );
    }
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    final presets = find.text('Presets').hitTestable();
    final presetTokens = HeroTheme.of(tester.element(presets));
    expect(presetTokens.background, detailTokens.background);
    expect(presetTokens.surface, detailTokens.surface);
    expect(presetTokens.foreground, detailTokens.foreground);
    final selection = find.bySemanticsLabel('Raycast AI');
    final selectionClip = tester.widget<ClipRSuperellipse>(
      find.descendant(of: selection, matching: find.byType(ClipRSuperellipse)),
    );
    expect(selectionClip.borderRadius, BorderRadius.circular(8));
    final selectionButton = tester.widget<TextButton>(
      find.descendant(of: selection, matching: find.byType(TextButton)),
    );
    expect(
      selectionButton.style?.shape?.resolve({}),
      RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(8)),
    );
    final selectionLabel = find.descendant(
      of: selection,
      matching: find.text('Raycast AI'),
    );
    expect(
      tester.getTopLeft(selectionLabel).dx - tester.getTopLeft(selection).dx,
      66,
    );

    dispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(
      HeroTheme.of(tester.element(presets)).background,
      detailTokens.background,
    );

    for (var i = 0; i < 3; i++) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Dark appearance').hitTestable());
    await tester.pumpAndSettle();
    await openRaycast();
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    final darkPresetTokens = HeroTheme.of(tester.element(presets));
    expect(darkPresetTokens.background, const Color(0xff030704));
    expect(darkPresetTokens.surface, const Color(0xff0e1c13));
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Cooking stretches the Android recipe at the scroll edge', (
    tester,
  ) async {
    await _openShowcaseGallery(tester);
    await tester.drag(
      find.byKey(const ValueKey('showcase-pages')),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cooking Onboarding').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300));
    final guide = find.bySemanticsLabel('Continue cooking guide').hitTestable();
    for (var step = 0; step < 5; step++) {
      await tester.tapAt(const Offset(310, 330));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));
    }
    expect(guide, findsNothing);

    final recipe = find.byKey(const ValueKey('cooking-recipe-scroll'));
    final controller = tester.widget<SingleChildScrollView>(recipe).controller!;
    final stretch = find.ancestor(
      of: recipe,
      matching: find.byType(StretchEffect),
    );
    final gesture = await tester.startGesture(const Offset(310, 330));
    await gesture.moveBy(const Offset(0, 22));
    await gesture.moveBy(const Offset(0, 160));
    await tester.pump();
    expect(controller.offset, 0);
    expect(
      tester.widget<StretchEffect>(stretch).stretchStrength,
      greaterThan(0),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<StretchEffect>(stretch).stretchStrength, 0);

    final scroll = await tester.startGesture(const Offset(310, 430));
    await scroll.moveBy(const Offset(0, -22));
    await scroll.moveBy(const Offset(0, -140));
    await tester.pump();
    expect(controller.offset, 140);
    expect(tester.widget<StretchEffect>(stretch).stretchStrength, 0);
    await scroll.up();
    await tester.pumpAndSettle();
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Android paywall controls respond during their entrance', (
    tester,
  ) async {
    await _openShowcaseGallery(tester);
    final gallery = find.byKey(const ValueKey('showcase-pages'));
    for (var page = 0; page < 3; page++) {
      await tester.drag(gallery, const Offset(0, -700));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Hero Paywall').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 630));

    final options = find.descendant(
      of: find.byKey(const ValueKey('showcase-Hero Paywall')),
      matching: find.byType(SnapshotWidget),
    );
    final snapshot = tester.widget<SnapshotWidget>(options).controller;
    expect(snapshot.allowSnapshotting, isTrue);

    final trial = find.text('Enable Free Trial').hitTestable();
    final gesture = await tester.startGesture(tester.getCenter(trial));
    await tester.pump();
    expect(snapshot.allowSnapshotting, isFalse);
    await gesture.up();
    await tester.pump();
    expect(
      tester.widget<HeroControlField>(find.byType(HeroControlField)).value,
      isTrue,
    );

    await tester.pumpAndSettle();
    expect(snapshot.allowSnapshotting, isFalse);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'paywall input during the reveal delay follows the platform',
    (tester) async {
      await _openShowcaseGallery(tester);
      final gallery = find.byKey(const ValueKey('showcase-pages'));
      for (var page = 0; page < 3; page++) {
        await tester.drag(gallery, const Offset(0, -700));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Hero Paywall').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final label = find.text('Enable Free Trial');
      final fade = find.ancestor(
        of: label,
        matching: find.byType(FadeTransition),
      );
      expect(tester.widget<FadeTransition>(fade.first).opacity.value, 0);
      await tester.tapAt(tester.getCenter(label));
      await tester.pump();
      expect(
        tester.widget<HeroControlField>(find.byType(HeroControlField)).value,
        defaultTargetPlatform == TargetPlatform.android,
      );

      final title = find.text('UNLOCK PREMIUM FEATURES');
      final titleFade = find.ancestor(
        of: title,
        matching: find.byType(FadeTransition),
      );
      expect(
        tester.widget<FadeTransition>(titleFade.first).opacity.value,
        closeTo(.245, .001),
      );
      await tester.pumpAndSettle();
      expect(label.hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'the paywall back arrow responds outside the glyph',
    (tester) async {
      await _openShowcaseGallery(tester);
      final gallery = find.byKey(const ValueKey('showcase-pages'));
      for (var page = 0; page < 3; page++) {
        await tester.drag(gallery, const Offset(0, -700));
        await tester.pumpAndSettle();
      }
      final tile = find.text('Hero Paywall').hitTestable();
      final detail = find.byKey(const ValueKey('showcase-Hero Paywall'));
      final back = find.descendant(
        of: detail,
        matching: find.bySemanticsLabel('Back'),
      );
      final icon = find.descendant(of: back, matching: find.byType(Icon));

      for (final offset in const [
        Offset(-22, 0),
        Offset(22, 0),
        Offset(0, -22),
        Offset(0, 22),
      ]) {
        await tester.tap(tile);
        await tester.pumpAndSettle();
        final center = tester.getCenter(icon);
        await tester.tapAt(center + const Offset(34, 0));
        await tester.pumpAndSettle();
        expect(detail, findsOneWidget);
        await tester.tapAt(center + offset);
        await tester.pumpAndSettle();
        expect(detail, findsNothing, reason: 'Back hit at $offset');
        expect(tile, findsOneWidget);
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Super App Paywall resets its selection when leaving Super',
    (tester) async {
      _usePhoneViewport(tester);
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        const safeArea = FakeViewPadding(top: 62, bottom: 34);
        tester.view.padding = safeArea;
        tester.view.viewPadding = safeArea;
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
      }
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Showcases'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Super App Paywall').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 249));
      expect(find.text('Lifetime'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();

      final app = find.text('App').hitTestable();
      final superTab = find.text('Super').hitTestable();
      final monthly = find.bySemanticsLabel(RegExp('^Super Monthly'));
      final yearly = find.bySemanticsLabel(RegExp('^Super Yearly'));
      bool checked(Finder plan) =>
          tester.getSemantics(plan.hitTestable()).flagsCollection.isChecked ==
          CheckedState.isTrue;

      await tester.tap(superTab);
      await tester.pumpAndSettle();
      expect(checked(monthly), isTrue);
      expect(checked(yearly), isFalse);
      await tester.tap(yearly.hitTestable());
      await tester.pumpAndSettle();
      expect(checked(monthly), isFalse);
      expect(checked(yearly), isTrue);

      await tester.tap(find.text('Continue').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Plan selected'), findsNothing);
      await tester.tap(find.text('All plans').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(HeroDialog), findsNothing);
      expect(find.text('Lifetime'), findsNothing);
      expect(checked(yearly), isTrue);

      await tester.tap(app);
      await tester.pump();
      expect(find.text('Lifetime').hitTestable(), findsOneWidget);
      expect(find.text('Super Yearly'), findsNothing);
      await tester.tap(superTab);
      await tester.pumpAndSettle();
      expect(checked(monthly), isTrue);
      expect(checked(yearly), isFalse);

      final continueButton = find.ancestor(
        of: find.text('Continue').hitTestable(),
        matching: find.byType(HeroButton),
      );
      final footer = tester.getRect(continueButton);
      final firstPlan = tester.getTopLeft(monthly.hitTestable());
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final title = find.text('Super Monthly');
        final titleTop = tester.getTopLeft(title).dy;
        final drag = await tester.startGesture(
          tester.getCenter(monthly.hitTestable()),
        );
        await drag.moveBy(const Offset(0, -57));
        await tester.pump();
        expect(titleTop - tester.getTopLeft(title).dy, closeTo(47, .01));
        await drag.cancel();
        await tester.pumpAndSettle();
      }
      await tester.dragFrom(
        tester.getCenter(monthly.hitTestable()),
        const Offset(0, -330),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(monthly.hitTestable()).dy,
        lessThan(firstPlan.dy),
      );
      final nativeGap = defaultTargetPlatform == TargetPlatform.iOS ? 208 : 174;
      final endOfPlans = tester.getBottomLeft(yearly.hitTestable()).dy;
      expect(footer.top - endOfPlans, closeTo(nativeGap, 1));
      expect(tester.getRect(continueButton), footer);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('native showcases open their interactive screens', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Showcases'));
    await tester.pumpAndSettle();

    final pages = find.byKey(const ValueKey('showcase-pages'));
    final firstShowcase = find.text('Super App Paywall');
    platform.textScaleFactorTestValue = 28 / 17;
    await tester.pump();
    expect(
      MediaQuery.textScalerOf(tester.element(firstShowcase)).scale(16),
      closeTo(28.576, .01),
    );
    expect(tester.getTopLeft(firstShowcase).dy, lessThan(32));
    platform.clearTextScaleFactorTestValue();
    await tester.pump();

    final expected = [
      ('Super App Paywall', 'Lifetime'),
      ('Raycast Model Select', 'Ask Raycast AI...'),
      ('Cooking Onboarding', 'Blueberry Pancakes'),
      ('Linear Issue', 'DEV-37'),
      ('Hero Paywall', 'UNLOCK PREMIUM FEATURES'),
      ('Onboarding', 'Setting Up a Show'),
    ];
    for (final (index, (title, content)) in expected.indexed) {
      if (index > 0) {
        await tester.drag(pages, const Offset(0, -700));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.bySemanticsLabel('Open $title').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      if (title == 'Hero Paywall') {
        expect(find.text('Enable Free Trial').hitTestable(), findsNothing);
      }
      await tester.pump(const Duration(milliseconds: 350));
      final screenContent = find.text(content);
      expect(
        title == 'Cooking Onboarding'
            ? screenContent
            : screenContent.hitTestable(),
        findsOneWidget,
        reason: title,
      );
      final showcase = find.byKey(ValueKey('showcase-$title'));
      expect(
        ModalRoute.of(tester.element(showcase))?.transitionDuration,
        index < 2 ? const Duration(milliseconds: 500) : Duration.zero,
        reason: title,
      );
      expect(tester.takeException(), isNull, reason: title);

      final regularTitleHeight = title == 'Onboarding'
          ? tester.getSize(screenContent).height
          : null;
      platform.textScaleFactorTestValue = 28 / 17;
      await tester.pump();
      expect(
        MediaQuery.textScalerOf(tester.element(screenContent)).scale(16),
        closeTo(28.576, .01),
        reason: title,
      );
      if (regularTitleHeight != null) {
        expect(tester.widget<Text>(screenContent).textAlign, TextAlign.start);
        expect(
          tester.getSize(screenContent).height,
          greaterThan(regularTitleHeight),
        );
      }
      if (title == 'Hero Paywall') {
        final terms = tester.getCenter(find.text('Terms of Use'));
        final restore = tester.getCenter(find.text('Restore Purchases'));
        expect(terms.dy, closeTo(restore.dy, .01));
      }
      expect(
        tester.takeException(),
        isNull,
        reason: '$title at accessibility size',
      );
      platform.clearTextScaleFactorTestValue();
      await tester.pump();

      if (index == 0) {
        await tester.ensureVisible(find.text('Super'));
        await tester.tap(find.text('Super').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('Super Monthly'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Close paywall').hitTestable());
        await tester.pumpAndSettle();
      } else if (index == 1) {
        await tester.tap(find.bySemanticsLabel('⚡  Raycast AI').hitTestable());
        await tester.pump();
        final backdrop = find.byKey(const ValueKey('raycast-preset-backdrop'));
        expect(tester.widget<HeroGlassView>(backdrop).intensity, 50);
        expect(
          tester.widget<HeroGlassView>(backdrop).tint,
          HeroGlassTint.light,
        );
        final models = find.byKey(const ValueKey('raycast-preset-list'));
        final firstModel = find.descendant(
          of: models,
          matching: find.text('Raycast AI'),
        );
        final enteringY = tester.getTopLeft(firstModel).dy;
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.getTopLeft(firstModel).dy, lessThan(enteringY - 25));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(firstModel).dy, lessThan(enteringY - 75));
        expect(find.text('Presets').hitTestable(), findsOneWidget);
        final pinnedTitle = tester.getTopLeft(find.text('Presets'));
        await tester.drag(models, const Offset(0, -470));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Qwen').hitTestable(), findsOneWidget);
        expect(tester.getTopLeft(find.text('Presets')), pinnedTitle);
        await tester.drag(models, const Offset(0, 420));
        await tester.pumpAndSettle();
        await tester.tap(find.text('ChatGPT').hitTestable());
        await tester.pump();
        expect(backdrop, findsNothing);
        await tester.pump(const Duration(milliseconds: 85));
        expect(find.text('Presets'), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.text('Ask ChatGPT...').hitTestable(), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('🤖  ChatGPT').hitTestable());
        await tester.pumpAndSettle();
        final selected = tester.getSemantics(
          find.bySemanticsLabel('ChatGPT').hitTestable(),
        );
        expect(selected.flagsCollection.isSelected.toBoolOrNull(), isTrue);
        await tester.drag(models, const Offset(0, 180));
        await tester.pumpAndSettle();
        expect(find.text('Presets').hitTestable(), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Close').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('Ask ChatGPT...').hitTestable(), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('🤖  ChatGPT').hitTestable());
        await tester.pumpAndSettle();
        final header = find.text('Presets');
        final pull = await tester.startGesture(tester.getCenter(header));
        await pull.moveBy(const Offset(0, 170));
        await tester.pump();
        final releaseY = tester.getTopLeft(header).dy;
        await pull.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.getTopLeft(header).dy, lessThan(releaseY + 100));
        await tester.pumpAndSettle();
        expect(find.text('Presets'), findsNothing);
        await tester.tap(find.bySemanticsLabel('Back').hitTestable().first);
      } else if (title == 'Cooking Onboarding') {
        final scroll = find.byKey(const ValueKey('cooking-recipe-scroll'));
        final controller = tester
            .widget<SingleChildScrollView>(scroll)
            .controller!;
        final advance = find
            .bySemanticsLabel('Continue cooking guide')
            .hitTestable();
        const tips = [
          'Share your recipes with friends and family',
          'Save your favorite recipes to your collection',
          'Start cooking with step-by-step instructions',
          'Create and organize your meal plans',
          'Chat with AI to get recipe suggestions and cooking tips',
        ];
        expect(find.text(tips.first), findsNothing);
        await tester.dragFrom(tester.getCenter(scroll), const Offset(0, -210));
        await tester.pump(const Duration(milliseconds: 125));
        expect(controller.offset, 0);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 230));
        await tester.tap(find.text(tips.first).hitTestable());
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text(tips.first), findsOneWidget);
        for (final (index, text) in tips.indexed) {
          expect(find.text(text), findsOneWidget);
          await tester.tap(advance);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(find.text(text), findsNothing);
          if (index + 1 < tips.length) {
            expect(find.text(tips[index + 1]), findsNothing);
          }
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(advance, findsNothing);
        await tester.drag(scroll, const Offset(0, -440));
        await tester.pumpAndSettle();
        expect(controller.offset, greaterThan(0));
        expect(find.text('Ingredients').hitTestable(), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Back').hitTestable().first);
      } else if (title == 'Linear Issue') {
        final status = find.bySemanticsLabel('Status, Done').hitTestable();
        await tester.tap(status);
        await tester.pumpAndSettle();
        expect(find.byType(TextFormField), findsNothing);
        final statusTitle = find.text('Status');
        final lastStatus = find.text('Duplicate').hitTestable();
        expect(lastStatus, findsOneWidget);
        final regularTop = tester.getTopLeft(statusTitle).dy;
        final regularBottom = tester.getBottomLeft(lastStatus).dy;
        platform.textScaleFactorTestValue = 28 / 17;
        await tester.pump();
        expect(tester.getTopLeft(statusTitle).dy, lessThan(regularTop - 50));
        expect(lastStatus, findsOneWidget);
        expect(
          tester.getBottomLeft(lastStatus).dy,
          greaterThan(regularBottom + 50),
        );
        platform.clearTextScaleFactorTestValue();
        await tester.pump();
        await tester.tap(find.text('Backlog').hitTestable());
        await tester.pumpAndSettle();
        final changed = find.bySemanticsLabel('Status, Backlog').hitTestable();
        expect(changed, findsOneWidget);
        await tester.tap(changed);
        await tester.pumpAndSettle();
        await tester.drag(
          find.text('Status').hitTestable(),
          const Offset(0, 140),
        );
        await tester.pumpAndSettle();
        expect(find.text('Status'), findsNothing);

        await tester.tap(
          find.bySemanticsLabel('Labels, Feature').hitTestable(),
        );
        await tester.pumpAndSettle();
        final panel = find.byKey(const ValueKey('linear-issue-panel'));
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        expect(tester.getBottomLeft(panel).dy, closeTo(550, .1));
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        final search = find.byType(TextFormField).hitTestable();
        final editor = find.descendant(
          of: search,
          matching: find.byType(EditableText),
        );
        expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);
        await tester.enterText(search, 'missing');
        await tester.pumpAndSettle();
        expect(find.text('No results'), findsOneWidget);
        await tester.enterText(search, 'BUG');
        await tester.pumpAndSettle();
        expect(find.text('Chore'), findsNothing);
        await tester.tap(find.text('Bug').hitTestable());
        await tester.pumpAndSettle();
        expect(search, findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Close').hitTestable());
        await tester.pumpAndSettle();
        final labels = find.bySemanticsLabel('Labels, 2 labels').hitTestable();
        await tester.tap(labels);
        await tester.pumpAndSettle();
        expect(find.text('BUG'), findsOneWidget);
        await tester.tap(find.text('Bug').hitTestable());
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Close').hitTestable());
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel('Labels, Feature').hitTestable(),
          findsOneWidget,
        );
        await tester.tap(find.text('Back').hitTestable());
      } else if (title == 'Hero Paywall') {
        final trial = find.text('Enable Free Trial').hitTestable();
        final during = tester.getTopLeft(trial).dy;
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(trial).dy, lessThan(during));
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is HeroGlassView &&
                widget.tint == HeroGlassTint.systemThinMaterialDark &&
                widget.intensity == 100,
          ),
          findsNWidgets(3),
        );

        final trialControl = find.byType(HeroControlField);
        expect(tester.widget<HeroControlField>(trialControl).value, isFalse);
        final monthly = find
            .bySemanticsLabel(RegExp('^Monthly Access,'))
            .hitTestable();
        final yearly = find
            .bySemanticsLabel(RegExp('^Yearly Access,'))
            .hitTestable();
        bool selected(Finder plan) =>
            tester.getSemantics(plan).flagsCollection.isChecked ==
            CheckedState.isTrue;
        expect(selected(monthly), isTrue);
        expect(selected(yearly), isFalse);

        await tester.tap(trial);
        await tester.pumpAndSettle();
        expect(tester.widget<HeroControlField>(trialControl).value, isTrue);
        expect(selected(monthly), isTrue);
        await tester.tap(yearly);
        await tester.pumpAndSettle();
        expect(tester.widget<HeroControlField>(trialControl).value, isTrue);
        expect(selected(yearly), isTrue);
        expect(selected(monthly), isFalse);

        await tester.tap(find.text('Continue').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('Free trial selected'), findsNothing);
        expect(find.text('Plan selected'), findsNothing);
        expect(selected(yearly), isTrue);
        await tester.tap(find.bySemanticsLabel('Back').hitTestable().first);
      } else if (title == 'Onboarding') {
        final carousel = find.byKey(const ValueKey('onboarding-carousel'));
        final firstCard = find.byKey(const ValueKey('sneakers-1'));
        final cycle = tester.getSize(carousel).width * .7 * 4;
        double x() => tester.getTopLeft(firstCard).dx;

        final startingX = x();
        await tester.pump(const Duration(milliseconds: 250));
        expect(x(), closeTo(startingX - 10, .1));

        final touch = await tester.startGesture(tester.getCenter(carousel));
        final heldX = x();
        await tester.pump(const Duration(milliseconds: 300));
        expect(x(), heldX);
        await touch.moveBy(const Offset(0, 26));
        await tester.pump();
        expect(x(), heldX);
        await touch.moveBy(const Offset(7, 18));
        await tester.pump();
        expect(x(), closeTo(heldX + 7, .1));
        await touch.moveBy(const Offset(-72, 0));
        await tester.pump();
        expect(x(), closeTo(heldX - 65, .1));
        final beforeCycle = x();
        for (var step = 0; step < 4; step++) {
          await touch.moveBy(Offset(-cycle / 4, 0));
          await tester.pump();
        }
        expect(x(), closeTo(beforeCycle, .1));
        await touch.up();

        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final settledX = x();
        await tester.pump(const Duration(milliseconds: 250));
        expect(x(), closeTo(settledX - 10, .1));

        await tester.fling(carousel, const Offset(-120, 0), 800);
        await tester.pump();
        final releasedX = x();
        await tester.pump(const Duration(milliseconds: 200));
        expect((releasedX - x()) % cycle, inExclusiveRange(40, cycle / 2));

        await tester.tap(find.text('Next').hitTestable());
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('Setting Up a Show'), findsOneWidget);
        await tester.tap(
          find.bySemanticsLabel('Close onboarding').hitTestable(),
        );
      } else {
        await tester.tap(find.bySemanticsLabel('Back').hitTestable().first);
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(const Duration(milliseconds: 400));
      expect(pages.hitTestable(), findsOneWidget, reason: title);
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Android showcase copy keeps native paragraph breaks and heights', (
    tester,
  ) async {
    const copy =
        "It's fast and simple, and we've got a few pointers to help you get started successfully.";
    const wrapped =
        "It's fast and simple, and we've\ngot a few pointers to help you\nget started successfully.";
    const channel = MethodChannel('dev.heroui/paragraph_layout');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'wrap') return null;
      expect((call.arguments as Map)['paragraphs'], [copy]);
      return [wrapped];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    const density = 2.625;
    tester.view.devicePixelRatio = density;
    tester.view.physicalSize = const Size(1080, 2424);
    tester.platformDispatcher.textScaleFactorTestValue = 1.55;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    final showcaseEntry = find.text('Showcases');
    await tester.ensureVisible(showcaseEntry);
    await tester.pumpAndSettle();
    await tester.tap(showcaseEntry.hitTestable());
    await tester.pumpAndSettle();
    final pages = find.byKey(const ValueKey('showcase-pages'));
    final controller = tester.widget<PageView>(pages).controller!;

    void expectHeight(Finder text, double lineHeight, int lines) {
      final scaler = MediaQuery.textScalerOf(tester.element(text));
      final pixels = (scaler.scale(lineHeight) * density).ceil();
      expect(
        tester.getRect(text).height * density,
        closeTo(pixels * lines, .03),
      );
    }

    controller.jumpToPage(4);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hero Paywall').hitTestable());
    await tester.pumpAndSettle();
    expectHeight(find.text('UNLOCK PREMIUM FEATURES'), 20, 2);
    final separator = find.text('•').first;
    // At this test scale the ordinary Roboto line has 61 px above and 16 px
    // below the baseline, including Android's font padding.
    expect(tester.getRect(separator).height * density, closeTo(77, .03));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    controller.jumpToPage(5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Onboarding').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    final body = find.text(wrapped);
    expect(tester.widget<Text>(body).semanticsLabel, copy);
    expectHeight(body, 24, 3);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Onboarding starts delayed springs on the first eligible frame', (
    tester,
  ) async {
    await _openShowcaseGallery(tester);
    final pages = find.byKey(const ValueKey('showcase-pages'));
    tester.widget<PageView>(pages).controller!.jumpToPage(5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Onboarding').hitTestable());
    await tester.pump();

    final titleLayer = find
        .ancestor(
          of: find.text('Setting Up a Show'),
          matching: find.byType(Opacity),
        )
        .first;
    double opacity() => tester.widget<Opacity>(titleLayer).opacity;

    // The first frame past the 300 ms delay starts the native spring at zero.
    await tester.pump(const Duration(milliseconds: 360));
    expect(opacity(), 0);
    await tester.pump(const Duration(milliseconds: 150));
    expect(opacity(), closeTo(.24952994, .00001));
    await tester.pump(const Duration(milliseconds: 700));
    expect(opacity(), closeTo(.57190767, .00001));
    await _pumpDisplayFrames(tester, const Duration(seconds: 1));
    expect(opacity(), 1);
  });

  testWidgets(
    'the Onboarding marquee waits for the native hit-test opacity',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Showcases'));
      await tester.pumpAndSettle();
      final pages = find.byKey(const ValueKey('showcase-pages'));
      tester.widget<PageView>(pages).controller!.jumpToPage(5);
      await tester.pumpAndSettle();

      final carousel = find.byKey(const ValueKey('onboarding-carousel'));
      final card = find.byKey(const ValueKey('sneakers-1'));
      Future<double> enter(Duration dragAt, {required bool drag}) async {
        await tester.tap(find.text('Onboarding').hitTestable());
        await tester.pump();
        const sampleAt = Duration(milliseconds: 650);
        const entranceDelay = Duration(milliseconds: 300);
        await tester.pump(entranceDelay);
        await tester.pump(dragAt - entranceDelay);
        final finger = drag
            ? await tester.startGesture(tester.getCenter(carousel))
            : null;
        for (var step = 0; step < 6; step++) {
          await tester.pump(const Duration(milliseconds: 20));
          await finger?.moveBy(const Offset(-18, 0));
        }
        await tester.pump(
          sampleAt - dragAt - const Duration(milliseconds: 120),
        );
        final position = tester.getTopLeft(card).dx;
        await finger?.up();
        await tester.tap(
          find.bySemanticsLabel('Close onboarding').hitTestable(),
        );
        await tester.pumpAndSettle();
        return position;
      }

      Future<double> draggedDistance(Duration dragAt) async {
        final idle = await enter(dragAt, drag: false);
        return idle - await enter(dragAt, drag: true);
      }

      // The spring begins at 300 ms. By 305 ms opacity is below 1%, and by
      // 320 ms it has passed 1% but has yet to reach 10%.
      expect(
        await draggedDistance(const Duration(milliseconds: 305)),
        closeTo(0, .01),
      );
      final fadedInPartway = await draggedDistance(
        const Duration(milliseconds: 320),
      );
      if (defaultTargetPlatform == TargetPlatform.android) {
        expect(fadedInPartway, closeTo(0, .01));
      } else {
        expect(fadedInPartway, greaterThan(45));
      }
      expect(
        await draggedDistance(const Duration(milliseconds: 360)),
        greaterThan(45),
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('the Android marquee samples release speed once per frame', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Showcases'));
    await tester.pumpAndSettle();
    final pages = find.byKey(const ValueKey('showcase-pages'));
    tester.widget<PageView>(pages).controller!.jumpToPage(5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Onboarding').hitTestable());
    await tester.pump();
    await _pumpDisplayFrames(tester, const Duration(seconds: 1));

    final carousel = find.byKey(const ValueKey('onboarding-carousel'));
    final card = find.byKey(const ValueKey('sneakers-1'));
    final cycle = tester.getSize(carousel).width * .7 * 4;
    final restingX = tester.getTopLeft(card).dx;
    final start = tester.binding.currentSystemFrameTimeStamp;
    final touch = await tester.createGesture();
    await touch.down(tester.getCenter(carousel), timeStamp: start);
    await touch.moveBy(
      const Offset(-24, 0),
      timeStamp: start + const Duration(milliseconds: 12),
    );
    await tester.pump();
    expect(tester.getTopLeft(card).dx, closeTo(restingX, .1));
    for (var i = 2; i <= 4; i++) {
      await touch.moveBy(
        const Offset(-24, 0),
        timeStamp: start + Duration(milliseconds: i * 12),
      );
    }
    await tester.pump(const Duration(milliseconds: 108));
    final heldX = tester.getTopLeft(card).dx;
    double travel() => (heldX - tester.getTopLeft(card).dx) % cycle;

    await touch.up(timeStamp: start + const Duration(milliseconds: 108));
    await tester.pump(const Duration(milliseconds: 16));
    expect(travel(), closeTo(0, .01));
    await tester.pump(const Duration(milliseconds: 34));
    expect(travel(), closeTo(.0657254, .01));
    await tester.pump(const Duration(milliseconds: 150));
    expect(travel(), closeTo(1.37294762, .01));

    final flingStart = tester.binding.currentSystemFrameTimeStamp;
    final fling = await tester.createGesture();
    await fling.down(tester.getCenter(carousel), timeStamp: flingStart);
    for (var step = 1; step <= 4; step++) {
      const interval = Duration(milliseconds: 12);
      await tester.pump(interval);
      await fling.moveBy(
        const Offset(-24, 0),
        timeStamp: flingStart + interval * step,
      );
    }
    await tester.pump();
    final flingX = tester.getTopLeft(card).dx;
    await fling.up(timeStamp: flingStart + const Duration(milliseconds: 54));
    await tester.pump(const Duration(milliseconds: 16));
    expect((flingX - tester.getTopLeft(card).dx) % cycle, closeTo(32, .01));
    await tester.pump(const Duration(milliseconds: 17));
    expect((flingX - tester.getTopLeft(card).dx) % cycle, closeTo(65.337, .01));

    // A short swipe after a pause leaves only two samples in Android's tracker.
    final resumed = await tester.createGesture();
    Duration now() => tester.binding.currentSystemFrameTimeStamp;
    await resumed.down(tester.getCenter(carousel), timeStamp: now());
    await tester.pump(const Duration(milliseconds: 16));
    await resumed.moveBy(const Offset(-24, 0), timeStamp: now());
    await tester.pump(const Duration(milliseconds: 120));
    await resumed.moveBy(const Offset(-25, 0), timeStamp: now());
    await tester.pump(const Duration(milliseconds: 25));
    await resumed.moveBy(const Offset(-25, 0), timeStamp: now());
    await tester.pump();
    final resumedX = tester.getTopLeft(card).dx;
    await resumed.up(timeStamp: now() + const Duration(milliseconds: 6));
    await tester.pump(const Duration(milliseconds: 16));
    expect((resumedX - tester.getTopLeft(card).dx) % cycle, closeTo(16, .01));
    await tester.pump(const Duration(milliseconds: 17));
    expect(
      (resumedX - tester.getTopLeft(card).dx) % cycle,
      closeTo(32.675, .01),
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('the Android marquee transfers a pan between fingers', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Showcases'));
    await tester.pumpAndSettle();
    final pages = find.byKey(const ValueKey('showcase-pages'));
    tester.widget<PageView>(pages).controller!.jumpToPage(5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Onboarding').hitTestable());
    await tester.pump();
    await _pumpDisplayFrames(tester, const Duration(seconds: 1));

    final carousel = find.byKey(const ValueKey('onboarding-carousel'));
    final card = find.byKey(const ValueKey('sneakers-1'));
    final center = tester.getCenter(carousel);
    final initial = tester.getTopLeft(card).dx;
    double travel() => initial - tester.getTopLeft(card).dx;

    final first = await tester.startGesture(center);
    await first.moveBy(const Offset(-5, 0));
    final second = await tester.startGesture(center + const Offset(30, 0));
    await second.moveBy(const Offset(-5, 0));
    await tester.pump();
    expect(travel(), closeTo(5, .01));
    await second.moveBy(const Offset(-18, 0));
    await tester.pump();
    expect(travel(), closeTo(23, .01));

    final third = await tester.startGesture(center + const Offset(60, 0));
    await third.moveBy(const Offset(-8, 0));
    await tester.pump();
    expect(travel(), closeTo(31, .01));
    await third.up();
    await first.moveBy(const Offset(-12, 0));
    await tester.pump();
    expect(travel(), closeTo(31, .01));
    await second.moveBy(const Offset(-11, 0));
    await tester.pump();
    expect(travel(), closeTo(42, .01));

    await second.up();
    await first.moveBy(const Offset(-7, 0));
    await tester.pump();
    expect(travel(), closeTo(49, .01));
    await first.up();
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'the marquee preserves its release distance across missed frames',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Showcases'));
      await tester.pumpAndSettle();
      final pages = find.byKey(const ValueKey('showcase-pages'));
      tester.widget<PageView>(pages).controller!.jumpToPage(5);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Onboarding').hitTestable());
      await tester.pump();
      await _pumpDisplayFrames(tester, const Duration(seconds: 1));

      final carousel = find.byKey(const ValueKey('onboarding-carousel'));
      final card = find.byKey(const ValueKey('sneakers-1'));
      final cycle = tester.getSize(carousel).width * .7 * 4;
      const frame = Duration(microseconds: 16667);

      Future<double> releaseTravel(List<Duration> frames) async {
        Duration now() => tester.binding.currentSystemFrameTimeStamp;
        final touch = await tester.createGesture();
        await touch.down(tester.getCenter(carousel), timeStamp: now());
        for (var i = 0; i < 4; i++) {
          await tester.pump(frame);
          await touch.moveBy(const Offset(-24, 0), timeStamp: now());
        }
        await tester.pump(const Duration(milliseconds: 120));
        final heldX = tester.getTopLeft(card).dx;
        await touch.up(timeStamp: now());
        for (final delta in frames) {
          await tester.pump(delta);
        }
        return (heldX - tester.getTopLeft(card).dx) % cycle;
      }

      final reference = await releaseTravel(List.filled(21, frame));
      final missed = await releaseTravel([frame * 6, frame * 15]);
      expect(reference, greaterThan(3));
      expect(missed, closeTo(reference, .02));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  for (final demo in [Demo.input, Demo.searchField]) {
    testWidgets('${demo.title} shifts after the keyboard finishes opening', (
      tester,
    ) async {
      _usePhoneViewport(tester);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final entry = find.byKey(ValueKey('catalog-${demo.name}'));
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      await tester.pumpAndSettle();

      Future<void> keyboardVisible(bool visible) async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'dev.heroui.example/input_keyboard',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('visibility', visible),
          ),
          (_) {},
        );
      }

      final editor = find.byType(EditableText).hitTestable().first;
      final restingY = tester.getCenter(editor).dy;
      final variants = find.byTooltip('Show variants');
      final variantsY = tester.getCenter(variants).dy;
      await keyboardVisible(false);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      expect(tester.getCenter(editor).dy, restingY);
      await keyboardVisible(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 125));
      expect(tester.getCenter(editor).dy, closeTo(restingY - 65.55, .01));
      await tester.pump(const Duration(milliseconds: 125));
      expect(tester.getCenter(editor).dy, closeTo(restingY - 131.1, .01));
      expect(tester.getCenter(variants).dy, variantsY);
      await keyboardVisible(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.getCenter(editor).dy, restingY);
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
  }

  testWidgets(
    'SearchField preview clears while focused and reopens the dismissed keyboard',
    (tester) async {
      _usePhoneViewport(tester);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final entry = find.byKey(const ValueKey('catalog-searchField'));
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry.hitTestable());
      await tester.pumpAndSettle();

      final editor = find.byType(EditableText).hitTestable().first;
      final focus = tester.widget<EditableText>(editor).focusNode;
      final restingY = tester.getCenter(editor).dy;
      await tester.enterText(editor, 'garden');
      await tester.tapAt(const Offset(200, 180));
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);

      await tester.enterText(editor, 'garden');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getCenter(editor).dy, closeTo(restingY - 131.1, .01));
      final clear = find.bySemanticsLabel('Clear search').hitTestable();
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(clear, findsNothing);
      expect(focus.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.enterText(editor, 'garden');
      await tester.tapAt(const Offset(200, 180));
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.widget<EditableText>(editor).controller.text, 'garden');

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(tester.getCenter(editor).dy, restingY);

      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(clear, findsNothing);
      expect(focus.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('iOS autofocus follows the start of the sheet presentation', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('catalog-bottomSheet'));
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    final trigger = find.text('Bottom sheet with autofocus input');
    await tester.ensureVisible(trigger);
    await tester.pumpAndSettle();
    await tester.tap(trigger.hitTestable());
    await tester.pumpAndSettle();

    for (var presentation = 0; presentation < 2; presentation++) {
      await tester.tap(trigger.hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final editor = tester.widget<EditableText>(find.byType(EditableText));
      expect(editor.focusNode.hasFocus, isFalse);

      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump();
      expect(editor.focusNode.hasFocus, isTrue);
      expect(
        ModalRoute.of(editor.focusNode.context!)?.animation?.status,
        AnimationStatus.forward,
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('Send code').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsNothing);
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('the keyboard avoiding toast keeps its sample buttons in place', (
    tester,
  ) async {
    await _openBooleanPreview(tester, Demo.toast, variant: 'Keyboard avoiding');
    final show = find.widgetWithText(HeroButton, 'Show toast');
    final toggle = find.widgetWithText(HeroButton, 'Toggle keyboard');
    final editor = find.byType(HeroInput);
    final initial = tester.getRect(show);
    expect(tester.getSize(editor).height, closeTo(40, .01));

    await tester.tap(show);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    expect(tester.getRect(show), initial);
    final close = find.text('Close').hitTestable();
    expect(tester.getBottomLeft(close).dy, lessThan(574));
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('a repeated Toast placement keeps the pending edge change', (
    tester,
  ) async {
    await _openBooleanPreview(
      tester,
      Demo.toast,
      variant: 'Placement variants',
    );
    final topButton = find.text('Top toast').hitTestable();
    final bottomButton = find.text('Bottom toast').hitTestable();
    final bottomToast = find.text('No credits left');
    final close = find.text('Close').hitTestable();

    await tester.tap(topButton);
    await tester.pumpAndSettle();
    await tester.tap(bottomButton);
    await tester.pump(const Duration(milliseconds: 100));
    expect(bottomToast, findsNothing);

    await tester.tap(bottomButton);
    await tester.pump();
    expect(bottomToast, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(bottomToast.hitTestable(), findsOneWidget);

    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(bottomToast, findsNothing);
  });

  testWidgets('shows content-sized sheets and stacked toast motion', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    tester.view.display.refreshRate = 60;
    addTearDown(tester.view.display.resetRefreshRate);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();

    Future<void> open(String demo) async {
      final component = find.byKey(ValueKey('catalog-$demo'));
      await tester.ensureVisible(component);
      await tester.pump();
      await tester.tap(component);
      await tester.pumpAndSettle();
    }

    await open('bottomSheet');
    await tester.tap(find.text('Basic bottom sheet').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Keep yourself safe').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Later').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Keep yourself safe'), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await open('toast');
    await tester.tap(find.text('Default toast').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Join a team').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Success toast').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Join a team'), findsNothing);
    final newer = find.text('Plan upgraded');
    expect(newer.hitTestable(), findsOneWidget);
    await tester.drag(newer, const Offset(0, -88));
    await tester.pumpAndSettle();
    expect(newer, findsNothing);
    expect(find.text('Join a team').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Hide all toasts').hitTestable());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Placement variants').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top toast').hitTestable());
    await tester.pumpAndSettle();
    final topToast = find.text('Plan upgraded');
    final bottomToast = find.text('No credits left');
    expect(topToast.hitTestable(), findsOneWidget);
    await tester.tap(find.text('Bottom toast').hitTestable());
    await tester.pump();
    expect(topToast.hitTestable(), findsNothing);
    expect(bottomToast, findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(bottomToast.hitTestable(), findsOneWidget);
    await tester.tap(find.text('Hide all toasts').hitTestable());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Different content sizes').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Medium toast').hitTestable());
    await tester.pumpAndSettle();
    final payment = find.text('Payment successful');
    expect(tester.getTopLeft(payment).dx, 28);
    await tester.tap(find.text('Close').hitTestable());
    await tester.pumpAndSettle();
    expect(payment, findsNothing);

    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom toasts').hitTestable());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Achievement toast').hitTestable());
    await tester.pump();
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 650));
    final achievement = find.text('New achievement!');
    final flame = find.byIcon(
      const IconData(0xf313, fontFamily: 'PreviewIonicons'),
    );
    expect(achievement.hitTestable(), findsOneWidget);
    expect(tester.getSize(flame), const Size.square(48));
    final firstParticle = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration ==
              const BoxDecoration(
                color: Color(0x99f54900),
                shape: BoxShape.circle,
              ),
    );
    final opacity = find
        .ancestor(of: firstParticle, matching: find.byType(Opacity))
        .first;
    double particleOpacity() => tester.widget<Opacity>(opacity).opacity;

    expect(particleOpacity(), closeTo(.9296875, .001));
    // Late frames complete one leg before starting the next.
    await tester.pump(const Duration(milliseconds: 250));
    expect(particleOpacity(), 1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(particleOpacity(), closeTo(.96875, .001));
    await tester.pump(const Duration(milliseconds: 750));
    expect(particleOpacity(), 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(particleOpacity(), closeTo(.03125, .001));

    final hold = await tester.startGesture(tester.getCenter(flame));
    await tester.pump(const Duration(milliseconds: 3150));
    await tester.pumpAndSettle();
    expect(achievement, findsNothing);
    await hold.up();

    await tester.tap(find.text('Load data').hitTestable());
    await tester.pump();
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 650));
    expect(find.text('Loading...').hitTestable(), findsOneWidget);
    final loaded = find.text('Loaded successfully');
    await tester.pump(const Duration(milliseconds: 1200));
    for (var frame = 0; frame < 20 && loaded.evaluate().isEmpty; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(loaded, findsOneWidget);
    final capsule = find.byKey(const ValueKey('loading-toast-capsule'));
    final badge = find.byKey(const ValueKey('loading-toast-status'));
    final spinner = find.descendant(
      of: badge,
      matching: find.byType(HeroSpinner),
    );
    final ringFade = find.descendant(
      of: spinner,
      matching: find.byType(FadeTransition),
    );
    final check = find.descendant(of: badge, matching: find.byType(Icon));
    final success = HeroTheme.of(tester.element(badge)).success;
    expect(
      (tester.widget<DecoratedBox>(badge).decoration as BoxDecoration).color,
      success.withValues(alpha: .1),
    );
    expect(check, findsOneWidget);
    expect(tester.widget<FadeTransition>(ringFade).opacity.value, 1);
    final captionWidth = tester.getSize(loaded).width;
    expect(tester.getSize(capsule).width, 130);
    expect(
      tester.getTopRight(loaded).dx,
      greaterThan(tester.getTopRight(capsule).dx),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester.widget<FadeTransition>(ringFade).opacity.value,
      closeTo(.5, .01),
    );
    expect(check, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 150));
    expect(ringFade, findsNothing);
    // The second spring frame adds 64 ms even though the spinner fade has ended.
    expect(tester.getSize(capsule).width, closeTo(178.6866, .01));
    expect(tester.getSize(loaded).width, captionWidth);
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 500));
    expect(tester.getSize(capsule).width, 200);
    expect(loaded.hitTestable(), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    final load = find.text('Load data').hitTestable();
    await tester.tap(load);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Hide all toasts').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(load);
    await tester.pump();
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 1090));
    expect(find.text('Loading...').hitTestable(), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 15));
    expect(loaded, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start upload').hitTestable());
    await tester.pump();
    const displayFrame = Duration(microseconds: 16667);
    for (var frame = 0; frame < 3; frame++) {
      await tester.pump(displayFrame);
    }
    expect(find.text('Uploading... 0%'), findsOneWidget);
    await tester.pump(displayFrame);
    expect(find.text('Uploading... 1%'), findsOneWidget);

    final track = find.byKey(const ValueKey('upload-toast-track'));
    final fill = find.byKey(const ValueKey('upload-toast-fill'));
    final trackWidth = tester.getSize(track).width;
    for (var frame = 4; frame < 102; frame++) {
      await tester.pump(displayFrame);
    }
    expect(find.text('Uploading... 50%').hitTestable(), findsOneWidget);
    expect(tester.getSize(fill).width / trackWidth, closeTo(.15, .025));

    for (var frame = 102; frame < 201; frame++) {
      await tester.pump(displayFrame);
    }
    expect(find.text('Uploading... 99%').hitTestable(), findsOneWidget);
    await tester.pump(displayFrame);
    expect(find.text('Upload complete!').hitTestable(), findsOneWidget);
    expect(tester.getSize(fill).width, lessThan(trackWidth));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getSize(fill).width, trackWidth);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(track, findsNothing);

    final upload = find.text('Start upload').hitTestable();
    await tester.tap(upload);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Hide all toasts').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 615));
    expect(track, findsNothing);
    await tester.tap(upload);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 19));
    expect(find.text('Uploading... 27%'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('Uploading... 0%'), findsOneWidget);

    // The first upload reaches 100% before the second upload finishes.
    await tester.pump(const Duration(milliseconds: 2418));
    expect(find.text('Upload complete!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 36));
    expect(find.text('Uploading... 73%'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Upload complete!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 510));
    await tester.pumpAndSettle();
    expect(track, findsNothing);
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('Android upload preview uses the native update cadence', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    tester.view.display.refreshRate = 60;
    addTearDown(tester.view.display.resetRefreshRate);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final toast = find.byKey(const ValueKey('catalog-toast'));
    await tester.ensureVisible(toast);
    await tester.pump();
    await tester.tap(toast);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom toasts').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start upload').hitTestable());
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 132));
    expect(find.text('Uploading... 0%'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2));
    expect(find.text('Uploading... 1%'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3275));
    expect(find.text('Uploading... 50%'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'ControlField examples preserve toggle, compact, and validation states',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final entry = find.byKey(const ValueKey('catalog-controlField'));
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry.hitTestable());
      await tester.pumpAndSettle();

      Future<void> choose(String label) async {
        await tester.tap(find.byTooltip('Show variants'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).hitTestable());
        await tester.pumpAndSettle();
      }

      Finder row(String label) => find
          .byWidgetPredicate(
            (widget) => widget is HeroControlField && widget.label == label,
          )
          .hitTestable();
      HeroControlField field(String label) => tester.widget(row(label));
      Future<void> tapRow(String label) async {
        await tester.tap(row(label));
        await tester.pumpAndSettle();
      }

      await choose('Disabled state');
      const active = 'Two-factor authentication';
      const biometric = 'Biometric authentication';
      expect(field(active).value, isTrue);
      expect(field(biometric).value, isTrue);
      await tapRow(active);
      expect(field(active).value, isFalse);
      await tapRow(biometric);
      expect(field(biometric).value, isTrue);

      await choose('Inline compact layout');
      expect(field('Free Shipping').value, isTrue);
      expect(field('In Stock').value, isFalse);
      expect(field('On Sale').value, isTrue);
      expect(field('Best Seller').value, isTrue);
      final checkbox = find.descendant(
        of: row('Free Shipping'),
        matching: find.byType(HeroCheckboxIndicator),
      );
      expect(tester.getSize(checkbox), const Size.square(20));

      await choose('Validation & error states');
      const terms = 'I agree to the terms and conditions';
      const privacy = 'Accept Privacy Policy';
      const sharing = 'Share usage data';
      final privacyCheckbox = find.descendant(
        of: row(privacy),
        matching: find.byType(HeroCheckboxIndicator),
      );
      final privacyError = find.text(
        'Please accept the privacy policy to continue',
      );
      final accepted = find.text('The privacy policy has been accepted');
      final semantics = tester.ensureSemantics();
      await tester.pump();
      String privacyHint() =>
          tester.getSemantics(row(privacy)).getSemanticsData().hint;
      expect(field(terms).invalid, isTrue);
      expect(field(terms).requiredField, isTrue);
      expect(field(privacy).requiredField, isFalse);
      expect(
        tester.widget<HeroCheckboxIndicator>(privacyCheckbox).invalid,
        isFalse,
      );
      expect(privacyError, findsOneWidget);
      expect(privacyHint(), 'Please accept the privacy policy to continue');
      await tester.tap(row(privacy));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(privacyError, findsOneWidget);
      expect(accepted, findsOneWidget);
      expect(privacyHint(), 'The privacy policy has been accepted');
      semantics.dispose();
      await tester.pumpAndSettle();
      expect(privacyError, findsNothing);
      await tapRow(terms);
      expect(field(terms).invalid, isFalse);

      await tapRow(sharing);
      final control = find.descendant(
        of: row(sharing),
        matching: find.byType(HeroSwitchIndicator),
      );
      final warning = find.text('Warning: This will share your usage patterns');
      final help = find.text(
        'Help improve our product by sharing anonymous usage data and improving our products.',
      );
      expect(
        tester.getTopLeft(warning).dy,
        greaterThan(tester.getBottomLeft(help).dy),
      );
      expect(
        tester.getCenter(control).dy,
        lessThan(tester.getTopLeft(warning).dy),
      );
      await tapRow(sharing);
      expect(warning, findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'custom RadioGroup indicators follow their demo layout and motion',
    (tester) async {
      _usePhoneViewport(tester);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final entry = find.byKey(const ValueKey('catalog-radio'));
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry.hitTestable());
      await tester.pumpAndSettle();

      Future<void> choose(String label) async {
        await tester.tap(find.byTooltip('Show variants'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).hitTestable());
        await tester.pumpAndSettle();
      }

      Finder row(String label) => find.widgetWithText(HeroRadio<int>, label);
      Finder indicator(String label) => find.descendant(
        of: row(label),
        matching: find.byType(HeroRadioIndicator),
      );

      await choose('Custom Indicator Background');
      expect(
        tester.getSemantics(row('Medium Priority')).flagsCollection.isChecked,
        CheckedState.isTrue,
      );
      semantics.dispose();
      expect(
        tester.getSize(indicator('Medium Priority')),
        const Size.square(32),
      );
      expect(
        tester
            .widget<Text>(find.text('Priority Level').hitTestable())
            .style
            ?.fontWeight,
        defaultTargetPlatform == TargetPlatform.android
            ? FontWeight.w400
            : FontWeight.w600,
      );

      await choose('Custom Indicator Thumb');
      final push = find.text('Push Notifications').hitTestable();
      final pushIndicator = indicator('Push Notifications');
      expect(
        tester.getCenter(pushIndicator).dx,
        lessThan(tester.getTopLeft(push).dx),
      );

      await tester.tap(push);
      await tester.pump();
      final bolt = find.descendant(
        of: pushIndicator,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.endsWith(
                '/radio-thunderbolt-fill.png',
              ),
        ),
      );
      expect(bolt, findsOneWidget);
      final entering = tester.getCenter(bolt).dy;
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getCenter(bolt).dy, greaterThan(entering));
      await tester.pumpAndSettle();
      expect(tester.getCenter(bolt), tester.getCenter(pushIndicator));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'RadioGroup shipping, sizes, and plans follow their native selection states',
    (tester) async {
      _usePhoneViewport(tester);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final entry = find.byKey(const ValueKey('catalog-radio'));
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry.hitTestable());
      await tester.pumpAndSettle();

      Future<void> choose(String label) async {
        await tester.tap(find.byTooltip('Show variants'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).hitTestable());
        await tester.pumpAndSettle();
      }

      Finder row(String label) => find.widgetWithText(HeroRadio<int>, label);
      bool checked(String label) =>
          tester.getSemantics(row(label)).flagsCollection.isChecked ==
          CheckedState.isTrue;
      Future<void> tapRow(String label) async {
        await tester.tap(row(label).hitTestable());
        await tester.pumpAndSettle();
      }

      await choose('Start indicator alignment');
      expect(find.text(r'$24.99'), findsOneWidget);
      expect(checked('Standard Shipping'), isTrue);
      BorderRadiusGeometry shippingRadius(String label) {
        final surface = find.descendant(
          of: row(label),
          matching: find.byType(HeroSurface),
        );
        return (tester.widget<HeroSurface>(surface).shape!
                as RoundedRectangleBorder)
            .borderRadius;
      }

      expect(shippingRadius('Standard Shipping'), BorderRadius.circular(16));
      await tapRow('Express Shipping');
      expect(checked('Express Shipping'), isTrue);
      final expressPrice = find.text(r'$9.99');
      expect(
        tester.widget<Text>(expressPrice).style!.color,
        HeroTheme.of(tester.element(expressPrice)).accent,
      );
      await tapRow('Standard Shipping');
      expect(
        shippingRadius('Standard Shipping'),
        BorderRadius.circular(
          defaultTargetPlatform == TargetPlatform.android ? 0 : 16,
        ),
      );

      await choose('Inline Radio Options');
      expect(find.text('XL'), findsNothing);
      expect(checked('M'), isTrue);
      final large = row('L');
      final largeIndicator = find.descendant(
        of: large,
        matching: find.byType(HeroRadioIndicator),
      );
      expect(tester.getCenter(largeIndicator).dy, tester.getCenter(large).dy);
      await tapRow('L');
      expect(checked('L'), isTrue);

      await choose('RadioGroup States');
      final error = find.text(
        'Enterprise plan is not available in your region!',
      );
      expect(error, findsNothing);
      await tapRow('Pro Plan');
      expect(checked('Basic Plan'), isTrue);
      final proIndicator = find.descendant(
        of: row('Pro Plan'),
        matching: find.byType(HeroRadioIndicator),
      );
      expect(
        tester
            .widget<Opacity>(
              find
                  .descendant(of: proIndicator, matching: find.byType(Opacity))
                  .first,
            )
            .opacity,
        1,
      );
      final enterprise = row('Enterprise Plan');
      final card = find.ancestor(
        of: enterprise,
        matching: find.byType(HeroSurface),
      );
      final initialHeight = tester.getSize(card).height;
      final initialTop = tester.getTopLeft(card).dy;
      await tester.tap(enterprise);
      await tester.pump();
      final expandedHeight = tester.getSize(card).height;
      expect(expandedHeight, greaterThan(initialHeight));
      expect(tester.getTopLeft(card).dy, initialTop);
      await tester.pump(const Duration(milliseconds: 125));
      expect(find.text('Not available in your region'), findsOneWidget);
      final movingTop = tester.getTopLeft(card).dy;
      await tester.pumpAndSettle();
      expect(movingTop, lessThan(initialTop));
      expect(tester.getTopLeft(card).dy, lessThan(movingTop));
      expect(tester.getSize(card).height, expandedHeight);
      expect(checked('Enterprise Plan'), isTrue);
      expect(find.text('Not available in your region'), findsNothing);
      expect(error, findsOneWidget);
      await tapRow('Basic Plan');
      expect(error, findsNothing);
      expect(tester.getSize(card).height, initialHeight);

      const frame = Duration(milliseconds: 16);
      await tester.tap(enterprise);
      await tester.pump();
      await tester.tap(row('Basic Plan'));
      await tester.pump(frame);
      expect(tester.getTopLeft(card).dy, closeTo(initialTop, .01));

      await tester.tap(enterprise);
      await tester.pump(frame);
      expect(checked('Enterprise Plan'), isTrue);
      expect(tester.getTopLeft(card).dy, closeTo(initialTop, .01));
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        tester.getTopLeft(card).dy,
        closeTo(initialTop - (expandedHeight - initialHeight) / 4, .05),
      );
      await tester.pumpAndSettle();
      semantics.dispose();
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'OTP validation retains the error through edits until success',
    (tester) async {
      _usePhoneViewport(tester);
      await tester.pumpWidget(const GalleryApp(useNativePreview: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Components'));
      await tester.pumpAndSettle();
      final entry = find.byKey(const ValueKey('catalog-inputOtp'));
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show variants'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('With Validation').hitTestable());
      await tester.pumpAndSettle();

      final editor = find.byType(EditableText).hitTestable();
      final submit = find.widgetWithText(HeroButton, 'Submit').hitTestable();
      final error = find.text('The code you entered is incorrect.');
      Future<void> settleFeedback() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> edit(String value) async {
        await tester.enterText(editor, value);
        await settleFeedback();
      }

      final otp = find.byType(HeroInputOtp).hitTestable();
      final restingBounds = tester.getRect(otp);
      await edit('246810');
      tester.view.viewInsets = const FakeViewPadding(bottom: 270);
      addTearDown(tester.view.resetViewInsets);
      await settleFeedback();
      expect(tester.getRect(otp), restingBounds);
      tester.view.resetViewInsets();
      await settleFeedback();
      await tester.tap(submit);
      await settleFeedback();
      expect(error, findsOneWidget);

      await edit('24681');
      expect(error, findsOneWidget);
      await tester.tap(submit);
      await settleFeedback();
      expect(find.text('Incomplete Code'), findsOneWidget);
      expect(error, findsOneWidget);

      await edit('123456');
      expect(error, findsOneWidget);
      await tester.tap(submit);
      await settleFeedback();
      expect(find.text('Verification Successful'), findsOneWidget);
      expect(error, findsNothing);
      expect(tester.widget<EditableText>(editor).controller.text, isEmpty);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('the alphabetic OTP uses the native caption spacing', (
    tester,
  ) async {
    await _openBooleanPreview(tester, Demo.inputOtp, variant: 'With Pattern');
    final label = tester.getRect(find.byType(HeroLabel));
    final description = tester.getRect(find.byType(HeroDescription));
    final otp = tester.getRect(find.byType(HeroInputOtp));

    expect(label.left, otp.left);
    expect(description.left, otp.left);
    expect(description.top - label.bottom, closeTo(4, .01));
    expect(otp.top - description.bottom, closeTo(12, .01));
  });

  for (final (variant, delay) in [
    ('Basic', const Duration(seconds: 1)),
    ('Custom Styles', const Duration(milliseconds: 750)),
  ]) {
    testWidgets('OTP $variant keeps every completion deadline', (tester) async {
      await _openBooleanPreview(tester, Demo.inputOtp, variant: variant);
      final editor = find.byType(EditableText).hitTestable();
      String code() => tester.widget<EditableText>(editor).controller.text;
      Future<void> edit(String value) async {
        await tester.enterText(editor, value);
        await tester.pump();
      }

      const editDelay = Duration(milliseconds: 200);
      const lastFrame = Duration(milliseconds: 1);
      await edit('123456');
      await tester.pump(editDelay);
      await edit('12345');
      await tester.pump(delay - editDelay - lastFrame);
      expect(code(), '12345');
      await tester.pump(lastFrame);
      expect(code(), isEmpty);

      await edit('123456');
      await tester.pump(editDelay);
      await edit('123457');
      await tester.pump(delay - editDelay);
      expect(code(), isEmpty);

      await edit('1');
      await tester.pump(editDelay - lastFrame);
      expect(code(), '1');
      await tester.pump(lastFrame);
      expect(code(), isEmpty);
    });
  }

  testWidgets('OTP variants match the native clipboard and pattern rules', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    final messenger = tester.binding.defaultBinaryMessenger;
    var clipboard = '';
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return {'text': clipboard};
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('catalog-inputOtp'));
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry.hitTestable());
    await tester.pumpAndSettle();

    final editor = find.byType(EditableText).hitTestable();
    String readCode() => tester.widget<EditableText>(editor).controller.text;
    Future<void> paste(String text) async {
      clipboard = text;
      await tester
          .state<EditableTextState>(editor)
          .pasteText(SelectionChangedCause.toolbar);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await tester.tap(editor);
    await tester.pump();
    await paste('Verify 379125 now');
    expect(readCode(), isEmpty);
    await paste('531-742');
    expect(readCode(), isEmpty);
    await paste('814265 is your code');
    expect(readCode(), '814265');
    expect(find.text('Code: 814265'), findsOneWidget);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('With Pattern').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(editor);
    await tester.pump();
    for (final value in ['A', 'AB']) {
      tester.testTextInput.enterText(value);
      await tester.pump();
    }
    expect(readCode(), 'AB');
    await paste('CDEF');
    expect(readCode(), isEmpty);

    for (final value in ['A', 'AB', 'AB6', 'ABC', 'ABCD', 'ABCDE', 'ABCDEF']) {
      tester.testTextInput.enterText(value);
      await tester.pump();
      if (value == 'AB6') expect(readCode(), 'AB');
    }
    expect(readCode(), 'ABCDEF');
    expect(find.text('Code: ABCDEF'), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  Future<void> openScrollableSheet(WidgetTester tester, String variant) async {
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final component = find.byKey(const ValueKey('catalog-bottomSheet'));
    await tester.ensureVisible(component);
    await tester.tap(component);
    await tester.pumpAndSettle();

    tester
        .widget<PageView>(find.byKey(const ValueKey('variant-pages')))
        .controller!
        .jumpToPage(nativeCatalogVariants[Demo.bottomSheet]!.indexOf(variant));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(HeroButton, variant).hitTestable());
    await tester.pumpAndSettle();
  }

  testWidgets(
    'the Android live sheet moves its content after direct drag capture',
    (tester) async {
      _usePhoneViewport(tester);
      await openScrollableSheet(tester, 'Animated with the sheet');

      final title = find.text('Live sheet values');
      final bar = find.descendant(
        of: find
            .ancestor(
              of: find.text('Sheet height'),
              matching: find.byType(Column),
            )
            .first,
        matching: find.byType(FractionallySizedBox),
      );
      final arrow = find.descendant(
        of: find
            .ancestor(
              of: find.text(
                'Points right at the first detent and turns as you drag up.',
              ),
              matching: find.byType(Row),
            )
            .first,
        matching: find.byType(Transform),
      );
      final originalTop = tester.getTopLeft(title).dy;
      final start = Offset(201, originalTop + 230);
      final drag = await tester.startGesture(start);
      for (final (step, distance) in [
        6.0,
        9.0,
        17.0,
        32.0,
        57.0,
        95.0,
        247.0,
      ].indexed) {
        await drag.moveTo(
          start - Offset(0, distance),
          timeStamp: Duration(milliseconds: (step + 1) * 120),
        );
        await tester.pump();
        final movement = distance <= 57 ? 0.0 : distance - 57;
        final detent = .5 + movement / 874;
        expect(
          tester.getTopLeft(title).dy,
          closeTo(originalTop - movement, .01),
        );
        expect(
          HeroBottomSheet.motionOf(tester.element(title)).detent,
          closeTo(detent, .001),
        );
        expect(
          tester.widget<FractionallySizedBox>(bar).widthFactor,
          closeTo(detent, .001),
        );
        expect(
          tester.widget<Transform>(arrow).transform.entry(1, 0),
          closeTo(math.sin((detent - .5) / .2 * math.pi / 2), .001),
        );
      }

      await drag.up(timeStamp: const Duration(milliseconds: 1100));
      await tester.pumpAndSettle();
      expect(HeroBottomSheet.motionOf(tester.element(title)).index, 1);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('the terms sheet keeps a full-width rule above its actions', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await openScrollableSheet(tester, 'Sticky header and footer');

    final accept = find.widgetWithText(HeroButton, 'Accept');
    final list = find.ancestor(
      of: find.text('1. Using the service'),
      matching: find.byType(ListView),
    );
    final viewport = tester.getRect(list);
    final rule = find.byType(HeroSeparator).last;
    final footer = tester.getRect(rule);
    final acceptTop = tester.getTopLeft(accept).dy;
    expect(footer.left, closeTo(viewport.left, .01));
    expect(footer.right, closeTo(viewport.right, .01));
    expect(acceptTop - footer.bottom, closeTo(20, .01));
    final scrollbar = find.ancestor(
      of: list,
      matching: find.byType(AndroidScrollIndicator),
    );
    expect(
      tester.widget<AndroidScrollIndicator>(scrollbar).controller,
      tester.widget<ListView>(list).controller,
    );
    final paint = find.descendant(
      of: scrollbar,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint &&
            widget.foregroundPainter is ScrollbarPainter,
      ),
    );
    final indicator =
        tester.widget<CustomPaint>(paint).foregroundPainter!
            as ScrollbarPainter;
    expect(indicator.fadeoutOpacityAnimation.value, 1);
    expect(find.bySemanticsLabel('1. Using the service'), findsOneWidget);

    await tester.drag(list, const Offset(0, -220));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(accept).dy, closeTo(acceptTop, .01));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Android People estimates unseen rows and retains measurements', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await openScrollableSheet(tester, 'List');

    final list = find.ancestor(
      of: find.text('person1@example.com'),
      matching: find.byType(ListView),
    );
    final position = tester.widget<ListView>(list).controller!.position;
    final estimatedExtent = position.extentTotal;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();

    final measuredExtent = position.extentTotal;
    expect(measuredExtent, greaterThan(estimatedExtent));
    position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(position.extentTotal, closeTo(measuredExtent, .01));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS people rows reserve the native text layout pixels', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1206, 2622);
    await openScrollableSheet(tester, 'List');

    expect(
      tester.getSemantics(find.text('People')).flagsCollection.isHeader,
      isTrue,
    );

    final firstEmail = find.text('person1@example.com');
    final thirdEmail = find.text('person3@example.com');
    final list = find.ancestor(of: firstEmail, matching: find.byType(ListView));
    final scale = tester.getRect(list).width / tester.getSize(list).width;
    final separation =
        tester.getTopLeft(thirdEmail).dy - tester.getTopLeft(firstEmail).dy;
    expect(separation / scale, closeTo(129 + 1 / 3, .02));
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('the sheet navigator preserves layout across stacked detents', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();

    Future<void> tap(String label) async {
      await tester.tap(find.text(label).hitTestable());
      await tester.pumpAndSettle();
    }

    await tap('Components');
    final entry = find.byKey(const ValueKey('catalog-bottomSheet'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    const variant = 'Sheets as navigation screens';
    tester
        .widget<PageView>(find.byKey(const ValueKey('variant-pages')))
        .controller!
        .jumpToPage(nativeCatalogVariants[Demo.bottomSheet]!.indexOf(variant));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(HeroButton, variant).hitTestable());
    await tester.pumpAndSettle();

    await tap('Open details sheet');
    final detailsMessage = find.textContaining('This sheet is a route.');
    final openFilters = find.widgetWithText(HeroButton, 'Open filters on top');
    expect(
      tester.getTopLeft(openFilters).dy -
          tester.getBottomLeft(detailsMessage).dy,
      24,
    );
    await tap('Open filters on top');
    final barriers = tester.widgetList<ModalBarrier>(find.byType(ModalBarrier));
    expect(
      barriers
          .map((barrier) => barrier.color?.a ?? 0)
          .where((alpha) => alpha > 0),
      [.5],
    );
    final filterMessage = find.textContaining(
      'A sheet route with two detents.',
    );
    final slider = find.byType(HeroSlider);
    final expand = find.widgetWithText(HeroButton, 'Expand');

    void expectTrackGaps() {
      final center = tester.getCenter(slider).dy;
      expect(center - tester.getBottomLeft(filterMessage).dy, 34);
      expect(tester.getTopLeft(expand).dy - center, 34);
    }

    expectTrackGaps();
    final initialY = tester.getCenter(slider).dy;
    await tap('Expand');
    expect(tester.getCenter(slider).dy, lessThan(initialY - 300));
    expectTrackGaps();
    await tester.tapAt(tester.getCenter(slider) + const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<HeroSlider>(slider).value, greaterThan(60));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(openFilters.hitTestable(), findsOneWidget);
    await tap('Close');
    expect(find.text('Open details sheet').hitTestable(), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('the OTP sheet verifies a full code and limits resends', (
    tester,
  ) async {
    _usePhoneViewport(tester);
    await tester.pumpWidget(const GalleryApp(useNativePreview: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Components'));
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey('catalog-inputOtp'));
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('With bottom sheet').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bottom sheet with OTP input').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Verify your phone number').hitTestable(), findsOneWidget);
    final otp = find.byType(HeroInputOtp);
    final verify = find.widgetWithText(HeroButton, 'Verify Code');
    expect(
      tester.getRect(verify).top - tester.getRect(otp).bottom,
      closeTo(32, .01),
    );
    expect(tester.widget<HeroButton>(verify).onPressed, isNull);

    final editor = find.byType(EditableText).hitTestable();
    String code() => tester.widget<EditableText>(editor).controller.text;
    await tester.enterText(editor, '123456');
    await tester.pump();
    expect(find.text('Verifying...'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(editor, '123457');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 350));
    expect(find.text('Phone verified').hitTestable(), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(editor, '12345');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(code(), isEmpty);
    expect(tester.widget<HeroButton>(verify).onPressed, isNull);
    await tester.enterText(editor, '1');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(code(), isEmpty);

    await tester.tap(find.text('Resend').hitTestable());
    await tester.pump();
    expect(find.text('Resend in 60s').hitTestable(), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Resend in 59s').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('OTP verification survives dismissing and reopening its sheet', (
    tester,
  ) async {
    final dispatcher = tester.platformDispatcher;
    dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    await _openBooleanPreview(
      tester,
      Demo.inputOtp,
      variant: 'With bottom sheet',
    );
    final trigger = find.text('Bottom sheet with OTP input').hitTestable();
    final editor = find.byType(EditableText).hitTestable();
    Future<void> openSheet() async {
      await tester.tap(trigger);
      await tester.pumpAndSettle();
    }

    Future<void> dismissSheet() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(trigger, findsOneWidget);
    }

    String code() => tester.widget<EditableText>(editor).controller.text;

    await openSheet();
    await tester.enterText(editor, '123456');
    await tester.pump();
    expect(find.text('Verifying...'), findsOneWidget);
    await tester.tap(find.text('Resend').hitTestable());
    await tester.pump();
    expect(find.text('Resend in 60s'), findsOneWidget);

    await dismissSheet();
    await openSheet();
    expect(code(), isEmpty);
    expect(find.text('Resend'), findsOneWidget);
    expect(find.text('Verifying...'), findsOneWidget);

    await dismissSheet();
    await tester.pump(const Duration(milliseconds: 1500));
    await _pumpDisplayFrames(tester, const Duration(milliseconds: 250));
    expect(find.text('Phone verified').hitTestable(), findsOneWidget);
    expect(trigger, findsOneWidget);

    await openSheet();
    await tester.enterText(editor, '1');
    await tester.pump();
    await tester.enterText(editor, '12');
    await tester.pump();
    expect(code(), '12');
    await tester.pump(const Duration(seconds: 2));
    expect(code(), isEmpty);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));
}
