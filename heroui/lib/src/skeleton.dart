import 'package:flutter/material.dart';

import 'theme.dart';

/// Motion used to indicate that a placeholder is waiting for content.
enum HeroSkeletonVariant { shimmer, pulse, none }

/// A loading shape that is replaced by [child] when [isLoading] is false.
///
/// The child is not built while loading. Width, height, and border radius only
/// apply to the placeholder. Use the surrounding layout to size both states.
class HeroSkeleton extends StatelessWidget {
  const HeroSkeleton({
    super.key,
    this.isLoading = true,
    this.variant = HeroSkeletonVariant.shimmer,
    this.width = 120,
    this.height = 16,
    this.borderRadius,
    this.color,
    this.semanticLabel = 'Loading',
    this.child,
  });

  final bool isLoading;
  final HeroSkeletonVariant variant;
  final double width;
  final double height;
  final BorderRadiusGeometry? borderRadius;
  final Color? color;

  /// The loading announcement, or null for a decorative placeholder.
  final String? semanticLabel;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (!isLoading) return child ?? const SizedBox.shrink();

    return _loadingSemantics(
      semanticLabel,
      _SkeletonClock(
        variant: variant,
        builder: (progress) => _SkeletonShape(
          width: width,
          height: height,
          borderRadius: borderRadius,
          color: color,
          variant: variant,
          progress: progress,
        ),
      ),
    );
  }
}

/// Shares loading state, style, and animation phase across its items.
///
/// Use [HeroSkeletonGroupItem] inside [child]. Normal layout widgets and real
/// content can coexist in the group; only its items switch between states.
class HeroSkeletonGroup extends StatelessWidget {
  const HeroSkeletonGroup({
    super.key,
    this.isLoading = true,
    this.isSkeletonOnly = false,
    this.variant = HeroSkeletonVariant.shimmer,
    this.borderRadius,
    this.color,
    this.semanticLabel = 'Loading',
    required this.child,
  });

  final bool isLoading;

  /// Collapse the entire subtree when loading finishes.
  final bool isSkeletonOnly;
  final HeroSkeletonVariant variant;
  final BorderRadiusGeometry? borderRadius;
  final Color? color;

  /// A single status announcement for the group, or null to omit it.
  final String? semanticLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (isSkeletonOnly && !isLoading) return const SizedBox.shrink();

    final scope = _SkeletonClock(
      variant: isLoading ? variant : HeroSkeletonVariant.none,
      builder: (progress) =>
          _SkeletonGroupScope(group: this, progress: progress, child: child),
    );
    return _loadingSemantics(isLoading ? semanticLabel : null, scope);
  }
}

/// A placeholder that inherits defaults from the nearest [HeroSkeletonGroup].
class HeroSkeletonGroupItem extends StatelessWidget {
  const HeroSkeletonGroupItem({
    super.key,
    this.isLoading,
    this.variant,
    this.width = 120,
    this.height = 16,
    this.borderRadius,
    this.color,
    this.semanticLabel,
    this.child,
  });

  final bool? isLoading;
  final HeroSkeletonVariant? variant;
  final double width;
  final double height;
  final BorderRadiusGeometry? borderRadius;
  final Color? color;

  /// Optional item status. Usually the group announcement is sufficient.
  final String? semanticLabel;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_SkeletonGroupScope>();
    if (scope == null) {
      throw FlutterError('HeroSkeletonGroupItem needs a HeroSkeletonGroup.');
    }

    final group = scope.group;
    final mode = variant ?? group.variant;
    final loading = isLoading ?? group.isLoading;
    if (!loading) return child ?? const SizedBox.shrink();

    if (!group.isLoading || mode != group.variant) {
      return HeroSkeleton(
        variant: mode,
        width: width,
        height: height,
        borderRadius: borderRadius ?? group.borderRadius,
        color: color ?? group.color,
        semanticLabel: semanticLabel,
      );
    }

    return _loadingSemantics(
      semanticLabel,
      _SkeletonShape(
        width: width,
        height: height,
        borderRadius: borderRadius ?? group.borderRadius,
        color: color ?? group.color,
        variant: mode,
        progress: scope.progress,
      ),
    );
  }
}

Widget _loadingSemantics(String? label, Widget child) => Semantics(
  container: label != null,
  explicitChildNodes: label != null,
  liveRegion: label != null,
  label: label,
  child: child,
);

class _SkeletonGroupScope extends InheritedWidget {
  const _SkeletonGroupScope({
    required this.group,
    required this.progress,
    required super.child,
  });

  final HeroSkeletonGroup group;
  final Animation<double>? progress;

  @override
  bool updateShouldNotify(_SkeletonGroupScope oldWidget) =>
      oldWidget.group.isLoading != group.isLoading ||
      oldWidget.group.variant != group.variant ||
      oldWidget.group.borderRadius != group.borderRadius ||
      oldWidget.group.color != group.color ||
      oldWidget.progress != progress;
}

class _SkeletonClock extends StatefulWidget {
  const _SkeletonClock({required this.variant, required this.builder});

  final HeroSkeletonVariant variant;
  final Widget Function(Animation<double>? progress) builder;

  @override
  State<_SkeletonClock> createState() => _SkeletonClockState();
}

class _SkeletonClockState extends State<_SkeletonClock>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateClock();
  }

  @override
  void didUpdateWidget(_SkeletonClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.variant != widget.variant) _updateClock();
  }

  void _updateClock() {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.variant == HeroSkeletonVariant.none || reduced) {
      if (_progress.isAnimating) _progress.stop();
      return;
    }

    final duration = widget.variant == HeroSkeletonVariant.pulse
        ? const Duration(milliseconds: 1000)
        : const Duration(milliseconds: 1500);
    if (!_progress.isAnimating || _progress.duration != duration) {
      _progress.duration = duration;
      _progress
        ..value = 0
        ..repeat();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(_progress.isAnimating ? _progress : null);
}

class _SkeletonShape extends StatelessWidget {
  const _SkeletonShape({
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.color,
    required this.variant,
    required this.progress,
  });

  final double width;
  final double height;
  final BorderRadiusGeometry? borderRadius;
  final Color? color;
  final HeroSkeletonVariant variant;
  final Animation<double>? progress;

  @override
  Widget build(BuildContext context) {
    final tokens = HeroTheme.of(context);
    final radius = borderRadius ?? BorderRadius.circular(tokens.controlRadius);
    return IgnorePointer(
      child: SizedBox(
        width: width,
        height: height,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _SkeletonPainter(
              radius.resolve(Directionality.maybeOf(context)),
              color ?? tokens.muted.withValues(alpha: .30),
              tokens.foreground.withValues(alpha: .14),
              variant,
              progress,
            ),
          ),
        ),
      ),
    );
  }
}

class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter(
    this.radius,
    this.color,
    this.highlight,
    this.variant,
    this.progress,
  ) : super(repaint: progress);

  final BorderRadius radius;
  final Color color;
  final Color highlight;
  final HeroSkeletonVariant variant;
  final Animation<double>? progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outline = radius.toRRect(rect);
    final phase = progress?.value;
    final wave = phase == null ? 0.0 : 1 - (2 * phase - 1).abs();
    final opacity = Curves.easeInOut.transform(wave);
    final fill = variant == HeroSkeletonVariant.pulse && phase != null
        ? color.withValues(alpha: color.a * (.5 + .5 * opacity))
        : color;
    canvas.drawRRect(outline, Paint()..color = fill);

    if (variant == HeroSkeletonVariant.shimmer && phase != null) {
      if (size.isEmpty) return;
      final width = size.width * .55;
      final left = (size.width + width) * phase - width;
      final shader = LinearGradient(
        colors: [
          highlight.withValues(alpha: 0),
          highlight,
          highlight.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(left, 0, width, size.height));
      canvas.drawRRect(outline, Paint()..shader = shader);
    }
  }

  @override
  bool shouldRepaint(_SkeletonPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.color != color ||
      oldDelegate.highlight != highlight ||
      oldDelegate.variant != variant ||
      oldDelegate.progress != progress;
}
