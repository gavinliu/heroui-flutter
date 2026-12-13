import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

typedef HeroPaintSnapshot = ({ui.Image image, Size size});

class HeroPaintBoundary extends RepaintBoundary {
  const HeroPaintBoundary({required super.key, required super.child});

  @override
  RenderHeroPaintBoundary createRenderObject(BuildContext context) =>
      RenderHeroPaintBoundary();
}

class RenderHeroPaintBoundary extends RenderRepaintBoundary {
  HeroPaintSnapshot? capture(double density) {
    final content = layer;
    if (content is! OffsetLayer ||
        content.firstChild == null ||
        !hasSize ||
        size.isEmpty ||
        !content.supportsRasterization()) {
      return null;
    }
    final ratio = math.min(density, 4096 / size.longestSide);
    try {
      return (
        image: content.toImageSync(Offset.zero & size, pixelRatio: ratio),
        size: size,
      );
    } on ui.PictureRasterizationException {
      return null;
    }
  }
}

bool heroHasDescendantGlobalKey(BuildContext? context, {required Key exclude}) {
  if (context is! Element) return false;
  var found = false;
  void visit(Element child) {
    if (found || child.widget.key == exclude) return;
    found = child.widget.key is GlobalKey;
    if (!found) child.visitChildren(visit);
  }

  context.visitChildren(visit);
  return found;
}
