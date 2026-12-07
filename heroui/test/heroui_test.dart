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
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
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
    expect(
      tester.getSemantics(find.bySemanticsLabel('Workspace')),
      // Keep the matcher available on Flutter 3.32.
      // ignore: deprecated_member_use
      containsSemantics(label: 'Workspace', isTextField: true),
    );
    await tester.tap(label);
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

  for (final presentation in [
    HeroSelectPresentation.popover,
    HeroSelectPresentation.bottomSheet,
  ]) {
    testWidgets('$presentation reports a typed choice and restores focus', (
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
              presentation: presentation,
              onChanged: (int value) => setState(() => selected = value),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      expect(
        find.byType(BottomSheet),
        presentation == HeroSelectPresentation.bottomSheet
            ? findsOneWidget
            : findsNothing,
      );
      await tester.tap(find.text('Unavailable'));
      await tester.pumpAndSettle();
      expect(selected, isNull);
      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      expect(selected, 2);
      expect(focus.hasFocus, isTrue);
      expect(find.text('Two'), findsOneWidget);
    });
  }

  testWidgets('popover supports Escape and keyboard selection', (tester) async {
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
            presentation: HeroSelectPresentation.popover,
            onChanged: (int value) => setState(() => selected = value),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('One'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('One'), findsNothing);
    expect(focus.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, isNotNull);
  });
}
