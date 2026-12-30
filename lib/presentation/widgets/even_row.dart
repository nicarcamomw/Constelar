import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Pieces side by side, all of one width and as tall as the tallest: what a
/// row stretched to its own height does, without asking each piece how tall
/// it would be (glass can't tell before it's laid out).
class EvenRow extends MultiChildRenderObjectWidget {
  const EvenRow({
    super.key,
    required this.gap,
    this.itemWidth,
    required super.children,
  });

  final double gap;

  /// How wide each one is; null: an even share of the room there is.
  final double? itemWidth;

  @override
  RenderEvenRow createRenderObject(BuildContext context) =>
      RenderEvenRow(gap: gap, itemWidth: itemWidth);

  @override
  void updateRenderObject(BuildContext context, RenderEvenRow renderObject) =>
      renderObject
        ..gap = gap
        ..itemWidth = itemWidth;
}

class _EvenData extends ContainerBoxParentData<RenderBox> {}

class RenderEvenRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EvenData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EvenData> {
  RenderEvenRow({required this._gap, this._itemWidth});

  double _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  double? _itemWidth;
  set itemWidth(double? v) {
    if (v == _itemWidth) return;
    _itemWidth = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EvenData) child.parentData = _EvenData();
  }

  @override
  void performLayout() {
    final n = childCount;
    if (n == 0) {
      size = constraints.smallest;
      return;
    }
    final gaps = _gap * (n - 1);
    final width = _itemWidth ?? (constraints.maxWidth - gaps) / n;
    var tallest = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      c.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
      if (c.size.height > tallest) tallest = c.size.height;
    }
    var x = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      if (c.size.height < tallest) {
        // At least that tall, not exactly: held to one height, a piece that
        // grows later would be cut instead of taking the rest with it.
        c.layout(
          BoxConstraints(minWidth: width, maxWidth: width, minHeight: tallest),
          parentUsesSize: true,
        );
      }
      (c.parentData! as _EvenData).offset = Offset(x, 0);
      x += width + _gap;
    }
    size = constraints.constrain(Size(x - _gap, tallest));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
