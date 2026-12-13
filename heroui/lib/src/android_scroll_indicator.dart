import 'dart:async';

import 'package:flutter/widgets.dart';

/// A vertical indicator that wakes and fades like an Android scroll view.
class AndroidScrollIndicator extends StatefulWidget {
  const AndroidScrollIndicator({
    super.key,
    required this.controller,
    this.open = true,
    this.shouldReveal = defaultScrollNotificationPredicate,
    required this.thumbColor,
    required this.child,
  });

  final ScrollController controller;
  final bool open;
  final ScrollNotificationPredicate shouldReveal;
  final Color thumbColor;
  final Widget child;

  @override
  State<AndroidScrollIndicator> createState() => _AndroidScrollIndicatorState();
}

class _AndroidScrollIndicatorState extends State<AndroidScrollIndicator>
    with SingleTickerProviderStateMixin {
  // Android's Material theme uses a 400 ms delay. View's initial appearance
  // uses four times that delay, and a wake from hidden holds for at least 750 ms.
  static const _scrollDelay = Duration(milliseconds: 400);
  static const _openDelay = Duration(milliseconds: 1600);
  static const _wakeDelay = Duration(milliseconds: 750);

  late final _opacity = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    animationBehavior: AnimationBehavior.preserve,
  );
  late final _painter = ScrollbarPainter(
    color: widget.thumbColor,
    fadeoutOpacityAnimation: _opacity,
    thickness: 4,
    minLength: 8,
    ignorePointer: true,
  );
  Timer? _fadeTimer;

  @override
  void initState() {
    super.initState();
    if (widget.open) _showAfterLayout();
  }

  @override
  void didUpdateWidget(covariant AndroidScrollIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open && !oldWidget.open) _showAfterLayout();
  }

  void _showAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.open || !widget.controller.hasClients) return;
      final position = widget.controller.position;
      if (!position.hasContentDimensions) return;
      final metrics = position.copyWith();
      _painter.update(metrics, metrics.axisDirection);
      if (metrics.maxScrollExtent > metrics.minScrollExtent) _show(_openDelay);
    });
  }

  void _show(Duration delay) {
    _fadeTimer?.cancel();
    if (_opacity.value != 1 || _opacity.isAnimating) _opacity.value = 1;
    _fadeTimer = Timer(delay, _opacity.reverse);
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification.depth != 0 || !widget.open) return false;
    final metrics = notification.metrics;
    _painter.update(metrics, metrics.axisDirection);
    if (widget.shouldReveal(notification) &&
        metrics.maxScrollExtent > metrics.minScrollExtent &&
        (notification is ScrollUpdateNotification ||
            notification is OverscrollNotification)) {
      _show(_opacity.value == 0 ? _wakeDelay : _scrollDelay);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    _painter
      ..color = widget.thumbColor
      ..textDirection = Directionality.of(context);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.depth == 0) {
          final metrics = notification.metrics;
          _painter.update(metrics, metrics.axisDirection);
        }
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _handleScroll,
        child: CustomPaint(foregroundPainter: _painter, child: widget.child),
      ),
    );
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    _painter.dispose();
    _opacity.dispose();
    super.dispose();
  }
}
