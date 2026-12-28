import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../perf/lab.dart';

/// Whether the wave between worlds is crossing the screen now: from its
/// first step (the frame the ambiente changes, all of it hidden, is over)
/// to its last.
final waveCrossing = ValueNotifier<bool>(false);

/// Lays [child] down as one picture while the wave crosses the screen.
///
/// Inicio's cards don't move under the wave, but each of its frames drew
/// them all again: some thirty layers of them, and on the first change of
/// a session, before any has a picture of its own (see Still), every word
/// and cover from scratch. Here what's in sight of them is drawn once, on
/// the wave's first step, when its circle is still small and there's time
/// to spare; from there each frame lays one picture down.
///
/// For what stands still under the wave: the sun, the moon and the switch
/// keep moving, out of here. It's drawn live again as soon as it changes,
/// its page scrolls or the wave is over. Touches reach [child] all along.
class HeldInWave extends SingleChildRenderObjectWidget {
  const HeldInWave({super.key, required super.child});

  @override
  RenderHeldInWave createRenderObject(BuildContext context) => RenderHeldInWave(
    MediaQuery.devicePixelRatioOf(context),
    MediaQuery.sizeOf(context),
    Scrollable.maybeOf(context)?.position,
  );

  @override
  void updateRenderObject(BuildContext context, RenderHeldInWave renderObject) {
    renderObject
      ..dpr = MediaQuery.devicePixelRatioOf(context)
      ..screen = MediaQuery.sizeOf(context)
      ..scroll = Scrollable.maybeOf(context)?.position;
  }
}

class RenderHeldInWave extends RenderProxyBox {
  RenderHeldInWave(this._dpr, this._screen, this._scroll);

  double _dpr;
  set dpr(double value) {
    if (value == _dpr) return;
    _dpr = value;
    markNeedsPaint();
  }

  Size _screen;
  set screen(Size value) {
    if (value == _screen) return;
    _screen = value;
    markNeedsPaint();
  }

  /// The page's scroll: the picture holds only what was in sight.
  Listenable? _scroll;
  set scroll(Listenable? value) {
    if (identical(value, _scroll)) return;
    if (attached) {
      _scroll?.removeListener(_scrolled);
      value?.addListener(_scrolled);
    }
    _scroll = value;
  }

  /// How far past its box a card's glow or shadow may reach.
  static const _bleed = 64.0;

  ui.Image? _image;
  Rect _area = Rect.zero;

  /// Something in it changed since its picture was taken: live for the rest
  /// of this wave, not a picture a frame.
  bool _live = false;

  /// Taking the picture, or a wave starting or ending: no change of its own.
  bool _own = false;

  /// The picture laid now (for tests).
  @visibleForTesting
  bool get holding => _image != null;

  // Apart from what's around it: painted again only for its own reasons.
  @override
  bool get isRepaintBoundary => true;

  void _drop() {
    _image?.dispose();
    _image = null;
  }

  void _crossing() {
    _live = false;
    _repaint();
  }

  void _repaint() {
    _own = true;
    markNeedsPaint();
    _own = false;
  }

  void _scrolled() {
    if (_image != null) markNeedsPaint();
  }

  @override
  void markNeedsPaint() {
    if (_image != null && !_own) _live = true;
    super.markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    waveCrossing.addListener(_crossing);
    _scroll?.addListener(_scrolled);
  }

  @override
  void detach() {
    waveCrossing.removeListener(_crossing);
    _scroll?.removeListener(_scrolled);
    _drop();
    super.detach();
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (!waveCrossing.value || _live || Lab.unheld) {
      _drop();
      return super.paint(context, offset);
    }
    final image = _image ??= _take(child);
    if (image == null) {
      _live = true;
      return super.paint(context, offset);
    }
    final w = image.width.toDouble(), h = image.height.toDouble();
    context.canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, w, h),
      Rect.fromLTWH(
        offset.dx + _area.left,
        offset.dy + _area.top,
        w / _dpr,
        h / _dpr,
      ),
      _copy,
    );
  }

  /// Pixel for pixel: the picture's corner is on a corner of the screen's.
  static final _copy = Paint()..filterQuality = FilterQuality.none;

  ui.Image? _take(RenderBox child) {
    if (!hasSize || size.isEmpty) return null;
    // Only moved, never grown or turned: a picture then copies exactly.
    final m = getTransformTo(null);
    for (final (i, v) in const [(1, 0.0), (4, 0.0), (3, 0.0), (7, 0.0)]) {
      if ((m[i] - v).abs() > 1e-3) return null;
    }
    if (((m[0] - _dpr).abs() > 1e-3 && (m[0] - 1).abs() > 1e-3) ||
        (m[5] - m[0]).abs() > 1e-3) {
      return null;
    }
    final at = localToGlobal(Offset.zero);
    final seen = (Offset.zero & size)
        .inflate(_bleed)
        .intersect((Offset.zero & _screen).shift(-at));
    if (seen.width <= 0 || seen.height <= 0) return null;
    double snap(double v, double g) =>
        ((v + g) * _dpr).floorToDouble() / _dpr - g;
    _area = Rect.fromLTRB(
      snap(seen.left, at.dx),
      snap(seen.top, at.dy),
      seen.right,
      seen.bottom,
    );
    final layer = OffsetLayer();
    _own = true;
    try {
      // ignore: invalid_use_of_protected_member
      final recorder = PaintingContext(layer, _area);
      recorder.paintChild(child, Offset.zero);
      // ignore: invalid_use_of_protected_member
      recorder.stopRecordingIfNeeded();
      if (!layer.supportsRasterization()) return null;
      return layer.toImageSync(_area, pixelRatio: _dpr);
    } finally {
      _own = false;
      layer.dispose();
    }
  }
}
