import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart'
    show
        CupertinoAlertDialog,
        CupertinoDialogAction,
        CupertinoPageRoute,
        CupertinoPageTransition,
        CupertinoScrollbar,
        CupertinoSheetRoute,
        showCupertinoDialog;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart'
    show BoxHitTestResult, OverflowBoxFit, RenderEditable, RenderProxyBox;
import 'package:flutter/gestures.dart'
    show
        DeviceGestureSettings,
        Drag,
        DragStartBehavior,
        EagerGestureRecognizer,
        GestureBinding,
        GestureDisposition,
        GestureVelocityTrackerBuilder,
        HitTestResult,
        HorizontalDragGestureRecognizer,
        IOSScrollViewFlingVelocityTracker,
        MultitouchDragStrategy,
        OneSequenceGestureRecognizer,
        PanGestureRecognizer,
        PointerCancelEvent,
        PointerDeviceKind,
        PointerDownEvent,
        PointerEvent,
        PointerMoveEvent,
        PointerPanZoomEndEvent,
        PointerPanZoomUpdateEvent,
        PointerUpEvent,
        TapGestureRecognizer,
        VelocityEstimate,
        VelocityTracker,
        VerticalDragGestureRecognizer,
        kPrimaryButton;
import 'package:flutter/scheduler.dart'
    show SchedulerBinding, Ticker, TickerCallback;
import 'package:flutter/services.dart';
// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/physics.dart'
    show
        FrictionSimulation,
        ScrollSpringSimulation,
        Simulation,
        SpringDescription;
import 'package:heroui/heroui.dart';
// The gallery exercises the same Android release physics as the components.
// ignore: implementation_imports
import 'package:heroui/src/android_scroll.dart'
    show
        AndroidFlingSimulation,
        AndroidScrollPhysics,
        AndroidScrollVelocityTracker;
// Use the same Android indicator fade as the select component.
// ignore: implementation_imports
import 'package:heroui/src/android_scroll_indicator.dart';
// ignore: implementation_imports
import 'package:heroui/src/android_text_layout.dart'
    show AndroidTextLayout, AndroidTextPixelLayout;
// Measure the animated button's label with the component's Android rounding.
// ignore: implementation_imports
import 'package:heroui/src/android_text_scaler.dart';
// ignore: implementation_imports
import 'package:heroui/src/android_paragraph_layout.dart'
    show AndroidParagraphText, wrapAndroidParagraphs;
// Use the same Reanimated timing and spring cutoff as the components.
// ignore: implementation_imports
import 'package:heroui/src/animation_curve.dart';
// Use the shared Select indicator in the searchable country dialog.
// ignore: implementation_imports
import 'package:heroui/src/check_mark.dart';
// Match the description and error transitions in the inline validation demo.
// ignore: implementation_imports
import 'package:heroui/src/layout_transition.dart';
// Custom toast samples keep the native overlay shadow on their own shapes.
// ignore: implementation_imports
import 'package:heroui/src/overlay_shadow.dart';
// ignore: implementation_imports
import 'package:heroui/src/spring_curve.dart';
// Match the component library's iOS text rounding and Dynamic Type scale.
// ignore: implementation_imports
import 'package:heroui/src/ios_text_layout.dart'
    show heroIosDynamicType, IosTextLayout;

import 'catalog/scroll_shadow_demo.dart';
import 'catalog/typography_demo.dart';
import 'catalog/identity_demo.dart';
import 'catalog/toast_demo.dart';
import 'catalog/link_button_demo.dart';
import 'catalog/skeleton_demo.dart';
import 'catalog/alert_demo.dart';
import 'catalog/tabs_demo.dart';
import 'catalog/tag_group_demo.dart';
import 'catalog/menu_demo.dart';
import 'catalog/list_group_demo.dart';
import 'catalog/popover_demo.dart';
import 'catalog/overlay_feedback_demo.dart';
import 'catalog/accordion_demo.dart';
import 'catalog/control_field_demo.dart';
import 'catalog/input_group_demo.dart';
import 'catalog/input_otp_demo.dart';
import 'catalog/text_area_demo.dart';
import 'catalog/boolean_demo.dart';
import 'catalog/bottom_sheet_demo.dart';
import 'catalog/dialog_demo.dart';
import 'catalog/separator_demo.dart';
import 'catalog/radio_demo.dart';
import 'catalog/slider_demo.dart';

part 'preview/native_gallery.dart';
part 'preview/ios_stack_route.dart';
part 'preview/navigation_history.dart';
part 'preview/toolbar_action.dart';
part 'preview/android_navigation_title.dart';
part 'preview/android_page_transitions.dart';
part 'preview/theme_palettes.dart';
part 'preview/preview_localizations.dart';
part 'preview/component_variants.dart';
part 'preview/button_and_spinner.dart';
part 'preview/basic_variants.dart';
part 'preview/boolean_variants.dart';
part 'preview/chip_variants.dart';
part 'preview/accordion_variants.dart';
part 'preview/search_and_link.dart';
part 'preview/input_keyboard.dart';
part 'preview/tab_variants.dart';
part 'preview/dialog_variants.dart';
part 'preview/skeleton_variants.dart';
part 'preview/alert_variants.dart';
part 'preview/avatar_variants.dart';
part 'preview/card_variants.dart';
part 'preview/field_variants.dart';
part 'preview/outline_icons.dart';
part 'preview/selection_variants.dart';
part 'preview/select_country_variants.dart';
part 'preview/form_state_variants.dart';
part 'preview/list_variants.dart';
part 'preview/otp_and_slider_variants.dart';
part 'preview/tag_and_pressable_variants.dart';
part 'preview/sheet_variants.dart';
part 'preview/menu_variants.dart';
part 'preview/toast_variants.dart';
part 'preview/showcase_gallery.dart';
part 'preview/showcase_scroll_physics.dart';
part 'preview/showcase_paywalls.dart';
part 'preview/showcase_hero_paywall.dart';
part 'preview/showcase_issue.dart';
part 'preview/showcase_cooking.dart';
part 'preview/showcase_onboarding.dart';
part 'preview/showcase_raycast.dart';
part 'preview/theme_samples.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep the public gallery immediately usable by browser assistive tools.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  final platform = defaultTargetPlatform;
  final ios = !kIsWeb && platform == TargetPlatform.iOS;
  final reduceMotion =
      ios &&
      await _previewPresentationAccessibility.invokeMethod<bool>(
            'reduceMotion',
          ) ==
          true;
  runApp(
    GalleryApp(
      useNativePreview: ios || (!kIsWeb && platform == TargetPlatform.android),
      nativeReduceMotion: reduceMotion,
    ),
  );
}

enum Demo {
  overview('Overview', Icons.space_dashboard_outlined, 'Start here'),
  button('Button', Icons.smart_button_outlined, 'Components'),
  card('Card', Icons.dashboard_outlined, 'Components'),
  textField('TextField', Icons.text_fields, 'Components'),
  select('Select', Icons.list_alt_outlined, 'Components'),
  form('Profile form', Icons.person_outline, 'Examples'),
  pressable('PressableFeedback', Icons.touch_app_outlined, 'Building blocks'),
  spinner('Spinner', Icons.refresh, 'Building blocks'),
  closeButton('CloseButton', Icons.close, 'Building blocks'),
  surface('Surface', Icons.layers_outlined, 'Building blocks'),
  label('Label', Icons.label_outline, 'Building blocks'),
  input('Input', Icons.edit_outlined, 'Building blocks'),
  description('Description', Icons.notes, 'Building blocks'),
  fieldError('FieldError', Icons.error_outline, 'Building blocks'),
  bottomSheet('BottomSheet', Icons.vertical_align_bottom, 'Overlays'),
  dialog('Dialog', Icons.chat_bubble_outline, 'Overlays'),
  separator('Separator', Icons.horizontal_rule, 'Building blocks'),
  checkbox('Checkbox', Icons.check_box_outlined, 'Form controls'),
  toggleSwitch('Switch', Icons.toggle_on_outlined, 'Form controls'),
  radio('RadioGroup', Icons.radio_button_checked, 'Form controls'),
  slider('Slider', Icons.tune, 'Form controls'),
  inputGroup('InputGroup', Icons.input, 'Text editing'),
  searchField('SearchField', Icons.search, 'Text editing'),
  textArea('TextArea', Icons.subject, 'Text editing'),
  inputOtp('InputOTP', Icons.pin_outlined, 'Text editing'),
  controlField('ControlField', Icons.checklist, 'Form controls'),
  accordion('Accordion', Icons.unfold_more, 'Navigation'),
  popover('Popover', Icons.web_asset_outlined, 'Overlays'),
  listGroup('ListGroup', Icons.list, 'Navigation'),
  menu('Menu', Icons.menu_open, 'Overlays'),
  tagGroup('TagGroup', Icons.label_outline, 'Navigation'),
  tabs('Tabs', Icons.tab, 'Navigation'),
  alert('Alert', Icons.info_outline, 'Feedback'),
  skeleton('Skeleton', Icons.view_agenda_outlined, 'Feedback'),
  skeletonGroup('SkeletonGroup', Icons.view_list_outlined, 'Feedback'),
  linkButton('LinkButton', Icons.link, 'General'),
  toast('Toast', Icons.notifications_outlined, 'Feedback'),
  avatar('Avatar', Icons.account_circle_outlined, 'General'),
  chip('Chip', Icons.local_offer_outlined, 'General'),
  typography('Typography', Icons.text_fields, 'General'),
  scrollShadow('ScrollShadow', Icons.vertical_align_center, 'General');

  const Demo(this.title, this.icon, this.group);
  final String title, group;
  final IconData icon;
}

class GalleryApp extends StatefulWidget {
  const GalleryApp({
    super.key,
    this.useNativePreview = false,
    this.nativeReduceMotion = false,
  });

  final bool useNativePreview;
  final bool nativeReduceMotion;
  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  final _previewPalette = ValueNotifier(0);
  final _previewHistory = _PreviewNavigationHistory();
  final _toastTasks = _ToastTasks();
  final _android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool _modernAndroidTransitions = true;
  Duration _androidBottomSlide = const Duration(milliseconds: 400);
  ThemeMode mode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    if (_android) unawaited(_readAndroidTransitionStyle());
  }

  Future<void> _readAndroidTransitionStyle() async {
    final style = await _previewPresentationAccessibility
        .invokeMapMethod<String, Object>('androidStackTransitions');
    final modern = style?['modern'] as bool? ?? true;
    final bottomSlide = Duration(
      milliseconds: style?['bottomSlideMillis'] as int? ?? 400,
    );
    if (mounted &&
        (modern != _modernAndroidTransitions ||
            bottomSlide != _androidBottomSlide)) {
      setState(() {
        _modernAndroidTransitions = modern;
        _androidBottomSlide = bottomSlide;
      });
    }
  }

  @override
  void dispose() {
    _previewPalette.dispose();
    _previewHistory.entries.dispose();
    _toastTasks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const defaultTransitions = PageTransitionsTheme();
    final transitions = widget.useNativePreview && _android
        ? PageTransitionsTheme(
            builders: {
              ...defaultTransitions.builders,
              TargetPlatform.android: _PreviewAndroidPageTransitions(
                modern: _modernAndroidTransitions,
                bottomSlideDuration: _androidBottomSlide,
                palette: _previewPalette,
              ),
            },
          )
        : defaultTransitions;
    return MaterialApp(
      title: 'HeroUI Flutter',
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        pageTransitionsTheme: transitions,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        pageTransitionsTheme: transitions,
      ),
      builder: (context, child) {
        final theme = HeroTheme(
          mode: mode,
          child: HeroToastHost(stacked: widget.useNativePreview, child: child!),
        );
        return widget.nativeReduceMotion
            ? MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: theme,
              )
            : theme;
      },
      home: widget.useNativePreview
          ? _NativeGallery(
              palette: _previewPalette,
              history: _previewHistory,
              onMode: (value) => setState(() => mode = value),
            )
          : Gallery(
              mode: mode,
              onMode: (value) => setState(() => mode = value),
            ),
      navigatorObservers: widget.useNativePreview
          ? [_previewHistory]
          : const [],
    );
  }
}

class Gallery extends StatefulWidget {
  const Gallery({super.key, required this.mode, required this.onMode});
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onMode;
  @override
  State<Gallery> createState() => _GalleryState();
}

const _wideGalleryWidth = 780.0;

class _GalleryState extends State<Gallery> {
  Demo? selected;
  void choose(Demo demo) => setState(() => selected = demo);

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final fitsWideGallery = width >= _wideGalleryWidth;
        final usesSidebar = kIsWeb
            ? fitsWideGallery
            : switch (defaultTargetPlatform) {
                TargetPlatform.android || TargetPlatform.iOS => false,
                TargetPlatform.macOS => true,
                _ => fitsWideGallery,
              };
        final spacious = usesSidebar && fitsWideGallery;
        final demo = selected ?? Demo.overview;
        final detail = _Detail(
          key: ValueKey(demo),
          demo: demo,
          choose: choose,
          horizontalPadding: spacious ? 40 : 20,
        );
        final catalog = _Catalog(selected: selected, onSelect: choose);
        return PopScope(
          canPop: usesSidebar || selected == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !usesSidebar && selected != null) {
              setState(() => selected = null);
            }
          },
          child: Scaffold(
            backgroundColor: t.background,
            body: SafeArea(
              child: Column(
                children: [
                  Container(
                    height: 66,
                    padding: EdgeInsets.symmetric(
                      horizontal: spacious ? 28 : 16,
                    ),
                    decoration: BoxDecoration(
                      color: t.surface,
                      border: Border(bottom: BorderSide(color: t.border)),
                    ),
                    child: Row(
                      children: [
                        if (!usesSidebar && selected != null)
                          IconButton(
                            tooltip: 'Back to catalog',
                            onPressed: () => setState(() => selected = null),
                            icon: const Icon(Icons.arrow_back),
                          ),
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: t.foreground,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.bolt_rounded,
                            size: 22,
                            color: t.surface,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'HeroUI Flutter',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: t.foreground,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5,
                            ),
                          ),
                        ),
                        PopupMenuButton<ThemeMode>(
                          tooltip: 'Appearance',
                          icon: Icon(switch (widget.mode) {
                            ThemeMode.light => Icons.light_mode_outlined,
                            ThemeMode.dark => Icons.dark_mode_outlined,
                            ThemeMode.system => Icons.brightness_auto_outlined,
                          }),
                          initialValue: widget.mode,
                          onSelected: widget.onMode,
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: ThemeMode.system,
                              child: Text('System'),
                            ),
                            PopupMenuItem(
                              value: ThemeMode.light,
                              child: Text('Light'),
                            ),
                            PopupMenuItem(
                              value: ThemeMode.dark,
                              child: Text('Dark'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: usesSidebar
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                width: spacious
                                    ? 236
                                    : (width * .32).clamp(156, 210),
                                decoration: BoxDecoration(
                                  color: t.surface,
                                  border: Border(
                                    right: BorderSide(color: t.border),
                                  ),
                                ),
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: catalog,
                                ),
                              ),
                              Expanded(child: detail),
                            ],
                          )
                        : selected == null
                        ? catalog
                        : detail,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Catalog extends StatelessWidget {
  const _Catalog({required this.selected, required this.onSelect});
  final Demo? selected;
  final ValueChanged<Demo> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    return ListView(
      key: const ValueKey('gallery-catalog'),
      padding: const EdgeInsets.all(16),
      children: [
        for (final group in [
          'Start here',
          'Components',
          'Examples',
          'Building blocks',
          'Overlays',
          'Form controls',
          'Text editing',
          'Navigation',
          'Feedback',
          'General',
        ]) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 0, 7),
            child: Text(
              group.toUpperCase(),
              style: TextStyle(
                color: t.muted,
                fontWeight: FontWeight.w700,
                fontSize: 10,
                letterSpacing: 1.3,
              ),
            ),
          ),
          for (final demo in Demo.values.where((d) => d.group == group))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: ListTile(
                key: ValueKey('catalog-${demo.name}'),
                dense: true,
                selected: selected == demo,
                selectedTileColor: t.accent.withValues(alpha: .12),
                selectedColor: t.accent,
                textColor: t.foreground,
                iconColor: t.muted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                leading: Icon(demo.icon, size: 19),
                title: Text(demo.title),
                onTap: () => onSelect(demo),
              ),
            ),
        ],
      ],
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({
    super.key,
    required this.demo,
    required this.choose,
    required this.horizontalPadding,
  });
  final Demo demo;
  final ValueChanged<Demo> choose;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    return SingleChildScrollView(
      key: const ValueKey('detail-scroll'),
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 28,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 830),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                demo.group.toUpperCase(),
                style: TextStyle(
                  color: t.muted,
                  fontSize: 11,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                demo == Demo.overview
                    ? 'A familiar UI, built for Flutter.'
                    : demo.title,
                style: TextStyle(
                  color: t.foreground,
                  fontSize: 36,
                  height: 1.12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(switch (demo) {
                Demo.overview =>
                  'Explore ${Demo.values.length - 2} of 39 Free HeroUI Native entries through adaptive Flutter components, semantic themes, and a working form.',
                Demo.button => 'Express action hierarchy with variants, size, focus and a loading state.',
                Demo.card =>
                  'Group content and actions on a consistent surface.',
                Demo.textField => 'Label inputs, guide users and expose validation alongside their text.',
                Demo.select => 'Choose one or more values with an adaptive menu, sheet, or explicit dialog.',
                Demo.form =>
                  'A working example that combines all four components.',
                Demo.pressable => 'Compose custom actions with press feedback.',
                Demo.spinner => 'Show progress at three sizes.',
                Demo.closeButton =>
                  'Dismiss an item with an accessible action.',
                Demo.surface =>
                  'Build containers with independent themed layers.',
                Demo.label =>
                  'Identify an input and optionally mark it required.',
                Demo.input => 'Edit text with a standalone themed input.',
                Demo.description => 'Give users a hint alongside a field.',
                Demo.fieldError =>
                  'Expose validation feedback as a live region.',
                Demo.bottomSheet => 'Open a modal sheet with scrollable content and fixed actions.',
                Demo.dialog => 'Confirm or cancel an action in a named modal.',
                Demo.separator =>
                  'Separate related areas with a thin or thick divider.',
                Demo.checkbox =>
                  'Toggle a controlled choice using touch or keyboard.',
                Demo.toggleSwitch => 'Turn a setting on or off.',
                Demo.radio => 'Pick one choice from a typed group.',
                Demo.slider =>
                  'Adjust a value or range using touch or keyboard.',
                Demo.inputGroup =>
                  'Compose a field with leading content and a trailing action.',
                Demo.searchField => 'Edit, submit or clear a search query.',
                Demo.textArea => 'Edit and validate multiline text.',
                Demo.inputOtp =>
                  'Enter or paste a code into a segmented field.',
                Demo.controlField =>
                  'Compose a choice indicator, label and supporting text.',
                Demo.accordion =>
                  'Expand one or several sections via touch or keyboard.',
                Demo.popover =>
                  'Show supplementary content near a trigger or in a sheet.',
                Demo.listGroup => 'Group actionable rows on a themed surface.',
                Demo.menu =>
                  'Present grouped actions with nested content and selection.',
                Demo.tagGroup =>
                  'Select and remove tags with independent actions.',
                Demo.tabs => 'Switch between tabs and their associated panels.',
                Demo.alert =>
                  'Give persistent status feedback in light and dark themes.',
                Demo.skeleton =>
                  'Show a loading placeholder before revealing content.',
                Demo.skeletonGroup =>
                  'Keep related loading placeholders synchronized.',
                Demo.linkButton => 'Trigger a link-styled action with the Button interaction model.',
                Demo.toast =>
                  'Show bounded notifications across screens and overlays.',
                Demo.avatar => 'Show an identified image or fallback initials.',
                Demo.chip => 'Show a compact badge in Native display variants.',
                Demo.typography =>
                  'Build a readable text hierarchy with heading semantics.',
                Demo.scrollShadow =>
                  'Reveal more content through directional scroll-edge fading.',
              }, style: TextStyle(color: t.muted, height: 1.5, fontSize: 15)),
              const SizedBox(height: 26),
              _demoContent(demo, choose),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _demoContent(Demo demo, ValueChanged<Demo> choose) => switch (demo) {
  Demo.overview => _Overview(choose: choose),
  Demo.button => const _Buttons(),
  Demo.card => _Cards(openProfile: () => choose(Demo.form)),
  Demo.textField => const _Fields(),
  Demo.select => const _SelectDemo(),
  Demo.surface => const _Surfaces(),
  Demo.form => const ProfileForm(),
  Demo.bottomSheet => const BottomSheetDemo(),
  Demo.dialog => const DialogDemo(),
  Demo.separator => const SeparatorDemo(),
  Demo.checkbox => const CheckboxDemo(),
  Demo.toggleSwitch => const SwitchDemo(),
  Demo.radio => const HeroRadioDemo(),
  Demo.slider => const SliderDemo(),
  Demo.inputGroup => const InputGroupDemo(),
  Demo.searchField => const SearchFieldDemo(),
  Demo.textArea => const TextAreaDemo(),
  Demo.inputOtp => const InputOtpDemo(),
  Demo.controlField => const HeroControlFieldDemo(),
  Demo.accordion => const AccordionDemo(),
  Demo.popover => const PopoverDemo(),
  Demo.listGroup => const ListGroupDemo(),
  Demo.menu => const MenuDemo(),
  Demo.tagGroup => const HeroTagGroupDemo(),
  Demo.tabs => const HeroTabsDemo(),
  Demo.alert => const AlertDemo(),
  Demo.skeleton => const HeroSkeletonDemo(),
  Demo.skeletonGroup => const HeroSkeletonGroupDemo(),
  Demo.linkButton => const HeroLinkButtonDemo(),
  Demo.toast => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [OverlayFeedbackDemo(), SizedBox(height: 20), ToastDemo()],
  ),
  Demo.avatar => const CatalogAvatarDemo(),
  Demo.chip => const CatalogChipDemo(),
  Demo.typography => const HeroTypographyDemo(),
  Demo.scrollShadow => const ScrollShadowDemo(),
  _ => _BuildingBlock(demo: demo),
};

class _Overview extends StatelessWidget {
  const _Overview({required this.choose});
  final ValueChanged<Demo> choose;
  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroCard(
          header: const _Heading('The first four'),
          footer: Align(
            alignment: Alignment.centerLeft,
            child: HeroButton(
              onPressed: () => choose(Demo.form),
              child: const Text('Try the profile form'),
            ),
          ),
          child: Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              for (final item in [
                Demo.button,
                Demo.card,
                Demo.textField,
                Demo.select,
              ])
                HeroButton(
                  variant: HeroButtonVariant.secondary,
                  onPressed: () => choose(item),
                  child: Text(item.title),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HeroTheme(
          light: t.copyWith(accent: const Color(0xff7845c4)),
          dark: t.copyWith(accent: const Color(0xff7845c4)),
          child: HeroCard(
            header: const _Heading('Scoped themes'),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                HeroButton(
                  onPressed: () => choose(Demo.button),
                  child: const Text('Local accent'),
                ),
                const Text(
                  'This card overrides the accent without changing the rest of the gallery.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BuildingBlock extends StatefulWidget {
  const _BuildingBlock({required this.demo});
  final Demo demo;

  @override
  State<_BuildingBlock> createState() => _BuildingBlockState();
}

class _BuildingBlockState extends State<_BuildingBlock> {
  String? action;
  bool closed = false;

  @override
  Widget build(BuildContext context) => HeroCard(
    title: 'Try it',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        switch (widget.demo) {
          Demo.pressable => Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final feedback in HeroFeedback.values)
                HeroPressableFeedback(
                  onPressed: () => setState(() => action = feedback.name),
                  feedback: feedback,
                  child: Text(feedback.name),
                ),
            ],
          ),
          Demo.spinner => const Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              HeroSpinner(
                size: HeroSize.small,
                semanticLabel: 'Small loading indicator',
              ),
              HeroSpinner(semanticLabel: 'Medium loading indicator'),
              HeroSpinner(
                size: HeroSize.large,
                semanticLabel: 'Large loading indicator',
              ),
            ],
          ),
          Demo.closeButton =>
            closed
                ? HeroButton(
                    onPressed: () => setState(() => closed = false),
                    child: const Text('Restore notice'),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Dismissible notice'),
                      HeroCloseButton(
                        onPressed: () => setState(() => closed = true),
                      ),
                    ],
                  ),
          Demo.label => const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              HeroLabel(label: 'Workspace name', requiredField: true),
              HeroLabel(label: 'Invalid label', invalid: true),
              HeroLabel(
                label: 'Disabled label',
                requiredField: true,
                enabled: false,
              ),
            ],
          ),
          Demo.input => const HeroInput(
            semanticLabel: 'Standalone workspace',
            placeholder: 'My workspace',
          ),
          Demo.description => const HeroDescription(
            'Choose a name people will recognize.',
          ),
          Demo.fieldError => const HeroFieldError(
            'A workspace name is required.',
          ),
          _ => const SizedBox.shrink(),
        },
        if (action != null) Text('Feedback: $action'),
      ],
    ),
  );
}

class _Surfaces extends StatelessWidget {
  const _Surfaces();

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        for (final variant in HeroSurfaceVariant.values)
          HeroSurface(
            variant: variant,
            child: Text(switch (variant) {
              HeroSurfaceVariant.defaultSurface => 'Default surface',
              HeroSurfaceVariant.secondary => 'Secondary surface',
              HeroSurfaceVariant.tertiary => 'Tertiary surface',
              HeroSurfaceVariant.transparent => 'Transparent surface',
            }),
          ),
        const SizedBox(height: 4),
        Text(
          'Scoped token override',
          style: TextStyle(
            color: tokens.foreground,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          'Only the examples below override the secondary fill and foreground. '
          'The standalone examples above keep the gallery theme.',
          style: TextStyle(color: tokens.muted),
        ),
        // This demo inherits the gallery's mode. Rebuilding on a parent mode
        // change starts from that mode's active palette before applying the two
        // local overrides shown below.
        HeroTheme(
          light: tokens.copyWith(
            surfaceSecondary: const Color(0xffede2ff),
            foreground: const Color(0xff3b1f5b),
          ),
          dark: tokens.copyWith(
            surfaceSecondary: const Color(0xff36234f),
            foreground: const Color(0xfff2e7ff),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              HeroSurface(
                variant: HeroSurfaceVariant.secondary,
                child: Text('Local secondary Surface'),
              ),
              HeroCard(
                variant: HeroCardVariant.secondary,
                child: Text('Local secondary Card'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
  );
}

class _Buttons extends StatefulWidget {
  const _Buttons();
  @override
  State<_Buttons> createState() => _ButtonsState();
}

class _ButtonsState extends State<_Buttons> {
  String last = 'No action yet';
  @override
  Widget build(BuildContext context) => HeroCard(
    header: const _Heading('Variants and states'),
    footer: Semantics(liveRegion: true, child: Text(last)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeroButton(
          isIconOnly: true,
          semanticLabel: 'Add item',
          variant: HeroButtonVariant.outline,
          onPressed: () => setState(() => last = 'Pressed: Add item'),
          child: const Icon(Icons.add),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final variant in HeroButtonVariant.values)
              HeroButton(
                variant: variant,
                onPressed: () =>
                    setState(() => last = 'Pressed: ${variant.name}'),
                child: Text(variant.name),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            HeroButton(
              size: HeroSize.small,
              onPressed: () => setState(() => last = 'Pressed: small'),
              child: const Text('Small'),
            ),
            HeroButton(
              size: HeroSize.large,
              onPressed: () => setState(() => last = 'Pressed: large'),
              child: const Text('Large'),
            ),
            const HeroButton(child: Text('Disabled')),
            const HeroButton(isLoading: true, child: Text('Saving')),
          ],
        ),
      ],
    ),
  );
}

class _Cards extends StatelessWidget {
  const _Cards({required this.openProfile});

  final VoidCallback openProfile;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 12,
    children: [
      HeroCard(
        header: const _Heading('Default'),
        footer: Align(
          alignment: AlignmentDirectional.centerStart,
          child: HeroButton(
            size: HeroSize.small,
            onPressed: openProfile,
            child: const Text('Open profile form'),
          ),
        ),
        child: const Text('Manage your name, email, and role.'),
      ),
      const HeroCard(
        variant: HeroCardVariant.secondary,
        title: 'Secondary',
        description: 'A workspace snapshot for the Design team.',
        footer: Text('Last updated today'),
        child: Text('The Design workspace has three active projects.'),
      ),
      const HeroCard(
        variant: HeroCardVariant.tertiary,
        header: _Heading('Tertiary'),
        child: Text('Your workspace is private until you invite a teammate.'),
      ),
      const HeroCard(
        variant: HeroCardVariant.transparent,
        header: _Heading('Transparent'),
        child: Text('Profile changes apply to this workspace only.'),
      ),
    ],
  );
}

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? _validateEmail(String? value) =>
    _emailPattern.hasMatch(value?.trim() ?? '')
    ? null
    : 'Enter a valid email address.';

class _Fields extends StatefulWidget {
  const _Fields();
  @override
  State<_Fields> createState() => _FieldsState();
}

class _FieldsState extends State<_Fields> {
  static const _initialEmail = 'not-an-email';
  String? _emailError = _validateEmail(_initialEmail);

  @override
  Widget build(BuildContext context) => HeroCard(
    variant: HeroCardVariant.transparent,
    header: const _Heading('Input states'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HeroTextField(
          label: 'Project name',
          placeholder: 'My project',
          description: 'Name your workspace.',
        ),
        const SizedBox(height: 16),
        HeroTextField(
          label: 'Email',
          initialValue: _initialEmail,
          keyboardType: TextInputType.emailAddress,
          requiredField: true,
          errorText: _emailError,
          onChanged: (value) =>
              setState(() => _emailError = _validateEmail(value)),
          variant: HeroFieldVariant.secondary,
        ),
        const SizedBox(height: 16),
        const HeroTextField(
          label: 'Disabled field',
          initialValue: 'Unavailable',
          enabled: false,
        ),
        const SizedBox(height: 16),
        const HeroTextField(
          label: 'Read-only field',
          initialValue: 'HeroUI Flutter',
          readOnly: true,
        ),
      ],
    ),
  );
}

const roles = [
  HeroSelectOption('design', 'Designer'),
  HeroSelectOption('engineering', 'Engineer'),
  HeroSelectOption('product', 'Product manager'),
  HeroSelectOption('unavailable', 'Unavailable', enabled: false),
];

class _SelectDemo extends StatefulWidget {
  const _SelectDemo();
  @override
  State<_SelectDemo> createState() => _SelectDemoState();
}

class _SelectDemoState extends State<_SelectDemo> {
  final selected = <(HeroSelectPresentation, bool), String>{};
  final multi = <bool, Set<String>>{};
  static const interests = [
    HeroSelectOption(
      'motion',
      'Motion',
      group: 'Design',
      description: 'Transitions and timing',
    ),
    HeroSelectOption(
      'color',
      'Color',
      group: 'Design',
      description: 'Palette and contrast',
    ),
    HeroSelectOption('tooling', 'Tooling', group: 'Engineering'),
    HeroSelectOption('labs', 'Labs', group: 'Engineering', enabled: false),
  ];
  Widget _single(HeroSelectPresentation mode, {bool useDialog = false}) =>
      HeroSelect<String>(
        label: useDialog
            ? 'Always dialog'
            : switch (mode) {
                HeroSelectPresentation.adaptive => 'Adaptive role',
                HeroSelectPresentation.popover => 'Always popover',
                HeroSelectPresentation.bottomSheet => 'Always bottom sheet',
              },
        presentation: mode,
        useDialog: useDialog,
        options: roles,
        value: selected[(mode, useDialog)],
        onChanged: (value) =>
            setState(() => selected[(mode, useDialog)] = value),
      );

  @override
  Widget build(BuildContext context) => HeroCard(
    variant: HeroCardVariant.transparent,
    title: 'Adaptive presentation',
    description:
        'Multi-select keeps its overlay open while you toggle choices.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final mode in [
          HeroSelectPresentation.adaptive,
          HeroSelectPresentation.popover,
        ]) ...[_single(mode), const SizedBox(height: 14)],
        for (final useDialog in [false, true]) ...[
          HeroSelect<String>.multiple(
            label: useDialog ? 'Dialog interests' : 'Adaptive interests',
            useDialog: useDialog,
            options: interests,
            values: multi[useDialog] ?? const {},
            onChangedMultiple: (value) =>
                setState(() => multi[useDialog] = value),
          ),
          const SizedBox(height: 14),
        ],
        _single(HeroSelectPresentation.bottomSheet),
        const SizedBox(height: 14),
        _single(HeroSelectPresentation.adaptive, useDialog: true),
        const SizedBox(height: 14),
        const HeroSelect<String>(
          label: 'Disabled select',
          options: roles,
          value: null,
          onChanged: null,
        ),
      ],
    ),
  );
}

class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key});
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final form = GlobalKey<FormState>();
  String? role, roleError, result;
  String name = '';
  void submit() {
    final valid = form.currentState!.validate();
    setState(() {
      roleError = role == null ? 'Choose a role.' : null;
      result = null;
    });
    if (valid && role != null) {
      form.currentState!.save();
      setState(
        () => result =
            'Profile saved for $name · ${roles.firstWhere((option) => option.value == role).label}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = HeroTheme.of(context);
    return Form(
      key: form,
      child: HeroCard(
        variant: HeroCardVariant.secondary,
        header: const _Heading('Create your profile'),
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HeroButton(
              fullWidth: true,
              onPressed: submit,
              child: const Text('Save profile'),
            ),
            if (result != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  result!,
                  style: TextStyle(
                    color: t.foreground,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HeroTextField(
              label: 'Name',
              placeholder: 'Alex Rivera',
              requiredField: true,
              onSaved: (value) => name = value!.trim(),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter your name.'
                  : null,
            ),
            const SizedBox(height: 16),
            HeroTextField(
              label: 'Email',
              placeholder: 'alex@example.com',
              requiredField: true,
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
            ),
            const SizedBox(height: 16),
            HeroSelect<String>(
              label: 'Role',
              options: roles,
              value: role,
              requiredField: true,
              errorText: roleError,
              onChanged: (value) => setState(() {
                role = value;
                roleError = null;
                result = null;
              }),
            ),
          ],
        ),
      ),
    );
  }
}
