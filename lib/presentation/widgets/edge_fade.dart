import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// An item of a sideways list, fading out as it nears the list's edges: the
/// row reads as one that goes on, not as a cover cut short.
///
/// Only the item under an edge pays for it. A mask over the whole row is a
/// pass of its own, as wide as the screen, on every frame it's in sight;
/// here the ones in the middle, nearly all of them, are drawn straight.
class EdgeFade extends StatelessWidget {
  const EdgeFade({
    super.key,
    required this.start,
    required this.end,
    required this.child,
  });

  /// Where it's whole, from its left edge, as fractions of the list's width.
  final double start, end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final list = Scrollable.maybeOf(context);
    if (list == null) return child;
    return _EdgeFade(
      position: list.position,
      start: start,
      end: end,
      child: child,
    );
  }
}

class _EdgeFade extends SingleChildRenderObjectWidget {
  const _EdgeFade({
    required this.position,
    required this.start,
    required this.end,
    required super.child,
  });

  final ScrollPosition position;
  final double start, end;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEdgeFade(position, start, end);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderEdgeFade)
      ..position = position
      ..start = start
      ..end = end;
  }
}

class _RenderEdgeFade extends RenderProxyBox {
  _RenderEdgeFade(this._position, this._start, this._end);

  ScrollPosition _position;
  set position(ScrollPosition value) {
    if (identical(value, _position)) return;
    if (attached) {
      _position.removeListener(_moved);
      value.addListener(_moved);
    }
    _position = value;
    markNeedsPaint();
  }

  double _start;
  set start(double value) {
    if (value == _start) return;
    _start = value;
    markNeedsPaint();
  }

  double _end;
  set end(double value) {
    if (value == _end) return;
    _end = value;
    markNeedsPaint();
  }

  /// Where it lies in the list's content, known once it's been painted.
  double? _left;
  var _faded = false;

  /// What glows past its box fades with it.
  static const _bleed = 24.0;

  bool _under(double x, double wide) =>
      x < wide * _start || x + size.width > wide * _end;

  /// Moving through the middle nothing of it changes: it isn't painted again.
  void _moved() {
    final left = _left;
    if (left == null || !_position.hasViewportDimension) return;
    final now = _under(left - _position.pixels, _position.viewportDimension);
    if (now || _faded) markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position.addListener(_moved);
  }

  @override
  void detach() {
    _position.removeListener(_moved);
    super.detach();
  }

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    final view = RenderAbstractViewport.maybeOf(this);
    if (view is! RenderBox) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    final wide = (view as RenderBox).size.width;
    final x = localToGlobal(Offset.zero, ancestor: view).dx;
    _left = x + _position.pixels;
    _faded = _under(x, wide);
    if (!_faded) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    final area = (Offset.zero & size).inflate(_bleed);
    final mask = (layer as ShaderMaskLayer?) ?? ShaderMaskLayer();
    layer = mask
      ..shader = LinearGradient(
        colors: const [
          Color(0x00000000),
          Color(0xFF000000),
          Color(0xFF000000),
          Color(0x00000000),
        ],
        stops: [0, _start, _end, 1],
      ).createShader(Rect.fromLTWH(_bleed - x, 0, wide, area.height))
      ..maskRect = area.shift(offset)
      ..blendMode = BlendMode.dstIn;
    context.pushLayer(mask, super.paint, offset);
  }
}
