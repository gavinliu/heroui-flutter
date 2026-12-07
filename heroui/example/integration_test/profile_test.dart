import 'dart:ui' show Tristate;

import 'package:flutter/foundation.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart' show GalleryApp, ProfileForm;
import 'package:integration_test/integration_test.dart';

import 'editor_keys.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Profile validates, preserves selections and shows saved values',
    (tester) async {
      await tester.pumpWidget(const GalleryApp());
      await tester.pumpAndSettle();
      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      const expectedWidth = int.fromEnvironment('GALLERY_EXPECTED_WIDTH');
      if (expectedWidth > 0) expect(width, expectedWidth);
      final wide = width >= 780;
      final mobile =
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      final usesSheet = mobile || (kIsWeb && width < 600);
      final entry = find.byKey(const ValueKey('catalog-form'));
      final back = find.byTooltip('Back to catalog');
      await _tap(tester, entry);
      expect(entry, wide ? findsOneWidget : findsNothing);
      expect(back, wide ? findsNothing : findsOneWidget);

      final save = find.text('Save profile');
      Finder textbox(String label) => find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is HeroTextField && widget.label == label,
        ),
        matching: find.byType(EditableText),
      );
      final name = textbox('Name');
      final email = textbox('Email');
      final nameError = find.text('Enter your name.');
      final emailError = find.text('Enter a valid email address.');
      final roleError = find.text('Choose a role.');
      final success = find.text('Profile saved for Morgan Lee · Engineer');
      await _setAppearance(tester, 'Light', Brightness.light);
      await _edit(tester, email, 'bad-email', expectKeyboard: mobile);
      await _tap(tester, save);
      expect(nameError, findsOneWidget);
      expect(emailError, findsOneWidget);
      expect(roleError, findsOneWidget);
      expect(success, findsNothing);

      final select = find.byType(HeroSelect<String>);
      final placeholder = find.descendant(
        of: select,
        matching: find.text('Select an option'),
      );
      final close = find.byTooltip('Close options');
      final engineer = find.text('Engineer');
      if (usesSheet) {
        await _tap(tester, placeholder);
        expect(close, findsOneWidget);
        expect(
          tester.getCenter(close).dy,
          greaterThan(tester.getCenter(find.byType(Scaffold)).dy),
        );
        await _tap(tester, find.text('Unavailable'));
        expect(close, findsOneWidget);
        await _tap(tester, close);
        expect(close, findsNothing);
        expect(placeholder, findsOneWidget);
        expect(_isFocused(tester, placeholder), isTrue);

        await _tap(tester, placeholder);
        expect(close, findsOneWidget);
        await _tap(tester, engineer);
      } else {
        for (
          var step = 0;
          step < 20 && !_isFocused(tester, placeholder);
          step++
        ) {
          if (_isFocused(tester, name) || _isFocused(tester, email)) {
            await sendEditorKey(tester, LogicalKeyboardKey.tab, 'insertTab:');
            await tester.pumpAndSettle();
          } else {
            await _key(tester, LogicalKeyboardKey.tab);
          }
        }
        expect(_isFocused(tester, placeholder), isTrue);
        await _key(tester, LogicalKeyboardKey.enter);
        expect(engineer, findsOneWidget);
        expect(close, findsNothing);
        await _key(tester, LogicalKeyboardKey.escape);
        expect(engineer, findsNothing);
        expect(placeholder, findsOneWidget);
        expect(_isFocused(tester, placeholder), isTrue);

        await _key(tester, LogicalKeyboardKey.enter);
        await _key(tester, LogicalKeyboardKey.arrowDown);
        await _key(tester, LogicalKeyboardKey.enter);
      }
      expect(engineer, findsOneWidget);
      expect(_isFocused(tester, engineer), isTrue);
      expect(roleError, findsNothing);

      await _edit(tester, name, 'Morgan Lee');
      await _edit(tester, email, 'morgan@example.com');
      await _tap(tester, save);
      expect(nameError, findsNothing);
      expect(emailError, findsNothing);
      expect(success.hitTestable(), findsOneWidget);

      await _setAppearance(tester, 'Dark', Brightness.dark);
      expect(find.text('Morgan Lee'), findsOneWidget);
      expect(find.text('morgan@example.com'), findsOneWidget);
      expect(engineer, findsOneWidget);
      expect(success.hitTestable(), findsOneWidget);

      if (wide) {
        await _tap(tester, find.byKey(const ValueKey('catalog-select')));
        expect(find.text('Adaptive role'), findsOneWidget);
        expect(entry, findsOneWidget);
      } else {
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        } else {
          await _tap(tester, back);
        }
        expect(entry, findsOneWidget);
        expect(save, findsNothing);
      }
      expect(tester.takeException(), isNull);
    },
  );
}

bool _isFocused(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder).getSemanticsData().flagsCollection.isFocused ==
    Tristate.isTrue;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

Future<void> _setAppearance(
  WidgetTester tester,
  String item,
  Brightness brightness,
) async {
  await _tap(tester, find.byTooltip('Appearance'));
  await _tap(tester, find.text(item));
  expect(
    HeroTheme.brightnessOf(tester.element(find.byType(ProfileForm))),
    brightness,
  );
}

Future<void> _edit(
  WidgetTester tester,
  Finder textbox,
  String value, {
  bool expectKeyboard = false,
}) async {
  await _tap(tester, textbox);
  expect(_isFocused(tester, textbox), isTrue);
  if (expectKeyboard) {
    for (
      var step = 0;
      step < 30 && tester.view.viewInsets.bottom == 0;
      step++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final keyboardInset = tester.view.viewInsets.bottom;
    expect(keyboardInset, greaterThan(0), reason: 'System keyboard opened');
    debugPrint('Profile system keyboard inset: $keyboardInset physical pixels');
  }
  tester.testTextInput.enterText(value);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  expect(find.text(value), findsOneWidget);
}
