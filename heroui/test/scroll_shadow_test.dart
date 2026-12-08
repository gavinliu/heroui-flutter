import 'dart:ui' show SemanticsAction;

// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/src/scroll_shadow.dart';

const _viewport = ValueKey('viewport');
const _ink = Color(0xffee1100);

Widget _fixture({
  double viewport = 100,
  double content = 300,
  ScrollPhysics physics = const ClampingScrollPhysics(),
  Axis axis = Axis.vertical,
  bool reverse = false,
  TextDirection direction = TextDirection.ltr,
  HeroScrollShadowVisibility visibility = HeroScrollShadowVisibility.auto,
}) => Directionality(
  textDirection: direction,
  child: Center(
    child: SizedBox(
      key: _viewport,
      width: viewport,
      height: viewport,
      child: HeroScrollShadow(
        size: 20,
        color: _ink,
        visibility: visibility,
        child: SingleChildScrollView(
          scrollDirection: axis,
          reverse: reverse,
          physics: physics,
          child: SizedBox(width: content, height: content),
        ),
      ),
    ),
  ),
);

Set<AlignmentGeometry> _paintedEdges(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(
      find.descendant(
        of: find.byKey(_viewport),
        matching: find.byType(DecoratedBox),
      ),
    )
    .map((box) => box.decoration)
    .whereType<BoxDecoration>()
    .map((decoration) => decoration.gradient)
    .whereType<LinearGradient>()
    .where((gradient) => gradient.colors.first.a > 0)
    .map((gradient) => gradient.begin)
    .toSet();

void main() {
  testWidgets('only fades the edges with hidden content while scrolling', (
    tester,
  ) async {
    await tester.pumpWidget(_fixture());
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.bottomCenter});

    await tester.timedDrag(
      find.byKey(_viewport),
      const Offset(0, -80),
      const Duration(milliseconds: 800),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {
      Alignment.bottomCenter,
      Alignment.topCenter,
    });

    await tester.drag(find.byKey(_viewport), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.topCenter});
  });

  testWidgets('fitted content stays unfaded during a bouncing drag', (
    tester,
  ) async {
    await tester.pumpWidget(
      _fixture(
        content: 80,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), isEmpty);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_viewport)),
    );
    await gesture.moveBy(const Offset(0, 45));
    await tester.pump();
    expect(_paintedEdges(tester), isEmpty);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('recomputes overflow on both content and viewport resize', (
    tester,
  ) async {
    await tester.pumpWidget(_fixture(content: 70));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), isEmpty);

    await tester.pumpWidget(_fixture(content: 150));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.bottomCenter});

    await tester.pumpWidget(_fixture(content: 150, viewport: 180));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), isEmpty);

    await tester.pumpWidget(_fixture(content: 150, viewport: 100));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.bottomCenter});
  });

  testWidgets('maps the horizontal fade using RTL and reverse', (tester) async {
    await tester.pumpWidget(
      _fixture(axis: Axis.horizontal, direction: TextDirection.rtl),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.centerLeft});

    await tester.timedDrag(
      find.byKey(_viewport),
      const Offset(80, 0),
      const Duration(milliseconds: 800),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {
      Alignment.centerLeft,
      Alignment.centerRight,
    });
    await tester.drag(find.byKey(_viewport), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.centerRight});

    await tester.pumpWidget(
      _fixture(
        axis: Axis.horizontal,
        direction: TextDirection.rtl,
        reverse: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.centerLeft});
  });

  testWidgets('maps a reversed vertical list and respects edge filters', (
    tester,
  ) async {
    await tester.pumpWidget(_fixture(reverse: true));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.topCenter});

    await tester.pumpWidget(
      _fixture(reverse: true, visibility: HeroScrollShadowVisibility.bottom),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), isEmpty);

    await tester.drag(find.byKey(_viewport), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.bottomCenter});
  });

  testWidgets('a fade over a child does not interrupt taps or semantics', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            key: _viewport,
            width: 100,
            height: 100,
            child: HeroScrollShadow(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 65),
                    Semantics(
                      label: 'Open lesson',
                      button: true,
                      child: GestureDetector(
                        key: const ValueKey('open lesson'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => taps++,
                        child: const SizedBox(width: 80, height: 35),
                      ),
                    ),
                    const SizedBox(height: 150),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.bottomCenter});
    final button = find.bySemanticsLabel('Open lesson');
    expect(button, findsOneWidget);
    expect(
      tester
          .getSemantics(button)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('open lesson')));
    expect(taps, 1);
  });
}
