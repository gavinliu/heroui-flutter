import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  final routes = <String, TransitionRoute<void> Function(BuildContext)>{
    'dialog': (context) => HeroDialog.contentRoute<void>(
      context,
      backdropBuilder: (context, _) => _motionProbe(context),
      builder: (_) => const HeroDialogSurface(child: HeroFieldError('Invalid')),
    ),
    'popover': (context) => HeroPopover.route<void>(
      context,
      presentation: HeroPopoverPresentation.anchored,
      overlay: Builder(builder: _motionProbe),
      builder: (_, _) => const HeroFieldError('Invalid'),
    ),
    'bottom sheet': (context) => HeroBottomSheet.route<void>(
      context,
      builder: (_, _) => const HeroFieldError('Invalid'),
    ),
  };

  for (final MapEntry(key: name, value: createRoute) in routes.entries) {
    testWidgets('a $name preserves its trigger scope’s reduced motion', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      late TransitionRoute<void> route;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: true, size: const Size(320, 640)),
                child: Builder(
                  builder: (context) => TextButton(
                    onPressed: () {
                      route = createRoute(context);
                      Navigator.of(context).push(route);
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      expect(route.transitionDuration, Duration.zero);

      final message = find.text('Invalid');
      expect(MediaQuery.disableAnimationsOf(tester.element(message)), isTrue);
      final fades = find.ancestor(
        of: message,
        matching: find.byType(FadeTransition),
      );
      expect(tester.widget<FadeTransition>(fades.first).opacity.value, 1);
      expect(MediaQuery.sizeOf(tester.element(message)), const Size(420, 800));
      if (name != 'bottom sheet') {
        expect(find.text('Reduced backdrop'), findsOneWidget);
      }

      tester.view.physicalSize = const Size(460, 820);
      await tester.pumpAndSettle();
      expect(MediaQuery.sizeOf(tester.element(message)), const Size(460, 820));
    });
  }

  testWidgets('disabling dialog motion leaves its content motion available', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroDialog(
            isDefaultOpen: true,
            motion: const HeroDialogMotion(enabled: false),
            triggerBuilder: (_, _) => const SizedBox.shrink(),
            builder: (_, _) =>
                const HeroDialogSurface(child: HeroFieldError('Invalid')),
          ),
        ),
      ),
    );
    await tester.pump();
    final message = find.text('Invalid');
    expect(MediaQuery.disableAnimationsOf(tester.element(message)), isFalse);
    final fades = find.ancestor(
      of: message,
      matching: find.byType(FadeTransition),
    );
    expect(tester.widget<FadeTransition>(fades.first).opacity.value, 0);
    await tester.pumpAndSettle();
  });

  testWidgets('an open dialog still follows Navigator motion settings', (
    tester,
  ) async {
    final reduceMotion = ValueNotifier(true);
    addTearDown(reduceMotion.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => ValueListenableBuilder<bool>(
          valueListenable: reduceMotion,
          child: child,
          builder: (context, reduced, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
        ),
        home: Scaffold(
          body: HeroDialog(
            isDefaultOpen: true,
            triggerBuilder: (_, _) => const SizedBox.shrink(),
            builder: (_, _) =>
                const HeroDialogSurface(child: HeroFieldError('Invalid')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final message = find.text('Invalid');
    expect(MediaQuery.disableAnimationsOf(tester.element(message)), isTrue);
    reduceMotion.value = false;
    await tester.pumpAndSettle();
    expect(MediaQuery.disableAnimationsOf(tester.element(message)), isFalse);
  });
}

Widget _motionProbe(BuildContext context) => Text(
  MediaQuery.disableAnimationsOf(context)
      ? 'Reduced backdrop'
      : 'Animated backdrop',
);
