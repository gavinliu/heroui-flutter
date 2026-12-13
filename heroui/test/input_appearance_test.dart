import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart' show CupertinoTheme, CupertinoThemeData;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui/src/ios_selection_handles.dart';

void main() {
  testWidgets('iOS selection handles paint 16-point tinted circles', (
    tester,
  ) async {
    const tint = Color(0xff71717a);
    const controlsKey = ValueKey('handles');
    final handles = HeroIosSelectionHandles(fontSize: 14);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CupertinoTheme(
          data: const CupertinoThemeData(primaryColor: tint),
          child: Align(
            child: RepaintBoundary(
              key: controlsKey,
              child: ColoredBox(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Builder(
                    builder: (context) => Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 24,
                      children: [
                        handles.buildHandle(
                          context,
                          TextSelectionHandleType.left,
                          20,
                        ),
                        handles.buildHandle(
                          context,
                          TextSelectionHandleType.right,
                          20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(controlsKey),
    );
    final image = boundary.toImageSync(pixelRatio: 3);
    try {
      final raw = (await tester.runAsync(
        () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      int widestTintedRow(int left, int right) {
        var widest = 0;
        for (var y = 0; y < image.height; y++) {
          var count = 0;
          for (var x = left; x < right; x++) {
            final index = (y * image.width + x) * 4;
            if (raw.getUint32(index) == 0x71717aff) count++;
          }
          if (count > widest) widest = count;
        }
        return widest;
      }

      expect(widestTintedRow(0, image.width ~/ 2), closeTo(48, 2));
      expect(widestTintedRow(image.width ~/ 2, image.width), closeTo(48, 2));
    } finally {
      image.dispose();
    }
  });

  testWidgets('Android single-line height follows the native font bounds', (
    tester,
  ) async {
    const density = 2.625;
    tester.view.devicePixelRatio = density;
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final (scaledFont, heightInPixels) in [
      (14.0, 126.0),
      (18.8, 130.0),
      (23.6, 146.0),
      (26.0, 155.0),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scaledFont / 14)),
              child: const Scaffold(
                body: HeroInput(placeholder: 'Enter your email'),
              ),
            ),
          ),
        ),
      );
      final height = tester.getSize(find.byType(InputDecorator)).height;
      expect(
        height * density,
        closeTo(heightInPixels, 1),
        reason: 'Font $scaledFont',
      );
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Android single-line height follows the visible fallback text', (
    tester,
  ) async {
    const placeholder = 'أدخل الرمز الترويجي';
    const channel = MethodChannel('dev.heroui/paragraph_layout');
    const density = 2.625;
    final measured = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'measureInputLine');
      expect(call.arguments['fontSize'], 57);
      measured.add(call.arguments['text'] as String);
      return 100;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    tester.view.devicePixelRatio = density;
    addTearDown(tester.view.resetDevicePixelRatio);
    final form = GlobalKey<FormState>();
    final focus = FocusNode();
    final controller = TextEditingController(text: 'SAVE25');
    addTearDown(focus.dispose);
    addTearDown(controller.dispose);
    Future<void> pumpInput([TextEditingController? controller]) =>
        tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.55)),
                child: Scaffold(
                  body: Form(
                    key: form,
                    child: HeroInput(
                      placeholder: placeholder,
                      focusNode: focus,
                      controller: controller,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
    final editor = find.byType(EditableText);
    double heightInPixels() =>
        tester.getSize(find.byType(InputDecorator)).height * density;

    await pumpInput();
    await tester.pumpAndSettle();
    final state = tester.state<EditableTextState>(editor);
    final placeholderHeight = heightInPixels();
    expect(measured, [placeholder]);

    await tester.enterText(editor, 'SAVE25');
    await tester.pumpAndSettle();
    final asciiHeight = heightInPixels();
    expect(placeholderHeight - asciiHeight, closeTo(23, 2));

    form.currentState!.reset();
    await tester.pumpAndSettle();
    expect(heightInPixels(), closeTo(placeholderHeight, 1));
    expect(state.widget.controller.text, isEmpty);
    expect(focus.hasFocus, isTrue);

    await pumpInput(controller);
    await tester.pumpAndSettle();
    expect(heightInPixels(), closeTo(asciiHeight, 1));
    controller.text = 'הזינו קוד';
    await tester.pumpAndSettle();
    expect(heightInPixels(), closeTo(placeholderHeight, 1));
    expect(measured, [placeholder, placeholder, 'הזינו קוד']);
    expect(tester.state<EditableTextState>(editor), same(state));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS enlarged single-line text keeps the native field height', (
    tester,
  ) async {
    final input = find.byType(InputDecorator);
    final editor = find.byType(EditableText);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    for (final scale in [1.0, 1.35, 1.65]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: HeroInput(
                  placeholder: 'Enter your email',
                  focusNode: focus,
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.getSize(input).height, 48);
      final editable = tester.state<EditableTextState>(editor).renderEditable;
      expect(editable.textScaler.scale(10), closeTo(10 * scale, .001));
    }

    await tester.enterText(editor, 'alex@example.com');
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    expect(tester.getSize(input).height, 48);
    expect(find.text('alex@example.com'), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('iOS single-line editors use Native Dynamic Type multipliers', (
    tester,
  ) async {
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearTextScaleFactorTestValue);
    platform.textScaleFactorTestValue = 28 / 17;
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: HeroInput(placeholder: 'Email')),
      ),
    );
    final editor = tester.state<EditableTextState>(find.byType(EditableText));
    expect(
      editor.renderEditable.textScaler.scale(14),
      closeTo(14 * 1.786, .001),
    );
    expect(editor.widget.style.fontFamily, 'CupertinoSystemText');
    expect(tester.getSize(find.byType(InputDecorator)).height, 48);

    platform.textScaleFactorTestValue = 53 / 17;
    await tester.pumpAndSettle();
    expect(
      editor.renderEditable.textScaler.scale(14),
      closeTo(14 * 3.571, .001),
    );
    expect(editor.widget.style.fontFamily, 'CupertinoSystemDisplay');
    expect(tester.getSize(find.byType(InputDecorator)).height, lessThan(80));
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'uses the theme selection tint and follows form validation',
    (tester) async {
      final form = GlobalKey<FormState>();
      String? error;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeroTheme(
              light: HeroTokens.light,
              child: Form(
                key: form,
                child: HeroInput(validator: (_) => error),
              ),
            ),
          ),
        ),
      );

      final editor = find.byType(EditableText);
      await tester.enterText(editor, 'Horizon');
      final originalEditor = tester.widget<EditableText>(editor);
      const selection = TextSelection(baseOffset: 0, extentOffset: 7);
      originalEditor.controller.selection = selection;
      await tester.pump();

      void expectTint(Color expected) {
        final context = tester.element(editor);
        final ios = Theme.of(context).platform == TargetPlatform.iOS;
        final field = tester.widget<EditableText>(editor);
        expect(field.cursorColor, expected);
        expect(
          field.selectionColor,
          ios ? expected.withValues(alpha: .2) : expected,
        );
        expect(TextSelectionTheme.of(context).selectionHandleColor, expected);
        expect(field.controller.selection, selection);
        expect(field.focusNode, same(originalEditor.focusNode));
        expect(field.focusNode.hasFocus, isTrue);
      }

      expectTint(HeroTokens.light.accent);
      error = 'Invalid';
      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expectTint(HeroTokens.light.danger);
      error = null;
      expect(form.currentState!.validate(), isTrue);
      await tester.pumpAndSettle();
      expectTint(HeroTokens.light.accent);
      await tester.pump(const Duration(seconds: 1));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'uses the native selection tint without resetting the editor',
    (tester) async {
      const tint = Color(0xff71717a);
      final selectionColor = ValueNotifier<Color?>(null);
      addTearDown(selectionColor.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<Color?>(
              valueListenable: selectionColor,
              builder: (_, color, _) => HeroInput(selectionColor: color),
            ),
          ),
        ),
      );

      final editor = find.byType(EditableText);
      await tester.enterText(editor, 'Horizon');
      final field = tester.widget<EditableText>(editor);
      const selection = TextSelection(baseOffset: 0, extentOffset: 7);
      field.controller.selection = selection;
      await tester.pump();

      selectionColor.value = tint;
      await tester.pump();
      final element = tester.element(editor);
      final ios = Theme.of(element).platform == TargetPlatform.iOS;
      final updated = tester.widget<EditableText>(editor);
      expect(updated.controller.text, 'Horizon');
      expect(updated.controller.selection, selection);
      expect(updated.focusNode, same(field.focusNode));
      expect(updated.focusNode.hasFocus, isTrue);
      expect(updated.selectionColor, ios ? tint.withValues(alpha: .2) : tint);
      expect(updated.cursorColor, tint);
      expect(TextSelectionTheme.of(element).selectionHandleColor, tint);
      if (ios) expect(CupertinoTheme.of(element).primaryColor, tint);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'a single-line input uses the native submit key',
    (tester) async {
      final submitted = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: HeroInput(onSubmitted: submitted.add)),
        ),
      );
      final editor = find.byType(EditableText);
      await tester.enterText(editor, 'sample');
      final action =
          Theme.of(tester.element(editor)).platform == TargetPlatform.iOS
          ? TextInputAction.newline
          : TextInputAction.done;
      expect(
        tester.testTextInput.setClientArgs?['inputAction'],
        action.toString(),
      );

      await tester.testTextInput.receiveAction(action);
      await tester.pump();
      final field = tester.widget<EditableText>(editor);
      expect(field.controller.text, 'sample');
      expect(field.focusNode.hasFocus, isFalse);
      expect(submitted, ['sample']);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('uses the nearest surface for an unspecified input variant', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HeroSurface(
            child: Column(
              children: [
                HeroInput(),
                HeroInput(variant: HeroFieldVariant.primary),
                HeroSurface(
                  variant: HeroSurfaceVariant.transparent,
                  child: HeroInput(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(
      tester
          .widgetList<InputDecorator>(find.byType(InputDecorator))
          .map((decorator) => decorator.decoration.fillColor),
      [
        HeroTokens.light.neutral,
        HeroTokens.light.field,
        HeroTokens.light.field,
      ],
    );
  });

  testWidgets('Android fades a disabled editor and preserves its contents', (
    tester,
  ) async {
    final enabled = ValueNotifier(true);
    addTearDown(enabled.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: enabled,
            builder: (_, enabled, _) => HeroInput(enabled: enabled),
          ),
        ),
      ),
    );
    final editor = find.byType(EditableText);
    await tester.enterText(editor, 'Administrator');
    enabled.value = false;
    await tester.pumpAndSettle();

    final disabled = tester.widget<EditableText>(editor);
    expect(disabled.controller.text, 'Administrator');
    expect(disabled.focusNode.hasFocus, isFalse);
    expect(
      disabled.style.color,
      Color.lerp(HeroTokens.light.field, HeroTokens.light.foreground, .5),
    );
    final fade = find.ancestor(of: editor, matching: find.byType(Opacity));
    expect(
      tester.widgetList<Opacity>(fade).map((widget) => widget.opacity),
      contains(.5),
    );

    enabled.value = true;
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editor).controller, disabled.controller);
    expect(
      tester.widget<EditableText>(editor).style.color,
      HeroTokens.light.foreground,
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS shades primary inputs and draws the focus ring outside', (
    tester,
  ) async {
    const boundaryKey = ValueKey('input-preview');
    const background = Color(0xffeeeeee);
    final focus = FocusNode();
    addTearDown(focus.dispose);

    Future<void> show(HeroFieldVariant variant, {bool enabled = true}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: RepaintBoundary(
                key: boundaryKey,
                child: ColoredBox(
                  color: background,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: 200,
                      child: HeroInput(
                        variant: variant,
                        enabled: enabled,
                        focusNode: focus,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final input = find.byType(InputDecorator);
    Future<Color> pixelAtInput({bool below = true}) async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(boundaryKey),
      );
      final rect = tester
          .getRect(input)
          .shift(-tester.getTopLeft(find.byKey(boundaryKey)));
      final image = boundary.toImageSync();
      try {
        final data = await tester.runAsync(
          () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
        );
        final y = below ? rect.bottom : rect.center.dy;
        final index = (y.toInt() * image.width + rect.center.dx.toInt()) * 4;
        return Color.fromARGB(
          data!.getUint8(index + 3),
          data.getUint8(index),
          data.getUint8(index + 1),
          data.getUint8(index + 2),
        );
      } finally {
        image.dispose();
      }
    }

    await show(HeroFieldVariant.primary);
    expect(await pixelAtInput(), isNot(background));
    final border = tester
        .widget<InputDecorator>(input)
        .decoration
        .focusedBorder!;
    expect(border.borderSide.width, 1);
    expect(border.borderSide.strokeAlign, BorderSide.strokeAlignOutside);
    focus.requestFocus();
    await tester.pump();
    await tester.pumpAndSettle();
    final focusedPixel = await pixelAtInput();
    expect(focusedPixel, HeroTokens.light.accent);
    final editor = tester.widget<EditableText>(find.byType(EditableText));
    expect(editor.cursorColor, HeroTokens.light.accent);
    expect(editor.cursorHeight, 18);

    focus.unfocus();
    await show(HeroFieldVariant.secondary);
    expect(await pixelAtInput(), background);

    await show(HeroFieldVariant.primary, enabled: false);
    final fill = await pixelAtInput(below: false);
    final wanted = Color.alphaBlend(
      HeroTokens.light.field.withValues(alpha: .5),
      background,
    );
    expect(fill.r, closeTo(wanted.r, 1 / 255));
    expect(await pixelAtInput(), isNot(background));
  });
}
