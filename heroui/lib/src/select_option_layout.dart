part of 'select.dart';

class _SelectAnchoredOptionTile extends StatelessWidget {
  const _SelectAnchoredOptionTile({
    required this.enabled,
    required this.selected,
    required this.color,
    required this.minHeight,
    required this.horizontalInset,
    required this.verticalInset,
    required this.shape,
    required this.marker,
    required this.label,
  });

  final bool enabled, selected;
  final Color color;
  final double minHeight, horizontalInset;
  final double? verticalInset;
  final ShapeBorder shape;
  final Widget? marker;
  final Widget label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tile = ListTileTheme.of(context);
    final text =
        tile.titleTextStyle ??
        (theme.useMaterial3 || tile.style == ListTileStyle.drawer
            ? theme.textTheme.bodyLarge!
            : theme.textTheme.titleMedium!);
    final background = selected ? tile.selectedTileColor : tile.tileColor;
    final body = AnimatedDefaultTextStyle(
      style: text.copyWith(
        color: color,
        fontSize: tile.dense == true ? 13 : null,
      ),
      duration: kThemeChangeDuration,
      child: label,
    );
    return Semantics(
      enabled: enabled,
      selected: selected,
      child: Ink(
        decoration: ShapeDecoration(shape: shape, color: background),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalInset,
              vertical:
                  verticalInset ??
                  tile.minVerticalPadding ??
                  (theme.useMaterial3 ? 8 : 4),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final density = tile.visualDensity ?? theme.visualDensity;
                final gap =
                    (tile.horizontalTitleGap ?? 16) + density.horizontal * 2;
                final markerWidth = math.min(
                  constraints.maxWidth,
                  math.max(32.0, 16 + gap),
                );
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: body),
                    if (marker != null)
                      SizedBox(
                        width: markerWidth,
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: marker,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectAnchoredOptions extends MultiChildRenderObjectWidget {
  const _SelectAnchoredOptions({required super.children});

  Set<int> get _separators => {
    for (final (index, child) in children.indexed)
      if (child is HeroSeparator) index,
  };

  @override
  _RenderSelectAnchoredOptions createRenderObject(BuildContext context) =>
      _RenderSelectAnchoredOptions(_separators);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSelectAnchoredOptions renderObject,
  ) => renderObject.separators = _separators;
}

class _SelectOptionParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderSelectAnchoredOptions extends RenderBox
    with
        ContainerRenderObjectMixin<
          RenderBox,
          ContainerBoxParentData<RenderBox>
        >,
        RenderBoxContainerDefaultsMixin<
          RenderBox,
          ContainerBoxParentData<RenderBox>
        > {
  _RenderSelectAnchoredOptions(this._separators);

  Set<int> _separators;

  set separators(Set<int> value) {
    if (setEquals(_separators, value)) return;
    _separators = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SelectOptionParentData) {
      child.parentData = _SelectOptionParentData();
    }
  }

  @override
  void performLayout() {
    var width = constraints.minWidth;
    if (!constraints.hasTightWidth) {
      final loose = BoxConstraints(maxWidth: constraints.maxWidth);
      var index = 0;
      for (var row = firstChild; row != null; row = childAfter(row)) {
        // Separators fill the width set by the labels and options.
        if (!_separators.contains(index)) {
          row.layout(loose, parentUsesSize: true);
          width = math.max(width, row.size.width);
        }
        index++;
      }
    }

    // Lay out the same rows at the measured width so the entire row stays
    // interactive, including rows whose label is shorter than the widest one.
    final tight = BoxConstraints.tightFor(width: width);
    var height = 0.0;
    for (var row = firstChild; row != null; row = childAfter(row)) {
      row.layout(tight, parentUsesSize: true);
      final data = row.parentData! as ContainerBoxParentData<RenderBox>;
      data.offset = Offset(0, height);
      height += row.size.height;
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
