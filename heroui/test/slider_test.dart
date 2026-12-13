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

  testWidgets('an uncontrolled slider updates without an observer', (
    tester,
  ) async {
    final commits = <double>[];
    Widget slider({double? initialValue, bool enabled = true}) => host(
      HeroSlider.uncontrolled(
        initialValue: initialValue,
        enabled: enabled,
        min: 10,
        step: 10,
        label: 'Volume',
        onChangeEnd: commits.add,
      ),
    );
    await tester.pumpWidget(slider());
    final thumb = find.bySemanticsLabel('Volume');
    String? value() => tester.getSemantics(thumb).getSemanticsData().value;
    expect(value(), '10');

    final bounds = tester.getRect(find.byType(HeroSlider));
    final tap = Offset(
      bounds.left + 14 + (bounds.width - 28) * .8,
      tester.getCenter(thumb).dy,
    );
    await tester.tapAt(tap);
    await tester.pumpAndSettle();
    expect(value(), '80');
    expect(commits, [80]);

    await tester.pumpWidget(slider(initialValue: 30, enabled: false));
    await tester.tapAt(tap - const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(value(), '80');
    expect(commits, [80]);
    expect(
      tester
          .getSemantics(thumb)
          .getSemanticsData()
          .hasAction(SemanticsAction.increase),
      isFalse,
    );

    await tester.pumpWidget(slider(initialValue: 30));
    await tester.tapAt(tap - const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(value(), '60');
    expect(commits, [80, 60]);
  });

  testWidgets('uncontrolled ranges report a rail tap before the state change', (
    tester,
  ) async {
    final changes = <RangeValues>[];
    final commits = <RangeValues>[];
    Widget slider({double min = 0, double max = 100}) => host(
      HeroRangeSlider.uncontrolled(
        initialValues: const RangeValues(20, 80),
        min: min,
        max: max,
        lowerSemanticLabel: 'Low',
        onChanged: changes.add,
        onChangeEnd: commits.add,
      ),
    );

    await tester.pumpWidget(slider());
    final bounds = tester.getRect(find.byType(HeroRangeSlider));
    await tester.tapAt(
      Offset(
        bounds.left + 14 + (bounds.width - 28) * .6,
        tester.getCenter(find.bySemanticsLabel('Low')).dy,
      ),
    );
    expect(commits, [const RangeValues(20, 60)]);
    expect(changes, isEmpty);
    await tester.pump();
    expect(changes, [const RangeValues(20, 60)]);
    expect(find.text('20 – 60'), findsOneWidget);

    await tester.pumpWidget(slider(min: 30, max: 50));
    expect(find.text('30 – 50'), findsOneWidget);
    await tester.pumpWidget(slider());
    expect(find.text('20 – 60'), findsOneWidget);
    expect(changes, [const RangeValues(20, 60)]);
  });

  testWidgets('an uncontrolled multi-thumb slider owns its starting values', (
    tester,
  ) async {
    final initial = <double>[20, 50, 80];
    final changes = <List<double>>[];
    Widget slider(List<double> initialValues) => host(
      HeroMultiThumbSlider.uncontrolled(
        initialValues: initialValues,
        label: 'Threshold',
        onChanged: (values) {
          changes.add(List.of(values));
          values[0] = 0;
        },
      ),
    );

    await tester.pumpWidget(slider(initial));
    final middle = tester.getSemantics(find.bySemanticsLabel('Threshold 2'));
    middle.owner!.performAction(middle.id, SemanticsAction.focus);
    await tester.pump();
    await key(tester, LogicalKeyboardKey.end);
    expect(initial, [20, 50, 80]);
    expect(changes, [
      [20, 80, 80],
    ]);
    expect(find.text('20 – 80 – 80'), findsOneWidget);

    await tester.pumpWidget(slider([30]));
    expect(find.text('20 – 80 – 80'), findsOneWidget);
    expect(find.bySemanticsLabel('Threshold 3'), findsOneWidget);
  });

  testWidgets('a three-thumb slider adjusts the nearest or focused thumb', (
    tester,
  ) async {
    final changes = <List<double>>[];
    final commits = <List<double>>[];
    await tester.pumpWidget(
      host(
        HeroMultiThumbSlider(
          values: const [20, 50, 80],
          semanticLabels: const ['Low', 'Middle', 'High'],
          onChanged: changes.add,
          onChangeEnd: commits.add,
        ),
      ),
    );
    final slider = tester.getRect(find.byType(HeroMultiThumbSlider));
    final middle = find.bySemanticsLabel('Middle');
    final rail = tester.getCenter(middle).dy;
    double x(double fraction) =>
        slider.left + 14 + (slider.width - 28) * fraction;

    await tester.tapAt(Offset(x(.60), rail));
    await tester.tapAt(Offset(x(.35), rail));
    expect(changes, [
      [20, 60, 80],
      [35, 50, 80],
    ]);
    expect(commits, changes);

    final node = tester.getSemantics(middle);
    node.owner!.performAction(node.id, SemanticsAction.focus);
    await tester.pump();
    await key(tester, LogicalKeyboardKey.home);
    await key(tester, LogicalKeyboardKey.end);
    expect(changes.skip(2), [
      [20, 20, 80],
      [20, 80, 80],
    ]);
    expect(find.text('20 – 50 – 80'), findsOneWidget);
  });

  testWidgets(
    'removing a pressed slider thumb cancels its interaction',
    (tester) async {
      var values = <double>[20, 50, 80];
      final commits = <List<double>>[];
      final count = ValueNotifier(3);
      addTearDown(count.dispose);
      await tester.pumpWidget(
        host(
          ValueListenableBuilder<int>(
            valueListenable: count,
            builder: (_, length, _) => StatefulBuilder(
              builder: (_, setState) => HeroMultiThumbSlider(
                label: 'Threshold',
                values: values.take(length).toList(),
                onChanged: (next) => setState(() => values = next),
                onChangeEnd: commits.add,
              ),
            ),
          ),
        ),
      );
      final high = find.bySemanticsLabel('Threshold 3');
      final drag = await tester.startGesture(tester.getCenter(high));
      await tester.pump();
      await tester.pumpAndSettle(const Duration(milliseconds: 16));
      final scales = tester.widgetList<ScaleTransition>(
        find.descendant(
          of: find.byType(HeroMultiThumbSlider),
          matching: find.byType(ScaleTransition),
        ),
      );
      expect(scales.map((knob) => knob.scale.value), [1, 1, closeTo(.9, .012)]);
      await drag.moveBy(const Offset(30, 0));
      await drag.moveBy(const Offset(20, 0));
      await tester.pump();
      expect(values.last, greaterThan(80));

      count.value = 2;
      await tester.pump();
      await drag.moveBy(const Offset(-90, 0));
      await drag.up();
      await tester.pumpAndSettle();
      expect(high, findsNothing);
      expect(commits, isEmpty);
      expect(tester.takeException(), isNull);

      final middle = find.bySemanticsLabel('Threshold 2');
      final next = await tester.startGesture(tester.getCenter(middle));
      await next.moveBy(const Offset(30, 0));
      await next.moveBy(const Offset(20, 0));
      await tester.pump();
      await next.up();
      await tester.pumpAndSettle();
      expect(values.last, greaterThan(50));
      expect(commits, [values]);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Android keeps the first active range pan until it releases', (
    tester,
  ) async {
    var values = const RangeValues(20, 75);
    final finished = <RangeValues>[];
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => HeroRangeSlider(
            values: values,
            lowerSemanticLabel: 'Lower',
            upperSemanticLabel: 'Upper',
            onChanged: (next) => setState(() => values = next),
            onChangeEnd: finished.add,
          ),
        ),
      ),
    );
    final lower = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('Lower')),
    );
    final upper = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('Upper')),
    );
    await tester.pump();
    await tester.pumpAndSettle(const Duration(milliseconds: 16));
    final scales = tester
        .widgetList<ScaleTransition>(
          find.descendant(
            of: find.byType(HeroRangeSlider),
            matching: find.byType(ScaleTransition),
          ),
        )
        .map((knob) => knob.scale.value)
        .toList();
    expect(scales, [1, closeTo(.9, .012)]);

    // A resting second finger does not take over an active drag.
    await lower.moveBy(const Offset(18, 0));
    await lower.moveBy(const Offset(18, 0));
    await tester.pump();
    expect(values.start, greaterThan(20));
    final lowerValue = values.start;

    await upper.moveBy(const Offset(-18, 0));
    await upper.moveBy(const Offset(-45, 0));
    await tester.pump();
    expect(values, RangeValues(lowerValue, 75));

    await lower.moveBy(const Offset(18, 0));
    await tester.pump();
    expect(values.start, greaterThan(lowerValue));
    expect(values.end, 75);
    final committedLower = values.start;

    await lower.up();
    await tester.pump();
    expect(finished, [RangeValues(committedLower, 75)]);
    await upper.moveBy(const Offset(-24, 0));
    await tester.pump();
    expect(values.start, committedLower);
    expect(values.end, lessThan(75));
    await upper.up();
    await tester.pumpAndSettle();
    expect(finished, [RangeValues(committedLower, 75)]);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'iOS can move either active range thumb while the other is held still',
    (tester) async {
      var values = const RangeValues(20, 75);
      final finished = <RangeValues>[];
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => HeroRangeSlider(
              values: values,
              lowerSemanticLabel: 'Lower',
              upperSemanticLabel: 'Upper',
              onChanged: (next) => setState(() => values = next),
              onChangeEnd: finished.add,
            ),
          ),
        ),
      );
      final lower = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Lower')),
      );
      final upper = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Upper')),
      );

      await lower.moveBy(const Offset(50, 0));
      await tester.pump();
      expect(values.start, greaterThan(20));
      final lowerValue = values.start;

      await upper.moveBy(const Offset(-45, 0));
      await tester.pump();
      expect(values.start, lowerValue);
      expect(values.end, lessThan(75));
      final upperValue = values.end;

      await lower.moveBy(const Offset(24, 0));
      await upper.moveBy(const Offset(-24, 0));
      await tester.pump();
      expect(values.start, greaterThan(lowerValue));
      expect(values.end, upperValue);

      await upper.moveBy(const Offset(-24, 0));
      await upper.up();
      await tester.pump();
      expect(values.end, lessThan(upperValue));
      expect(finished, [values]);
      await lower.up();
      await tester.pumpAndSettle();
      expect(finished, [values]);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets('range renders controlled values between steps', (tester) async {
    final results = <RangeValues>[];
    await tester.pumpWidget(
      host(
        HeroRangeSlider(
          values: const RangeValues(.24, .75),
          min: .1,
          max: .95,
          step: .1,
          lowerSemanticLabel: 'Lower',
          onChanged: results.add,
        ),
      ),
    );
    expect(find.text('0.24 – 0.75'), findsOneWidget);
    final lower = tester.getSemantics(find.bySemanticsLabel('Lower'));
    expect(lower.value, '0.24');
    lower.owner!.performAction(lower.id, SemanticsAction.increase);
    lower.owner!.performAction(lower.id, SemanticsAction.decrease);
    expect(results, [const RangeValues(.3, .75), const RangeValues(.2, .75)]);
  });

  testWidgets('a rail tap can move the first of two coincident range thumbs', (
    tester,
  ) async {
    final proposals = <RangeValues>[];
    final commits = <RangeValues>[];
    var values = const RangeValues(75, 75);
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => HeroRangeSlider(
            values: values,
            onChanged: (next) => setState(() {
              proposals.add(next);
              values = next;
            }),
            onChangeEnd: commits.add,
          ),
        ),
      ),
    );

    final bounds = tester.getRect(find.byType(HeroRangeSlider));
    Offset rail(double fraction) => Offset(
      bounds.left + 14 + (bounds.width - 28) * fraction,
      bounds.bottom - 10,
    );

    await tester.tapAt(rail(.98));
    await tester.pump();
    const reversed = RangeValues(98, 75);
    expect(proposals, [reversed]);
    expect(commits, [reversed]);
    expect(find.text('98 – 75'), findsOneWidget);
    expect(
      tester.getCenter(find.bySemanticsLabel('Lower value')).dx,
      greaterThan(tester.getCenter(find.bySemanticsLabel('Upper value')).dx),
    );

    await tester.dragFrom(rail(.98), const Offset(-45, 0));
    await tester.pumpAndSettle();
    expect(proposals.last, const RangeValues(75, 75));
    expect(commits.last, proposals.last);
    expect(find.text('75 – 75'), findsOneWidget);

    await tester.tapAt(rail(.38));
    await tester.pumpAndSettle();
    expect(proposals.last, const RangeValues(38, 75));
    expect(commits.last, proposals.last);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('track taps round to a step before clamping to the endpoint', (
    tester,
  ) async {
    final results = <double>[];
    await tester.pumpWidget(
      host(
        HeroSlider(
          value: .5,
          min: .1,
          max: .95,
          step: .1,
          showValue: false,
          onChanged: results.add,
        ),
      ),
    );
    final track = tester.getRect(find.byType(HeroSlider));
    final travel = track.width - 28;
    await tester.tapAt(
      Offset(track.left + 14 + travel * (.94 - .1) / .85, track.center.dy),
    );
    await tester.tapAt(Offset(track.right - 1, track.center.dy));
    expect(results, [.9, .95]);
  });

  testWidgets('drag completion reports the value committed by the owner', (
    tester,
  ) async {
    final proposed = <double>[];
    final committed = <double>[];
    await tester.pumpWidget(
      host(
        HeroSlider(
          value: 30,
          showValue: false,
          onChanged: proposed.add,
          onChangeEnd: committed.add,
        ),
      ),
    );
    final track = tester.getRect(find.byType(HeroSlider));
    final thumb = Offset(
      track.left + 14 + (track.width - 28) * .3,
      track.center.dy,
    );
    final drag = await tester.startGesture(thumb);
    await drag.moveBy(const Offset(18, 0));
    await drag.moveBy(const Offset(70, 0));
    await tester.pump();
    expect(proposed.last, greaterThan(30));
    await drag.up();
    await tester.pumpAndSettle();
    expect(committed, [30]);
  });

  testWidgets('a secondary mouse press leaves the primary slider drag free', (
    tester,
  ) async {
    final changes = <double>[];
    final finished = <double>[];
    await tester.pumpWidget(
      host(
        HeroSlider(
          value: 30,
          semanticLabel: 'Volume',
          onChanged: changes.add,
          onChangeEnd: finished.add,
        ),
      ),
    );
    final thumb = tester.getCenter(find.bySemanticsLabel('Volume'));
    final knob = find.descendant(
      of: find.byType(HeroSlider),
      matching: find.byType(ScaleTransition),
    );
    final secondary = await tester.startGesture(
      thumb,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<ScaleTransition>(knob).scale.value, 1);
    await secondary.up();
    await tester.pumpAndSettle();
    expect(changes, isEmpty);
    expect(finished, isEmpty);

    await tester.dragFrom(
      thumb,
      const Offset(78, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(changes.last, greaterThan(30));
    expect(finished, [30]);
  });

  testWidgets('Android commits a short bare-track swipe at the release point', (
    tester,
  ) async {
    var value = 30.0;
    final finished = <double>[];
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, setState) => HeroSlider(
            value: value,
            showValue: false,
            semanticLabel: 'Volume',
            onChanged: (next) => setState(() => value = next),
            onChangeEnd: finished.add,
          ),
        ),
      ),
    );
    final track = tester.getRect(find.byType(HeroSlider));
    Offset at(double fraction) => Offset(
      track.left + 14 + (track.width - 28) * fraction,
      track.center.dy,
    );
    const release = Duration(milliseconds: 150);
    final quick = await tester.startGesture(at(.6));
    await quick.moveTo(at(.8), timeStamp: const Duration(milliseconds: 110));
    await tester.pump();
    expect(value, 30);
    await quick.up(timeStamp: release);
    await tester.pumpAndSettle();
    expect(value, 80);
    expect(finished, [80]);

    final outside = await tester.startGesture(at(.6));
    await outside.moveTo(
      at(.5) + const Offset(0, 22),
      timeStamp: const Duration(milliseconds: 60),
    );
    await outside.moveTo(at(.4), timeStamp: const Duration(milliseconds: 120));
    await outside.up(timeStamp: release);
    await tester.pumpAndSettle();
    expect(value, 80);
    expect(finished, [80]);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets(
    'thumb release reports committed values even without a pan',
    (tester) async {
      var value = 30.0;
      final finished = <double>[];
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => HeroSlider(
              value: value,
              showValue: false,
              semanticLabel: 'Volume',
              onChanged: (next) => setState(() => value = next),
              onChangeEnd: finished.add,
            ),
          ),
        ),
      );
      final slider = tester.element(find.byType(HeroSlider));
      final android = Theme.of(slider).platform == TargetPlatform.android;
      final thumb = tester.getCenter(find.bySemanticsLabel('Volume'));
      final hold = await tester.startGesture(thumb);
      await tester.pump(const Duration(milliseconds: 650));
      await hold.up(timeStamp: const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(finished, [30]);

      final tap = await tester.startGesture(thumb + const Offset(10, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await tap.up(timeStamp: const Duration(milliseconds: 100));
      expect(finished, [30, 34]);
      await tester.pumpAndSettle();
      final released = android ? 30 : 34;
      expect(finished, [30, 34, released]);

      await tester.tapAt(thumb + const Offset(75, 0));
      await tester.pumpAndSettle();
      expect(finished, [30, 34, released, 58]);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('iOS starts thumb translation at pan activation', (tester) async {
    final changes = <double>[];
    await tester.pumpWidget(
      host(HeroSlider(value: 30, showValue: false, onChanged: changes.add)),
    );
    final track = tester.getRect(find.byType(HeroSlider));
    final thumb = Offset(
      track.left + 14 + (track.width - 28) * .3,
      track.center.dy,
    );
    final drag = await tester.startGesture(thumb);
    await drag.moveBy(const Offset(13, 0));
    await tester.pump();
    expect(changes, [31]);
    await drag.moveBy(const Offset(27, 0));
    await tester.pump();
    expect(changes, [31, 41]);
    await drag.up();
    await tester.pumpAndSettle();
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'labeled slider hit bounds follow the platform',
    (tester) async {
      var value = 30.0;
      final finished = <double>[];
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => HeroSlider(
              label: 'Volume',
              value: value,
              onChanged: (next) => setState(() => value = next),
              onChangeEnd: finished.add,
            ),
          ),
        ),
      );
      final slider = find.byType(HeroSlider);
      final acceptsEdge =
          Theme.of(tester.element(slider)).platform == TargetPlatform.iOS;
      final bounds = tester.getRect(slider);
      final thumb = tester.getCenter(find.bySemanticsLabel('Volume'));
      final tapX = bounds.left + 14 + (bounds.width - 28) * .8;
      await tester.tapAt(Offset(tapX, thumb.dy + 15));
      await tester.pumpAndSettle();
      expect(value, acceptsEdge ? 80 : 30);

      await tester.tapAt(thumb);
      await tester.pumpAndSettle();
      expect(value, 30);
      final gesture = await tester.startGesture(thumb + const Offset(0, 16));
      await tester.pump();
      await tester.pumpAndSettle(const Duration(milliseconds: 16));
      final motion = find.descendant(
        of: find.byType(HeroSlider),
        matching: find.byType(ScaleTransition),
      );
      expect(
        tester.widget<ScaleTransition>(motion).scale.value,
        closeTo(acceptsEdge ? .9 : 1, .012),
      );
      await gesture.moveBy(const Offset(72, 0));
      await tester.pump();
      expect(value, acceptsEdge ? 53 : 30);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(finished, acceptsEdge ? [80, 30, 53] : [30]);
      expect(tester.widget<ScaleTransition>(motion).scale.value, 1);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('Android can drag a thumb taller than its track', (tester) async {
    final changes = <double>[];
    await tester.pumpWidget(
      host(
        HeroSlider(
          label: 'Volume',
          value: 40,
          style: const HeroSliderStyle(
            trackHeight: 4,
            thumbSize: Size.square(20),
          ),
          onChanged: changes.add,
        ),
      ),
    );
    final thumb = tester.getCenter(find.bySemanticsLabel('Volume'));
    await tester.dragFrom(thumb + const Offset(0, 11), const Offset(65, 0));
    expect(changes, isEmpty);
    await tester.dragFrom(thumb + const Offset(0, 7), const Offset(65, 0));
    expect(changes.last, greaterThan(40));
  }, variant: TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Android taps use the last pixel-measured thumb width', (
    tester,
  ) async {
    const density = 2.625;
    tester.view.devicePixelRatio = density;
    tester.view.physicalSize = const Size(1080, 2424);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var value = 30.0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: StatefulBuilder(
                builder: (_, setState) => HeroSlider(
                  label: 'Volume',
                  value: value,
                  onChanged: (next) => setState(() => value = next),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final railY = tester.getCenter(find.bySemanticsLabel('Volume')).dy;
    for (final (pixel, expected) in [
      (846, 87),
      (954, 99),
      (372, 30),
      (846, 86),
      (90, 0),
      (846, 87),
      (991, 100),
      (846, 87),
    ]) {
      await tester.tapAt(Offset(pixel / density, railY));
      await tester.pumpAndSettle();
      expect(value, expected, reason: 'Tap at physical x=$pixel');
    }
  }, variant: TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('iOS slider headers reserve the next physical text pixel', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1206, 2622);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final (label, lineHeight) in <(String?, double)>[
      ('Volume', 24),
      (null, 20),
    ]) {
      await tester.pumpWidget(
        host(
          HeroSlider(
            label: label,
            semanticLabel: 'Slider thumb',
            value: 30,
            onChanged: (_) {},
          ),
        ),
      );
      final top = tester.getTopLeft(find.byType(HeroSlider)).dy;
      final rail = tester.getCenter(find.bySemanticsLabel('Slider thumb')).dy;
      expect(rail - top, closeTo(lineHeight + 1 / 3 + 8 + 10, .001));
    }
  }, variant: TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets('a fixed-height slider keeps the track in its original slot', (
    tester,
  ) async {
    for (final labeled in [false, true]) {
      await tester.pumpWidget(
        host(
          SizedBox(
            height: labeled ? 52 : 20,
            child: HeroSlider(
              label: labeled ? 'Volume' : null,
              semanticLabel: 'Volume',
              showValue: labeled,
              value: 30,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      final bottom = tester.getBottomLeft(find.byType(HeroSlider)).dy;
      final thumbY = tester.getCenter(find.bySemanticsLabel('Volume')).dy;
      expect(thumbY, bottom - 10);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a vertical slider increases when dragged upward', (
    tester,
  ) async {
    var value = 50.0;
    await tester.pumpWidget(
      host(
        SizedBox(
          height: 192,
          child: StatefulBuilder(
            builder: (context, setState) => HeroSlider(
              axis: Axis.vertical,
              semanticLabel: 'Volume',
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );
    final start = tester.getCenter(find.byType(HeroSlider));
    await tester.dragFrom(start, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(value, greaterThan(70));
    expect(find.bySemanticsLabel('Volume'), findsOneWidget);
  });

  testWidgets('only a thumb drag changes the value continuously', (
    tester,
  ) async {
    var value = 30.0;
    final finished = <double>[];
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => HeroSlider(
            value: value,
            showValue: false,
            onChanged: (next) => setState(() => value = next),
            onChangeEnd: finished.add,
          ),
        ),
      ),
    );
    final track = tester.getRect(find.byType(HeroSlider));
    final thumb = Offset(
      track.left + 14 + (track.width - 28) * .3,
      track.center.dy,
    );
    final knob = find.descendant(
      of: find.byType(HeroSlider),
      matching: find.byType(ScaleTransition),
    );
    final hold = await tester.startGesture(thumb);
    await tester.pump();
    await tester.pumpAndSettle(const Duration(milliseconds: 16));
    expect(tester.widget<ScaleTransition>(knob).scale.value, closeTo(.9, .012));
    expect(value, 30);
    await hold.moveBy(const Offset(12, 0));
    await tester.pump();
    expect(value, 30);
    await hold.moveBy(const Offset(80, 0));
    await tester.pump();
    expect(value, 59);
    expect(finished, isEmpty);
    await hold.up();
    await tester.pumpAndSettle();
    expect(tester.widget<ScaleTransition>(knob).scale.value, 1);
    expect(finished, [59]);

    final bareTrack = Offset(track.right - 10, track.center.dy);
    await tester.timedDragFrom(
      bareTrack,
      const Offset(-75, 0),
      const Duration(milliseconds: 650),
    );
    await tester.pumpAndSettle();
    expect(value, 59);
    expect(finished, [59]);
    final trackHold = await tester.startGesture(bareTrack);
    await tester.pump(const Duration(milliseconds: 510));
    await trackHold.up(timeStamp: const Duration(milliseconds: 510));
    await tester.pumpAndSettle();
    expect(value, 59);
    await tester.tapAt(bareTrack);
    await tester.pumpAndSettle();
    expect(value, 100);
    expect(finished, [59, 100]);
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
              lowerSemanticLabel: 'Lower endpoint',
              upperSemanticLabel: 'Upper endpoint',
              onChanged: (next) => setState(() {
                values = next;
                changed.add(next);
              }),
            ),
          ),
        ),
      );
      final lower = find.bySemanticsLabel('Lower endpoint');
      final upper = find.bySemanticsLabel('Upper endpoint');
      await tester.dragFrom(tester.getCenter(lower), const Offset(-90, 0));
      await tester.pump();
      expect(changed.last, const RangeValues(0, 80));
      await tester.dragFrom(
        tester.getCenter(upper),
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
