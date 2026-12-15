import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> sendEditorKey(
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
