import 'package:flutter/foundation.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart';

void main() {
  testWidgets(
    'Gallery exposes a runnable demo for each public building block',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const GalleryApp());
      for (final (name, widgetType) in [
        ('pressable', HeroPressableFeedback),
        ('spinner', HeroSpinner),
        ('closeButton', HeroCloseButton),
        ('surface', HeroSurface),
        ('label', HeroLabel),
        ('input', HeroInput),
        ('description', HeroDescription),
        ('fieldError', HeroFieldError),
      ]) {
        final entry = find.byKey(ValueKey('catalog-$name'));
        // Fixed pumps also work while the Spinner demo is animating.
        for (var i = 0; entry.evaluate().isEmpty && i < 8; i++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -120),
          );
          await tester.pump(const Duration(milliseconds: 300));
        }
        await tester.ensureVisible(entry);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(entry);
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('detail-scroll')),
            matching: find.byType(widgetType),
          ),
          findsWidgets,
          reason: name,
        );
      }
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets('catalog email clears its validation error when corrected', (
    tester,
  ) async {
    await tester.pumpWidget(const GalleryApp());
    await tester.tap(find.byKey(const ValueKey('catalog-textField')));
    await tester.pumpAndSettle();

    final error = find.text('Enter a valid email address.');
    expect(error, findsOneWidget);
    await tester.enterText(find.text('not-an-email'), 'alex@example.com');
    await tester.pumpAndSettle();

    expect(find.text('alex@example.com'), findsOneWidget);
    expect(error, findsNothing);
  });

  testWidgets('Profile fields are distinct from the Card in light and dark', (
    tester,
  ) async {
    final capture = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: capture, child: const GalleryApp()),
    );
    await tester.tap(find.byKey(const ValueKey('catalog-form')));
    await tester.pumpAndSettle();

    final card = tester.getRect(find.byType(HeroCard));
    final field = tester.getRect(find.byType(HeroTextField).first);
    final cardPoint = card.topRight + const Offset(-28, 16);
    final fieldPoint = field.bottomRight + const Offset(-20, -20);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(capture),
    );
    for (final appearance in ['Light', 'Dark']) {
      await tester.tap(find.byTooltip('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(appearance));
      await tester.pumpAndSettle();
      final fills = await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final data = (await image.toByteData())!;
          int pixel(Offset point) => data.getUint32(
            (point.dy.floor() * image.width + point.dx.floor()) * 4,
          );
          return (pixel(cardPoint), pixel(fieldPoint));
        } finally {
          image.dispose();
        }
      });
      expect(
        fills!.$1,
        isNot(fills.$2),
        reason: 'Separate fills in $appearance',
      );
    }
  });

  testWidgets('wide gallery validates and submits the composed form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GalleryApp());
    await tester.tap(find.byKey(const ValueKey('catalog-form')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('catalog-select')), findsOneWidget);
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Choose a role.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).at(0), 'Alex Rivera');
    await tester.enterText(find.byType(EditableText).at(1), 'alex@example.com');
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Engineer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(
      find.text('Profile saved for Alex Rivera · Engineer'),
      findsOneWidget,
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));

  for (final (platform, width, hasSidebar) in [
    (TargetPlatform.macOS, 600.0, true),
    (TargetPlatform.android, 960.0, false),
    (TargetPlatform.iOS, 960.0, false),
  ]) {
    testWidgets(
      '${platform.name} gallery navigation at $width logical pixels',
      (tester) async {
        tester.view.physicalSize = Size(width, 750);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(const GalleryApp());

        final catalogCard = find.byKey(const ValueKey('catalog-card'));
        final back = find.byTooltip('Back to catalog');
        await tester.tap(catalogCard);
        await tester.pumpAndSettle();

        final cardAction = find.text('Open profile form');
        expect(cardAction.hitTestable(), findsOneWidget);
        if (hasSidebar) {
          expect(catalogCard.hitTestable(), findsOneWidget);
          expect(back, findsNothing);
          expect(
            tester.getRect(catalogCard).right,
            lessThan(tester.getRect(cardAction).left),
          );
        } else {
          expect(catalogCard, findsNothing);
          await tester.tap(back);
          await tester.pumpAndSettle();
          expect(catalogCard.hitTestable(), findsOneWidget);
          expect(cardAction, findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant({platform}),
      skip: kIsWeb,
    );
  }

  testWidgets('narrow catalog navigates back and changes theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GalleryApp());
    await tester.tap(find.byKey(const ValueKey('catalog-card')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('catalog-select')), findsNothing);
    await tester.tap(find.byTooltip('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.tap(find.byTooltip('Back to catalog'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('catalog-select')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
