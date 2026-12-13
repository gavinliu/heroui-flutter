part of '../main.dart';

const _dialogBasic = (
  label: 'Basic dialog',
  content: _PreviewDialogButton('Basic dialog', _DialogExample.basic),
);
const _dialogForm = (
  label: 'Dialog with text input',
  content: _PreviewDialogButton(
    'Dialog with text input',
    _DialogExample.profile,
  ),
);
const _dialogLong = (
  label: 'Dialog with long content',
  content: _PreviewDialogButton(
    'Dialog with long content',
    _DialogExample.long,
  ),
);
const _androidDialogVariants = <_UsageVariant>[
  _dialogBasic,
  _dialogForm,
  _dialogLong,
];
List<_UsageVariant> _dialogVariants(_PreviewFormSheetButton formSheet) => [
  _dialogBasic,
  (
    label: 'Dialog with blur backdrop',
    content: _PreviewDialogButton(
      'Dialog with blur backdrop',
      _DialogExample.blur,
    ),
  ),
  _dialogForm,
  _dialogLong,
  (
    label: 'Dialog from native modal',
    content: formSheet(
      'Dialog from native modal',
      'Dialog Native Modal',
      const _PreviewDialogButton('Basic dialog', _DialogExample.confirmation),
    ),
  ),
];

enum _DialogExample { basic, blur, profile, long, confirmation, deleteAccount }

class _PreviewDialogButton extends StatefulWidget {
  const _PreviewDialogButton(
    this.label,
    this.example, {
    this.variant = HeroButtonVariant.secondary,
  });

  final String label;
  final _DialogExample example;
  final HeroButtonVariant variant;

  @override
  State<_PreviewDialogButton> createState() => _PreviewDialogButtonState();
}

class _PreviewDialogButtonState extends State<_PreviewDialogButton> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final example = widget.example;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final nativeBlur = ios && !kIsWeb;
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final media = MediaQueryData.fromView(View.of(context));
    return HeroDialog(
      isOpen: _open,
      onOpenChange: (open) => setState(() => _open = open),
      triggerBuilder: (context, open) => HeroButton(
        variant: widget.variant,
        onPressed: open,
        child: _previewDialogActionText(
          context,
          widget.label,
          maxScale: example == _DialogExample.profile ? 1.6 : null,
        ),
      ),
      useSafeArea: example == _DialogExample.profile,
      scaleFromSurface: true,
      motion: example == _DialogExample.profile
          ? const HeroDialogMotion(
              enter: HeroDialogTransition(
                duration: Duration(milliseconds: 200),
                builder: _profileDialogTransition,
              ),
              exit: HeroDialogTransition(
                duration: Duration(milliseconds: 150),
                builder: _profileDialogTransition,
              ),
            )
          : const HeroDialogMotion(),
      blurBackdrop: switch (example) {
        _DialogExample.blur ||
        _DialogExample.profile ||
        _DialogExample.deleteAccount => nativeBlur,
        _ => null,
      },
      backdropBuilder: switch (example) {
        _DialogExample.blur ||
        _DialogExample.profile ||
        _DialogExample.deleteAccount =>
          nativeBlur
              ? null
              : (_, animation) => _PreviewDialogBlur(
                  animation: animation,
                  ios: ios,
                  dark: dark,
                ),
        _DialogExample.long => (_, animation) => FadeTransition(
          opacity: animation is AlwaysStoppedAnimation<double>
              ? animation
              : animation.drive(CurveTween(curve: heroNativeEaseInOutQuad)),
          child: ColoredBox(
            color: dark ? const Color(0xff0c0a09) : const Color(0xfff5f5f4),
          ),
        ),
        _ => null,
      },
      builder: (context, close) => switch (example) {
        _DialogExample.profile => HeroDialogSurface(
          alignment: Alignment.topCenter,
          insetPadding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
          backgroundColor: HeroTheme.of(context).surface,
          child: SizedBox(
            height: (media.size.height - media.padding.top - 12) / 2,
            child: _PreviewProfileFields(onClose: close),
          ),
        ),
        _DialogExample.long => HeroDialogSurface(
          borderRadius: BorderRadius.circular(16),
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 16),
                    child: _PreviewDialogClose(onPressed: close, ghost: true),
                  ),
                ),
                const _PreviewDialogTitle('Upload Audio'),
                const SizedBox(height: 20),
                const _PreviewLongDialogText(),
                const SizedBox(height: 16),
                HeroButton(
                  variant: HeroButtonVariant.secondary,
                  onPressed: close,
                  child: _previewDialogActionText(context, 'Agree to Terms'),
                ),
              ],
            ),
          ),
        ),
        _ => _PreviewDialogMessage(example: example, onClose: close),
      },
    );
  }
}

Widget _profileDialogTransition(
  BuildContext context,
  Animation<double> visibility,
  Widget child,
) {
  final opacity = visibility.drive(CurveTween(curve: Curves.easeOut));
  return FadeTransition(
    opacity: opacity,
    child: AnimatedBuilder(
      animation: opacity,
      child: child,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 25 * (1 - opacity.value)),
        child: child,
      ),
    ),
  );
}

Widget _previewDialogActionText(
  BuildContext context,
  String label, {
  double? maxScale,
}) {
  final text = _PreviewText(
    label,
    style: TextStyle(
      fontWeight: Theme.of(context).platform == TargetPlatform.android
          ? FontWeight.w400
          : FontWeight.w500,
    ),
  );
  return maxScale == null
      ? text
      : MediaQuery.withClampedTextScaling(
          maxScaleFactor: maxScale,
          child: text,
        );
}

class _PreviewDialogBlur extends StatelessWidget {
  const _PreviewDialogBlur({
    required this.animation,
    required this.ios,
    required this.dark,
  });

  final Animation<double> animation;
  final bool ios, dark;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final progress = animation.value;
      if (!ios) {
        // Expo's Android blur fallback tints the view. The portal fades that
        // tint on entry and exit, while a drag changes its intensity directly.
        final dragging = animation is AlwaysStoppedAnimation<double>;
        final intensity = dragging ? progress : 1.0;
        final opacity = dragging
            ? 1.0
            : heroNativeEaseInOutQuad.transform(progress);
        final (color, maximumAlpha) = dark
            ? (const Color(0xff191919), .75 * .69)
            : (const Color(0xff252525), .50 * .55);
        final alpha = (255 * maximumAlpha * intensity).floor() / 255;
        return ColoredBox(color: color.withValues(alpha: alpha * opacity));
      }
      final tint = ColoredBox(
        color: Colors.black.withValues(alpha: progress * (dark ? .46 : .15)),
      );
      if (progress == 0) return tint;
      final sigma = progress * (dark ? 19 : 12);
      return BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: tint,
      );
    },
  );
}

class _PreviewDialogTitle extends StatelessWidget {
  const _PreviewDialogTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    namesRoute: true,
    child: _PreviewText(
      title,
      style: TextStyle(
        color: HeroTheme.of(context).foreground,
        fontSize: 18,
        height: 28 / 18,
        fontWeight: Theme.of(context).platform == TargetPlatform.iOS
            ? FontWeight.w500
            : FontWeight.w400,
        letterSpacing: 0,
      ),
    ),
  );
}

class _PreviewDialogClose extends StatelessWidget {
  const _PreviewDialogClose({required this.onPressed, this.ghost = false});

  final VoidCallback onPressed;
  final bool ghost;

  @override
  Widget build(BuildContext context) => HeroCloseButton(
    ghost: ghost,
    semanticLabel: _previewText(context, 'Close'),
    onPressed: onPressed,
  );
}

class _PreviewDialogMessage extends StatelessWidget {
  const _PreviewDialogMessage({required this.example, required this.onClose});

  final _DialogExample example;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final (title, description) = switch (example) {
      _DialogExample.basic => (
        'Low Disk Space',
        'You are running low on disk space. Delete unnecessary files to free up space.',
      ),
      _DialogExample.blur => (
        'Delete product',
        'Are you sure you want to delete this product? This action cannot be undone.',
      ),
      _DialogExample.deleteAccount => (
        'Delete Account',
        'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently removed.',
      ),
      _ => (
        'Confirm Action',
        'Are you sure you want to proceed with this action? This cannot be undone.',
      ),
    };
    final basic = example == _DialogExample.basic;
    final deleteAccount = example == _DialogExample.deleteAccount;
    final blur = example == _DialogExample.blur || deleteAccount;
    final confirmation = example == _DialogExample.confirmation;
    final buttonsFill = ShapeDecoration(
      color: tokens.foreground.withValues(alpha: .05),
      shape: StadiumBorder(),
    );
    final cancel = HeroButton(
      variant: confirmation
          ? HeroButtonVariant.outline
          : HeroButtonVariant.ghost,
      size: confirmation ? HeroSize.small : HeroSize.medium,
      backgroundDecoration: blur ? buttonsFill : null,
      pressColor: deleteAccount ? tokens.neutralHover : null,
      onPressed: onClose,
      child: _previewDialogActionText(context, 'Cancel'),
    );
    final descriptionText = _PreviewText(
      description,
      style: TextStyle(
        color: tokens.muted,
        fontSize: 16,
        height: 1.5,
        letterSpacing: 0,
      ),
    );
    return HeroDialogSurface(
      maxWidth: blur ? 384 : double.infinity,
      child: Stack(
        children: [
          SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (basic || blur) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      width: blur ? 40 : 36,
                      height: blur ? 40 : 36,
                      decoration: BoxDecoration(
                        color: tokens.foreground.withValues(alpha: .05),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: _PreviewOutlineIcon(
                        blur
                            ? _PreviewOutlineGlyph.trash
                            : _PreviewOutlineGlyph.floppyDisc,
                        color: blur ? tokens.danger : tokens.warning,
                        size: deleteAccount ? 18 : 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _PreviewDialogTitle(title),
                SizedBox(height: blur ? 4 : 6),
                if (deleteAccount)
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.6,
                    child: descriptionText,
                  )
                else
                  descriptionText,
                SizedBox(height: confirmation ? 20 : 32),
                if (blur) ...[
                  HeroButton(
                    variant: HeroButtonVariant.danger,
                    onPressed: deleteAccount ? onClose : _simulateDialogPress,
                    child: _previewDialogActionText(
                      context,
                      deleteAccount ? 'Delete Account' : 'Delete',
                    ),
                  ),
                  const SizedBox(height: 12),
                  cancel,
                ] else
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    spacing: 12,
                    overflowSpacing: 12,
                    children: [
                      if (confirmation) cancel,
                      HeroButton(
                        variant: confirmation
                            ? HeroButtonVariant.primary
                            : HeroButtonVariant.ghost,
                        size: confirmation ? HeroSize.small : HeroSize.medium,
                        backgroundDecoration: basic ? buttonsFill : null,
                        onPressed: onClose,
                        child: _previewDialogActionText(context, 'Confirm'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (basic)
            PositionedDirectional(
              top: 12,
              end: 10,
              child: _PreviewDialogClose(onPressed: onClose, ghost: true),
            ),
        ],
      ),
    );
  }
}

void _simulateDialogPress() => unawaited(HapticFeedback.lightImpact());

class _PreviewProfileFields extends StatefulWidget {
  const _PreviewProfileFields({required this.onClose});

  final VoidCallback onClose;

  @override
  State<_PreviewProfileFields> createState() => _PreviewProfileFieldsState();
}

class _PreviewProfileFieldsState extends State<_PreviewProfileFields> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  String? _nameError, _emailError;

  void _submit() {
    final name = _name.text.trim();
    final email = _email.text;
    setState(() {
      _nameError = name.isEmpty
          ? 'Name is required'
          : name.length < 2
          ? 'Name must be at least 2 characters'
          : null;
      _emailError = email.trim().isEmpty
          ? 'Email is required'
          : !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
          ? 'Please enter a valid email address'
          : null;
    });
    if (_nameError == null && _emailError == null) {
      _simulateDialogPress();
      _name.clear();
      _email.clear();
    }
  }

  void _cancel() {
    _name.clear();
    _email.clear();
    setState(() => _nameError = _emailError = null);
    widget.onClose();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field(
          'Full Name',
          _nameError,
          HeroInput(
            semanticLabel: _previewText(context, 'Full Name'),
            controller: _name,
            autofocus: true,
            requiredField: true,
            placeholder: _previewText(context, 'Enter your name'),
            selectionColor: HeroTheme.of(context).muted,
            textCapitalization: TextCapitalization.words,
            variant: HeroFieldVariant.secondary,
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
          ),
        ),
        const SizedBox(height: 20),
        _field(
          'Email Address',
          _emailError,
          HeroInput(
            semanticLabel: _previewText(context, 'Email Address'),
            controller: _email,
            requiredField: true,
            placeholder: 'email@example.com',
            selectionColor: HeroTheme.of(context).muted,
            variant: HeroFieldVariant.secondary,
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
          ),
        ),
      ],
    );
    final actions = OverflowBar(
      alignment: MainAxisAlignment.end,
      spacing: 12,
      children: [
        HeroButton(
          variant: HeroButtonVariant.ghost,
          size: HeroSize.small,
          onPressed: _cancel,
          child: _previewDialogActionText(context, 'Cancel', maxScale: 1.4),
        ),
        HeroButton(
          size: HeroSize.small,
          onPressed: _submit,
          child: _previewDialogActionText(
            context,
            'Update Profile',
            maxScale: 1.4,
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        const padding = EdgeInsets.all(20);
        // A short panel scrolls its header and footer with the fields so the
        // fixed controls cannot take up all the room above the keyboard.
        final compact = constraints.maxHeight < 244;
        const locked = NeverScrollableScrollPhysics();
        return SingleChildScrollView(
          primary: false,
          padding: padding,
          physics: compact ? const ClampingScrollPhysics() : locked,
          child: SizedBox(
            height: compact ? null : constraints.maxHeight - padding.vertical,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: _PreviewDialogClose(onPressed: widget.onClose),
                ),
                const _PreviewDialogTitle('Update Profile'),
                const SizedBox(height: 24),
                Expanded(
                  flex: compact ? 0 : 1,
                  child: SingleChildScrollView(
                    primary: false,
                    physics: compact ? locked : null,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: fields,
                  ),
                ),
                const SizedBox(height: 12),
                actions,
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _field(String label, String? error, Widget input) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(child: _PreviewLabel(label: label, requiredField: true)),
      const SizedBox(height: 6),
      input,
      HeroFieldError(
        error == null ? '' : _previewText(context, error),
        visible: error != null,
      ),
    ],
  );
}

class _PreviewLongDialogText extends StatefulWidget {
  const _PreviewLongDialogText();

  @override
  State<_PreviewLongDialogText> createState() => _PreviewLongDialogTextState();
}

class _PreviewLongDialogTextState extends State<_PreviewLongDialogText> {
  final _scroll = _PreviewListScrollController();
  ({int width, int fontSize, String language})? _layout;
  Future<List<String>?>? _wrapped;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static const _paragraphs = [
    'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.',
    'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.',
    'Sed ut perspiciatis unde omnis iste natus error sit voluptatem accusantium doloremque laudantium, totam rem aperiam, eaque ipsa quae ab illo inventore veritatis et quasi architecto beatae vitae dicta sunt explicabo.',
    'Nemo enim ipsam voluptatem quia voluptas sit aspernatur aut odit aut fugit, sed quia consequuntur magni dolores eos qui ratione voluptatem sequi nesciunt.',
  ];
  static const _fontSize = 14.0;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final media = MediaQuery.of(context);
    final style = TextStyle(
      color: tokens.foreground.withValues(alpha: .8),
      fontSize: _fontSize,
      height: android ? 16.3 / _fontSize : 1.18,
      letterSpacing: 0,
    );
    Widget text([List<String>? wrapped]) => _PreviewText(
      [..._paragraphs, ..._paragraphs].join('\n\n'),
      wrappedText: wrapped == null
          ? null
          : [...wrapped, ...wrapped].join('\n\n'),
      layoutInDevicePixels: android,
      textAlign: TextAlign.center,
      style: style,
    );
    final content = SingleChildScrollView(
      controller: _scroll,
      dragStartBehavior: ios || android
          ? DragStartBehavior.down
          : DragStartBehavior.start,
      physics: switch ((ios, android)) {
        (true, _) => const _PreviewListScrollPhysics(),
        (_, true) => _PreviewAndroidListScrollPhysics(
          touchSlop: media.gestureSettings.touchSlop ?? 8,
        ),
        _ => null,
      },
      padding: EdgeInsets.fromLTRB(24, android ? 2 : 0, 24, 0),
      child: android
          ? LayoutBuilder(
              builder: (context, constraints) {
                final density = media.devicePixelRatio;
                if (!constraints.hasBoundedWidth || constraints.maxWidth <= 0) {
                  return text();
                }
                final layout = (
                  width: (constraints.maxWidth * density).ceil(),
                  fontSize: (media.textScaler.scale(_fontSize) * density)
                      .ceil(),
                  language: _PreviewLanguage.of(context),
                );
                if (layout != _layout) {
                  _layout = layout;
                  _wrapped = _wrapAndroidPreviewParagraphs(
                    width: layout.width,
                    fontSize: layout.fontSize,
                    language: layout.language,
                    paragraphs: _paragraphs,
                  );
                }
                return FutureBuilder<List<String>?>(
                  future: _wrapped,
                  builder: (_, result) => text(result.data),
                );
              },
            )
          : text(),
    );
    final behavior = ios || android
        ? const _PreviewListScrollBehavior()
        : ScrollConfiguration.of(context);
    final scroll = ScrollConfiguration(
      behavior: behavior.copyWith(scrollbars: false),
      child: android
          ? AndroidScrollIndicator(
              controller: _scroll,
              thumbColor: HeroTheme.brightnessOf(context) == Brightness.dark
                  ? const Color(0x5dffffff)
                  : const Color(0x4f000000),
              child: content,
            )
          : Scrollbar(controller: _scroll, child: content),
    );
    return SizedBox(
      width: double.infinity,
      height: media.size.height * .35,
      child: HeroScrollShadow(
        color: tokens.overlay,
        child: ios
            ? MediaQuery(
                data: media.copyWith(
                  gestureSettings: const DeviceGestureSettings(
                    touchSlop: _previewListTouchSlop,
                  ),
                ),
                child: scroll,
              )
            : scroll,
      ),
    );
  }
}
