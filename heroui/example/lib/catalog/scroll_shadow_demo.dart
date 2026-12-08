// Keep the Flutter SDK import for compatibility with Flutter 3.32.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:heroui/heroui.dart';

class ScrollShadowDemo extends StatelessWidget {
  const ScrollShadowDemo({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Scroll each preview to see the fade follow the hidden content.',
          style: TextStyle(color: tokens.muted),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 12.0;
            final width = constraints.maxWidth;
            final cardWidth = width >= 540 ? (width - gap) / 2 : width;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (title, offset, rows) in [
                  ('Start · bottom fade', 0.0, 6),
                  ('Middle · both fades', 54.0, 6),
                  ('End · top fade', 108.0, 6),
                  ('Fitted · no fade', 0.0, 3),
                ])
                  SizedBox(
                    width: cardWidth,
                    child: _VerticalExample(
                      key: ValueKey(title),
                      title: title,
                      initialOffset: offset,
                      rows: rows,
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        HeroSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Horizontal · swipe or scroll across',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 66,
                child: HeroScrollShadow(
                  size: 42,
                  color: tokens.surface,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var index = 1; index <= 12; index++)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: tokens.surfaceSecondary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: SizedBox(
                                width: 108,
                                height: 62,
                                child: Center(child: Text('Card $index')),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VerticalExample extends StatefulWidget {
  const _VerticalExample({
    super.key,
    required this.title,
    required this.initialOffset,
    required this.rows,
  });

  final String title;
  final double initialOffset;
  final int rows;

  @override
  State<_VerticalExample> createState() => _VerticalExampleState();
}

class _VerticalExampleState extends State<_VerticalExample> {
  late final ScrollController _controller = ScrollController(
    initialScrollOffset: widget.initialOffset,
    keepScrollOffset: false,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    return HeroSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 108,
            child: HeroScrollShadow(
              size: 30,
              color: tokens.surface,
              child: ListView.builder(
                controller: _controller,
                padding: EdgeInsets.zero,
                itemCount: widget.rows,
                itemExtent: 36,
                itemBuilder: (context, index) => DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: tokens.border)),
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('Lesson ${index + 1}'),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
