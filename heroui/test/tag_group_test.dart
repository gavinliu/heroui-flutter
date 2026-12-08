// SemanticsData.hasFlag supports both Flutter 3.32 and the current SDK.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/tag_group.dart';

const _flutter = HeroTagItem(value: 'flutter', label: 'Flutter');
const _rust = HeroTagItem(value: 'rust', label: 'Rust');

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Align(alignment: Alignment.topLeft, child: child),
  ),
);

void main() {
  testWidgets('single selection stays controlled and can be cleared', (
    tester,
  ) async {
    final changed = <Set<String>>[];

    Future<void> render(Set<String> selected) => tester.pumpWidget(
      _host(
        HeroTagGroup<String>(
          items: const [_flutter, _rust],
          selectionMode: HeroTagSelectionMode.single,
          selectedValues: selected,
          onSelectionChanged: changed.add,
        ),
      ),
    );

    bool isSelected(String label) => tester
        .getSemantics(find.bySemanticsLabel(label))
        .getSemanticsData()
        .hasFlag(SemanticsFlag.isSelected);

    await render({'flutter'});
    expect(isSelected('Flutter'), isTrue);
    await tester.tap(find.text('Rust'));
    await tester.pumpAndSettle();
    expect(changed, [
      {'rust'},
    ]);
    expect(isSelected('Flutter'), isTrue);
    expect(isSelected('Rust'), isFalse);

    await render({'rust'});
    expect(isSelected('Rust'), isTrue);
    await tester.tap(find.text('Rust'));
    expect(changed.last, isEmpty);
  });

  testWidgets(
    'remove is a separate keyboard action and emptiness is controlled',
    (tester) async {
      final changes = <Set<String>>[];
      final removals = <String>[];

      Future<void> render(List<HeroTagItem<String>> items) => tester.pumpWidget(
        _host(
          HeroTagGroup<String>(
            items: items,
            selectionMode: HeroTagSelectionMode.multiple,
            selectedValues: const {'flutter'},
            onSelectionChanged: changes.add,
            onRemove: removals.add,
            emptyState: const Text('No tags left'),
          ),
        ),
      );

      await render([_flutter, _rust]);
      await tester.tap(find.text('Rust'));
      expect(changes, [
        {'flutter', 'rust'},
      ]);
      await tester.pumpAndSettle();

      final removeRust = find.bySemanticsLabel('Remove Rust');
      expect(
        tester
            .getSemantics(removeRust)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      for (final name in ['Flutter', 'Remove Flutter', 'Rust', 'Remove Rust']) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(
          tester
              .getSemantics(find.bySemanticsLabel(name))
              .getSemanticsData()
              .hasFlag(SemanticsFlag.isFocused),
          isTrue,
          reason: name,
        );
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(removals, ['rust']);
      expect(changes, hasLength(1));
      expect(find.text('Rust'), findsOneWidget);

      await render([_flutter]);
      await tester.tap(find.bySemanticsLabel('Remove Flutter'));
      await tester.pumpAndSettle();
      expect(removals, ['rust', 'flutter']);
      expect(changes, hasLength(1));
      expect(find.text('No tags left'), findsNothing);
      await render([]);
      expect(find.text('No tags left'), findsOneWidget);
    },
  );

  testWidgets(
    'disabled custom tag exposes its name but has no usable actions',
    (tester) async {
      final changes = <Set<String>>[];
      final removals = <String>[];
      await tester.pumpWidget(
        _host(
          HeroTagGroup<String>(
            items: const [
              HeroTagItem(
                value: 'flutter',
                label: 'Flutter',
                child: Icon(Icons.flutter_dash),
              ),
              _rust,
            ],
            disabledValues: const {'flutter'},
            selectionMode: HeroTagSelectionMode.multiple,
            onSelectionChanged: changes.add,
            onRemove: removals.add,
          ),
        ),
      );
      expect(find.byIcon(Icons.flutter_dash), findsOneWidget);
      for (final label in ['Flutter', 'Remove Flutter']) {
        final tag = find.bySemanticsLabel(label);
        final node = tester.getSemantics(tag);
        expect(
          node.getSemanticsData().hasFlag(SemanticsFlag.hasEnabledState),
          isTrue,
          reason: label,
        );
        expect(
          node.getSemanticsData().hasFlag(SemanticsFlag.isEnabled),
          isFalse,
        );
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
        await tester.tap(tag);
      }
      expect(changes, isEmpty);
      expect(removals, isEmpty);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Rust'))
            .getSemanticsData()
            .hasFlag(SemanticsFlag.isFocused),
        isTrue,
      );
    },
  );

  testWidgets('removal-only tags wrap in a narrow, large-text layout', (
    tester,
  ) async {
    final removed = <String>[];
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: SizedBox(
              width: 180,
              child: HeroTagGroup<String>(
                items: const [
                  HeroTagItem(value: 'reading', label: 'Reading list'),
                  HeroTagItem(value: 'finished', label: 'Finished books'),
                ],
                onRemove: removed.add,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.text('Finished books')).dy,
      greaterThan(tester.getTopLeft(find.text('Reading list')).dy),
    );
    await tester.tap(find.bySemanticsLabel('Remove Finished books'));
    expect(removed, ['finished']);
  });
}
