import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Draws [child] once into an image of the screen's pixels and from then on
/// lays only that image, until the child itself changes. For what is still
/// but dear to draw: text with a blurred shadow, a soft glow. The GPU draws
/// the whole screen again on every frame, and each blur is a pass of its
/// own there; a picture is one quad.
///
/// Only for a child that changes by painting again (a new text, a new
/// color). What moves through a layer of its own (a fade, a transform, a
/// [RepaintBoundary] inside) would be frozen in the picture: keep that out.
class StillRaster extends SingleChildRenderObjectWidget {
  const StillRaster({super.key, this.bleed = 0, required super.child});

  /// How far, in logical pixels, a shadow or a glow reaches past the box:
  /// kept in the picture instead of cut at the edge.
  final double bleed;

  /// Pictures taken so far, by all of them.
  @visibleForTesting
  static var taken = 0;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStillRaster(bleed, MediaQuery.devicePixelRatioOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderStillRaster)
      ..bleed = bleed
      ..pixelRatio = MediaQuery.devicePixelRatioOf(context);
  }
}

class _RenderStillRaster extends RenderProxyBox {
  _RenderStillRaster(this._bleed, this._pixelRatio);

  double _bleed;
  set bleed(double value) {
    if (value == _bleed) return;
    _bleed = value;
    markNeedsPaint();
  }

  double _pixelRatio;
  set pixelRatio(double value) {
    if (value == _pixelRatio) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  ui.Image? _image;
  static final _laid = Paint()..filterQuality = FilterQuality.low;

  // A boundary: painted again only when the child (or this) changed, not
  // when what's around it does. Each such paint takes the picture anew.
  @override
  bool get isRepaintBoundary => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null || size.isEmpty) return;
    final area = (Offset.zero & size).inflate(_bleed);
    final layer = OffsetLayer();
    // ignore: invalid_use_of_protected_member
    final own = PaintingContext(layer, area);
    own.paintChild(child, Offset.zero);
    // ignore: invalid_use_of_protected_member
    own.stopRecordingIfNeeded();
    StillRaster.taken++;
    final image = layer.toImageSync(area, pixelRatio: _pixelRatio);
    layer.dispose();
    // The picture already laid holds its own image until it's replaced.
    _image?.dispose();
    _image = image;
    context.canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      area.shift(offset),
      _laid,
    );
  }

  @override
  void detach() {
    _image?.dispose();
    _image = null;
    super.detach();
  }
}
