// SemanticsData.hasFlag supports both Flutter 3.32 and the current SDK.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/animated_wrap.dart';
import 'package:heroui/src/tag_group.dart';

const _flutter = HeroTagItem(value: 'flutter', label: 'Flutter');
const _rust = HeroTagItem(value: 'rust', label: 'Rust');

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Align(alignment: Alignment.topLeft, child: child),
  ),
);

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('remove uses the icon hit slop in ${direction.name}', (
      tester,
    ) async {
      final removed = <String>[];
      final selected = <Set<String>>[];
      await tester.pumpWidget(
        _host(
          Directionality(
            textDirection: direction,
            child: HeroTagGroup<String>(
              items: const [_flutter],
              selectionMode: HeroTagSelectionMode.single,
              onSelectionChanged: selected.add,
              onRemove: removed.add,
            ),
          ),
        ),
      );
      final icon = tester.getRect(find.byType(HeroTagRemoveIcon));
      final ltr = direction == TextDirection.ltr;
      await tester.tapAt(
        Offset(ltr ? icon.left - 6 : icon.right + 6, icon.center.dy),
      );
      expect(removed, ['flutter']);
      expect(selected, isEmpty);

      await tester.tapAt(
        Offset(ltr ? icon.right + 9 : icon.left - 9, icon.center.dy),
      );
      expect(removed, ['flutter']);
      expect(selected, [
        {'flutter'},
      ]);
    });

    testWidgets('tag and remove retain their own press in ${direction.name}', (
      tester,
    ) async {
      final selections = <Set<String>>[];
      final removals = <String>[];
      await tester.pumpWidget(
        _host(
          Padding(
            padding: const EdgeInsets.all(60),
            child: Directionality(
              textDirection: direction,
              child: HeroTagGroup<String>(
                items: const [_flutter],
                selectedValues: const {},
                selectionMode: HeroTagSelectionMode.single,
                onSelectionChanged: selections.add,
                onRemove: removals.add,
              ),
            ),
          ),
        ),
      );

      final tag = tester.getRect(find.byKey(const ValueKey('flutter')));
      final icon = tester.getRect(find.byType(HeroTagRemoveIcon));
      final text = tester.getCenter(find.text('Flutter'));
      final ltr = direction == TextDirection.ltr;
      final sign = ltr ? 1 : -1;
      final tagEnd = ltr ? tag.right : tag.left;
      final iconStart = ltr ? icon.left : icon.right;
      final iconEnd = ltr ? icon.right : icon.left;
      Offset at(double x) => Offset(x, icon.center.dy);

      Future<void> drag(Offset from, Offset to) async {
        final press = await tester.startGesture(from);
        await press.moveTo(to);
        await press.up();
        await tester.pumpAndSettle();
      }

      await drag(text, at(tagEnd + sign * 13));
      await drag(at(tagEnd - sign), text);
      expect(selections, [
        {'flutter'},
        {'flutter'},
      ]);
      expect(removals, isEmpty);

      await drag(icon.center, at(iconEnd + sign * 25));
      await drag(at(iconStart - sign * 6), at(iconStart - sign * 25));
      expect(removals, ['flutter', 'flutter']);

      // Leaving the remove region over the tag body cancels the press.
      await drag(icon.center, at(iconStart - sign * 34));
      expect(removals, ['flutter', 'flutter']);
      expect(selections, hasLength(2));
    });

    testWidgets('keyed tags reflow across runs in ${direction.name}', (
      tester,
    ) async {
      final tags = ['A', 'B', 'C', 'D'];
      await tester.pumpWidget(
        _host(
          Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox(
                width: 176,
                child: StatefulBuilder(
                  builder: (context, setState) => HeroTagGroup<String>(
                    items: [
                      for (final id in tags) HeroTagItem(value: id, label: id),
                    ],
                    animateLayout: true,
                    onRemove: (id) => setState(() => tags.remove(id)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final survivor = find.text('D');
      final start = tester.getCenter(survivor);
      expect(start.dy, greaterThan(tester.getCenter(find.text('C')).dy));

      await tester.tap(find.bySemanticsLabel('Remove A'));
      await tester.pump();
      expect(find.text('A'), findsNothing);
      expect(tester.getCenter(survivor), start);

      await tester.pump(const Duration(milliseconds: 120));
      final intermediate = tester.getCenter(survivor);
      await tester.pumpAndSettle();
      final end = tester.getCenter(survivor);
      expect(intermediate.dy, inExclusiveRange(end.dy, start.dy));
      expect(
        intermediate.dx,
        direction == TextDirection.ltr
            ? inExclusiveRange(start.dx, end.dx)
            : inExclusiveRange(end.dx, start.dx),
      );
      expect(end.dy, tester.getCenter(find.text('B')).dy);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('reduced motion settles a wrap already in flight', (
    tester,
  ) async {
    const key = ValueKey('surviving tile');
    Future<void> show({required bool first, required bool reduced}) =>
        tester.pumpWidget(
          _host(
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduced),
                child: HeroAnimatedWrap(
                  children: [
                    if (first)
                      const SizedBox(
                        key: ValueKey('first tile'),
                        width: 40,
                        height: 20,
                      ),
                    const SizedBox(key: key, width: 40, height: 20),
                  ],
                ),
              ),
            ),
          ),
        );
    final tile = find.byKey(key);
    await show(first: true, reduced: false);
    expect(tester.getTopLeft(tile).dx, 48);
    await show(first: false, reduced: false);
    await tester.pump(const Duration(milliseconds: 110));
    expect(tester.getTopLeft(tile).dx, inExclusiveRange(0, 48));
    await show(first: false, reduced: true);
    expect(tester.getTopLeft(tile).dx, 0);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a moving child is tappable and can retarget without jumping', (
    tester,
  ) async {
    const key = ValueKey('survivor');
    var taps = 0;
    Future<void> show(int preceding) => tester.pumpWidget(
      _host(
        SizedBox(
          width: 280,
          child: HeroAnimatedWrap(
            spacing: 20,
            children: [
              for (var index = 0; index < preceding; index++)
                SizedBox(key: ValueKey(index), width: 40, height: 24),
              GestureDetector(
                key: key,
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
                child: const SizedBox(width: 40, height: 24),
              ),
            ],
          ),
        ),
      ),
    );
    final survivor = find.byKey(key);
    await show(3);
    await show(2);
    await tester.pump(const Duration(milliseconds: 32));
    final moving = tester.getCenter(survivor);
    expect(moving.dx, inExclusiveRange(160, 200));
    await tester.tapAt(moving);
    expect(taps, 1);

    await show(1);
    expect(tester.getCenter(survivor), moving);
    await tester.pumpAndSettle();
    expect(tester.getCenter(survivor).dx, 80);
  });

  testWidgets('tags animate when a disappearing footer recenters the group', (
    tester,
  ) async {
    Set<String> selected = {'flutter'};
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 240,
          height: 400,
          child: Center(
            child: StatefulBuilder(
              builder: (context, setState) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HeroTagGroup<String>(
                    items: const [_flutter, _rust],
                    selectedValues: selected,
                    selectionMode: HeroTagSelectionMode.multiple,
                    animateLayout: true,
                    onSelectionChanged: (values) =>
                        setState(() => selected = values),
                  ),
                  if (selected.isNotEmpty) const SizedBox(height: 88),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final tag = find.text('Rust');
    final start = tester.getCenter(tag);
    await tester.tap(find.text('Flutter'));
    await tester.pump();
    expect(selected, isEmpty);
    expect(tester.getCenter(tag), start);

    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(tag).dy, inExclusiveRange(start.dy, start.dy + 44));
    await tester.pumpAndSettle();
    expect(tester.getCenter(tag), start + const Offset(0, 44));
  });

  testWidgets('wrap reflow follows a simultaneous ancestor transform', (
    tester,
  ) async {
    const key = ValueKey('translated tag');
    Future<void> show({required bool remove, required double dy}) =>
        tester.pumpWidget(
          _host(
            Transform.translate(
              offset: Offset(0, dy),
              child: HeroAnimatedWrap(
                children: [
                  if (!remove)
                    const SizedBox(
                      key: ValueKey('removed tag'),
                      width: 40,
                      height: 24,
                    ),
                  const SizedBox(key: key, width: 40, height: 24),
                ],
              ),
            ),
          ),
        );

    final tag = find.byKey(key);
    await show(remove: false, dy: 0);
    final start = tester.getTopLeft(tag);
    await show(remove: true, dy: 20);
    expect(tester.getTopLeft(tag), start + const Offset(0, 20));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(tag), const Offset(0, 20));
  });

  testWidgets('a surviving wrap child springs its width and height', (
    tester,
  ) async {
    const tileKey = ValueKey('resizing tile');
    const nextKey = ValueKey('next tile');
    Future<void> show(Size size, {bool animate = true}) => tester.pumpWidget(
      _host(
        SizedBox(
          width: 240,
          child: HeroAnimatedWrap(
            animate: animate,
            children: [
              SizedBox(key: tileKey, width: size.width, height: size.height),
              const SizedBox(key: nextKey, width: 40, height: 24),
            ],
          ),
        ),
      ),
    );

    final tile = find.byKey(tileKey);
    final next = find.byKey(nextKey);
    const small = Size(40, 24);
    const large = Size(120, 56);
    await show(small);
    await show(large);
    expect(tester.getSize(tile), small);
    expect(tester.getTopLeft(next).dx, 48);

    await tester.pump(const Duration(microseconds: 16667));
    // The first default layout spring frame advances by about 2.65 percent.
    final frame = tester.getSize(tile);
    expect(frame.width, closeTo(42.12, .01));
    expect(frame.height, closeTo(24.85, .01));
    expect(tester.getTopLeft(next).dx, closeTo(50.12, .01));

    const smaller = Size(28, 18);
    await show(smaller);
    expect(tester.getSize(tile), frame);
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.getSize(tile).width, inExclusiveRange(28, frame.width));
    expect(tester.getSize(tile).height, inExclusiveRange(18, frame.height));

    await show(smaller, animate: false);
    expect(tester.getSize(tile), smaller);
    expect(tester.getTopLeft(next).dx, 36);
    await tester.pumpAndSettle();
  });

  testWidgets('a tag can change label and be removed during its resize', (
    tester,
  ) async {
    const tag = ValueKey('message');
    Future<void> show(String? label) => tester.pumpWidget(
      _host(
        SizedBox(
          width: 168,
          child: HeroTagGroup<String>(
            items: [
              if (label != null) HeroTagItem(value: tag.value, label: label),
              _rust,
            ],
            animateLayout: true,
            onRemove: (_) {},
          ),
        ),
      ),
    );
    await show('Note');
    final first = find.byKey(tag);
    final start = tester.getSize(first);
    await show('A longer message that wraps onto several lines');
    expect(tester.getSize(first), start);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.getSize(first).width, greaterThan(start.width));
    expect(tester.getSize(first).height, greaterThan(start.height));

    await show(null);
    expect(first, findsNothing);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Remove Rust').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'a group can select and clear tags without a selection callback',
    (tester) async {
      await tester.pumpWidget(
        _host(
          const HeroTagGroup<String>(
            items: [_flutter, _rust],
            selectionMode: HeroTagSelectionMode.single,
            defaultSelectedValues: {'rust'},
          ),
        ),
      );

      bool isSelected(String label) => tester
          .getSemantics(find.bySemanticsLabel(label))
          .getSemanticsData()
          .hasFlag(SemanticsFlag.isSelected);

      Color? currentColor(String label) => tester
          .renderObject<RenderParagraph>(find.text(label))
          .text
          .style
          ?.color;

      expect(isSelected('Rust'), isTrue);
      final selectedColor = currentColor('Rust');
      final restingColor = currentColor('Flutter');
      await tester.tap(find.text('Flutter'));
      await tester.pump();
      expect(currentColor('Flutter'), selectedColor);
      expect(currentColor('Rust'), restingColor);
      expect(isSelected('Flutter'), isTrue);
      await tester.tap(find.text('Rust'));
      await tester.pumpAndSettle();
      expect(isSelected('Flutter'), isFalse);
      expect(isSelected('Rust'), isTrue);
      await tester.tap(find.text('Rust'));
      await tester.pumpAndSettle();
      expect(isSelected('Rust'), isFalse);
    },
  );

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
    'item actions follow group requests without selecting on remove',
    (tester) async {
      final events = <String>[];
      await tester.pumpWidget(
        _host(
          HeroTagGroup<String>(
            items: [
              HeroTagItem(
                value: 'flutter',
                label: 'Flutter',
                contentBuilder: (_, selected, enabled) =>
                    Text(selected ? 'Chosen' : 'Choose'),
                onPressed: () => events.add('item pressed'),
                onRemove: () => events.add('item remove'),
              ),
            ],
            selectionMode: HeroTagSelectionMode.single,
            onSelectionChanged: (values) =>
                events.add('select ${values.single}'),
            onRemove: (value) => events.add('remove $value'),
          ),
        ),
      );

      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      expect(events, ['select flutter', 'item pressed']);
      expect(find.text('Chosen'), findsOneWidget);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Flutter'))
            .getSemanticsData()
            .hasFlag(SemanticsFlag.isSelected),
        isTrue,
      );

      await tester.tap(find.bySemanticsLabel('Remove Flutter'));
      await tester.pumpAndSettle();
      expect(events, [
        'select flutter',
        'item pressed',
        'remove flutter',
        'item remove',
      ]);
      expect(find.text('Chosen'), findsOneWidget);
    },
  );

  testWidgets('tags can activate and remove independently of the group', (
    tester,
  ) async {
    final events = <String>[];
    Future<void> show(HeroTagSelectionMode mode) => tester.pumpWidget(
      _host(
        HeroTagGroup<String>(
          items: [
            HeroTagItem(
              value: 'rust',
              label: 'Rust',
              onPressed: () => events.add('pressed'),
              onRemove: () => events.add('removed'),
            ),
            HeroTagItem(
              value: 'flutter',
              label: 'Flutter',
              contentBuilder: (_, selected, enabled) =>
                  Text(enabled ? 'Available' : 'Unavailable'),
              onPressed: () => events.add('disabled pressed'),
              onRemove: () => events.add('disabled remove'),
            ),
          ],
          disabledValues: const {'flutter'},
          selectionMode: mode,
          selectedValues: const {},
        ),
      ),
    );

    await show(HeroTagSelectionMode.none);
    expect(find.text('Unavailable'), findsOneWidget);
    for (final name in ['Flutter', 'Remove Flutter']) {
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(name))
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isFalse,
      );
    }
    await tester.tap(find.text('Rust'));
    await tester.tap(find.bySemanticsLabel('Remove Rust'));
    await tester.pumpAndSettle();
    expect(events, ['pressed', 'removed']);

    await show(HeroTagSelectionMode.single);
    await tester.tap(find.text('Rust'));
    await tester.pumpAndSettle();
    expect(events, ['pressed', 'removed', 'pressed']);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Rust'))
          .getSemanticsData()
          .hasFlag(SemanticsFlag.isSelected),
      isFalse,
    );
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

  testWidgets('Android tag labels wrap at the native pixel width', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(devicePixelRatio: 2.625),
            child: const DefaultTextStyle(
              style: TextStyle(letterSpacing: 0),
              child: SizedBox(
                width: 104.2,
                child: HeroTagGroup<String>(
                  items: [
                    HeroTagItem(value: 'go', label: 'Go'),
                    HeroTagItem(value: 'up', label: 'Up'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getTopLeft(find.text('Up')).dy,
      greaterThan(tester.getTopLeft(find.text('Go')).dy),
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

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
