// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_example/main.dart';

void main() {
  testWidgets('catalog email clears its validation error when corrected', (
    tester,
  ) async {
    await tester.pumpWidget(const GalleryApp());
    await tester.tap(find.byKey(const ValueKey('catalog-textField')));
    await tester.pumpAndSettle();

    final error = find.text('Enter a valid email address.');
    expect(error, findsOneWidget);
    await tester.enterText(find.text('not-an-email'), 'alex@example.com');
    await tester.pumpAndSettle();

    expect(find.text('alex@example.com'), findsOneWidget);
    expect(error, findsNothing);
  });

  testWidgets('wide gallery validates and submits the composed form', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GalleryApp());
    await tester.tap(find.byKey(const ValueKey('catalog-form')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('catalog-select')), findsOneWidget);
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Choose a role.'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).at(0), 'Alex Rivera');
    await tester.enterText(find.byType(EditableText).at(1), 'alex@example.com');
    await tester.tap(find.text('Select an option'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Engineer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(
      find.text('Profile saved for Alex Rivera · Engineer'),
      findsOneWidget,
    );
  });

  testWidgets('narrow catalog navigates back and changes theme', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GalleryApp());
    await tester.tap(find.byKey(const ValueKey('catalog-card')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('catalog-select')), findsNothing);
    await tester.tap(find.byTooltip('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.tap(find.byTooltip('Back to catalog'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('catalog-select')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
