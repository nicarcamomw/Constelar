import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Laid out by how far [by] has gone (0..1), nothing built on the way: for
/// what draws in and opens again while a page is being scrolled.
class DrawnIn extends SingleChildRenderObjectWidget {
  /// Narrower on both sides, by as much as [inset].
  const DrawnIn.inset({
    super.key,
    required this.by,
    required double inset,
    super.child,
  }) : from = 0,
       to = inset,
       _how = _How.inset;

  /// From one height to another.
  const DrawnIn.height({
    super.key,
    required this.by,
    required this.from,
    required this.to,
    super.child,
  }) : _how = _How.height;

  /// Folded away from below, its top staying in place.
  const DrawnIn.fold({super.key, required this.by, super.child})
    : from = 1,
      to = 0,
      _how = _How.fold;

  final Animation<double> by;
  final double from, to;
  final _How _how;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderDrawnIn(by, from, to, _how);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderDrawnIn)
        ..by = by
        ..range = (from, to);
}

enum _How { inset, height, fold }

class _RenderDrawnIn extends RenderShiftedBox {
  _RenderDrawnIn(this._by, double from, double to, this._how)
    : _range = (from, to),
      super(null);

  final _How _how;

  Animation<double> _by;
  set by(Animation<double> v) {
    if (v == _by) return;
    if (attached) {
      _by.removeListener(markNeedsLayout);
      v.addListener(markNeedsLayout);
    }
    _by = v;
    markNeedsLayout();
  }

  (double, double) _range;
  set range((double, double) v) {
    if (v == _range) return;
    _range = v;
    markNeedsLayout();
  }

  double get _now => _range.$1 + (_range.$2 - _range.$1) * _by.value;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _by.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _by.removeListener(markNeedsLayout);
    super.detach();
  }

  BoxConstraints _inner(BoxConstraints c) => switch (_how) {
    _How.inset => c.deflate(EdgeInsets.symmetric(horizontal: _now)),
    _How.height => c.tighten(height: _now),
    _How.fold => c.loosen(),
  };

  Size _around(BoxConstraints c, Size child) => c.constrain(switch (_how) {
    _How.inset => Size(child.width + _now * 2, child.height),
    _How.height => child,
    _How.fold => Size(child.width, child.height * _now),
  });

  @override
  Size computeDryLayout(BoxConstraints constraints) => _around(
    constraints,
    child?.getDryLayout(_inner(constraints)) ?? Size.zero,
  );

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(Size.zero);
      return;
    }
    child.layout(_inner(constraints), parentUsesSize: true);
    size = _around(constraints, child.size);
    (child.parentData! as BoxParentData).offset = _how == _How.inset
        ? Offset(_now, 0)
        : Offset.zero;
  }
}
