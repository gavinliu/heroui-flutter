part of '../main.dart';

const _toastDriveIcon = IconData(0xf17e, fontFamily: 'PreviewFeather');
const _toastCheckIcon = IconData(0xf12b, fontFamily: 'PreviewFeather');
const _toastFlameIcon = IconData(0xf313, fontFamily: 'PreviewIonicons');
const _toastStarIcon = IconData(0xf595, fontFamily: 'PreviewIonicons');

const _toastDefaults = (
  label: 'Default variants',
  content: _SampleColumn(
    alignment: CrossAxisAlignment.center,
    spacing: 20,
    children: [
      _ToastButton(
        'Default toast',
        'Join a team',
        'Junior Garcia sent you an invitation to join HeroUI team!',
      ),
      _ToastButton(
        'Accent toast',
        'You have 2 credits left',
        'Get a paid plan for more credits',
        variant: HeroToastVariant.accent,
      ),
      _ToastButton(
        'Success toast',
        'Plan upgraded',
        'You can continue using HeroUI Chat and more',
        variant: HeroToastVariant.success,
      ),
      _ToastButton(
        'Warning toast',
        'No credits left',
        'Upgrade to a paid plan to continue using HeroUI Chat',
        variant: HeroToastVariant.warning,
      ),
      _ToastButton(
        'Danger toast',
        'Storage is full',
        'Remove files to release space. I’m adding more text as usual but it’s okay I guess I just want to see how it looks with a lot of information',
        variant: HeroToastVariant.danger,
      ),
      _HideToastsButton(),
    ],
  ),
);
const _toastPlacement = (
  label: 'Placement variants',
  content: _ToastPlacementButtons(),
);
const _toastSizes = (
  label: 'Different content sizes',
  content: _SampleColumn(
    alignment: CrossAxisAlignment.center,
    spacing: 20,
    children: [
      _ToastButton(
        'Small toast',
        'New message',
        'Sarah sent you a message',
        showIcon: false,
      ),
      _ToastButton(
        'Medium toast',
        'Payment successful',
        r'Your subscription has been renewed. You will be charged $9.99/month. Thank you for your continued support.',
        variant: HeroToastVariant.success,
        showIcon: false,
      ),
      _ToastButton(
        'Large toast',
        'Backup completed',
        'All your files have been backed up to the cloud. You can now access them from any device. The backup includes 1,234 files totaling 2.5 GB. Your data is safe and secure. The next backup will run automatically in 24 hours.',
        variant: HeroToastVariant.success,
        showIcon: false,
      ),
      _HideToastsButton(),
    ],
  ),
);
const _toastKeyboard = (
  label: 'Keyboard avoiding',
  content: _ToastKeyboardButtons(),
);
const _toastCustom = (label: 'Custom toasts', content: _ToastCustomButtons());

const _androidToastVariants = <_UsageVariant>[
  _toastDefaults,
  _toastPlacement,
  _toastSizes,
  _toastKeyboard,
  _toastCustom,
];
List<_UsageVariant> _toastVariants(_PreviewFormSheetButton formSheet) => [
  _toastDefaults,
  _toastPlacement,
  _toastSizes,
  _toastKeyboard,
  (
    label: 'From native modal',
    content: formSheet(
      'Open modal',
      'Toast From Native Modal',
      const _ToastModalContent(),
      top: 160,
    ),
  ),
  _toastCustom,
];

class _ToastButton extends StatelessWidget {
  const _ToastButton(
    this.label,
    this.title,
    this.description, {
    this.variant = HeroToastVariant.neutral,
    this.placement,
    this.duration = const Duration(seconds: 4),
    this.id,
    this.onHide,
    this.present,
    this.showIcon = true,
  });

  final String label, title, description;
  final HeroToastVariant variant;
  final HeroToastPlacement? placement;
  final Duration? duration;
  final String? id;
  final VoidCallback? onHide;
  final ValueChanged<VoidCallback>? present;
  final bool showIcon;

  void _show(BuildContext context) {
    final toast = HeroToastHost.of(context);
    final logoColor = HeroTheme.of(context).foreground;
    late final int handle;
    handle = toast.show(
      _previewText(context, title),
      id: id,
      description: _previewText(context, description),
      leading: showIcon
          ? Builder(
              builder: (context) {
                final tokens = HeroTheme.of(context);
                return switch (variant) {
                  HeroToastVariant.neutral => Image.asset(
                    'assets/native/logo-mark.png',
                    width: 15,
                    height: 20.77,
                    color: logoColor,
                  ),
                  HeroToastVariant.accent => _PreviewTintedGlyph(
                    'button-circle-info-fill',
                    size: 18,
                    color: tokens.accentSoftForeground,
                  ),
                  HeroToastVariant.success => _PreviewOutlineIcon(
                    _PreviewOutlineGlyph.shieldCheck,
                    size: 20,
                    color: tokens.successSoftForeground,
                  ),
                  HeroToastVariant.warning => _PreviewOutlineIcon(
                    _PreviewOutlineGlyph.shieldExclamation,
                    size: 20,
                    color: tokens.warningSoftForeground,
                  ),
                  HeroToastVariant.danger => Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      _toastDriveIcon,
                      size: 16,
                      color: tokens.dangerSoftForeground,
                    ),
                  ),
                };
              },
            )
          : null,
      variant: variant,
      placement: placement,
      duration: duration,
      actionLabel: _previewText(context, 'Close'),
      onAction: () => toast.dismiss(handle),
      onHide: onHide,
    );
  }

  @override
  Widget build(BuildContext context) => HeroButton(
    variant: HeroButtonVariant.secondary,
    onPressed: () {
      if (present case final schedule?) {
        schedule(() {
          if (context.mounted) _show(context);
        });
      } else {
        _show(context);
      }
    },
    child: Text(_previewText(context, label)),
  );
}

class _ToastPlacementButtons extends StatefulWidget {
  const _ToastPlacementButtons();

  @override
  State<_ToastPlacementButtons> createState() => _ToastPlacementButtonsState();
}

class _ToastPlacementButtonsState extends State<_ToastPlacementButtons> {
  final _pendingToasts = <Timer>{};
  HeroToastPlacement? _lastPlacement;

  void _present(HeroToastPlacement placement, VoidCallback show) {
    final switchesEdge = _lastPlacement != null && _lastPlacement != placement;
    _lastPlacement = placement;
    if (!switchesEdge) {
      show();
      return;
    }

    HeroToastHost.of(context).dismissAll();
    late final Timer pending;
    pending = Timer(const Duration(milliseconds: 300), () {
      _pendingToasts.remove(pending);
      show();
    });
    _pendingToasts.add(pending);
  }

  @override
  void dispose() {
    for (final pending in _pendingToasts) {
      pending.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SampleColumn(
    alignment: CrossAxisAlignment.center,
    spacing: 20,
    children: [
      _ToastButton(
        'Top toast',
        'Plan upgraded',
        'You can continue using HeroUI Chat and more',
        variant: HeroToastVariant.success,
        placement: HeroToastPlacement.top,
        present: (show) => _present(HeroToastPlacement.top, show),
      ),
      _ToastButton(
        'Bottom toast',
        'No credits left',
        'Upgrade to a paid plan to continue using HeroUI Chat',
        variant: HeroToastVariant.warning,
        placement: HeroToastPlacement.bottom,
        present: (show) => _present(HeroToastPlacement.bottom, show),
      ),
      const _HideToastsButton(),
    ],
  );
}

class _HideToastsButton extends StatelessWidget {
  const _HideToastsButton([this.label = 'Hide all toasts']);

  final String label;

  @override
  Widget build(BuildContext context) => HeroButton(
    variant: HeroButtonVariant.dangerSoft,
    onPressed: () => HeroToastHost.of(context).dismissAll(),
    child: Text(_previewText(context, label)),
  );
}

class _ToastModalContent extends StatelessWidget {
  const _ToastModalContent();

  @override
  Widget build(BuildContext context) => const Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      _ToastButton(
        'Show toast',
        'Join a team',
        'Junior Garcia sent you an invitation to join HeroUI team!',
      ),
      _HideToastsButton('Hide toast'),
    ],
  );
}

class _ToastKeyboardButtons extends StatefulWidget {
  const _ToastKeyboardButtons();

  @override
  State<_ToastKeyboardButtons> createState() => _ToastKeyboardButtonsState();
}

class _ToastKeyboardButtonsState extends State<_ToastKeyboardButtons> {
  final _focus = FocusNode();

  double _editorHeight(BuildContext context) {
    if (kIsWeb) return 0;
    const fontSize = 14.0;
    final media = MediaQuery.of(context);
    final density = media.devicePixelRatio;
    switch (Theme.of(context).platform) {
      case TargetPlatform.android:
        final scaler = AndroidTextScaler(media.textScaler, density);
        return scaler.lineHeightWithFontPadding(fontSize) +
            scaler.defaultEditTextPadding.vertical;
      case TargetPlatform.iOS:
        // The default UIKit editor uses a single system-font line.
        final lineHeight = media.textScaler.scale(fontSize) * 1.19;
        return (lineHeight * density).round() / density;
      default:
        return 0;
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SampleColumn(
    alignment: CrossAxisAlignment.center,
    spacing: 20,
    children: [
      _ToastButton(
        'Show toast',
        'Join a team',
        'Junior Garcia sent you an invitation to join HeroUI team!',
        id: 'keyboard-avoiding-toast',
        placement: HeroToastPlacement.bottom,
        duration: null,
        onHide: () {
          if (mounted) _focus.unfocus();
        },
      ),
      HeroButton(
        variant: HeroButtonVariant.secondary,
        onPressed: () =>
            _focus.hasFocus ? _focus.unfocus() : _focus.requestFocus(),
        child: Text(_previewText(context, 'Toggle keyboard')),
      ),
      const _HideToastsButton('Hide toast'),
      ExcludeSemantics(
        child: IgnorePointer(
          child: Opacity(
            opacity: 0,
            child: SizedBox(
              height: _editorHeight(context),
              width: 1,
              child: HeroInput(
                focusNode: _focus,
                semanticLabel: _previewText(context, 'Message'),
                textInputAction:
                    Theme.of(context).platform == TargetPlatform.iOS
                    ? TextInputAction.newline
                    : null,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _ToastCustomButtons extends StatelessWidget {
  const _ToastCustomButtons();

  void _show(BuildContext context, _ToastSample sample) {
    final controller = HeroToastHost.of(context);
    final title = switch (sample) {
      _ToastSample.achievement => 'New achievement!',
      _ToastSample.loading => 'Loading...',
      _ToastSample.upload => 'Uploading...',
    };
    final finished = switch (sample) {
      _ToastSample.achievement => "You're on a 1-day study streak",
      _ToastSample.loading => 'Loaded successfully',
      _ToastSample.upload => 'Upload complete!',
    };
    final headline = _previewText(context, title);
    final description = _previewText(context, finished);
    final language = _PreviewLanguage.of(context);
    final tasks = context
        .findAncestorStateOfType<_GalleryAppState>()!
        ._toastTasks;
    final refreshRate = View.of(context).display.refreshRate;
    final frameMicroseconds = refreshRate.isFinite && refreshRate > 0
        ? Duration.microsecondsPerSecond / refreshRate
        : null;
    switch (sample) {
      case _ToastSample.achievement:
        break;
      case _ToastSample.loading:
        tasks.startLoading();
      case _ToastSample.upload:
        tasks.startUpload(
          frameMicroseconds,
          android:
              !kIsWeb && Theme.of(context).platform == TargetPlatform.android,
        );
    }
    controller.show(
      headline,
      id: switch (sample) {
        _ToastSample.achievement => 'achievement-toast',
        _ToastSample.loading => 'loading-toast',
        _ToastSample.upload => 'progress-toast',
      },
      duration: null,
      swipeable: sample == _ToastSample.achievement,
      contentBuilder: (_, dismiss) => _PreviewLanguage(
        language: language,
        child: switch (sample) {
          _ToastSample.achievement => _AchievementNotice(
            title: headline,
            description: description,
            onClose: dismiss,
          ),
          _ToastSample.loading => _LoadingNotice(
            loading: tasks.loading,
            title: headline,
            finished: description,
            onClose: dismiss,
          ),
          _ToastSample.upload => _UploadNotice(
            finished: description,
            onClose: dismiss,
            progress: tasks.progress,
            frameMicroseconds: frameMicroseconds,
          ),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showingToast = HeroToastHost.hasVisibleToastOf(context);
    return _SampleColumn(
      alignment: CrossAxisAlignment.center,
      spacing: 20,
      children: [
        for (final (label, sample) in const [
          ('Achievement toast', _ToastSample.achievement),
          ('Load data', _ToastSample.loading),
          ('Start upload', _ToastSample.upload),
        ])
          HeroButton(
            variant: HeroButtonVariant.secondary,
            onPressed: showingToast ? null : () => _show(context, sample),
            child: Text(_previewText(context, label)),
          ),
        const _HideToastsButton(),
      ],
    );
  }
}

enum _ToastSample { achievement, loading, upload }

class _ToastTasks {
  final loading = ValueNotifier(false);
  final progress = ValueNotifier(0);
  final _requests = <Timer>{};

  void startLoading() {
    loading.value = true;
    _schedule(const Duration(seconds: 2), () => loading.value = false);
  }

  void startUpload(double? frameMicroseconds, {required bool android}) {
    progress.value = 0;
    // Native waits 30 ms per step. The Android reference reports one update
    // about every four display frames on a 60 Hz display.
    const stepDelay = Duration(milliseconds: 30);
    var interval = stepDelay;
    if (frameMicroseconds != null) {
      final frames = (stepDelay.inMicroseconds / frameMicroseconds).ceil();
      final dispatchFrames = android ? 2 : 0;
      interval = Duration(
        microseconds: ((frames + dispatchFrames) * frameMicroseconds).round(),
      );
    }

    // Each upload keeps reporting after its toast is hidden. A retry starts a
    // second simulation that writes to the same progress value.
    void scheduleStep(int step) {
      _schedule(interval, () {
        progress.value = step;
        if (step < 100) scheduleStep(step + 1);
      });
    }

    scheduleStep(0);
  }

  void _schedule(Duration delay, VoidCallback callback) {
    late final Timer request;
    request = Timer(delay, () {
      _requests.remove(request);
      callback();
    });
    _requests.add(request);
  }

  void dispose() {
    for (final request in _requests) {
      request.cancel();
    }
    loading.dispose();
    progress.dispose();
  }
}

class _CustomToastSurface extends StatelessWidget {
  const _CustomToastSurface({
    required this.color,
    required this.shape,
    required this.child,
  });

  final Color color;
  final ShapeBorder shape;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: color,
        shape: shape,
        shadows: dark ? null : heroOverlayShadows,
      ),
      child: CustomPaint(
        foregroundPainter: dark ? HeroOverlayInsetShadowPainter(shape) : null,
        child: child,
      ),
    );
  }
}

class _LoadingNotice extends StatefulWidget {
  const _LoadingNotice({
    required this.loading,
    required this.title,
    required this.finished,
    required this.onClose,
  });

  final ValueListenable<bool> loading;
  final String title, finished;
  final VoidCallback onClose;

  @override
  State<_LoadingNotice> createState() => _LoadingNoticeState();
}

class _LoadingNoticeState extends State<_LoadingNotice>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 2,
    stiffness: 900,
    damping: 120,
  );
  late final AnimationController _widthProgress;
  Timer? _dismiss;
  bool get _loaded => !widget.loading.value;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _widthProgress = AnimationController.unbounded(
      vsync: this,
      value: _loaded ? 1 : 0,
    );
    widget.loading.addListener(_onLoadingChanged);
    _scheduleDismiss();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _widthProgress.value = _loaded ? 1 : 0;
  }

  void _scheduleDismiss() {
    if (_loaded) {
      _dismiss ??= Timer(const Duration(milliseconds: 750), widget.onClose);
    }
  }

  void _onLoadingChanged() {
    _scheduleDismiss();
    final target = _loaded ? 1.0 : 0.0;
    if (_reduceMotion) {
      _widthProgress.value = target;
    } else {
      _widthProgress.animateWith(
        HeroNativeSpringSimulation(
          _spring,
          _widthProgress.value,
          target,
          _widthProgress.velocity,
        ).withFrameStepLimit(),
      );
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.loading.removeListener(_onLoadingChanged);
    _dismiss?.cancel();
    _widthProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    const radius = BorderRadius.all(Radius.circular(200));
    final caption = Text(
      _loaded ? widget.finished : widget.title,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1),
      style: _previewPlatformLabelStyle(
        TextStyle(
          color: _loaded ? tokens.success : tokens.muted.withValues(alpha: .75),
          fontSize: 14,
          height: 20 / 14,
          fontWeight: FontWeight.w500,
          letterSpacing: 0,
        ),
      ),
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: Center(
        widthFactor: 1,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final shortWidth = math.min(130.0, constraints.maxWidth);
            final longWidth = math.min(200.0, constraints.maxWidth);
            final width = _loaded ? longWidth : shortWidth;
            return AnimatedBuilder(
              animation: _widthProgress,
              child: SizedBox(
                width: width,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    spacing: 8,
                    children: [
                      DecoratedBox(
                        key: const ValueKey('loading-toast-status'),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (_loaded ? tokens.success : tokens.muted)
                              .withValues(alpha: .1),
                        ),
                        child: SizedBox.square(
                          dimension: 28,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              HeroSpinner(
                                visible: !_loaded,
                                size: HeroSize.small,
                                color: tokens.muted,
                                semanticLabel: null,
                              ),
                              if (_loaded)
                                Icon(
                                  _toastCheckIcon,
                                  color: tokens.success,
                                  size: 18,
                                ),
                            ],
                          ),
                        ),
                      ),
                      Flexible(child: caption),
                    ],
                  ),
                ),
              ),
              builder: (context, child) {
                final visibleWidth = ui.lerpDouble(
                  shortWidth,
                  longWidth,
                  _widthProgress.value,
                )!;
                return _CustomToastSurface(
                  color: tokens.overlay,
                  shape: const RoundedRectangleBorder(borderRadius: radius),
                  child: ClipRRect(
                    key: const ValueKey('loading-toast-capsule'),
                    borderRadius: radius,
                    child: Align(
                      // The finished caption takes its final layout as soon as
                      // it appears. The capsule clips the part outside it.
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: width == 0 ? 1 : visibleWidth / width,
                      child: child,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _UploadNotice extends StatefulWidget {
  const _UploadNotice({
    required this.finished,
    required this.onClose,
    required this.progress,
    required this.frameMicroseconds,
  });

  final String finished;
  final VoidCallback onClose;
  final ValueListenable<int> progress;
  final double? frameMicroseconds;

  @override
  State<_UploadNotice> createState() => _UploadNoticeState();
}

class _UploadNoticeState extends State<_UploadNotice> {
  static const _fillDuration = Duration(milliseconds: 300);
  Timer? _dismiss;
  int get _progress => widget.progress.value;
  // The label commits before the separate native animation update. Keep
  // that sub-frame offset without extending the fill's 300 ms duration.
  late final Curve _fillCurve = switch (widget.frameMicroseconds) {
    final frameTime? => Interval(
      (frameTime / (2 * _fillDuration.inMicroseconds)).clamp(0, .5),
      1,
      curve: _controlTiming,
    ),
    null => _controlTiming,
  };

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(_onProgressChanged);
    _scheduleDismiss();
  }

  void _scheduleDismiss() {
    _dismiss?.cancel();
    _dismiss = _progress == 100
        ? Timer(const Duration(milliseconds: 500), widget.onClose)
        : null;
  }

  void _onProgressChanged() {
    _scheduleDismiss();
    setState(() {});
  }

  @override
  void dispose() {
    widget.progress.removeListener(_onProgressChanged);
    _dismiss?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final done = _progress == 100;
    const round = BorderRadius.all(Radius.circular(2));
    return Semantics(
      container: true,
      liveRegion: done,
      child: _CustomToastSurface(
        color: tokens.overlay,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.surfaceRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(
                done
                    ? widget.finished
                    : _previewText(
                        context,
                        'Uploading... {0}%',
                        values: {'0': '$_progress'},
                      ),
                style: _previewPlatformLabelStyle(
                  TextStyle(
                    color: tokens.foreground,
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
              ),
              SizedBox(
                key: const ValueKey('upload-toast-track'),
                height: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.muted.withValues(alpha: .2),
                    borderRadius: round,
                  ),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: _progress / 100),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : _fillDuration,
                    curve: _fillCurve,
                    builder: (context, fraction, child) => Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: fraction,
                        heightFactor: 1,
                        child: child,
                      ),
                    ),
                    child: DecoratedBox(
                      key: const ValueKey('upload-toast-fill'),
                      decoration: BoxDecoration(
                        color: tokens.accent,
                        borderRadius: round,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AchievementNotice extends StatefulWidget {
  const _AchievementNotice({
    required this.title,
    required this.description,
    required this.onClose,
  });

  final String title, description;
  final VoidCallback onClose;

  @override
  State<_AchievementNotice> createState() => _AchievementNoticeState();
}

class _AchievementNoticeState extends State<_AchievementNotice> {
  late final Timer _dismiss;

  @override
  void initState() {
    super.initState();
    _dismiss = Timer(const Duration(seconds: 5), () => widget.onClose());
  }

  @override
  void dispose() {
    _dismiss.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final platform = Theme.of(context).platform;
    final android = !kIsWeb && platform == TargetPlatform.android;
    const border = BorderSide(color: Color(0xffffd6a7), width: 2);
    final radius = BorderRadius.circular(tokens.surfaceRadius);
    return _CustomToastSurface(
      color: const Color(0xfff5f1e8),
      shape: platform == TargetPlatform.iOS
          ? RoundedSuperellipseBorder(borderRadius: radius, side: border)
          : RoundedRectangleBorder(borderRadius: radius, side: border),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Stack(
          children: [
            if (!MediaQuery.disableAnimationsOf(context))
              const Positioned.fill(child: _AchievementConfetti()),
            Row(
              spacing: 16,
              children: [
                const Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(_toastFlameIcon, size: 48, color: Color(0xffff6900)),
                    Positioned(
                      right: -4,
                      top: -4,
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: Color(0xfffdc700),
                        child: Icon(
                          _toastStarIcon,
                          size: 16,
                          color: Color(0xffd08700),
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          widget.title,
                          style: TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: android
                                ? FontWeight.w400
                                : FontWeight.w500,
                            letterSpacing: 0,
                            color: const Color(0xff2d3748),
                          ),
                        ),
                        Text(
                          widget.description,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            fontWeight: android
                                ? FontWeight.w400
                                : FontWeight.w700,
                            letterSpacing: 0,
                            color: const Color(0xff2d3748),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            PositionedDirectional(
              end: 0,
              top: 0,
              child: HeroButton(
                size: HeroSize.small,
                variant: HeroButtonVariant.ghost,
                isIconOnly: true,
                semanticLabel: _previewText(context, 'Close'),
                onPressed: widget.onClose,
                child: _PreviewTintedGlyph(
                  'chip-x-mark',
                  size: 16,
                  color: tokens.warning,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AchievementConfetti extends StatefulWidget {
  const _AchievementConfetti();

  @override
  State<_AchievementConfetti> createState() => _AchievementConfettiState();
}

class _AchievementConfettiState extends State<_AchievementConfetti>
    with TickerProviderStateMixin {
  static const _particles = [
    (32.0, 8.0, null, 8.0, 800, 10.0, math.pi / 4, Color(0x99f54900)),
    (48.0, 16.0, null, 6.0, 1000, 8.0, -math.pi / 6, Color(0x80ca3500)),
    (24.0, null, 12.0, 8.0, 1200, 12.0, math.pi / 3, Color(0x66ff6900)),
    (40.0, null, 8.0, 4.0, 900, 6.0, -math.pi / 4, Color(0x80f54900)),
  ];
  late final _progress = [
    for (final (_, _, _, _, milliseconds, _, _, _) in _particles)
      AnimationController.unbounded(vsync: this)..animateWith(
        HeroNativeRepeatSimulation(
          duration: Duration(milliseconds: milliseconds),
          curve: heroNativeEaseInOutQuad,
          reverse: true,
        ),
      ),
  ];

  @override
  void dispose() {
    for (final controller in _progress) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        for (final (index, (end, top, bottom, size, _, rise, rotation, color))
            in _particles.indexed)
          PositionedDirectional(
            end: end,
            top: top,
            bottom: bottom,
            child: AnimatedBuilder(
              animation: _progress[index],
              child: SizedBox.square(
                dimension: size,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              builder: (_, child) {
                final progress = _progress[index].value;
                return Transform.translate(
                  offset: Offset(0, -rise * progress),
                  child: Transform.rotate(
                    angle: rotation * progress,
                    child: Opacity(opacity: progress, child: child),
                  ),
                );
              },
            ),
          ),
      ],
    ),
  );
}
