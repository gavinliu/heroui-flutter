import 'dart:ui' show Tristate;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_example/main.dart' as gallery;
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('gallery email editing clears its validation feedback', (
    tester,
  ) async {
    gallery.main();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('catalog-textField')));
    await tester.pumpAndSettle();

    final invalidEmail = find.text('not-an-email');
    final email = find.bySemanticsLabel('Email *');
    final error = find.text('Enter a valid email address.');
    expect(error, findsOneWidget);
    bool emailHasFocus() =>
        tester
            .getSemantics(email)
            .getSemanticsData()
            .flagsCollection
            .isFocused ==
        Tristate.isTrue;

    final mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (mobile) {
      await tester.tap(invalidEmail);
      for (
        var attempt = 0;
        attempt < 30 && tester.view.viewInsets.bottom == 0;
        attempt++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final keyboardInset = tester.view.viewInsets.bottom;
      expect(keyboardInset, greaterThan(0), reason: 'System keyboard opened');
      debugPrint('System keyboard inset: $keyboardInset physical pixels');
    } else {
      await tester.tap(find.text('Project name'));
      await tester.pump();
      await _sendEditorKey(tester, LogicalKeyboardKey.tab, 'insertTab:');
      await tester.pumpAndSettle();
      // On wide layouts the catalog can add controls to the traversal order.
      for (var attempt = 0; attempt < 10 && !emailHasFocus(); attempt++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
    }
    await tester.pumpAndSettle();
    expect(tester.getSemantics(email), isSemantics(isFocused: true));

    tester.testTextInput.enterText('alex@example.com');
    await tester.pumpAndSettle();
    expect(find.text('alex@example.com'), findsOneWidget);
    expect(error, findsNothing);

    if (!mobile) {
      await _sendEditorKey(
        tester,
        LogicalKeyboardKey.backspace,
        'deleteBackward:',
      );
      await tester.pumpAndSettle();
      expect(find.text('alex@example.co'), findsOneWidget);
    }
  });
}

Future<void> _sendEditorKey(
  WidgetTester tester,
  LogicalKeyboardKey key,
  String macSelector,
) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS) {
    // The macOS embedder forwards editing keys as text input selectors.
    final channel = SystemChannels.textInput;
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        MethodCall('TextInputClient.performSelectors', [
          -1,
          [macSelector],
        ]),
      ),
      null,
    );
  } else {
    await tester.sendKeyEvent(key);
  }
}
