import 'dart:ui' show SemanticsAction;

import 'package:flutter/cupertino.dart'
    show CupertinoApp, CupertinoPageScaffold;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('a disabled OTP dims the complete primary slot', (tester) async {
    final controller = TextEditingController(text: '3');
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      host(
        HeroInputOtp(
          length: 1,
          controller: controller,
          focusNode: focus,
          enabled: false,
        ),
      ),
    );
    final digit = find.text('3');
    final field = find.byType(HeroInputOtp);
    final tokens = HeroTheme.of(tester.element(field));
    final dimmedSlot = find.ancestor(
      of: digit,
      matching: find.byWidgetPredicate(
        (widget) => widget is Opacity && widget.opacity == .5,
      ),
    );
    expect(dimmedSlot, findsOneWidget);
    final visibleDigit = find.descendant(of: dimmedSlot, matching: digit);
    expect(tester.widget<Text>(visibleDigit).style!.color, tokens.foreground);
    expect(
      find.descendant(
        of: dimmedSlot,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is ShapeDecoration &&
              (widget.decoration as ShapeDecoration).color == tokens.field &&
              (widget.decoration as ShapeDecoration).shadows?.isNotEmpty ==
                  true,
        ),
      ),
      findsOneWidget,
    );
    await tester.tapAt(tester.getCenter(field));
    await tester.pump();
    expect(focus.hasFocus, isFalse);
  });

  testWidgets(
    'OTP placeholders and caret pulses are independently configurable',
    (tester) async {
      final animate = ValueNotifier(true);
      addTearDown(animate.dispose);
      await tester.pumpWidget(
        host(
          ValueListenableBuilder(
            valueListenable: animate,
            builder: (_, enabled, _) => HeroInputOtp(
              length: 4,
              placeholder: 'AB',
              animate: enabled,
              caretMotion: const HeroInputOtpCaretMotion(
                opacity: (
                  minimum: .2,
                  maximum: .8,
                  duration: Duration(milliseconds: 250),
                ),
                height: (
                  minimum: 12,
                  maximum: 24,
                  duration: Duration(milliseconds: 500),
                ),
              ),
            ),
          ),
        ),
      );
      final caret = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is ShapeDecoration &&
            (widget.decoration as ShapeDecoration).shape is StadiumBorder,
      );
      double height() => tester.getSize(caret).height;
      double opacity() => tester
          .widget<Opacity>(
            find.ancestor(of: caret, matching: find.byType(Opacity)).first,
          )
          .opacity;

      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      expect(caret, findsNothing);
      await tester.tap(find.byType(HeroInputOtp));
      await tester.pump();
      expect(find.text('A'), findsNothing);
      expect(find.text('B'), findsOneWidget);
      expect(height(), 24);
      expect(opacity(), .8);

      await tester.pump(const Duration(milliseconds: 125));
      expect(height(), closeTo(22.5, .01));
      expect(opacity(), closeTo(.5, .01));
      await tester.pump(const Duration(milliseconds: 125));
      expect(height(), closeTo(18, .01));
      expect(opacity(), closeTo(.2, .01));
      await tester.pump(const Duration(milliseconds: 125));
      expect(height(), closeTo(13.5, .01));
      expect(opacity(), closeTo(.5, .01));

      animate.value = false;
      await tester.pump();
      expect(height(), 24);
      expect(opacity(), .8);
      await tester.pump(const Duration(milliseconds: 500));
      expect(height(), 24);
      expect(opacity(), .8);
    },
  );

  testWidgets('OTP slots inherit defaults and keep their own motion', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    const wrapperKey = ValueKey('second slot wrapper');

    await tester.pumpWidget(
      host(
        HeroInputOtp(
          length: 3,
          controller: controller,
          focusNode: focus,
          placeholder: 'ABC',
          caretMotion: const HeroInputOtpCaretMotion(enabled: false),
          style: const HeroInputOtpStyle(
            valueStyle: TextStyle(color: Colors.green),
          ),
          slotOptionsBuilder: (context, index) => switch (index) {
            0 => const HeroInputOtpSlotOptions(
              valueStyle: TextStyle(fontSize: 32),
              showOutline: false,
              caretMotion: HeroInputOtpCaretMotion(
                enabled: false,
                opacity: (
                  minimum: 0,
                  maximum: .4,
                  duration: Duration(milliseconds: 200),
                ),
              ),
              digitMotion: HeroInputOtpDigitMotion(enabled: false),
            ),
            1 => HeroInputOtpSlotOptions(
              variant: HeroFieldVariant.secondary,
              placeholder: '•',
              placeholderStyle: const TextStyle(color: Colors.purple),
              caretMotion: const HeroInputOtpCaretMotion(
                opacity: (
                  minimum: 0,
                  maximum: 1,
                  duration: Duration(milliseconds: 200),
                ),
                height: (
                  minimum: 20,
                  maximum: 24,
                  duration: Duration(milliseconds: 400),
                ),
              ),
              digitMotion: HeroInputOtpDigitMotion(
                wrapperEnter: HeroInputOtpDigitTransition(
                  duration: const Duration(milliseconds: 100),
                  builder: (context, progress, child) =>
                      Opacity(key: wrapperKey, opacity: progress, child: child),
                ),
              ),
            ),
            _ => null,
          },
        ),
      ),
    );

    final caret = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is ShapeDecoration &&
          (widget.decoration as ShapeDecoration).shape is StadiumBorder,
    );
    final outline = find.byWidgetPredicate(
      (widget) =>
          widget is Container && widget.foregroundDecoration is ShapeDecoration,
    );
    double opacity() => tester
        .widget<Opacity>(
          find.ancestor(of: caret, matching: find.byType(Opacity)).first,
        )
        .opacity;

    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsNothing);
    final placeholder = find.text('•');
    expect(tester.widget<Text>(placeholder).style!.color, Colors.purple);
    final tokens = HeroTheme.of(tester.element(placeholder));
    expect(
      find.ancestor(
        of: placeholder,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is ShapeDecoration &&
              (widget.decoration as ShapeDecoration).color == tokens.neutral,
        ),
      ),
      findsOneWidget,
    );

    focus.requestFocus();
    await tester.pump();
    expect(opacity(), .4);
    expect(outline, findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    tester.testTextInput.enterText('7');
    await tester.pump();
    final glyph = find.byWidgetPredicate(
      (widget) => widget is Text && widget.data == '7',
    );
    expect(tester.widget<Text>(glyph).style!.fontSize, 32);
    expect(tester.widget<Text>(glyph).style!.color, Colors.green);
    expect(outline, findsOneWidget);
    expect(opacity(), closeTo(.5, .001));
    expect(tester.getSize(caret).height, closeTo(23.5, .001));
    expect(find.text('•'), findsNothing);
    expect(find.text('C'), findsOneWidget);

    tester.testTextInput.enterText('78');
    await tester.pump();
    expect(opacity(), 1);
    expect(tester.getSize(caret).height, 18);
    expect(tester.widget<Opacity>(find.byKey(wrapperKey)).opacity, 0);
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester.widget<Opacity>(find.byKey(wrapperKey)).opacity,
      closeTo(.5, .001),
    );
    focus.unfocus();
    await tester.pumpAndSettle();
  });

  testWidgets('OTP edits and completes in a Cupertino-only host', (
    tester,
  ) async {
    final completed = <String>[];
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: Center(
            child: HeroInputOtp(length: 4, onComplete: completed.add),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(EditableText), '1234');
    await tester.pumpAndSettle();

    expect(completed, ['1234']);
    for (final digit in '1234'.split('')) {
      expect(find.text(digit), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the slots delegates insertion to the editor', (
    tester,
  ) async {
    final controller = TextEditingController(text: '1234');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      host(HeroInputOtp(length: 6, separatorAfter: 2, controller: controller)),
    );

    final thirdDigit = tester.getCenter(find.text('3'));
    await tester.tapAt(thirdDigit - const Offset(8, 0));
    await tester.pump();
    expect(controller.selection.isCollapsed, isTrue);
    expect(controller.selection.extentOffset, 4);
  });

  testWidgets('custom slots focus from the padding and keep their outline', (
    tester,
  ) async {
    final controller = TextEditingController(text: '123');
    addTearDown(controller.dispose);
    const radius = BorderRadius.all(Radius.circular(10));
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 360,
          child: HeroInputOtp(
            controller: controller,
            length: 4,
            slotDecoration: const BoxDecoration(borderRadius: radius),
            style: const HeroInputOtpStyle(
              fullWidth: true,
              padding: EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ),
    );
    final editor = find.byType(EditableText);
    final field = tester.getRect(find.byType(TextField));
    expect(field.size, const Size(360, 80));
    await tester.tapAt(field.topLeft + const Offset(8, 8));
    await tester.pump();
    expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);

    final activeSlot = find.byWidgetPredicate(
      (widget) =>
          widget is Container && widget.foregroundDecoration is ShapeDecoration,
    );
    final outline =
        tester.widget<Container>(activeSlot).foregroundDecoration!
            as ShapeDecoration;
    expect((outline.shape as RoundedRectangleBorder).borderRadius, radius);
    final slotCenter = tester.getCenter(activeSlot);
    expect(slotCenter.dy, field.center.dy);
    expect(slotCenter.dx - field.center.dx, 78);

    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(controller.selection.extentOffset, 2);
    expect(tester.getCenter(activeSlot), slotCenter);
  });

  testWidgets('a long press still selects the code for native editing', (
    tester,
  ) async {
    final controller = TextEditingController(text: '1234');
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(HeroInputOtp(controller: controller)));

    await tester.longPressAt(tester.getCenter(find.text('1')));
    await tester.pump();
    expect(controller.selection.start, 0);
    expect(controller.selection.end, 4);
  });

  testWidgets(
    'a short Android handle drag shrinks the selection and restores Select all',
    (tester) async {
      const menu = MethodChannel('dev.heroui/android_text_menu');
      final messenger = tester.binding.defaultBinaryMessenger;
      final requests = <MethodCall>[];
      messenger.setMockMethodCallHandler(menu, (call) async {
        requests.add(call);
        return call.method == 'show' ? true : null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(menu, null));
      final controller = TextEditingController(text: '1234');
      addTearDown(controller.dispose);
      await tester.pumpWidget(host(HeroInputOtp(controller: controller)));

      final editor = tester.state<EditableTextState>(find.byType(EditableText));
      await tester.longPressAt(tester.getCenter(find.text('1')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: 4),
      );

      final endpoint = editor.renderEditable
          .getEndpointsForSelection(controller.selection)
          .last;
      final handle =
          editor.renderEditable.localToGlobal(endpoint.point) +
          const Offset(11, 11);
      final gesture = await tester.startGesture(handle);
      await gesture.moveBy(
        const Offset(-14, 0),
        timeStamp: const Duration(milliseconds: 100),
      );
      await tester.pump();
      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: 3),
      );
      await gesture.moveBy(
        const Offset(-14, 0),
        timeStamp: const Duration(milliseconds: 480),
      );
      await tester.pump();
      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: 2),
      );
      await gesture.up(timeStamp: const Duration(milliseconds: 520));
      await tester.pump();
      await tester.pump();

      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: 3),
      );
      final lastShow = requests.lastWhere((call) => call.method == 'show');
      final items = (lastShow.arguments['items'] as List).cast<Map>();
      expect(items.map((item) => item['type']), contains('selectAll'));
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'the Android floating menu keeps editing actions bound to the OTP editor',
    (tester) async {
      const menu = MethodChannel('dev.heroui/android_text_menu');
      final messenger = tester.binding.defaultBinaryMessenger;
      final requests = <Map<dynamic, dynamic>>[];
      String? copied;
      messenger.setMockMethodCallHandler(menu, (call) async {
        if (call.method == 'show') {
          requests.add(call.arguments as Map<dynamic, dynamic>);
          return true;
        }
        return null;
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(menu, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      final controller = TextEditingController(text: '1234');
      addTearDown(controller.dispose);
      await tester.pumpWidget(host(HeroInputOtp(controller: controller)));

      final field = tester.getRect(find.byType(HeroInputOtp));
      final beyondText = Offset(field.right - 22, field.center.dy);
      await tester.longPressAt(beyondText);
      await tester.pump();
      expect(controller.selection.isCollapsed, isTrue);

      Future<void> useMenu(String type) async {
        final request = requests.last;
        final items = (request['items'] as List).cast<Map>();
        final item = items.singleWhere((item) => item['type'] == type);
        await messenger.handlePlatformMessage(
          menu.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('action', {'id': request['id'], 'item': item['id']}),
          ),
          (_) {},
        );
        await tester.pump();
      }

      await useMenu('selectAll');
      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: 4),
      );
      controller.selection = const TextSelection(
        baseOffset: 0,
        extentOffset: 2,
      );
      await tester.pump();
      expect(
        (requests.last['items'] as List).cast<Map>().map(
          (item) => item['type'],
        ),
        contains('selectAll'),
      );
      await useMenu('copy');
      expect(copied, '12');
      expect(controller.selection.isCollapsed, isTrue);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('OTP imperative entry extracts, completes, and clears a code', (
    tester,
  ) async {
    final key = GlobalKey<HeroInputOtpState>();
    final changes = <String>[];
    final completions = <String>[];
    await tester.pumpWidget(
      host(
        HeroInputOtp(
          key: key,
          length: 4,
          initialValue: '01',
          onChanged: changes.add,
          onComplete: completions.add,
        ),
      ),
    );
    final editor = tester.widget<EditableText>(find.byType(EditableText));
    final state = key.currentState!;
    expect(editor.controller.text, '01');
    expect(changes, isEmpty);

    state.focus();
    await tester.pump();
    expect(editor.focusNode.hasFocus, isTrue);
    state.setValue('Order 98765. Your code is 0427.');
    await tester.pump();
    expect(editor.controller.text, '0427');
    expect(changes, ['0427']);
    expect(completions, ['0427']);

    state.setValue('0427');
    expect(changes, ['0427']);
    expect(completions, ['0427', '0427']);
    state.clear();
    state.clear();
    await tester.pump();
    expect(editor.controller.text, isEmpty);
    expect(changes, ['0427', '']);
    expect(editor.focusNode.hasFocus, isTrue);
    state.blur();
    await tester.pumpAndSettle();
    expect(editor.focusNode.hasFocus, isFalse);
  });

  testWidgets(
    'OTP imperative entry transforms before limiting and validating',
    (tester) async {
      final key = GlobalKey<HeroInputOtpState>();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final transformed = <String>[];
      final completed = <String>[];
      await tester.pumpWidget(
        host(
          HeroInputOtp(
            key: key,
            length: 4,
            controller: controller,
            pattern: RegExp(r'^[A-Z]+$'),
            pasteTransformer: (input) {
              transformed.add(input);
              return input.replaceAll('-', '');
            },
            onComplete: completed.add,
          ),
        ),
      );
      key.currentState!.setValue('A-1-C-D-E');
      expect(transformed, ['A-1-C-D-E']);
      expect(controller.text, isEmpty);
      expect(completed, isEmpty);

      key.currentState!.setValue('A-B-C-D-E');
      await tester.pump();
      expect(transformed.last, 'A-B-C-D-E');
      expect(controller.text, 'ABCD');
      expect(controller.selection, const TextSelection.collapsed(offset: 4));
      expect(completed, ['ABCD']);

      controller.text = 'WXYZ';
      await tester.pumpAndSettle();
      expect(completed, ['ABCD']);
    },
  );

  testWidgets('the default slots limit and validate a pasted code', (
    tester,
  ) async {
    final changes = <String>[];
    final completions = <String>[];
    await tester.pumpWidget(
      host(
        HeroInputOtp(
          length: 4,
          onChanged: changes.add,
          onComplete: completions.add,
        ),
      ),
    );
    final editor = find.byType(EditableText);
    await tester.enterText(editor, 'a1234');
    await tester.pump();
    expect(changes, isEmpty);
    expect(completions, isEmpty);

    await tester.enterText(editor, '1');
    await tester.pump();
    expect(
      find.byWidgetPredicate((widget) => widget is Text && widget.data == '1'),
      findsOneWidget,
    );
    expect(completions, isEmpty);

    tester.testTextInput.enterText('1234 is your code');
    await tester.pump();
    expect(find.text('4', findRichText: false), findsOneWidget);
    expect(changes, ['1', '1234']);
    expect(completions, ['1234']);
  });

  testWidgets(
    'the caret carries its opacity through focus, typing and deletion',
    (tester) async {
      final controller = TextEditingController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        host(HeroInputOtp(controller: controller, focusNode: focus)),
      );

      double caretOpacity() => tester
          .widget<Opacity>(
            find.byWidgetPredicate((widget) {
              return widget is Opacity &&
                  widget.child is Container &&
                  (widget.child as Container).constraints?.maxWidth == 2;
            }),
          )
          .opacity;

      await tester.pump(const Duration(milliseconds: 250));
      focus.requestFocus();
      await tester.pump();
      await tester.pump();
      expect(caretOpacity(), closeTo(.5, .01));
      await tester.pump(const Duration(milliseconds: 100));
      final beforeTyping = caretOpacity();
      tester.testTextInput.enterText('1');
      await tester.pump();
      expect(caretOpacity(), closeTo(beforeTyping, .01));
      await tester.pump(const Duration(milliseconds: 100));
      final beforeDelete = caretOpacity();
      expect(beforeDelete, lessThan(beforeTyping));
      tester.testTextInput.enterText('');
      await tester.pump();
      expect(caretOpacity(), closeTo(beforeDelete, .01));

      focus.unfocus();
      await tester.pumpAndSettle();
    },
  );

  testWidgets('digits animate in and out of the focused OTP slot', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(host(HeroInputOtp(controller: controller)));
    await tester.enterText(find.byType(EditableText), '3');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final digit = find.text('8');
    double opacity() => tester
        .widget<Opacity>(
          find.ancestor(
            of: digit,
            matching: find.byWidgetPredicate(
              (widget) => widget is Opacity && widget.child is Transform,
            ),
          ),
        )
        .opacity;

    tester.testTextInput.enterText('38');
    await tester.pump();
    expect(opacity(), 0);
    await tester.pump(const Duration(milliseconds: 125));
    final entering = tester.getCenter(digit);
    expect(opacity(), closeTo(.5, .001));
    await tester.pump(const Duration(milliseconds: 125));
    expect(opacity(), 1);
    expect(entering.dy, greaterThan(tester.getCenter(digit).dy));

    tester.testTextInput.enterText('3');
    await tester.pump();
    expect(controller.text, '3');
    await tester.pump(const Duration(milliseconds: 25));
    expect(opacity(), closeTo(.875, .001));
    await tester.pump(const Duration(milliseconds: 76));
    expect(digit, findsNothing);

    tester.testTextInput.enterText('38');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(), closeTo(.08, .001));
    tester.testTextInput.enterText('3');
    await tester.pump();
    expect(opacity(), 1);
    tester.testTextInput.enterText('35');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(opacity(), closeTo(.125, .001));
    expect(find.text('5'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 26));
    expect(digit, findsNothing);
  });

  testWidgets('OTP wrapper and glyph transitions run on separate timelines', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    HeroInputOtpDigitTransition transition(String phase, int milliseconds) {
      return HeroInputOtpDigitTransition(
        duration: Duration(milliseconds: milliseconds),
        builder: (context, progress, child) =>
            Opacity(key: ValueKey(phase), opacity: progress, child: child),
      );
    }

    await tester.pumpWidget(
      host(
        HeroInputOtp(
          length: 1,
          controller: controller,
          digitMotion: HeroInputOtpDigitMotion(
            wrapperEnter: transition('wrapper enter', 80),
            textEnter: transition('text enter', 200),
            wrapperExit: transition('wrapper exit', 160),
            textExit: transition('text exit', 80),
          ),
        ),
      ),
    );

    double progress(String phase) =>
        tester.widget<Opacity>(find.byKey(ValueKey(phase))).opacity;
    Finder glyph(String value) => find.byWidgetPredicate(
      (widget) => widget is Text && widget.data == value,
    );

    controller.text = '1';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(progress('wrapper enter'), closeTo(.5, .001));
    expect(progress('text enter'), closeTo(.2, .001));

    controller.text = '2';
    await tester.pump(const Duration(milliseconds: 60));
    expect(glyph('1'), findsNothing);
    expect(glyph('2'), findsOneWidget);
    expect(progress('wrapper enter'), 1);
    expect(progress('text enter'), closeTo(.5, .001));
    expect(find.byKey(const ValueKey('text exit')), findsNothing);

    controller.clear();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(progress('wrapper exit'), closeTo(.25, .001));
    expect(progress('text exit'), closeTo(.5, .001));

    controller.text = '3';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(progress('text enter'), closeTo(.1, .001));
    expect(progress('text exit'), closeTo(.75, .001));
    await tester.pump(const Duration(milliseconds: 21));
    expect(glyph('2'), findsNothing);
    expect(glyph('3'), findsOneWidget);
    expect(progress('text enter'), closeTo(.205, .001));
  });

  testWidgets('a zero-duration OTP wrapper leaves the text exit visible', (
    tester,
  ) async {
    final controller = TextEditingController(text: '1');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      host(
        HeroInputOtp(
          length: 1,
          controller: controller,
          digitMotion: const HeroInputOtpDigitMotion(
            wrapperEnter: HeroInputOtpDigitTransition(duration: Duration.zero),
            textEnter: HeroInputOtpDigitTransition(duration: Duration.zero),
            wrapperExit: HeroInputOtpDigitTransition(duration: Duration.zero),
          ),
        ),
      ),
    );

    controller.clear();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 175));
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 76));
    expect(find.text('1'), findsNothing);

    controller.text = '2';
    await tester.pump();
    final glyph = find.byWidgetPredicate(
      (widget) => widget is Text && widget.data == '2',
    );
    expect(glyph, findsOneWidget);
    expect(
      find.ancestor(
        of: glyph,
        matching: find.byWidgetPredicate(
          (widget) => widget is Transform && widget.transform.entry(3, 2) != 0,
        ),
      ),
      findsNothing,
    );
  });

  testWidgets(
    'first empty slot has an exterior outline until the code is complete',
    (tester) async {
      await tester.pumpWidget(host(const HeroInputOtp(length: 4)));
      final editor = find.byType(EditableText);
      final activeSlot = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.foregroundDecoration is ShapeDecoration,
      );

      await tester.enterText(editor, '123');
      await tester.pump();
      final outline =
          tester.widget<Container>(activeSlot).foregroundDecoration!
              as ShapeDecoration;
      final side = (outline.shape as OutlinedBorder).side;
      final context = tester.element(activeSlot);
      final overlap = Theme.of(context).platform == TargetPlatform.android
          ? .8 / MediaQuery.devicePixelRatioOf(context)
          : 0;
      expect(side.width, 2);
      expect(side.strokeOutset, closeTo(2 - overlap, .001));

      tester.testTextInput.enterText('1234');
      await tester.pumpAndSettle();
      expect(activeSlot, findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(activeSlot, findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('an explicit character filter filters clipboard edits', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final completions = <String>[];
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        if (call.method == 'Clipboard.getData') {
          return {'text': 'a01-2 3♥45'};
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      host(
        HeroInputOtp(
          length: 4,
          controller: controller,
          characterSet: HeroInputOtpCharacterSet.digits,
          onComplete: completions.add,
        ),
      ),
    );
    final editor = find.byType(EditableText);
    await tester.tap(editor);
    await tester.pump();
    await tester
        .state<EditableTextState>(editor)
        .pasteText(SelectionChangedCause.toolbar);
    await tester.pump();
    expect(controller.text, '0123');
    expect(find.text('0'), findsOneWidget);
    expect(find.text('4'), findsNothing);
    expect(completions, ['0123']);

    controller.selection = const TextSelection(baseOffset: 0, extentOffset: 4);
    await tester.pump();
    tester
        .state<EditableTextState>(editor)
        .copySelection(SelectionChangedCause.keyboard);
    expect(copied, '0123');
    expect(completions, ['0123']);

    tester.testTextInput.enterText('0123x');
    await tester.pump();
    expect(completions, ['0123']);

    tester.testTextInput.enterText('012');
    await tester.pump();
    expect(controller.text, '012');
    await tester.pump(const Duration(milliseconds: 101));
    await tester.pump();
    expect(find.text('3'), findsNothing);
    expect(completions, ['0123']);

    tester.testTextInput.enterText('0129');
    await tester.pump();
    expect(controller.text, '0129');
    expect(completions, ['0123', '0129']);
  });

  testWidgets('pasting over selected digits leaves the unselected suffix', (
    tester,
  ) async {
    final controller = TextEditingController(text: '123456');
    addTearDown(controller.dispose);
    final completions = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return {'text': '123456'};
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      host(HeroInputOtp(controller: controller, onComplete: completions.add)),
    );
    final field = find.byType(EditableText);
    await tester.tap(field);
    controller.selection = const TextSelection(baseOffset: 2, extentOffset: 4);
    await tester.pump();
    await tester
        .state<EditableTextState>(field)
        .pasteText(SelectionChangedCause.toolbar);
    await tester.pump();

    expect(controller.text, '121256');
    expect(controller.selection, const TextSelection.collapsed(offset: 4));
    expect(completions, ['121256']);

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(controller.text, '12156');
    expect(controller.selection, const TextSelection.collapsed(offset: 3));
    expect(completions, ['121256']);
  });

  testWidgets('OTP validates whole edits after transforming a limited paste', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final pasted = <String>[];
    final completed = <String>[];
    await tester.pumpWidget(
      host(
        HeroInputOtp(
          length: 3,
          controller: controller,
          characterSet: HeroInputOtpCharacterSet.letters,
          pattern: RegExp(r'^(?:[A-Z]|🤝)+$', unicode: true),
          pasteTransformer: (text) {
            pasted.add(text);
            return text.replaceAll('-', '');
          },
          onComplete: completed.add,
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'A');
    tester.testTextInput.enterText('A5');
    await tester.pump();
    expect(controller.text, 'A');
    expect(pasted, isEmpty);

    tester.testTextInput.enterText('A🤝-Z');
    await tester.pump();
    expect(pasted, ['A🤝-']);
    expect(controller.text, 'A🤝');
    expect(controller.selection.extentOffset, 'A🤝'.length);
    expect(find.text('🤝'), findsOneWidget);
    expect(completed, isEmpty);

    tester.testTextInput.enterText('A🤝B');
    await tester.pump();
    expect(completed, ['A🤝B']);
    expect(find.text('B'), findsOneWidget);
  });

  testWidgets('keyboard can tab into one named editor and then move past it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final focus = FocusNode();
    final previous = FocusNode();
    final next = FocusNode();
    addTearDown(focus.dispose);
    addTearDown(previous.dispose);
    addTearDown(next.dispose);
    await tester.pumpWidget(
      host(
        Column(
          children: [
            TextButton(
              focusNode: previous,
              onPressed: () {},
              child: const Text('Before'),
            ),
            HeroInputOtp(
              focusNode: focus,
              length: 4,
              semanticLabel: 'Sign-in code',
            ),
            TextButton(
              focusNode: next,
              onPressed: () {},
              child: const Text('After'),
            ),
          ],
        ),
      ),
    );
    previous.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    expect(find.byType(EditableText), findsOneWidget);
    final label = find.bySemanticsLabel('Sign-in code');
    expect(label, findsOneWidget);
    final data = tester.getSemantics(label).getSemanticsData();
    expect(data.hint, '4 characters');
    expect(data.hasAction(SemanticsAction.setText), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(next.hasFocus, isTrue);
    expect(focus.hasFocus, isFalse);
    semantics.dispose();
  });
}
