import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui_example/main.dart';

/// Native v1.1.1's Free list. Radio and SubMenu are parts of their owners,
/// and the Native Text entry is named Typography in its examples.
const _freeEntries = {
  'Button',
  'Card',
  'TextField',
  'Select',
  'PressableFeedback',
  'Spinner',
  'CloseButton',
  'Surface',
  'Label',
  'Input',
  'Description',
  'FieldError',
  'BottomSheet',
  'Popover',
  'Dialog',
  'Menu',
  'Separator',
  'Checkbox',
  'Switch',
  'RadioGroup',
  'ControlField',
  'Slider',
  'InputGroup',
  'SearchField',
  'TextArea',
  'InputOTP',
  'Accordion',
  'ListGroup',
  'Tabs',
  'TagGroup',
  'Alert',
  'Skeleton',
  'SkeletonGroup',
  'Toast',
  'LinkButton',
  'Avatar',
  'Chip',
  'Typography',
  'ScrollShadow',
};

void main() {
  testWidgets('all 39 Native Free entries mount as standalone Gallery demos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final demos = Demo.values.where(
      (demo) => demo != Demo.overview && demo != Demo.form,
    );
    expect(demos.map((demo) => demo.title), unorderedEquals(_freeEntries));
    expect(demos, hasLength(39));

    await tester.pumpWidget(const GalleryApp());
    final catalog = find.byKey(const ValueKey('gallery-catalog'));
    final scrollable = find.descendant(
      of: catalog,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;

    // The enum is grouped for implementation, not necessarily for UI
    // navigation. Reset only the list position so every route starts visible
    // from a known boundary. Fixed pumps tolerate animated loading demos.
    for (final demo in demos) {
      position.jumpTo(0);
      await tester.pump();
      final entry = find.byKey(ValueKey('catalog-${demo.name}'));
      await tester.scrollUntilVisible(entry, 120, scrollable: scrollable);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(entry);
      await tester.pump(const Duration(milliseconds: 300));
      final detail = find.byKey(ValueKey(demo));
      expect(detail, findsOneWidget, reason: demo.title);
      expect(
        find.descendant(of: detail, matching: find.text(demo.title)),
        findsWidgets,
        reason: demo.title,
      );
      expect(tester.takeException(), isNull, reason: demo.title);
    }

    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
}
