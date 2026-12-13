import 'dart:ui' as ui;

// Keep the SDK import for Flutter versions before the package split.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

Widget material(Widget child) => MaterialApp(
  home: HeroTheme(
    mode: ThemeMode.light,
    child: Scaffold(
      body: Center(child: SizedBox(width: 300, child: child)),
    ),
  ),
);

Finder _selectMark(int value) => find.descendant(
  of: find.byKey(ValueKey(value)),
  matching: find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.size == const Size.square(16),
  ),
);

void main() {
  testWidgets('subtree accent and light/dark/system resolve independently', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    const mode = HeroTokens.dark;
    final custom = HeroTokens.light.copyWith(accent: const Color(0xff9023b2));
    final results = <HeroTokens>[];
    Widget inspect() => Builder(
      builder: (context) {
        results.add(HeroTheme.of(context));
        return const SizedBox.shrink();
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HeroTheme(
          mode: ThemeMode.system,
          child: Column(
            children: [
              inspect(),
              HeroTheme(mode: ThemeMode.light, light: custom, child: inspect()),
              inspect(),
            ],
          ),
        ),
      ),
    );
    expect(results, [mode, custom, mode]);
  });

  testWidgets('variant, keyboard activation, disabled and loading buttons', (
    tester,
  ) async {
    var presses = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      material(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeroButton(
              focusNode: focus,
              variant: HeroButtonVariant.outline,
              onPressed: () => presses++,
              child: const Text('Active'),
            ),
            const HeroButton(child: Text('Disabled')),
            HeroButton(
              isLoading: true,
              onPressed: () => presses++,
              child: const Text('Busy'),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Active'));
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.tap(find.text('Disabled'));
    await tester.tap(find.text('Busy'));
    expect(presses, 2);
    expect(find.byType(HeroSpinner), findsOneWidget);
  });

  testWidgets('secondary and tertiary share a rounded neutral fill', (
    tester,
  ) async {
    final capture = find.byKey(const ValueKey('button-paint'));
    const secondaryKey = ValueKey('secondary');
    const tertiaryKey = ValueKey('tertiary');
    await tester.pumpWidget(
      material(
        RepaintBoundary(
          key: const ValueKey('button-paint'),
          child: ColoredBox(
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                HeroButton(
                  key: secondaryKey,
                  onPressed: () {},
                  variant: HeroButtonVariant.secondary,
                  child: const Text('Secondary'),
                ),
                HeroButton(
                  key: tertiaryKey,
                  onPressed: () {},
                  variant: HeroButtonVariant.tertiary,
                  child: const Text('Tertiary'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final image = await tester.runAsync(
      () => tester.renderObject<RenderRepaintBoundary>(capture).toImage(),
    );
    addTearDown(image!.dispose);
    final rgba = await tester.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.rawStraightRgba),
    );
    int pixel(Key key, double x, double y) {
      final origin =
          tester.getTopLeft(find.byKey(key)) - tester.getTopLeft(capture);
      final offset =
          ((origin.dy + y).round() * image.width + (origin.dx + x).round()) * 4;
      return rgba!.getUint32(offset);
    }

    expect(pixel(secondaryKey, 8, 24), 0xebebecff);
    expect(pixel(tertiaryKey, 8, 24), 0xebebecff);
    expect(pixel(secondaryKey, 4, 7), 0xffffffff);
    final secondary = DefaultTextStyle.of(
      tester.element(find.text('Secondary')),
    );
    final tertiary = DefaultTextStyle.of(tester.element(find.text('Tertiary')));
    expect(secondary.style.color, isNot(tertiary.style.color));
  });

  testWidgets(
    'Button paint uses the Native medium size',
    (tester) async {
      final capture = find.byKey(const ValueKey('button-height'));
      const primaryKey = ValueKey('primary');
      await tester.pumpWidget(
        material(
          RepaintBoundary(
            key: const ValueKey('button-height'),
            child: Center(
              child: SizedBox(
                width: 160,
                child: HeroButton(
                  key: primaryKey,
                  fullWidth: true,
                  onPressed: () {},
                  child: const Text('Go'),
                ),
              ),
            ),
          ),
        ),
      );
      final button = tester.getRect(find.byKey(primaryKey));
      final origin = tester.getTopLeft(capture);
      final accentRows = await tester.runAsync(() async {
        final image = await tester
            .renderObject<RenderRepaintBoundary>(capture)
            .toImage();
        try {
          final data = (await image.toByteData())!;
          final x = (button.center.dx - origin.dx + 40).floor();
          var rows = 0;
          for (
            var y = (button.top - origin.dy).floor();
            y < (button.bottom - origin.dy).ceil();
            y++
          ) {
            if (data.getUint32((y * image.width + x) * 4) == 0x0485f7ff) {
              rows++;
            }
          }
          return rows;
        } finally {
          image.dispose();
        }
      });
      expect(accentRows, 48);
      expect(button.height, greaterThanOrEqualTo(48));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
    }),
  );

  testWidgets('Card slots and TextField validation work in CupertinoApp', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    String? saved;
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: HeroTheme(
            mode: ThemeMode.light,
            child: Center(
              child: SizedBox(
                width: 320,
                child: Form(
                  key: form,
                  child: HeroCard(
                    header: const Text('Profile'),
                    footer: HeroButton(
                      onPressed: () {
                        if (form.currentState!.validate()) {
                          form.currentState!.save();
                        }
                      },
                      child: const Text('Submit'),
                    ),
                    child: HeroTextField(
                      label: 'Name',
                      onSaved: (value) => saved = value,
                      validator: (value) => value == null || value.isEmpty
                          ? 'Enter a name'
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Profile'), findsOneWidget);
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Alex');
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(saved, 'Alex');
    expect(tester.takeException(), isNull);
  });

  testWidgets('TextField displays a label above its accessible input', (
    tester,
  ) async {
    await tester.pumpWidget(material(const HeroTextField(label: 'Workspace')));

    final label = find.text('Workspace');
    final input = find.byType(TextField);
    expect(
      tester.getBottomLeft(label).dy,
      lessThan(tester.getTopLeft(input).dy),
    );
    final data = tester
        .getSemantics(find.bySemanticsLabel('Workspace'))
        .getSemanticsData();
    expect(data.label, 'Workspace');
    // Flutter 3.32 does not expose flagsCollection; check only the
    // field flag, not the framework-dependent complete flag bitset.
    // ignore: deprecated_member_use
    expect(data.hasFlag(ui.SemanticsFlag.isTextField), isTrue);
    await tester.tap(label);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(input);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets(
    'disabled TextField ignores taps and Tab skips to editable input',
    (tester) async {
      final blockedFocus = FocusNode();
      final editableFocus = FocusNode();
      addTearDown(blockedFocus.dispose);
      addTearDown(editableFocus.dispose);
      final blockedChanges = <String>[];
      final changes = <String>[];
      await tester.pumpWidget(
        material(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroTextField(
                label: 'Locked',
                enabled: false,
                initialValue: 'Unavailable',
                focusNode: blockedFocus,
                onChanged: blockedChanges.add,
              ),
              HeroTextField(
                label: 'Workspace',
                focusNode: editableFocus,
                onChanged: changes.add,
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Unavailable'), warnIfMissed: false);
      await tester.pump();
      expect(blockedFocus.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(editableFocus.hasFocus, isTrue);
      tester.testTextInput.enterText('Studio');
      await tester.pump();
      expect(changes, ['Studio']);
      expect(blockedChanges, isEmpty);
      expect(find.text('Unavailable'), findsOneWidget);
    },
  );

  const options = [
    HeroSelectOption(1, 'One'),
    HeroSelectOption(2, 'Two'),
    HeroSelectOption(3, 'Unavailable', enabled: false),
  ];

  for (final (platform, opensSheet) in [
    (TargetPlatform.android, true),
    (TargetPlatform.iOS, true),
    (TargetPlatform.macOS, false),
  ]) {
    testWidgets('$platform adapts and dismissal preserves the choice', (
      tester,
    ) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final changes = <int>[];
      await tester.pumpWidget(
        material(
          HeroSelect(
            label: 'Count',
            options: options,
            value: 1,
            focusNode: focus,
            onChanged: changes.add,
          ),
        ),
      );

      await tester.tap(find.text('One'));
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsOneWidget);
      final close = find.byTooltip('Close options');
      expect(close, opensSheet ? findsOneWidget : findsNothing);

      if (opensSheet) {
        await tester.tap(close);
      } else {
        await tester.tapAt(const Offset(8, 8));
      }
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsNothing);
      expect(find.text('One'), findsOneWidget);
      expect(changes, isEmpty);
      expect(focus.hasFocus, isTrue);
    }, variant: TargetPlatformVariant({platform}));
  }

  for (final (platform, presentation) in [
    (TargetPlatform.android, HeroSelectPresentation.popover),
    (TargetPlatform.macOS, HeroSelectPresentation.bottomSheet),
  ]) {
    testWidgets('$platform honors $presentation and reports a typed choice', (
      tester,
    ) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      int? selected;
      final changes = <int>[];
      await tester.pumpWidget(
        material(
          StatefulBuilder(
            builder: (_, setState) => HeroSelect(
              label: 'Count',
              options: options,
              value: selected,
              focusNode: focus,
              presentation: presentation,
              onChanged: (int value) {
                changes.add(value);
                setState(() => selected = value);
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp(r'^(Resize sheet|Drag handle)$')),
        presentation == HeroSelectPresentation.bottomSheet
            ? findsOneWidget
            : findsNothing,
      );
      await tester.tap(find.text('Unavailable'));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      expect(changes, [2]);
      expect(focus.hasFocus, isTrue);
      expect(find.text('Two'), findsOneWidget);

      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      await tester.tap(_selectMark(2));
      await tester.pumpAndSettle();
      expect(changes, [2]);
    }, variant: TargetPlatformVariant({platform}));
  }

  testWidgets(
    'wide popover keeps its selection mark aligned with the trigger',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 640,
                child: HeroSelect(
                  label: 'Count',
                  options: options,
                  value: 2,
                  presentation: HeroSelectPresentation.popover,
                  popoverWidthMode: HeroPopoverWidth.trigger,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      final trigger = tester.getRect(find.widgetWithText(TextButton, 'Two'));
      expect(trigger.height, 48);
      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();

      final checkmark = tester.getRect(_selectMark(2));
      expect(
        checkmark.right,
        inInclusiveRange(trigger.right - 22, trigger.right),
      );
      expect(checkmark.top, greaterThan(trigger.bottom));
    },
    variant: TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets('macOS Select supports Tab, Escape and keyboard selection', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    int? selected;
    await tester.pumpWidget(
      material(
        StatefulBuilder(
          builder: (_, setState) => HeroSelect(
            label: 'Count',
            options: options,
            value: selected,
            focusNode: focus,
            onChanged: (int value) => setState(() => selected = value),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('One'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('One'), findsNothing);
    expect(selected, isNull);
    expect(focus.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(focus.hasFocus, isTrue);
  }, variant: TargetPlatformVariant({TargetPlatform.macOS}));
}
