import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_example/main.dart';

void main() {
  testWidgets('Preview shows the trimmed name and preserves the field', (
    tester,
  ) async {
    await tester.pumpWidget(const ProfileApp());
    await tester.enterText(find.byType(EditableText), ' Ada ');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Ada!'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Ada!'), findsNothing);
    expect(find.text(' Ada '), findsOneWidget);
  });
}
