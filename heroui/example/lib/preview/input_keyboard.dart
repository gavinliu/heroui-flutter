part of '../main.dart';

class _PreviewEditorTapDismissal extends StatelessWidget {
  const _PreviewEditorTapDismissal({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    gestures: {
      _PreviewEditorDismissTap:
          GestureRecognizerFactoryWithHandlers<_PreviewEditorDismissTap>(
            _PreviewEditorDismissTap.new,
            (_) {},
          ),
    },
    child: child,
  );
}

class _PreviewEditorDismissTap extends TapGestureRecognizer {
  _PreviewEditorDismissTap() {
    onTap = () => _editor?.focusNode.unfocus();
  }

  EditableText? get _editor => FocusManager.instance.primaryFocus?.context
      ?.findAncestorWidgetOfExactType<EditableText>();

  // Leave ordinary scrolling alone when there is no editor to dismiss.
  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      _editor != null && super.isPointerAllowed(event);
}

class _InputKeyboardPreview extends StatefulWidget {
  const _InputKeyboardPreview({required this.child});

  final Widget child;

  @override
  State<_InputKeyboardPreview> createState() => _InputKeyboardPreviewState();
}

class _InputKeyboardPreviewState extends State<_InputKeyboardPreview> {
  static const _channel = MethodChannel('dev.heroui.example/input_keyboard');
  final _visible = ValueNotifier<bool?>(null);

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'visibility' && call.arguments is bool) {
        _visible.value = call.arguments as bool;
      }
    });
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    _visible.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _InputKeyboardVisibility(
    notifier: _visible,
    child: _PreviewEditorTapDismissal(child: widget.child),
  );
}

class _InputKeyboardVisibility extends InheritedNotifier<ValueNotifier<bool?>> {
  const _InputKeyboardVisibility({
    required super.notifier,
    required super.child,
  });

  static bool? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_InputKeyboardVisibility>()
      ?.notifier
      ?.value;
}

class _InputKeyboardShift extends StatelessWidget {
  const _InputKeyboardShift({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final visible =
        _InputKeyboardVisibility.maybeOf(context) ??
        (MediaQuery.viewInsetsOf(context).bottom > 0);
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: 0,
        end: visible ? -MediaQuery.sizeOf(context).height * .15 : 0,
      ),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
      curve: const _ControlTiming(),
      builder: (_, offset, child) =>
          Transform.translate(offset: Offset(0, offset), child: child),
      child: child,
    );
  }
}

class _InputSampleColumn extends StatelessWidget {
  const _InputSampleColumn({required this.children, this.spacing = 32});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final column = _SampleColumn(spacing: spacing, children: children);
    final ios = !kIsWeb && Theme.of(context).platform == TargetPlatform.iOS;
    return _InputKeyboardShift(
      child: ios
          ? RawGestureDetector(
              excludeFromSemantics: true,
              gestures: {
                _IosEditorScrollDrag:
                    GestureRecognizerFactoryWithHandlers<_IosEditorScrollDrag>(
                      _IosEditorScrollDrag.new,
                      (_) {},
                    ),
              },
              child: column,
            )
          : column,
    );
  }
}

// Match the variant pager's touch threshold so a scrollable editor can win
// first. A drag beyond the editor's current edge belongs to the pager.
class _IosEditorScrollDrag extends VerticalDragGestureRecognizer {
  _IosEditorScrollDrag() : super(supportedDevices: {PointerDeviceKind.touch}) {
    gestureSettings = const DeviceGestureSettings(
      touchSlop: _previewListTouchSlop,
    );
    dragStartBehavior = DragStartBehavior.down;
    onlyAcceptDragOnThreshold = true;
    velocityTrackerBuilder = (event) =>
        IOSScrollViewFlingVelocityTracker(event.kind);
    onStart = (details) {
      _drag = _position?.drag(details, () => _drag = null);
    };
    onUpdate = (details) => _drag?.update(details);
    onEnd = (details) => _drag?.end(details);
    onCancel = () => _drag?.cancel();
  }

  ScrollPosition? _position;
  Drag? _drag;

  @override
  bool isPointerAllowed(PointerEvent event) {
    if (_position != null ||
        event is! PointerDownEvent ||
        !super.isPointerAllowed(event)) {
      return false;
    }
    final hit = HitTestResult();
    GestureBinding.instance.hitTestInView(hit, event.position, event.viewId);
    for (final entry in hit.path) {
      if (entry.target case final RenderEditable editor) {
        final offset = editor.offset;
        if (editor.maxLines != 1 &&
            offset is ScrollPosition &&
            offset.hasContentDimensions &&
            offset.maxScrollExtent > offset.minScrollExtent &&
            offset.physics.shouldAcceptUserOffset(offset)) {
          _position = offset;
          return true;
        }
        break;
      }
    }
    return false;
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) {
    if (!super.hasSufficientGlobalDistanceToAccept(
      pointerDeviceKind,
      deviceTouchSlop,
    )) {
      return false;
    }
    final position = _position!;
    final canScroll = globalDistanceMoved > 0
        ? position.pixels > position.minScrollExtent
        : position.pixels < position.maxScrollExtent;
    if (!canScroll) resolve(GestureDisposition.rejected);
    return canScroll;
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    super.didStopTrackingLastPointer(pointer);
    _position = null;
  }

  @override
  void dispose() {
    _drag?.cancel();
    super.dispose();
  }
}
