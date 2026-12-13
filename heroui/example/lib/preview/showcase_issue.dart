part of '../main.dart';

const _issueHeading =
    'Modern Dialog Component with Adaptive Layouts and Accessibility';
const _issueDescription =
    'Build a best-in-class dialog component that sets new standards for performance and user experience. The implementation should feature smooth animations, keyboard-aware positioning, and adaptive layouts that work seamlessly across all device sizes. Focus on creating an intuitive API that makes complex interactions feel effortless.';
const _issueCheck = IconData(0xf12b, fontFamily: 'PreviewFeather');
const _issueSearch = IconData(0xf002, fontFamily: 'PreviewClassicGlyphs');

typedef _IssueOption = ({String label, Widget indicator});

enum _IssueField {
  status('Status', 4, [
    (
      label: 'Backlog',
      indicator: _IssueIcon(
        IconData(0xf1853, fontFamily: 'PreviewMaterialCommunity'),
        muted: true,
      ),
    ),
    (
      label: 'Todo',
      indicator: _IssueIcon(
        IconData(0xf0766, fontFamily: 'PreviewMaterialCommunity'),
      ),
    ),
    (
      label: 'In Progress',
      indicator: _IssueIcon(
        IconData(0xf0aa1, fontFamily: 'PreviewMaterialCommunity'),
        tone: HeroChipColor.warning,
      ),
    ),
    (
      label: 'In Review',
      indicator: _IssueIcon(
        IconData(0xf0aa3, fontFamily: 'PreviewMaterialCommunity'),
        tone: HeroChipColor.success,
      ),
    ),
    (
      label: 'Done',
      indicator: _IssueIcon(
        IconData(0xf0133, fontFamily: 'PreviewMaterialCommunity'),
        size: 14,
        color: Color(0xff4f46e5),
      ),
    ),
    (
      label: 'Cancelled',
      indicator: _IssueIcon(
        IconData(0xf0159, fontFamily: 'PreviewMaterialCommunity'),
        muted: true,
      ),
    ),
    (
      label: 'Duplicate',
      indicator: _IssueIcon(
        IconData(0xf0159, fontFamily: 'PreviewMaterialCommunity'),
        muted: true,
      ),
    ),
  ]),
  priority('Priority', 2, [
    (label: 'No Priority', indicator: _IssuePriority(0)),
    (
      label: 'Urgent',
      indicator: Icon(
        IconData(0xf06a, fontFamily: 'PreviewSolidGlyphs'),
        size: 13,
      ),
    ),
    (label: 'High', indicator: _IssuePriority(3)),
    (label: 'Medium', indicator: _IssuePriority(2)),
    (label: 'Low', indicator: _IssuePriority(1)),
  ]),
  assignee('Assignee', 2, [
    (
      label: 'No Assignee',
      indicator: _IssueIcon(
        IconData(0xf0009, fontFamily: 'PreviewMaterialCommunity'),
        size: 18,
        muted: true,
      ),
    ),
    (label: 'Junior', indicator: _IssueAvatar(junior: true)),
    (label: 'volo', indicator: _IssueAvatar(junior: false)),
  ], 'Assign to...'),
  labels('Labels', 0, [
    (label: 'Feature', indicator: _IssueLabelDot(Color(0xffc27aff))),
    (label: 'Bug', indicator: _IssueLabelDot(Color(0xffff6467))),
    (label: 'Chore', indicator: _IssueLabelDot(Color(0xffffd6a7))),
    (label: 'Improvement', indicator: _IssueLabelDot(Color(0xff51a2ff))),
    (label: 'Refactor', indicator: _IssueLabelDot(Color(0xff00d3f3))),
  ], 'Add labels...'),
  project('Project', 1, [
    (
      label: 'No Project',
      indicator: _IssueIcon(
        IconData(0xf01a7, fontFamily: 'PreviewMaterialCommunity'),
        size: 14,
        muted: true,
      ),
    ),
    (
      label: 'HeroUI Native',
      indicator: _IssueIcon(
        IconData(0xf0059, fontFamily: 'PreviewMaterialCommunity'),
        size: 14,
        tone: HeroChipColor.danger,
      ),
    ),
    (
      label: 'HeroUI Web',
      indicator: _IssueIcon(
        IconData(0xf059f, fontFamily: 'PreviewMaterialCommunity'),
        size: 14,
        tone: HeroChipColor.warning,
      ),
    ),
    (
      label: 'HeroUI Chat',
      indicator: _IssueIcon(
        IconData(0xf001a, fontFamily: 'PreviewMaterialCommunity'),
        size: 14,
        tone: HeroChipColor.success,
      ),
    ),
  ], 'Move to project...');

  const _IssueField(this.title, this.initial, this.options, [this.placeholder]);

  final String title;
  final int initial;
  final List<_IssueOption> options;
  final String? placeholder;
}

TextStyle _issueText(
  Color color, {
  double size = 16,
  double line = 24,
  FontWeight weight = FontWeight.w400,
}) => _previewPlatformLabelStyle(
  TextStyle(
    color: color,
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    letterSpacing: 0,
  ),
)!;

class _IssueShowcase extends StatefulWidget {
  const _IssueShowcase();

  @override
  State<_IssueShowcase> createState() => _IssueShowcaseState();
}

class _IssueShowcaseState extends State<_IssueShowcase>
    with SingleTickerProviderStateMixin {
  final _selections = {
    for (final field in _IssueField.values) field: <int>{field.initial},
  };
  final _queries = <_IssueField, String>{};
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final Timer _delay;

  @override
  void initState() {
    super.initState();
    _delay = Timer(const Duration(milliseconds: 100), _entrance.forward);
  }

  @override
  void dispose() {
    _delay.cancel();
    _entrance.dispose();
    super.dispose();
  }

  void _edit(_IssueField field) {
    _lightImpact();
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    Navigator.of(context).push(
      HeroDialog.contentRoute<void>(
        context,
        useSafeArea: false,
        scaleFromSurface: true,
        backdropBuilder: (_, animation) =>
            _IssueBackdrop(animation: animation, ios: ios, dark: dark),
        builder: (_) => _ShowcaseContentScope(
          child: _IssueDialog(
            field: field,
            selection: _selections[field]!,
            initialQuery: _queries[field] ?? '',
            onQuery: (query) => _queries[field] = query,
            onSelection: (values) {
              if (mounted) setState(() => _selections[field] = values);
            },
          ),
        ),
      ),
    );
  }

  Widget _chip(_IssueField field) {
    final tokens = HeroTheme.of(context);
    final dark = HeroTheme.brightnessOf(context) == Brightness.dark;
    final selections = _selections[field]!;
    final items = [
      for (final (index, item) in field.options.indexed)
        if (selections.contains(index)) item,
    ];
    final name = switch (items) {
      [] => 'No labels',
      [final item] => item.label,
      _ => '${items.length} labels',
    };
    return HeroPressableFeedback(
      onPressed: () => _edit(field),
      semanticLabel: '${field.title}, $name',
      feedback: HeroFeedback.none,
      animate: false,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 28)),
        maximumSize: const WidgetStatePropertyAll(Size(double.infinity, 28)),
        padding: WidgetStatePropertyAll(
          EdgeInsets.only(
            left: field == _IssueField.assignee ? 4 : 8,
            right: 8,
          ),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        backgroundColor: WidgetStatePropertyAll(
          dark ? const Color(0x80171717) : const Color(0x80d4d4d4),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (field == _IssueField.labels && items.isNotEmpty)
            SizedBox(
              width: 12 + 6 * (math.min(items.length, 3) - 1),
              height: 12,
              child: Stack(
                children: [
                  for (final (i, item) in items.take(3).indexed)
                    Positioned(
                      left: 6.0 * i,
                      child: Container(
                        padding: const EdgeInsets.all(1),
                        decoration: BoxDecoration(
                          color: tokens.surfaceTertiary,
                          shape: BoxShape.circle,
                        ),
                        child: item.indicator,
                      ),
                    ),
                ],
              ),
            )
          else if (items.isNotEmpty)
            items.single.indicator,
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: _issueText(
                tokens.foreground,
                size: 14,
                line: 20,
                weight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final insets = MediaQuery.viewPaddingOf(context);
    final content = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: ListView(
        padding: EdgeInsets.only(
          top: insets.top + 12,
          bottom: insets.bottom + 44,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  spacing: 20,
                  children: [
                    Semantics(
                      container: true,
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).pop(),
                        child: Row(
                          spacing: 4,
                          children: [
                            const _IssueIcon(
                              IconData(
                                0xf004d,
                                fontFamily: 'PreviewMaterialCommunity',
                              ),
                              size: 16,
                            ),
                            Text(
                              'Back',
                              style: _issueText(
                                tokens.foreground,
                                size: 18,
                                line: 28,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Semantics(
                      container: true,
                      child: Text(
                        'DEV-37',
                        style: _issueText(
                          tokens.muted,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  container: true,
                  child: _IssueParagraph(
                    _issueHeading,
                    style: _issueText(
                      tokens.foreground,
                      size: 24,
                      line: 32,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _issueCard(
              context,
              radius: 24,
              child: Wrap(
                spacing: 8,
                runSpacing: 12,
                children: [
                  for (final field in _IssueField.values) _chip(field),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _IssueParagraph(
                  _issueDescription,
                  style: _issueText(tokens.foreground),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: _lightImpact,
                  child: _issueCard(
                    context,
                    radius: 16,
                    child: Row(
                      spacing: 12,
                      children: [
                        Icon(
                          const IconData(
                            0xf09b,
                            fontFamily: 'PreviewClassicGlyphs',
                          ),
                          color: tokens.foreground,
                          size: 20,
                        ),
                        Expanded(
                          child: Text(
                            'feat/dialog-component',
                            style: _issueText(
                              tokens.foreground,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Row(
                          spacing: 8,
                          children: [
                            Text('#26', style: _issueText(tokens.muted)),
                            const _IssueIcon(
                              IconData(
                                0xf062c,
                                fontFamily: 'PreviewMaterialCommunity',
                              ),
                              size: 20,
                              color: Color(0xffc27aff),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const HeroSeparator(),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: _IssueActivity(),
          ),
        ],
      ),
    );
    return MediaQuery.disableAnimationsOf(context)
        ? content
        : FadeTransition(
            opacity: _entrance.drive(
              CurveTween(curve: heroNativeEaseInOutQuad),
            ),
            child: content,
          );
  }
}

Widget _issueCard(
  BuildContext context, {
  required double radius,
  required Widget child,
}) {
  final tokens = HeroTheme.of(context);
  final corners = BorderRadius.circular(radius);
  final shape = Theme.of(context).platform == TargetPlatform.iOS
      ? RoundedSuperellipseBorder(borderRadius: corners)
      : RoundedRectangleBorder(borderRadius: corners);
  return DecoratedBox(
    decoration: ShapeDecoration(
      color: tokens.surfaceTertiary,
      shape: shape,
      shadows: HeroTheme.brightnessOf(context) == Brightness.light
          ? const [
              BoxShadow(
                color: Color(0x10000000),
                offset: Offset(0, 1),
                blurRadius: 2,
              ),
            ]
          : null,
    ),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

class _IssueParagraph extends StatelessWidget {
  const _IssueParagraph(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform != TargetPlatform.android) {
      return Text(text, style: style);
    }
    return LayoutBuilder(
      builder: (context, constraints) => Semantics(
        label: text,
        excludeSemantics: true,
        child: Text(
          _wrap(constraints.maxWidth, MediaQuery.textScalerOf(context)),
          style: style,
        ),
      ),
    );
  }

  // React Native uses Android's high-quality paragraph line breaking.
  String _wrap(double width, TextScaler textScaler) {
    final words = text.split(' ');
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout();
    final starts = <double>[];
    final ends = <double>[];
    var offset = 0;
    double x(int index) =>
        painter.getOffsetForCaret(TextPosition(offset: index), Rect.zero).dx;
    for (final word in words) {
      starts.add(x(offset));
      offset += word.length;
      ends.add(x(offset));
      offset++;
    }
    painter.dispose();

    final cost = List.filled(words.length + 1, double.infinity);
    final next = List.filled(words.length, 0);
    cost[words.length] = 0;
    for (var start = words.length - 1; start >= 0; start--) {
      for (var end = start; end < words.length; end++) {
        final slack = width - (ends[end] - starts[start]);
        if (slack < 0) break;
        final lineCost = end == words.length - 1 ? 0 : slack * slack;
        final score = lineCost + cost[end + 1];
        if (score <= cost[start]) {
          cost[start] = score;
          next[start] = end + 1;
        }
      }
    }
    if (!cost.first.isFinite) return text;
    final lines = <String>[];
    for (var start = 0; start < words.length; start = next[start]) {
      lines.add(words.sublist(start, next[start]).join(' '));
    }
    return lines.join('\n');
  }
}

class _IssueActivity extends StatelessWidget {
  const _IssueActivity();

  static const _events = [
    ('Junior', ' created the issue', null, null, '18 September 2025 at 13:32'),
    ('volo', ' changed status from ', 'Todo', 'In Progress', null),
    ('volo', ' changed status from ', 'In Progress', 'In Review', null),
    (
      'Junior',
      ' changed status from ',
      'In Review',
      'Done',
      '20 September 2025 at 11:54',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final emphasized = _previewPlatformLabelStyle(
      TextStyle(color: tokens.foreground, fontWeight: FontWeight.w600),
    );
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Activity',
              style: _issueText(
                tokens.muted,
                size: 18,
                line: 28,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(
              width: 36,
              height: 24,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    child: _IssueAvatar(junior: false, size: 24),
                  ),
                  Positioned(
                    right: 0,
                    child: _IssueAvatar(junior: true, size: 24),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final (index, event) in _events.indexed)
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: index == _events.length - 1 ? 0 : 58,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: tokens.foreground.withValues(alpha: .6),
                          ),
                        ),
                      ),
                      if (index < _events.length - 1)
                        SizedBox(
                          height: 42,
                          width: 1,
                          child: ColoredBox(
                            color: tokens.foreground.withValues(alpha: .15),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: event.$1, style: emphasized),
                            TextSpan(text: event.$2),
                            if (event.$3 != null) ...[
                              TextSpan(text: event.$3, style: emphasized),
                              const TextSpan(text: ' to '),
                              TextSpan(text: event.$4, style: emphasized),
                            ],
                          ],
                        ),
                        style: _issueText(
                          tokens.foreground.withValues(alpha: .6),
                        ),
                      ),
                      if (event.$5 case final date?) ...[
                        const SizedBox(height: 4),
                        Text(
                          date,
                          style: _issueText(
                            tokens.foreground.withValues(alpha: .35),
                            size: 14,
                            line: 20,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _IssueIcon extends StatelessWidget {
  const _IssueIcon(
    this.glyph, {
    this.size = 13,
    this.color,
    this.tone,
    this.muted = false,
  });

  final IconData glyph;
  final double size;
  final Color? color;
  final HeroChipColor? tone;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final ink =
        color ??
        switch (tone) {
          HeroChipColor.success => tokens.success,
          HeroChipColor.warning => tokens.warning,
          HeroChipColor.danger => tokens.danger,
          _ => muted ? tokens.muted : tokens.foreground,
        };
    return Icon(glyph, size: size, color: ink);
  }
}

class _IssueAvatar extends StatelessWidget {
  const _IssueAvatar({required this.junior, this.size = 18});

  final bool junior;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context).copyWith(
      neutral: junior ? const Color(0xff00a6f4) : const Color(0xffad46ff),
    );
    return HeroTheme(
      light: tokens,
      dark: tokens,
      child: HeroAvatar(
        semanticLabel: junior ? 'junior portrait' : 'volo portrait',
        initials: junior ? 'JG' : 'VS',
        dimension: size,
        fallbackPadding: EdgeInsets.zero,
        fallbackStyle: TextStyle(
          color: Colors.white,
          fontSize: size == 24 ? 10 : 8,
          fontWeight: FontWeight.w700,
        ),
        image: junior
            ? const AssetImage('assets/native/junior-avatar.jpg')
            : const AssetImage('assets/native/volo-avatar.png'),
      ),
    );
  }
}

class _IssuePriority extends StatelessWidget {
  const _IssuePriority(this.level);

  final int level;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final muted = tokens.muted.withValues(alpha: .5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      crossAxisAlignment: level == 0
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.end,
      children: [
        for (var i = 1; i <= 3; i++)
          Container(
            width: level == 0 ? 4 : 3,
            height: level == 0 ? 1.5 : 4.0 * i,
            decoration: BoxDecoration(
              color: level < i ? muted : tokens.foreground,
              borderRadius: BorderRadius.circular(level == 0 ? 0 : 1),
            ),
          ),
      ],
    );
  }
}

class _IssueLabelDot extends StatelessWidget {
  const _IssueLabelDot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _IssueBackdrop extends StatelessWidget {
  const _IssueBackdrop({
    required this.animation,
    required this.ios,
    required this.dark,
  });

  final Animation<double> animation;
  final bool ios, dark;

  @override
  Widget build(BuildContext context) {
    const backdropKey = ValueKey('linear-issue-backdrop');
    final value = animation.value;
    final progress = animation is AlwaysStoppedAnimation<double>
        ? value
        : heroNativeEaseInOutQuad.transform(value);
    if (progress == 0) return const SizedBox.expand();
    if (ios) {
      return HeroGlassView(
        key: backdropKey,
        intensity: (dark ? 75 : 50) * progress,
        tint: dark
            ? HeroGlassTint.dark
            : HeroGlassTint.systemUltraThinMaterialDark,
      );
    }
    // Expo's translucent tint when Android renders without native blur.
    final tint = dark ? const Color(0x83191919) : const Color(0x46252525);
    return ColoredBox(
      key: backdropKey,
      color: tint.withValues(alpha: tint.a * progress),
    );
  }
}

class _IssueDialog extends StatefulWidget {
  const _IssueDialog({
    required this.field,
    required this.selection,
    required this.initialQuery,
    required this.onSelection,
    required this.onQuery,
  });

  final _IssueField field;
  final Set<int> selection;
  final String initialQuery;
  final ValueChanged<Set<int>> onSelection;
  final ValueChanged<String> onQuery;

  @override
  State<_IssueDialog> createState() => _IssueDialogState();
}

typedef _IssueKeyboardFrame = ({double? inset, double fullInset});

final _issueKeyboardFrames = _listenForIssueKeyboardFrames();

ValueNotifier<_IssueKeyboardFrame?> _listenForIssueKeyboardFrames() {
  final frames = ValueNotifier<_IssueKeyboardFrame?>(null);
  const MethodChannel('dev.heroui.example/keyboard_insets')
      .setMethodCallHandler((call) async {
        if (call.method == 'animationFrame') {
          frames.value = switch (call.arguments) {
            [final double inset, final double fullInset] => (
              inset: inset,
              fullInset: fullInset,
            ),
            _ => null,
          };
        } else if (call.method == 'targetInset') {
          frames.value = switch (call.arguments) {
            final double fullInset => (inset: null, fullInset: fullInset),
            _ => null,
          };
        }
      });
  return frames;
}

class _IssueDialogState extends State<_IssueDialog> {
  late Set<int> _selection = widget.selection;
  late String _query = widget.initialQuery;

  bool get _multiple => widget.field == _IssueField.labels;

  void _close() {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop();
    }
  }

  void _select(int index) {
    _lightImpact();
    if (!_multiple) {
      widget.onSelection({index});
      _close();
      return;
    }
    final values = {..._selection};
    if (!values.remove(index)) values.add(index);
    setState(() => _selection = values);
    widget.onSelection(values);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final field = widget.field;
    final placeholder = field.placeholder;
    final query = _query.toLowerCase();
    final matching = [
      for (final (index, option) in field.options.indexed)
        if (option.label.toLowerCase().contains(query)) index,
    ];
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 28,
      children: [
        for (final index in matching)
          _IssueOptionRow(
            key: ValueKey(index),
            option: field.options[index],
            selected: _selection.contains(index),
            multiple: _multiple,
            gap: field == _IssueField.status ? 0 : 8,
            iconScale: field == _IssueField.status ? 1.2 : 1.05,
            onPressed: () => _select(index),
          ),
      ],
    );
    final header = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            namesRoute: true,
            child: Text(
              field.title,
              style: _issueText(
                tokens.muted,
                size: 18,
                line: 28,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(8, 0),
          child: HeroTheme(
            light: tokens.copyWith(neutral: Colors.transparent),
            dark: tokens.copyWith(neutral: Colors.transparent),
            child: HeroCloseButton(onPressed: _close),
          ),
        ),
      ],
    );
    if (placeholder == null) {
      return LayoutBuilder(
        builder: (context, constraints) => HeroDialogSurface(
          maxWidth: constraints.maxWidth,
          borderRadius: BorderRadius.circular(24),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [header, const SizedBox(height: 20), rows],
            ),
          ),
        ),
      );
    }

    final tools = [
      header,
      const SizedBox(height: 20),
      _IssueSearchBar(
        placeholder: placeholder,
        initialValue: widget.initialQuery,
        onChanged: (value) {
          setState(() => _query = value);
          widget.onQuery(value);
        },
      ),
      const SizedBox(height: 8),
    ];
    final empty = Center(
      child: Text(
        'No results',
        style: _issueText(tokens.muted, weight: FontWeight.w500),
      ),
    );
    final results = Padding(
      padding: const EdgeInsets.only(top: 12),
      child: rows,
    );
    const padding = EdgeInsets.all(20);
    final panel = HeroDialogSurface(
      key: const ValueKey('linear-issue-panel'),
      insetPadding: EdgeInsets.zero,
      maxWidth: double.infinity,
      borderRadius: BorderRadius.circular(24),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 175;
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...tools,
              if (compact)
                matching.isEmpty ? empty : results
              else
                Expanded(
                  child: matching.isEmpty
                      ? empty
                      : SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: results,
                        ),
                ),
            ],
          );
          // Keep the editor mounted as the keyboard shrinks or restores the
          // panel. Give the whole panel a scroll range only in compact mode.
          return SingleChildScrollView(
            primary: false,
            physics: compact
                ? const ClampingScrollPhysics()
                : const NeverScrollableScrollPhysics(),
            padding: padding,
            child: SizedBox(
              height: compact ? null : constraints.maxHeight - padding.vertical,
              child: content,
            ),
          );
        },
      ),
    );
    final tracksKeyboard =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (!tracksKeyboard) return _positionPanel(context, null, panel);
    return ValueListenableBuilder(
      valueListenable: _issueKeyboardFrames,
      child: panel,
      builder: (context, frame, child) =>
          _positionPanel(context, frame, child!),
    );
  }

  Widget _positionPanel(
    BuildContext context,
    _IssueKeyboardFrame? frame,
    Widget panel,
  ) {
    final top = MediaQuery.viewPaddingOf(context).top + 12;
    final visibleInset =
        frame?.inset ?? MediaQuery.viewInsetsOf(context).bottom;
    // A newly reported keyboard layout can be shorter than its current frame.
    final keyboard = math.max(visibleInset, frame?.fullInset ?? 0.0);
    final keyboardProgress = keyboard > 0 ? visibleInset / keyboard : 0.0;
    final height = MediaQuery.sizeOf(context).height;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, top, 20, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.maxHeight;
          final visibleHeight = keyboard > 0
              ? math.max(0.0, viewport - keyboard - 24)
              : viewport;
          final preferredHeight = math.max(0.0, (height - top) / 2);
          final restingHeight = math.min(preferredHeight, viewport);
          final restingTop = (viewport - restingHeight) / 2;
          final raisedHeight = math.min(restingHeight, visibleHeight);
          final raisedTop = math.min(restingTop, visibleHeight - raisedHeight);
          // Native centers a padded container. The padding depends on its
          // overlap after centering, so the offset solves p * (overlap + offset) / 2.
          final movement = keyboardProgress / (2 - keyboardProgress);
          final panelHeight = ui.lerpDouble(
            restingHeight,
            raisedHeight,
            movement,
          )!;
          final panelTop = ui.lerpDouble(restingTop, raisedTop, movement)!;
          return Stack(
            children: [
              Positioned(
                top: panelTop,
                left: 0,
                right: 0,
                height: panelHeight,
                child: MediaQuery.removeViewInsets(
                  context: context,
                  removeBottom: true,
                  child: panel,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _IssueSearchBar extends StatefulWidget {
  const _IssueSearchBar({
    required this.placeholder,
    required this.initialValue,
    required this.onChanged,
  });

  final String placeholder;
  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  State<_IssueSearchBar> createState() => _IssueSearchBarState();
}

class _IssueSearchBarState extends State<_IssueSearchBar> {
  final _focus = FocusNode();
  Animation<double>? _entrance;

  bool get _ios => Theme.of(context).platform == TargetPlatform.iOS;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ios || _entrance != null) return;
    _entrance = ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation;
    _entrance!.addListener(_focusAfterEntryFrame);
    _focusAfterEntryFrame();
  }

  void _focusAfterEntryFrame() {
    final entrance = _entrance!;
    // Give the panel time to paint before UIKit starts moving the keyboard.
    if (entrance.value < .25 || entrance.status == AnimationStatus.reverse) {
      return;
    }
    entrance.removeListener(_focusAfterEntryFrame);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.isCurrentOf(context) == true) {
        _focus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _entrance?.removeListener(_focusAfterEntryFrame);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final style = _issueText(
      tokens.foreground,
      size: 14,
      line: 20,
      weight: FontWeight.w500,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            spacing: 8,
            children: [
              Icon(_issueSearch, color: tokens.muted, size: 14),
              Expanded(
                child: TextSelectionTheme(
                  data: TextSelectionThemeData(
                    cursorColor: tokens.muted,
                    selectionColor: tokens.muted.withValues(alpha: .28),
                  ),
                  child: TextFormField(
                    focusNode: _focus,
                    autofocus: !_ios,
                    initialValue: widget.initialValue,
                    textInputAction: _ios
                        ? TextInputAction.newline
                        : TextInputAction.done,
                    textAlignVertical: TextAlignVertical.center,
                    onChanged: widget.onChanged,
                    style: style,
                    decoration: InputDecoration(
                      hintText: widget.placeholder,
                      hintStyle: style.copyWith(color: tokens.muted),
                      isCollapsed: true,
                      border: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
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

class _IssueOptionRow extends StatelessWidget {
  const _IssueOptionRow({
    super.key,
    required this.option,
    required this.selected,
    required this.multiple,
    required this.gap,
    required this.iconScale,
    required this.onPressed,
  });

  final _IssueOption option;
  final bool selected, multiple;
  final double gap, iconScale;
  final VoidCallback onPressed;

  Widget _selectionMark(BuildContext context, Color color) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final mark = selected
        ? TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: heroNativeEaseInOutQuad,
            builder: (_, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: Center(child: Icon(_issueCheck, size: 18, color: color)),
          )
        : const SizedBox.shrink();
    if (!multiple) return mark;

    return HeroPressableScale(
      animation: const HeroPressScaleAnimation(
        value: .96,
        duration: Duration(milliseconds: 150),
        curve: heroNativeEaseInOutQuad,
        adjustToWidth: false,
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1 : 0),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 100),
        curve: heroNativeEaseInOutQuad,
        builder: (_, progress, child) => Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(-4 * (1 - progress), 0),
            child: Transform.scale(scale: .8 + .2 * progress, child: child),
          ),
        ),
        child: mark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Semantics(
      label: option.label,
      enabled: true,
      checked: selected,
      inMutuallyExclusiveGroup: !multiple,
      onTap: onPressed,
      excludeSemantics: true,
      child: HeroPressableFeedback(
        onPressed: onPressed,
        feedback: multiple ? HeroFeedback.scale : HeroFeedback.none,
        scaleAutomatically: false,
        style: const ButtonStyle(
          padding: WidgetStatePropertyAll(EdgeInsets.zero),
          minimumSize: WidgetStatePropertyAll(Size(0, 24)),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: WidgetStatePropertyAll(Colors.transparent),
        ),
        child: Row(
          spacing: gap,
          children: [
            SizedBox(
              width: multiple ? 20 : 28,
              child: Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.scale(
                    scale: iconScale,
                    child: option.indicator,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Text(
                option.label,
                style: _issueText(tokens.foreground, weight: FontWeight.w500),
              ),
            ),
            SizedBox.square(
              dimension: 24,
              child: _selectionMark(context, tokens.foreground),
            ),
          ],
        ),
      ),
    );
  }
}
