import 'dart:ui' show Tristate;

import 'package:flutter/foundation.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart' show Demo, GalleryApp, ProfileForm;
import 'package:integration_test/integration_test.dart';

import 'editor_keys.dart';
import 'gallery_navigation.dart';
import 'software_keyboard.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Profile validates, preserves selections and shows saved values',
    (tester) async {
      await tester.pumpWidget(const GalleryApp());
      await tester.pumpAndSettle();
      final usesSheet =
          isNativeMobile || (kIsWeb && galleryLogicalWidth(tester) < 600);
      final entry = find.byKey(const ValueKey('catalog-form'));
      final back = find.byTooltip('Back to catalog');
      await _tap(tester, entry);
      final usesSidebar = expectDemoNavigation(tester, Demo.form);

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
      await _edit(tester, email, 'bad-email', expectKeyboard: isNativeMobile);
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
        final grabberLabel =
            !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? 'Drag handle'
            : 'Resize sheet';
        expect(find.bySemanticsLabel(grabberLabel), findsOneWidget);
        await _tap(tester, find.text('Unavailable'));
        expect(close, findsOneWidget);
        await _tap(tester, close);
        expect(close, findsNothing);
        expect(placeholder, findsOneWidget);
        await _expectRestoredFocus(tester, placeholder);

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
        await _expectRestoredFocus(tester, placeholder);

        await _key(tester, LogicalKeyboardKey.enter);
        await _key(tester, LogicalKeyboardKey.arrowDown);
        await _key(tester, LogicalKeyboardKey.enter);
      }
      expect(engineer, findsOneWidget);
      await _expectRestoredFocus(tester, engineer);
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

      if (usesSidebar) {
        await _tap(tester, await revealCatalogEntry(tester, 'select'));
        expect(find.text('Adaptive role'), findsOneWidget);
        expect(entry, findsOneWidget);
      } else {
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          // Dispatch the same Flutter callback used for a platform Back event.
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

// Focus returns after the shared route finishes its exit animation. The
// integration binding can observe its widgets gone a frame before this.
Future<void> _expectRestoredFocus(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 20 && !_isFocused(tester, finder); i++) {
    await tester.pump(const Duration(milliseconds: 25));
  }
  expect(_isFocused(tester, finder), isTrue);
}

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
  if (expectKeyboard) await expectSoftwareKeyboard(tester);
  tester.testTextInput.enterText(value);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  expect(find.text(value), findsOneWidget);
}
