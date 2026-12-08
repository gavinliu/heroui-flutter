// hasFlag keeps the same accessibility assertions on the Flutter 3.32 SDK.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/slider.dart';

Widget host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(child: SizedBox(width: 300, child: child)),
  ),
);

Future<void> key(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

void main() {
  testWidgets('focus action selects the specific keyboard slider thumb', (
    tester,
  ) async {
    final results = <RangeValues>[];
    await tester.pumpWidget(
      host(
        HeroRangeSlider(
          values: const RangeValues(2, 7),
          min: 0,
          max: 10,
          step: 1,
          lowerSemanticLabel: 'Lower',
          upperSemanticLabel: 'Upper',
          onChanged: results.add,
        ),
      ),
    );
    for (final label in ['Lower', 'Upper']) {
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      expect(node.getSemanticsData().hasAction(SemanticsAction.focus), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.focus);
      await tester.pumpAndSettle();
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(label))
            .getSemanticsData()
            .hasFlag(SemanticsFlag.isFocused),
        isTrue,
        reason: label,
      );
      await key(tester, LogicalKeyboardKey.arrowRight);
    }
    expect(results, [const RangeValues(3, 7), const RangeValues(2, 8)]);
  });

  testWidgets(
    'single slider publishes decimal steps, but caller controls value',
    (tester) async {
      final results = <double>[];
      Widget slider(double value) => host(
        HeroSlider(
          label: 'Gain',
          min: 0.1,
          max: 0.95,
          step: 0.1,
          value: value,
          formatValue: (value) => value.toStringAsFixed(2),
          onChanged: results.add,
        ),
      );
      await tester.pumpWidget(slider(0.2));
      await key(tester, LogicalKeyboardKey.tab);
      await key(tester, LogicalKeyboardKey.arrowRight);
      expect(results, [0.3]);
      expect(find.text('0.20'), findsOneWidget);
      await tester.pumpWidget(slider(0.3));
      expect(find.text('0.30'), findsOneWidget);
      await key(tester, LogicalKeyboardKey.end);
      await tester.pumpWidget(slider(0.95));
      await key(tester, LogicalKeyboardKey.arrowLeft);
      await key(tester, LogicalKeyboardKey.home);
      expect(results, [0.3, 0.95, 0.9, 0.1]);
    },
  );

  testWidgets('range endpoints have independent focus and cannot cross', (
    tester,
  ) async {
    final results = <RangeValues>[];
    await tester.pumpWidget(
      host(
        HeroRangeSlider(
          values: const RangeValues(2, 7),
          min: 0,
          max: 10,
          onChanged: results.add,
        ),
      ),
    );
    await key(tester, LogicalKeyboardKey.tab);
    await key(tester, LogicalKeyboardKey.end);
    await key(tester, LogicalKeyboardKey.tab);
    await key(tester, LogicalKeyboardKey.home);
    expect(results, [const RangeValues(7, 7), const RangeValues(2, 2)]);
    expect(find.text('2 – 7'), findsOneWidget);
  });

  testWidgets(
    'touch and mouse adjust either range endpoint, respecting bounds',
    (tester) async {
      var values = const RangeValues(20, 80);
      final changed = <RangeValues>[];
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => HeroRangeSlider(
              values: values,
              onChanged: (next) => setState(() {
                values = next;
                changed.add(next);
              }),
            ),
          ),
        ),
      );
      final rect = tester.getRect(find.byType(HeroRangeSlider));
      final y = rect.bottom - 22;
      await tester.dragFrom(Offset(rect.left + 68, y), const Offset(-90, 0));
      await tester.pump();
      expect(changed.last, const RangeValues(0, 80));
      await tester.dragFrom(
        Offset(rect.right - 68, y),
        const Offset(92, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      expect(changed.last, const RangeValues(0, 100));
      expect(find.text('0 – 100'), findsOneWidget);
    },
  );

  testWidgets(
    'semantics expose formatted values and independent bounded actions',
    (tester) async {
      final changed = <RangeValues>[];
      await tester.pumpWidget(
        host(
          HeroRangeSlider(
            values: const RangeValues(0.1, 0.5),
            min: 0.1,
            max: 0.5,
            step: 0.1,
            onChanged: changed.add,
            lowerSemanticLabel: 'Minimum gain',
            upperSemanticLabel: 'Maximum gain',
            formatValue: (value) => '${value.toStringAsFixed(1)} dB',
          ),
        ),
      );
      final lower = tester.getSemantics(find.bySemanticsLabel('Minimum gain'));
      final upper = tester.getSemantics(find.bySemanticsLabel('Maximum gain'));
      expect(lower.value, '0.1 dB');
      expect(upper.value, '0.5 dB');
      expect(
        lower.getSemanticsData().hasAction(SemanticsAction.decrease),
        isFalse,
      );
      expect(
        upper.getSemanticsData().hasAction(SemanticsAction.increase),
        isFalse,
      );
      lower.owner!.performAction(lower.id, SemanticsAction.increase);
      upper.owner!.performAction(upper.id, SemanticsAction.decrease);
      expect(changed, [
        const RangeValues(0.2, 0.5),
        const RangeValues(0.1, 0.4),
      ]);
    },
  );

  testWidgets('disabled range exposes values without focus or edit actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const HeroRangeSlider(values: RangeValues(0, 86), onChanged: null)),
    );
    final rect = tester.getRect(find.byType(HeroRangeSlider));
    await tester.tapAt(Offset(rect.right - 15, rect.bottom - 22));
    await key(tester, LogicalKeyboardKey.tab);
    await key(tester, LogicalKeyboardKey.arrowRight);
    expect(find.text('0 – 86'), findsOneWidget);
    for (final label in ['Lower value', 'Upper value']) {
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      expect(
        node.getSemanticsData().hasFlag(SemanticsFlag.isFocusable),
        isFalse,
      );
      expect(node.getSemanticsData().hasFlag(SemanticsFlag.isEnabled), isFalse);
      expect(
        node.getSemanticsData().hasAction(SemanticsAction.increase),
        isFalse,
      );
      expect(
        node.getSemanticsData().hasAction(SemanticsAction.decrease),
        isFalse,
      );
    }
  });
}
