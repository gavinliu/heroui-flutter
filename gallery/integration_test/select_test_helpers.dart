import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';
import 'package:heroui_example/main.dart' show Demo, GalleryApp;

import 'gallery_navigation.dart';

Finder selectLabeled(String label) => find.byWidgetPredicate(
  (widget) => widget is HeroSelect<String> && widget.label == label,
);

// Limit the value to the trigger: an anchored popup shares the Select subtree
// and may render the same label again as an option.
Finder selectTrigger(Finder select) => find.descendant(
  of: select,
  matching: find.byElementPredicate(
    (element) =>
        element.widget is TextButton &&
        element.findAncestorWidgetOfExactType<MenuItemButton>() == null,
    description: 'the Select trigger, not its menu options',
  ),
);

Finder visibleValue(Finder select, String value) =>
    find.descendant(of: selectTrigger(select), matching: find.text(value));

Future<void> openSelectDemo(WidgetTester tester) async {
  await tester.pumpWidget(const GalleryApp());
  await tester.pumpAndSettle();
  final demo = find.byKey(const ValueKey('catalog-select'));
  await tester.ensureVisible(demo);
  await tester.tap(demo);
  await tester.pumpAndSettle();
  expectDemoNavigation(tester, Demo.select);
}
