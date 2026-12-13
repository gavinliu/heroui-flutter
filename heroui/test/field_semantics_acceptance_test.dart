// Keep SemanticsNode.hasFlag for compatibility with Flutter 3.32.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heroui/heroui.dart';

void main() {
  testWidgets('a TextField label only focuses with an explicit opt-in', (
    tester,
  ) async {
    final name = FocusNode();
    final email = FocusNode();
    addTearDown(name.dispose);
    addTearDown(email.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              HeroTextField(label: 'Name', focusNode: name),
              HeroTextField(
                label: 'Email',
                focusNode: email,
                focusOnLabelTap: true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Name'));
    await tester.pump();
    expect(name.hasFocus, isFalse);
    await tester.tap(find.text('Email'));
    await tester.pump();
    expect(email.hasFocus, isTrue);
  });

  testWidgets('a non-editable input retains its value and invalid styling', (
    tester,
  ) async {
    final editable = ValueNotifier(true);
    final focus = FocusNode();
    addTearDown(editable.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: editable,
            builder: (_, allowed, _) => HeroTextField(
              label: 'Code',
              focusNode: focus,
              focusOnLabelTap: true,
              editable: allowed,
              errorText: 'Invalid code',
            ),
          ),
        ),
      ),
    );
    final editor = find.byType(EditableText);
    final decorator = find.byType(InputDecorator);
    await tester.enterText(editor, '4321');
    expect(focus.hasFocus, isTrue);
    final fill = tester.widget<InputDecorator>(decorator).decoration.fillColor;

    editable.value = false;
    await tester.pumpAndSettle();
    final blocked = tester.widget<EditableText>(editor);
    expect(blocked.controller.text, '4321');
    expect(blocked.readOnly, isTrue);
    expect(blocked.enableInteractiveSelection, isFalse);
    await tester.tap(find.text('Code'));
    await tester.tap(editor, warnIfMissed: false);
    await tester.pump();
    expect(focus.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(tester.widget<InputDecorator>(decorator).decoration.fillColor, fill);
    expect(find.text('Invalid code'), findsOneWidget);
    expect(find.byTooltip('Read only'), findsNothing);
    final semantics = tester.getSemantics(find.bySemanticsLabel('Code'));
    expect(semantics.hasFlag(SemanticsFlag.isEnabled), isFalse);

    editable.value = true;
    await tester.pump();
    await tester.tap(find.text('Code'));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    expect(tester.widget<EditableText>(editor).controller, blocked.controller);
  });

  testWidgets('Description uses its logical font and line height', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: const Scaffold(body: HeroDescription('Recommended format')),
      ),
    );
    final caption = tester.widget<Text>(find.text('Recommended format'));
    final size =
        (caption.textScaler ??
                MediaQuery.textScalerOf(
                  tester.element(find.byType(HeroDescription)),
                ))
            .scale(caption.style!.fontSize!);
    expect(size, closeTo(14, .001));
    expect(size * caption.style!.height!, closeTo(20, .001));
  });

  testWidgets('Translated field text scales with its supporting lines', (
    tester,
  ) async {
    const density = 2.625;
    const textScale = 1.55;
    tester.view.devicePixelRatio = density;
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(textScale)),
            child: const Scaffold(
              body: Directionality(
                textDirection: TextDirection.rtl,
                child: Column(
                  children: [
                    HeroLabel(label: 'الرمز الترويجي', requiredField: true),
                    HeroDescription('أدخل رمزًا صالحًا'),
                    HeroFieldError(
                      'الرمز غير صالح\nحاول مجددًا',
                      animate: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    double paintedHeight(Type part) =>
        tester
            .getRect(
              find.descendant(
                of: find.byType(part),
                matching: find.byType(Text),
              ),
            )
            .height *
        density;
    double lineHeight(double height) => height * density * textScale;

    expect(paintedHeight(HeroLabel), closeTo(lineHeight(24), 3));
    expect(paintedHeight(HeroDescription), closeTo(lineHeight(20), 3));
    expect(paintedHeight(HeroFieldError), closeTo(2 * lineHeight(20), 5));
  });

  testWidgets('description hides on invalid with a native 150 ms fade', (
    tester,
  ) async {
    final invalid = ValueNotifier(false);
    addTearDown(invalid.dispose);
    const note = 'Enter the workspace name';
    final text = find.text(note);
    Iterable<String> accessibilityLabels() => tester.semantics
        .simulatedAccessibilityTraversal()
        .map((node) => node.label);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: invalid,
            builder: (_, value, _) => Column(
              children: [
                HeroDescription(
                  note,
                  hideOnInvalid: true,
                  invalid: value,
                  padding: const EdgeInsets.only(top: 6),
                ),
                const Text('Following field'),
              ],
            ),
          ),
        ),
      ),
    );
    final initialFade = find.descendant(
      of: find.byType(HeroDescription),
      matching: find.byType(FadeTransition),
    );
    expect(tester.widget<FadeTransition>(initialFade).opacity.value, 0);
    await tester.pump(const Duration(milliseconds: 75));
    expect(
      tester.widget<FadeTransition>(initialFade).opacity.value,
      closeTo(Curves.easeOut.transform(.5), .02),
    );
    await tester.pumpAndSettle();
    expect(accessibilityLabels(), contains(note));
    final following = find.text('Following field');
    final position = tester.getTopLeft(following);

    invalid.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(accessibilityLabels(), isNot(contains(note)));
    expect(text, findsOneWidget);
    expect(position.dy - tester.getTopLeft(following).dy, 26);
    double opacity() => tester
        .widgetList<FadeTransition>(
          find.ancestor(of: text, matching: find.byType(FadeTransition)),
        )
        .fold(1.0, (value, fade) => value * fade.opacity.value);
    expect(opacity(), closeTo(1 - Curves.easeOut.transform(.5), .02));
    await tester.pump(const Duration(milliseconds: 76));
    expect(text, findsNothing);

    invalid.value = false;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    expect(opacity(), closeTo(Curves.easeOut.transform(.5), .02));
    expect(tester.getTopLeft(following), position);
  });

  testWidgets('a mounted field error uses the native entry fade', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HeroFieldError('Try again'))),
    );
    final fade = find.descendant(
      of: find.byType(HeroFieldError),
      matching: find.byType(FadeTransition),
    );
    expect(tester.widget<FadeTransition>(fade).opacity.value, 0);
    await tester.pump(const Duration(milliseconds: 75));
    expect(
      tester.widget<FadeTransition>(fade).opacity.value,
      closeTo(Curves.easeOut.transform(.5), .02),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
  });

  for (final inline in [false, true]) {
    testWidgets(
      '${inline ? 'TextField' : 'FieldError'} updates the visible error in place',
      (tester) async {
        final error = ValueNotifier<String?>(null);
        addTearDown(error.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder<String?>(
                valueListenable: error,
                builder: (_, message, _) => inline
                    ? HeroTextField(label: 'Code', errorText: message)
                    : HeroFieldError(message ?? '', visible: message != null),
              ),
            ),
          ),
        );

        double opacity(String text) => tester
            .widgetList<FadeTransition>(
              find.ancestor(
                of: find.text(text),
                matching: find.byType(FadeTransition),
              ),
            )
            .fold(1.0, (alpha, fade) => alpha * fade.opacity.value);

        error.value = 'Code cannot be used again';
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final midEntrance = opacity(error.value!);
        expect(midEntrance, inExclusiveRange(0, 1));

        error.value = 'Slot closed';
        await tester.pump();
        expect(find.text('Code cannot be used again'), findsNothing);
        expect(opacity('Slot closed'), closeTo(midEntrance, .001));
        await tester.pump(const Duration(milliseconds: 101));
        expect(opacity('Slot closed'), 1);

        error.value = 'Use a different code';
        await tester.pump();
        expect(find.text('Slot closed'), findsNothing);
        expect(opacity('Use a different code'), 1);
      },
    );
  }

  testWidgets('validation captions apply distinct entry and exit transitions', (
    tester,
  ) async {
    final invalid = ValueNotifier(false);
    addTearDown(invalid.dispose);
    const note = 'Enter a username';
    const error = 'Username is already taken';
    const customFade = ValueKey('custom error fade');
    const customExit = ValueKey('custom description exit');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: invalid,
            builder: (_, value, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HeroDescription(
                  note,
                  invalid: value,
                  hideOnInvalid: true,
                  exitTransition: HeroFieldCaptionTransition(
                    delay: const Duration(milliseconds: 40),
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.linear,
                    offset: const Offset(-20, 0),
                    builder: (_, progress, child) => FadeTransition(
                      key: customExit,
                      opacity: progress,
                      child: child,
                    ),
                  ),
                ),
                HeroFieldError(
                  error,
                  visible: value,
                  enterTransition: HeroFieldCaptionTransition(
                    duration: const Duration(milliseconds: 100),
                    curve: Curves.linear,
                    builder: (_, progress, child) => FadeTransition(
                      key: customFade,
                      opacity: progress,
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final description = find.text(note);
    double opacity() =>
        tester.widget<FadeTransition>(find.byKey(customExit)).opacity.value;
    double customOpacity() =>
        tester.widget<FadeTransition>(find.byKey(customFade)).opacity.value;
    await tester.pumpAndSettle();
    final initialX = tester.getTopLeft(description).dx;

    invalid.value = true;
    await tester.pump();
    expect(find.bySemanticsLabel(note), findsNothing);
    expect(find.byKey(customExit), findsOneWidget);
    expect(customOpacity(), 0);
    await tester.pump(const Duration(milliseconds: 40));
    expect(customOpacity(), closeTo(.4, .001));
    expect(opacity(), 1);
    expect(tester.getTopLeft(description).dx, initialX);
    await tester.pump(const Duration(milliseconds: 80));
    expect(customOpacity(), 1);
    expect(opacity(), closeTo(.5, .001));
    expect(tester.getTopLeft(description).dx, closeTo(initialX - 10, .001));
    await tester.pumpAndSettle();
    expect(description, findsNothing);
    expect(find.bySemanticsLabel(error), findsOneWidget);
  });

  testWidgets('field error motion preferences preserve the mounted child', (
    tester,
  ) async {
    final reduceMotion = ValueNotifier(false);
    final animate = ValueNotifier(true);
    addTearDown(reduceMotion.dispose);
    addTearDown(animate.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: reduceMotion,
            builder: (context, reduced, _) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: ValueListenableBuilder<bool>(
                valueListenable: animate,
                builder: (_, animated, _) => HeroFieldError.custom(
                  animate: animated,
                  child: TextFormField(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final field = find.byType(TextFormField);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'Keep this text');
    await tester.pump();
    final mountedField = tester.state(field);

    reduceMotion.value = true;
    await tester.pump();
    expect(tester.state(field), same(mountedField));
    expect(find.text('Keep this text'), findsOneWidget);

    reduceMotion.value = false;
    await tester.pump();
    expect(tester.state(field), same(mountedField));

    animate.value = false;
    await tester.pump();
    expect(tester.state(field), same(mountedField));
    expect(find.text('Keep this text'), findsOneWidget);

    animate.value = true;
    await tester.pump();
    expect(tester.state(field), same(mountedField));
  });

  testWidgets('an interrupted caption uses its full native exit fade', (
    tester,
  ) async {
    final visible = ValueNotifier(false);
    addTearDown(visible.dispose);
    final error = find.text('Try again');
    final description = find.text('Use a longer name');
    double opacity(Finder text) => tester
        .widgetList<FadeTransition>(
          find.ancestor(of: text, matching: find.byType(FadeTransition)),
        )
        .fold(1.0, (alpha, fade) => alpha * fade.opacity.value);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: visible,
            builder: (_, value, _) => Column(
              children: [
                HeroFieldError('Try again', visible: value),
                HeroDescription(
                  'Use a longer name',
                  hideOnInvalid: true,
                  invalid: !value,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    visible.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(opacity(error), inExclusiveRange(0, .5));
    expect(opacity(description), inExclusiveRange(0, .5));

    visible.value = false;
    await tester.pump();
    expect(opacity(error), 1);
    expect(opacity(description), 1);
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(error), closeTo(1 - Curves.easeOut.transform(.5), .02));
    expect(
      opacity(description),
      closeTo(1 - Curves.easeOut.transform(1 / 3), .02),
    );
    await tester.pump(const Duration(milliseconds: 51));
    expect(error, findsNothing);
    expect(description, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));
    expect(description, findsNothing);
  });

  testWidgets('required name and supporting text describe the actual editor', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HeroTextField(
            label: 'Name',
            requiredField: true,
            description: 'Shown to classmates',
          ),
        ),
      ),
    );

    final editor = tester.getSemantics(find.bySemanticsLabel('Name *'));
    expect(editor.hasFlag(SemanticsFlag.isTextField), isTrue);
    expect(editor.hasFlag(SemanticsFlag.isRequired), isTrue);
    expect(editor.getSemanticsData().hint, contains('Shown to classmates'));
  });

  testWidgets('TextField can replace a caption without animating', (
    tester,
  ) async {
    final error = ValueNotifier<String?>(null);
    addTearDown(error.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<String?>(
            valueListenable: error,
            builder: (_, message, _) => HeroTextField(
              label: 'Name',
              animateCaption: false,
              description: 'Shown to classmates',
              errorText: message,
            ),
          ),
        ),
      ),
    );
    final editor = find.byType(EditableText);
    await tester.enterText(editor, 'Example');

    error.value = 'Enter a valid name';
    await tester.pump();
    expect(find.text('Shown to classmates'), findsNothing);
    expect(find.text('Enter a valid name').hitTestable(), findsOneWidget);
    expect(tester.widget<HeroLabel>(find.byType(HeroLabel)).invalid, isTrue);
    expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);

    error.value = null;
    await tester.pump();
    expect(find.text('Enter a valid name'), findsNothing);
    expect(find.text('Shown to classmates').hitTestable(), findsOneWidget);
    expect(tester.widget<HeroLabel>(find.byType(HeroLabel)).invalid, isFalse);
    expect(tester.widget<EditableText>(editor).controller.text, 'Example');
  });

  testWidgets(
    'supporting text shares the field edge and fades during validation',
    (tester) async {
      final invalid = ValueNotifier(false);
      addTearDown(invalid.dispose);
      const note = 'Shown beneath the input';
      const message = 'Enter a valid name';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: ValueListenableBuilder<bool>(
                valueListenable: invalid,
                builder: (_, value, _) => HeroInput(
                  semanticLabel: 'Name',
                  description: note,
                  errorText: value ? message : null,
                ),
              ),
            ),
          ),
        ),
      );

      final input = find.byType(InputDecorator);
      final description = find.text(note);
      final error = find.text(message);
      final frame = tester.getRect(input);
      expect(
        tester.getTopLeft(description),
        frame.bottomLeft + const Offset(0, 6),
      );

      double opacity(Finder text) => tester
          .widgetList<FadeTransition>(
            find.ancestor(of: text, matching: find.byType(FadeTransition)),
          )
          .fold(1.0, (alpha, transition) => alpha * transition.opacity.value);

      invalid.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getTopLeft(error), frame.bottomLeft + const Offset(0, 6));
      expect(opacity(error), closeTo(Curves.easeOut.transform(1 / 3), .02));
      expect(
        opacity(description),
        closeTo(1 - Curves.easeOut.transform(1 / 3), .02),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 1));
      expect(description, findsNothing);

      invalid.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(opacity(error), closeTo(1 - Curves.easeOut.transform(.5), .02));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 1));
      expect(error, findsNothing);
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        tester.getTopLeft(description),
        frame.bottomLeft + const Offset(0, 6),
      );
    },
  );

  testWidgets(
    'validation error is discoverable on editor refocus until corrected',
    (tester) async {
      final form = GlobalKey<FormState>();
      final focus = FocusNode();
      final controller = TextEditingController();
      addTearDown(focus.dispose);
      addTearDown(controller.dispose);
      var lastChange = '';
      String? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: HeroTextField(
                label: 'Email',
                requiredField: true,
                focusOnLabelTap: true,
                focusNode: focus,
                controller: controller,
                description: 'Used for account notices',
                onChanged: (value) => lastChange = value,
                onSaved: (value) => saved = value,
                validator: (value) =>
                    value == 'alex@example.com' ? null : 'Enter a valid email',
              ),
            ),
          ),
        ),
      );

      final label = find.bySemanticsLabel('Email *');
      final error = find.bySemanticsLabel('Enter a valid email');
      await tester.tap(find.text('Email *'));
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      expect(form.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(label).getSemanticsData().validationResult,
        SemanticsValidationResult.invalid,
      );
      expect(
        tester.getSemantics(error).hasFlag(SemanticsFlag.isLiveRegion),
        isTrue,
      );

      focus.unfocus();
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(label).hasFlag(SemanticsFlag.isFocused),
        isFalse,
      );
      await tester.tap(find.text('Email *'));
      await tester.pumpAndSettle();
      final focusedEditor = tester.getSemantics(label);
      expect(focusedEditor.hasFlag(SemanticsFlag.isTextField), isTrue);
      expect(focusedEditor.hasFlag(SemanticsFlag.isFocused), isTrue);
      expect(
        focusedEditor.getSemanticsData().hint,
        contains('Used for account notices'),
      );
      expect(
        focusedEditor.getSemanticsData().hint,
        contains('Enter a valid email'),
      );
      expect(find.text('Enter a valid email').hitTestable(), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'alex@example.com');
      expect(lastChange, 'alex@example.com');
      expect(controller.text, 'alex@example.com');
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      await tester.pumpAndSettle();
      expect(saved, 'alex@example.com');
      expect(error, findsNothing);
      expect(find.text('Enter a valid email'), findsNothing);
      expect(
        tester.getSemantics(label).getSemanticsData().hint,
        'Used for account notices',
      );
      expect(
        tester.getSemantics(label).getSemanticsData().validationResult,
        SemanticsValidationResult.valid,
      );
    },
  );

  testWidgets(
    'description and error retain their own scale during a crossfade',
    (tester) async {
      Future<void> show({String? error}) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeroTextField(
              label: 'Username',
              description: 'Letters and numbers only',
              errorText: error,
              labelAndCaptionTextScaler: const TextScaler.linear(1.4),
              errorTextScaler: const TextScaler.linear(2),
              animateDescriptionOnMount: true,
            ),
          ),
        ),
      );

      final description = find.text('Letters and numbers only');
      final error = find.text('Required');
      double opacity(Finder child) => tester
          .widgetList<FadeTransition>(
            find.ancestor(of: child, matching: find.byType(FadeTransition)),
          )
          .fold(1.0, (alpha, fade) => alpha * fade.opacity.value);
      double scaled(Finder child) =>
          MediaQuery.textScalerOf(tester.element(child)).scale(10);

      await show();
      expect(opacity(description), 0);
      await tester.pump(const Duration(milliseconds: 75));
      expect(opacity(description), inExclusiveRange(0, 1));

      await show(error: 'Required');
      expect(scaled(description), 14);
      expect(scaled(error), 20);
      expect(opacity(description), 1);
      expect(opacity(error), 0);

      await tester.pumpAndSettle();
      expect(description, findsNothing);
      expect(error, findsOneWidget);
    },
  );

  testWidgets('a read-only text field exposes its value but cannot be edited', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HeroTextField(
            label: 'Account',
            readOnly: true,
            initialValue: 'A12',
          ),
        ),
      ),
    );
    final field = find.bySemanticsLabel('Account');
    await tester.tap(field);
    await tester.pump();
    final editor = tester.getSemantics(field);
    expect(editor.hasFlag(SemanticsFlag.isTextField), isTrue);
    expect(editor.hasFlag(SemanticsFlag.isReadOnly), isTrue);
    expect(editor.hasFlag(SemanticsFlag.isRequired), isFalse);
    expect(editor.getSemanticsData().value, 'A12');
    expect(
      editor.getSemanticsData().hasAction(SemanticsAction.setText),
      isFalse,
    );
  });
}
