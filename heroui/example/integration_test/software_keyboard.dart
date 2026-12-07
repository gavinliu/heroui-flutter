import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> expectSoftwareKeyboard(WidgetTester tester) async {
  for (
    var attempt = 0;
    attempt < 30 && tester.view.viewInsets.bottom == 0;
    attempt++
  ) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  final inset = tester.view.viewInsets.bottom;
  expect(inset, greaterThan(0), reason: 'System keyboard opened');
  debugPrint('System keyboard inset: $inset physical pixels');
}
