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
  bool enabled = true,
  Color color = _ink,
  ScrollController? controller,
  double shadowSize = 20,
  double inactiveOpacity = 0,
  double activeOpacity = 1,
  bool animate = true,
  HeroScrollShadowGradientBuilder? gradientBuilder,
}) => Directionality(
  textDirection: direction,
  child: Center(
    child: SizedBox(
      key: _viewport,
      width: viewport,
      height: viewport,
      child: HeroScrollShadow(
        size: shadowSize,
        color: color,
        visibility: visibility,
        enabled: enabled,
        inactiveOpacity: inactiveOpacity,
        activeOpacity: activeOpacity,
        animate: animate,
        gradientBuilder: gradientBuilder,
        child: SingleChildScrollView(
          controller: controller,
          scrollDirection: axis,
          reverse: reverse,
          physics: physics,
          child: SizedBox(width: content, height: content),
        ),
      ),
    ),
  ),
);

Iterable<LinearGradient> _edgeGradients(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(
      find.descendant(
        of: find.byKey(_viewport),
        matching: find.byType(DecoratedBox),
      ),
    )
    .map((box) => box.decoration)
    .whereType<BoxDecoration>()
    .map((decoration) => decoration.gradient)
    .whereType<LinearGradient>();

Set<AlignmentGeometry> _paintedEdges(WidgetTester tester) =>
    _edgeGradients(tester)
        .where((gradient) => gradient.colors.first.a > 0)
        .map((gradient) => gradient.begin)
        .toSet();

void main() {
  testWidgets('keeps oversized gradients anchored to the viewport edge', (
    tester,
  ) async {
    final viewport = find.byKey(_viewport);
    final gradient = find.descendant(
      of: viewport,
      matching: find.byType(DecoratedBox),
    );

    for (final axis in Axis.values) {
      await tester.pumpWidget(
        _fixture(viewport: 48, shadowSize: 80, axis: axis),
      );
      await tester.pumpAndSettle();

      final bounds = tester.getRect(viewport);
      expect(
        tester.getRect(gradient),
        axis == Axis.vertical
            ? Rect.fromLTRB(
                bounds.left,
                bounds.bottom - 80,
                bounds.right,
                bounds.bottom,
              )
            : Rect.fromLTRB(
                bounds.right - 80,
                bounds.top,
                bounds.right,
                bounds.bottom,
              ),
        reason: '$axis',
      );
    }
  });

  testWidgets('eases the gradient and fades out when disabled', (tester) async {
    await tester.pumpWidget(_fixture(color: const Color(0x40ee1100)));
    await tester.pumpAndSettle();

    final gradient = _edgeGradients(tester).single;
    expect(gradient.colors, hasLength(14));
    expect(gradient.colors.first, _ink);
    expect(gradient.colors[3].a, greaterThan(1 - gradient.stops![3]));
    expect(gradient.colors[10].a, lessThan(1 - gradient.stops![10]));

    await tester.pumpWidget(_fixture(enabled: false));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_edgeGradients(tester).single.colors.first.a, closeTo(.875, .00001));

    await tester.pump(const Duration(milliseconds: 150));
    expect(_paintedEdges(tester), isEmpty);

    await tester.pumpWidget(_fixture());
    expect(_edgeGradients(tester).single.colors.first.a, 1);
  });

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

  testWidgets('uses the configured opacity range at both edges', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _fixture(controller: controller, inactiveOpacity: .2, activeOpacity: .8),
    );
    await tester.pumpAndSettle();

    double opacity(Alignment edge) => _edgeGradients(
      tester,
    ).singleWhere((gradient) => gradient.begin == edge).colors.first.a;

    expect(opacity(Alignment.topCenter), closeTo(.2, .00001));
    expect(opacity(Alignment.bottomCenter), closeTo(.8, .00001));

    controller.jumpTo(2.5);
    await tester.pump();
    expect(opacity(Alignment.topCenter), closeTo(.5, .00001));

    controller.jumpTo(controller.position.maxScrollExtent - 2.5);
    await tester.pump();
    expect(opacity(Alignment.bottomCenter), closeTo(.5, .00001));
    expect(opacity(Alignment.topCenter), closeTo(.8, .00001));
  });

  testWidgets('turning off animation finishes a shadow already fading', (
    tester,
  ) async {
    await tester.pumpWidget(_fixture());
    await tester.pumpAndSettle();
    await tester.pumpWidget(_fixture(enabled: false));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paintedEdges(tester), {Alignment.bottomCenter});

    await tester.pumpWidget(_fixture(enabled: false, animate: false));
    expect(_paintedEdges(tester), isEmpty);
  });

  testWidgets('re-enabling the shadows uses the current scroll extents', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_fixture(controller: controller));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.bottomCenter});

    await tester.pumpWidget(_fixture(controller: controller, enabled: false));
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paintedEdges(tester), {Alignment.bottomCenter});

    await tester.pumpWidget(_fixture(controller: controller));
    expect(_paintedEdges(tester), {Alignment.topCenter});
  });

  testWidgets('custom gradients retain their direction and scroll opacity', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final paints = <AlignmentGeometry, LinearGradient>{};
    Widget gradientBuilder(BuildContext context, LinearGradient gradient) {
      paints[gradient.begin] = gradient;
      return SizedBox(key: ValueKey('custom ${gradient.begin}'));
    }

    Future<void> show({bool enabled = true}) => tester.pumpWidget(
      _fixture(
        axis: Axis.horizontal,
        direction: TextDirection.rtl,
        controller: controller,
        enabled: enabled,
        gradientBuilder: gradientBuilder,
      ),
    );
    Finder edge(Alignment align) => find.byKey(ValueKey('custom $align'));
    double opacity(Alignment align) => tester
        .widget<Opacity>(
          find.ancestor(of: edge(align), matching: find.byType(Opacity)),
        )
        .opacity;
    const left = Alignment.centerLeft;
    const right = Alignment.centerRight;

    await show();
    await tester.pumpAndSettle();
    expect(paints[left]!.end, right);
    expect(paints[right]!.end, left);
    expect(paints[left]!.colors.first, _ink);
    expect(paints[left]!.colors.last.a, 0);
    expect(tester.getSize(edge(left)), const Size(20, 100));
    expect(opacity(left), 1);
    expect(opacity(right), 0);
    final rightPaint = tester.element(edge(right));

    controller.jumpTo(2.5);
    await tester.pump();
    expect(opacity(left), 1);
    expect(opacity(right), .5);
    expect(tester.element(edge(right)), same(rightPaint));

    await show(enabled: false);
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(left), .875);
    expect(opacity(right), .4375);
    await tester.pumpAndSettle();
    expect(opacity(left), 0);
    expect(opacity(right), 0);
    expect(tester.element(edge(right)), same(rightPaint));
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

  testWidgets('a bouncing drag uses the content hidden during overscroll', (
    tester,
  ) async {
    await tester.pumpWidget(
      _fixture(
        content: 102,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    double bottomOpacity() => _edgeGradients(tester)
        .singleWhere((gradient) => gradient.begin == Alignment.bottomCenter)
        .colors
        .first
        .a;

    expect(bottomOpacity(), closeTo(.4, .00001));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_viewport)),
    );
    await gesture.moveBy(const Offset(0, 25));
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump();
    expect(bottomOpacity(), 1);
    expect(_paintedEdges(tester), {Alignment.bottomCenter});

    await gesture.up();
    await tester.pumpAndSettle();
    expect(bottomOpacity(), closeTo(.4, .00001));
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

  testWidgets('maps the filtered edge and overflow of a reversed list', (
    tester,
  ) async {
    await tester.pumpWidget(_fixture(reverse: true));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.topCenter});

    await tester.pumpWidget(
      _fixture(reverse: true, visibility: HeroScrollShadowVisibility.bottom),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.topCenter});

    await tester.drag(find.byKey(_viewport), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), isEmpty);

    await tester.pumpWidget(
      _fixture(reverse: true, visibility: HeroScrollShadowVisibility.top),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), {Alignment.bottomCenter});

    await tester.pumpWidget(
      _fixture(
        content: 70,
        reverse: true,
        visibility: HeroScrollShadowVisibility.top,
      ),
    );
    await tester.pumpAndSettle();
    expect(_paintedEdges(tester), isEmpty);
  });

  testWidgets('reverses the horizontal edge filter in either text direction', (
    tester,
  ) async {
    final controller = ScrollController(initialScrollOffset: 40);
    addTearDown(controller.dispose);
    for (final (direction, reverse, edge) in const [
      (TextDirection.ltr, false, Alignment.centerRight),
      (TextDirection.rtl, true, Alignment.centerLeft),
      (TextDirection.rtl, false, Alignment.centerRight),
      (TextDirection.ltr, true, Alignment.centerLeft),
    ]) {
      await tester.pumpWidget(
        _fixture(
          axis: Axis.horizontal,
          direction: direction,
          reverse: reverse,
          visibility: HeroScrollShadowVisibility.right,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();
      expect(_paintedEdges(tester), {
        edge,
      }, reason: '$direction, reverse $reverse');
    }
  });

  testWidgets('uses the Native edge aliases on both axes in LTR and RTL', (
    tester,
  ) async {
    final controller = ScrollController(initialScrollOffset: 40);
    addTearDown(controller.dispose);
    for (final direction in TextDirection.values) {
      for (final (axis, filter, edge) in const [
        (Axis.vertical, HeroScrollShadowVisibility.left, Alignment.topCenter),
        (
          Axis.vertical,
          HeroScrollShadowVisibility.right,
          Alignment.bottomCenter,
        ),
        (Axis.horizontal, HeroScrollShadowVisibility.top, Alignment.centerLeft),
        (
          Axis.horizontal,
          HeroScrollShadowVisibility.bottom,
          Alignment.centerRight,
        ),
      ]) {
        await tester.pumpWidget(
          _fixture(
            axis: axis,
            direction: direction,
            visibility: filter,
            controller: controller,
          ),
        );
        await tester.pumpAndSettle();
        expect(_paintedEdges(tester), {
          edge,
        }, reason: '$axis $direction $filter');
      }
    }
  });

  testWidgets('updates the filtered edge when a wrapped list flips direction', (
    tester,
  ) async {
    final controller = ScrollController(initialScrollOffset: 40);
    addTearDown(controller.dispose);

    Future<void> show(
      TextDirection direction, {
      required bool reverse,
      TextDirection? listDirection,
    }) {
      final scroll = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: reverse,
        controller: controller,
        child: const SizedBox(width: 300),
      );
      return tester.pumpWidget(
        Directionality(
          textDirection: direction,
          child: Center(
            child: SizedBox(
              key: _viewport,
              width: 100,
              height: 100,
              child: HeroScrollShadow(
                color: _ink,
                visibility: HeroScrollShadowVisibility.right,
                child: ScrollConfiguration(
                  behavior: const ScrollBehavior(),
                  child: listDirection == null
                      ? scroll
                      : Directionality(
                          textDirection: listDirection,
                          child: scroll,
                        ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    await show(TextDirection.ltr, reverse: false);
    await tester.pumpAndSettle();
    expect(controller.position.axisDirection, AxisDirection.right);
    expect(_paintedEdges(tester), {Alignment.centerRight});

    await show(TextDirection.rtl, reverse: true);
    await tester.pumpAndSettle();
    expect(controller.position.axisDirection, AxisDirection.right);
    expect(controller.offset, 40);
    expect(_paintedEdges(tester), {Alignment.centerLeft});

    await show(
      TextDirection.ltr,
      reverse: true,
      listDirection: TextDirection.rtl,
    );
    await tester.pumpAndSettle();
    expect(controller.position.axisDirection, AxisDirection.right);
    expect(_paintedEdges(tester), {Alignment.centerLeft});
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
