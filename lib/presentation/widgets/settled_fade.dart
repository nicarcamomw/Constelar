import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A [FadeTransition] that's no layer of its own once it's fully there.
///
/// Flutter's fade keeps a layer of its own for good, even at full opacity:
/// a finished fade left in place costs a layer every frame, for nothing,
/// and keeps the card around it from being held as a picture (see Still).
/// This one is a layer only while it's partly seen; at full opacity its
/// child is drawn straight in with what's around it. Nothing above the
/// child changes as it settles, so the child keeps its state.
class SettledFade extends SingleChildRenderObjectWidget {
  const SettledFade({super.key, required this.opacity, super.child});

  final Animation<double> opacity;

  /// For an [AnimatedSwitcher]'s `transitionBuilder`. Flutter's own names
  /// each fade after its child: what's shown going back to what it was before
  /// the fade is over (a status tapped away and back) left two by one name,
  /// and the page broke there.
  static Widget switching(Widget child, Animation<double> animation) =>
      SettledFade(opacity: animation, child: child);

  @override
  RenderSettledFade createRenderObject(BuildContext context) =>
      RenderSettledFade(opacity);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSettledFade renderObject,
  ) => renderObject.opacity = opacity;
}

class RenderSettledFade extends RenderProxyBox {
  RenderSettledFade(this._opacity);

  Animation<double> _opacity;
  set opacity(Animation<double> value) {
    if (identical(value, _opacity)) return;
    if (attached) _opacity.removeListener(_update);
    _opacity = value;
    if (attached) _opacity.addListener(_update);
    _update();
  }

  int? _alpha;

  /// Partly seen: drawn through a layer of its own.
  bool get _partly => _alpha != null && _alpha! > 0 && _alpha! < 255;
  bool _layered = false;

  @override
  bool get isRepaintBoundary => child != null && _layered;

  @override
  OffsetLayer updateCompositedLayer({
    required covariant OpacityLayer? oldLayer,
  }) => (oldLayer ?? OpacityLayer())..alpha = _alpha;

  void _update() {
    final old = _alpha;
    _alpha = ui.Color.getAlphaFromOpacity(_opacity.value);
    if (old == _alpha) return;
    final was = _layered;
    _layered = _partly;
    if (child != null && was != _layered) {
      markNeedsCompositingBitsUpdate();
      markNeedsPaint();
    } else if (_layered) {
      markNeedsCompositedLayerUpdate();
    } else {
      markNeedsPaint();
    }
    if (old == 0 || _alpha == 0) markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _opacity.addListener(_update);
    _update();
  }

  @override
  void detach() {
    _opacity.removeListener(_update);
    super.detach();
  }

  @override
  bool paintsChild(RenderBox child) => _alpha != 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_alpha == 0) return;
    super.paint(context, offset);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (child != null && _alpha != 0) visitor(child!);
  }
}
