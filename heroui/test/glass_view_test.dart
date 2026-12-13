import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  const android = TargetPlatformVariant({TargetPlatform.android});

  testWidgets(
    'buttons, chips, avatars and slider tracks follow glass variants',
    (tester) async {
      const neutral = Color(0x80ffffff);
      final cases = <(Widget, bool)>[
        (
          HeroButton(
            variant: HeroButtonVariant.secondary,
            onPressed: () {},
            child: const Text('Secondary'),
          ),
          true,
        ),
        (
          HeroButton(
            variant: HeroButtonVariant.tertiary,
            onPressed: () {},
            child: const Text('Tertiary'),
          ),
          true,
        ),
        (HeroButton(onPressed: () {}, child: const Text('Primary')), false),
        (
          HeroButton(
            variant: HeroButtonVariant.secondary,
            background: null,
            onPressed: () {},
            child: const Text('Opt out'),
          ),
          false,
        ),
        (const HeroChip(label: 'Neutral', color: HeroChipColor.neutral), true),
        (const HeroChip(label: 'Accent'), false),
        (
          const HeroChip(
            label: 'Secondary danger',
            color: HeroChipColor.danger,
            variant: HeroChipVariant.secondary,
          ),
          true,
        ),
        (
          const HeroChip(
            label: 'Tertiary neutral',
            color: HeroChipColor.neutral,
            variant: HeroChipVariant.tertiary,
          ),
          false,
        ),
        (const HeroAvatar(semanticLabel: 'Default avatar'), true),
        (
          const HeroAvatar(
            semanticLabel: 'Soft neutral',
            variant: HeroAvatarVariant.soft,
            color: HeroAvatarColor.neutral,
          ),
          true,
        ),
        (
          const HeroAvatar(
            semanticLabel: 'Soft accent',
            variant: HeroAvatarVariant.soft,
          ),
          false,
        ),
        (HeroSlider(value: 35, onChanged: (_) {}), true),
        (
          HeroRangeSlider(values: const RangeValues(15, 65), onChanged: (_) {}),
          true,
        ),
        (
          HeroSlider(
            value: 35,
            onChanged: (_) {},
            style: const HeroSliderStyle(trackBackground: null),
          ),
          false,
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: HeroTheme(
            appearance: HeroThemeAppearance.glass,
            light: HeroTokens.light.copyWith(neutral: neutral),
            child: Scaffold(
              body: SingleChildScrollView(
                child: Wrap(
                  children: [
                    for (final (control, _) in cases)
                      SizedBox(width: 140, child: control),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      for (final (control, hasGlass) in cases) {
        final layer = find.descendant(
          of: find.byWidget(control),
          matching: find.byType(HeroGlassView),
        );
        expect(
          layer,
          hasGlass ? findsOneWidget : findsNothing,
          reason: control.toString(),
        );
        if (hasGlass) {
          expect(tester.widget<HeroGlassView>(layer).fallbackColor, neutral);
        }
      }
    },
    variant: android,
  );

  testWidgets(
    'button feedback paints above its background and below its child',
    (tester) async {
      const capture = ValueKey('button capture');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: capture,
                child: SizedBox(
                  width: 120,
                  height: 48,
                  child: HeroButton(
                    onPressed: () {},
                    pressColor: const Color(0x800000ff),
                    background: const ColoredBox(color: Color(0xffff0000)),
                    child: const SizedBox.square(
                      dimension: 16,
                      child: ColoredBox(color: Color(0xff00ff00)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      Future<(int, int)> sample() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(capture),
        );
        return (await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            final pixels = (await image.toByteData(
              format: ui.ImageByteFormat.rawStraightRgba,
            ))!;
            int pixel(int x) => pixels.getUint32((24 * image.width + x) * 4);
            return (pixel(20), pixel(60));
          } finally {
            image.dispose();
          }
        }))!;
      }

      expect(await sample(), (0xff0000ff, 0x00ff00ff));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(capture)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(await sample(), (0x7f0080ff, 0x00ff00ff));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(await sample(), (0xff0000ff, 0x00ff00ff));
    },
  );

  testWidgets('primary tabs and unselected tags share the theme layer', (
    tester,
  ) async {
    const primary = ValueKey('Primary tabs');
    const secondary = ValueKey('Secondary tabs');
    const tags = ValueKey('Tags');
    await tester.pumpWidget(
      MaterialApp(
        home: HeroTheme(
          appearance: HeroThemeAppearance.glass,
          child: Scaffold(
            body: Column(
              children: [
                HeroTabs<int>(
                  key: primary,
                  items: const [
                    HeroTab(
                      value: 0,
                      label: 'Primary',
                      panel: SizedBox.shrink(),
                    ),
                  ],
                  value: 0,
                  onChanged: (_) {},
                ),
                HeroTabs<int>(
                  key: secondary,
                  variant: HeroTabsVariant.secondary,
                  items: const [
                    HeroTab(
                      value: 0,
                      label: 'Secondary',
                      panel: SizedBox.shrink(),
                    ),
                  ],
                  value: 0,
                  onChanged: (_) {},
                ),
                const HeroTagGroup<int>(
                  key: tags,
                  selectedValues: {1},
                  items: [
                    HeroTagItem(value: 0, label: 'Unselected'),
                    HeroTagItem(value: 1, label: 'Selected'),
                    HeroTagItem(value: 2, label: 'Override', background: null),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Finder layer(Key key) => find.descendant(
      of: find.byKey(key),
      matching: find.byType(HeroGlassView),
    );
    expect(layer(primary), findsOneWidget);
    expect(layer(secondary), findsNothing);
    expect(layer(tags), findsOneWidget);
  }, variant: android);

  testWidgets('enabling a glass background retains the focused editor', (
    tester,
  ) async {
    final appearance = ValueNotifier(HeroThemeAppearance.standard);
    final controller = TextEditingController(text: 'Foreground');
    final focus = FocusNode();
    addTearDown(appearance.dispose);
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: appearance,
            builder: (_, value, child) =>
                HeroTheme(appearance: value, child: child!),
            child: HeroInput(controller: controller, focusNode: focus),
          ),
        ),
      ),
    );
    final editor = find.byType(EditableText);
    await tester.tap(editor);
    const selection = TextSelection(baseOffset: 2, extentOffset: 6);
    controller.selection = selection;
    await tester.pump();
    final state = tester.state<EditableTextState>(editor);

    appearance.value = HeroThemeAppearance.glass;
    await tester.pump();
    expect(find.byType(HeroGlassView), findsOneWidget);
    expect(tester.state<EditableTextState>(editor), same(state));
    expect(controller.selection, selection);
    expect(focus.hasFocus, isTrue);
  }, variant: android);

  testWidgets(
    'fields resolve the correct fallback across their public entry points',
    (tester) async {
      const field = Color(0x80ff0000);
      const neutral = Color(0x8000ff00);
      const surface = Color(0x800000ff);
      const input = ValueKey('input');
      const text = ValueKey('text');
      const search = ValueKey('search');
      const area = ValueKey('area');
      const select = ValueKey('select');
      const otp = ValueKey('otp');
      final tokens = HeroTokens.light.copyWith(
        field: field,
        neutral: neutral,
        surface: surface,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: HeroTheme(
            appearance: HeroThemeAppearance.glass,
            mode: ThemeMode.light,
            light: tokens,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const HeroInput(key: input, background: null),
                    const HeroTextField(key: text, label: 'Name'),
                    const HeroSurface(
                      background: null,
                      child: HeroSearchField(key: search, enabled: false),
                    ),
                    const HeroTextArea(
                      key: area,
                      variant: HeroFieldVariant.secondary,
                    ),
                    HeroSelect<int>(
                      key: select,
                      label: 'Country',
                      value: 1,
                      onChanged: (_) {},
                      options: const [HeroSelectOption(1, 'Japan')],
                    ),
                    const HeroSurface(
                      background: null,
                      child: HeroInputOtp(key: otp, length: 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      Iterable<Color?> colors(Key key) => tester
          .widgetList<HeroGlassView>(
            find.descendant(
              of: find.byKey(key),
              matching: find.byType(HeroGlassView),
            ),
          )
          .map((glass) => glass.fallbackColor);
      expect(colors(input), isEmpty);
      expect(colors(text), [field]);
      expect(colors(search), [neutral]);
      expect(colors(area), [neutral]);
      expect(colors(select), [surface]);
      expect(colors(otp), [neutral, neutral, neutral]);
    },
    variant: android,
  );

  testWidgets(
    'checkbox, radio and switch follow their individual selection and invalid rules',
    (tester) async {
      final selected = ValueNotifier(false);
      addTearDown(selected.dispose);
      const checkbox = ValueKey('checkbox');
      const invalid = ValueKey('invalid');
      const radio = ValueKey('radio');
      const toggle = ValueKey('toggle');
      await tester.pumpWidget(
        MaterialApp(
          home: HeroTheme(
            appearance: HeroThemeAppearance.glass,
            child: Scaffold(
              body: HeroSurface(
                background: null,
                child: ValueListenableBuilder(
                  valueListenable: selected,
                  builder: (_, value, _) => Row(
                    children: [
                      HeroCheckbox(
                        key: checkbox,
                        value: value,
                        onChanged: (value) => selected.value = value,
                      ),
                      const HeroCheckbox(
                        key: invalid,
                        value: false,
                        invalid: true,
                        onChanged: null,
                      ),
                      HeroRadioGroup<int>(
                        value: value ? 1 : null,
                        variant: HeroRadioVariant.secondary,
                        onChanged: (_) {},
                        child: const HeroRadio<int>(key: radio, value: 1),
                      ),
                      HeroSwitch(key: toggle, value: value, onChanged: null),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      Finder layer(Key key) => find.descendant(
        of: find.byKey(key),
        matching: find.byType(HeroGlassView),
      );
      expect(layer(checkbox), findsOneWidget);
      expect(layer(invalid), findsNothing);
      expect(layer(radio), findsOneWidget);
      expect(layer(toggle), findsOneWidget);

      await tester.tap(find.byKey(checkbox));
      await tester.pumpAndSettle();
      expect(selected.value, isTrue);
      expect(layer(checkbox), findsOneWidget);
      expect(layer(radio), findsNothing);
      expect(layer(toggle), findsNothing);
    },
    variant: android,
  );

  testWidgets('the opaque fallback blends in linear light', (tester) async {
    final tokens = HeroTokens.light.copyWith(
      background: Colors.black,
      overlay: const Color(0x80ffffff),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HeroTheme(
          light: tokens,
          mode: ThemeMode.light,
          child: const Center(
            child: SizedBox(width: 100, height: 50, child: HeroGlassView()),
          ),
        ),
      ),
    );
    final glass = find.byType(HeroGlassView);
    final paint = find.descendant(of: glass, matching: find.byType(ColoredBox));
    expect(tester.widget<ColoredBox>(paint).color, const Color(0xffbcbcbc));
    expect(tester.getSize(paint), const Size(100, 50));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('forced fallback uses the explicit color on iOS', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HeroTheme(
          light: HeroTokens.light.copyWith(background: Colors.black),
          mode: ThemeMode.light,
          child: const SizedBox.expand(
            child: HeroGlassView(
              fallbackColor: Color(0x80ff0000),
              forceFallbackColor: true,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(UiKitView), findsNothing);
    final paint = find.descendant(
      of: find.byType(HeroGlassView),
      matching: find.byType(ColoredBox),
    );
    expect(tester.widget<ColoredBox>(paint).color, const Color(0xffbc0000));
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('a glass overlay blends over the fallback surface', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: HeroTheme(
          light: HeroTokens.light,
          mode: ThemeMode.light,
          child: SizedBox.expand(
            child: HeroGlassView(
              fallbackColor: Color(0xffbcbcbc),
              overlayColor: Color(0x80ffffff),
            ),
          ),
        ),
      ),
    );
    final paint = find.descendant(
      of: find.byType(HeroGlassView),
      matching: find.byType(ColoredBox),
    );
    expect(tester.widget<ColoredBox>(paint).color.toARGB32(), 0xffdedede);
  }, variant: android);

  testWidgets('surface layers inherit the theme and respect overrides', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HeroTheme(
          light: HeroTokens.light.copyWith(
            background: Colors.black,
            surfaceSecondary: const Color(0x8000ff00),
          ),
          mode: ThemeMode.light,
          appearance: HeroThemeAppearance.glass,
          child: const Column(
            children: [
              HeroTheme(
                child: HeroCard(
                  variant: HeroCardVariant.secondary,
                  child: Text('Automatic'),
                ),
              ),
              HeroSurface(background: null, child: Text('Disabled')),
              HeroSurface(
                variant: HeroSurfaceVariant.transparent,
                child: Text('Transparent'),
              ),
              HeroSurface(
                background: HeroThemeBackground(
                  child: ColoredBox(color: Colors.purple),
                ),
                child: Text('Custom'),
              ),
              HeroTheme(
                appearance: HeroThemeAppearance.standard,
                child: HeroSurface(child: Text('Standard')),
              ),
            ],
          ),
        ),
      ),
    );
    final automatic = find.byType(HeroGlassView);
    expect(automatic, findsOneWidget);
    final paint = find.descendant(
      of: automatic,
      matching: find.byType(ColoredBox),
    );
    expect(tester.widget<ColoredBox>(paint).color, const Color(0xff00bc00));
    expect(find.widgetWithText(HeroCard, 'Automatic'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == Colors.purple,
      ),
      findsOneWidget,
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'popup routes use the caller glass theme and background override',
    (tester) async {
      final scopedTokens = HeroTokens.light.copyWith(
        background: Colors.black,
        overlay: const Color(0x80ffffff),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeroTheme(
              appearance: HeroThemeAppearance.glass,
              mode: ThemeMode.light,
              light: scopedTokens,
              child: Builder(
                builder: (context) => Column(
                  children: [
                    HeroPopover(
                      triggerBuilder: (_, open, focus) => HeroButton(
                        focusNode: focus,
                        onPressed: open,
                        child: const Text('Open popover'),
                      ),
                      builder: (_, _) => const Text('Popover content'),
                    ),
                    TextButton(
                      onPressed: () => HeroDialog.show<void>(
                        context,
                        title: const Text('Glass dialog'),
                        body: const Text('Dialog content'),
                      ),
                      child: const Text('Open dialog'),
                    ),
                    TextButton(
                      onPressed: () => HeroDialog.show<void>(
                        context,
                        title: const Text('Clear dialog'),
                        body: const Text('Clear content'),
                        background: null,
                      ),
                      child: const Text('Open clear dialog'),
                    ),
                    TextButton(
                      onPressed: () => HeroBottomSheet.show<void>(
                        context,
                        builder: (_, _) => const Text('Sheet content'),
                      ),
                      child: const Text('Open sheet'),
                    ),
                    HeroSelect<int>(
                      label: 'Country',
                      triggerBackground: null,
                      presentation: HeroSelectPresentation.popover,
                      options: const [HeroSelectOption(1, 'Japan')],
                      value: null,
                      onChanged: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      Future<void> dismiss() async {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }

      final glass = find.byType(HeroGlassView);
      final closeGlass = find.descendant(
        of: find.byType(HeroCloseButton),
        matching: glass,
      );
      for (final trigger in [
        'Open popover',
        'Open dialog',
        'Select an option',
      ]) {
        await tester.tap(find.text(trigger));
        await tester.pumpAndSettle();
        final dialog = trigger == 'Open dialog';
        expect(glass, dialog ? findsNWidgets(2) : findsOneWidget);
        expect(closeGlass, dialog ? findsOneWidget : findsNothing);
        final panelGlass = dialog
            ? find.byWidgetPredicate(
                (widget) =>
                    widget is HeroGlassView &&
                    widget.fallbackColor == scopedTokens.overlay,
              )
            : glass;
        final paint = find.descendant(
          of: panelGlass,
          matching: find.byType(ColoredBox),
        );
        expect(tester.widget<ColoredBox>(paint).color, const Color(0xffbcbcbc));
        await dismiss();
      }

      await tester.tap(find.text('Open clear dialog'));
      await tester.pumpAndSettle();
      expect(glass, findsOneWidget);
      expect(closeGlass, findsOneWidget);
      expect(find.text('Clear content'), findsOneWidget);
      await dismiss();

      await tester.tap(find.text('Open sheet'));
      await tester.pumpAndSettle();
      final sheetPaint = find.ancestor(
        of: find.text('Sheet content'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Material && widget.color == const Color(0xfff7f2fa),
        ),
      );
      expect(sheetPaint, findsOneWidget);
      await dismiss();
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('opening a submenu replaces the default parent glass layer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeroTheme(
            appearance: HeroThemeAppearance.glass,
            child: HeroMenu<int>(
              triggerBuilder: (_, open, focus) => HeroButton(
                focusNode: focus,
                onPressed: open,
                child: const Text('Open menu'),
              ),
              entries: const [
                HeroSubMenu(
                  label: 'Share',
                  entries: [HeroMenuItem(value: 0, label: 'Share link')],
                ),
              ],
              onAction: (_) {},
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open menu'));
    await tester.pumpAndSettle();
    expect(find.byType(HeroGlassView), findsOneWidget);
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.text('Share link'), findsOneWidget);
    expect(find.byType(HeroGlassView), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('glass toast uses an opaque color even on iOS', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => HeroToastHost(stacked: true, child: child!),
        home: Scaffold(
          body: HeroTheme(
            appearance: HeroThemeAppearance.glass,
            light: HeroTokens.light.copyWith(
              background: Colors.black,
              overlay: const Color(0x80ffffff),
            ),
            mode: ThemeMode.light,
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => HeroToastHost.of(
                  context,
                ).show('Glass notification', duration: null),
                child: const Text('Notify'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Notify'));
    await tester.pumpAndSettle();
    expect(find.byType(UiKitView), findsNothing);
    expect(
      find.ancestor(
        of: find.text('Glass notification'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Material && widget.color == const Color(0xffbcbcbc),
        ),
      ),
      findsOneWidget,
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
}
