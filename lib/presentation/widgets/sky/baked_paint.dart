import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Paints [painter] once into an image of the screen's pixels and from then
/// on only draws that image. For what never moves behind everything (the
/// sky's gradient, glows, faint stars, aurora): the GPU redraws the whole
/// screen on every frame, and one picture costs it far less than a dozen
/// gradients and blurs over the full screen. Painted again only when the
/// size changes or [painter] says it should repaint.
class BakedPaint extends StatefulWidget {
  const BakedPaint({
    super.key,
    required this.painter,
    this.maxScale = 2,
    this.bleed = 0,
    this.cacheKey,
    this.tint,
  });

  final CustomPainter painter;

  /// Drawn in this color: a picture baked in white serves every color.
  final Color? tint;

  /// Shares the picture with every [BakedPaint] of the same key, and keeps
  /// it after they're gone: a sky that comes back (switching Tsuki and
  /// Sunny) is drawn at once instead of painted again.
  final Object? cacheKey;

  /// How far, in logical pixels, the painter's glows reach past its box:
  /// kept in the picture instead of cut at the edge.
  final double bleed;

  /// At most this many pixels per logical pixel: soft skies don't need
  /// the screen's full density.
  final double maxScale;

  @override
  State<BakedPaint> createState() => _BakedPaintState();

  static final _shared = <Object, _Bake>{};

  /// Paints [painter] for [cacheKey] now, at a quiet moment, so the first
  /// [BakedPaint] of that key only draws it.
  static void prewarm({
    required Object cacheKey,
    required CustomPainter painter,
    required Size size,
    required double devicePixelRatio,
    double maxScale = 2,
    double bleed = 0,
  }) {
    _shared
        .putIfAbsent(cacheKey, _Bake.new)
        .imageFor(painter, size, math.min(devicePixelRatio, maxScale), bleed);
  }
}

class _BakedPaintState extends State<BakedPaint> {
  final _own = _Bake();

  _Bake get _bake => widget.cacheKey == null
      ? _own
      : BakedPaint._shared.putIfAbsent(widget.cacheKey!, _Bake.new);

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = math.min(
      MediaQuery.devicePixelRatioOf(context),
      widget.maxScale,
    );
    return CustomPaint(
      painter: _BakedPainter(
        widget.painter,
        scale,
        widget.bleed,
        _bake,
        widget.tint,
      ),
    );
  }
}

class _Bake {
  ui.Image? image;
  Size? size;
  double? scale;
  CustomPainter? source;

  double? bleed;

  ui.Image? imageFor(CustomPainter painter, Size s, double k, double b) {
    if (s.isEmpty) return null;
    final fresh =
        image != null &&
        s == size &&
        k == scale &&
        b == bleed &&
        (identical(painter, source) || !painter.shouldRepaint(source!));
    if (fresh) return image;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(k)
      ..translate(b, b);
    painter.paint(canvas, s);
    final picture = recorder.endRecording();
    final next = picture.toImageSync(
      ((s.width + 2 * b) * k).ceil(),
      ((s.height + 2 * b) * k).ceil(),
    );
    picture.dispose();
    image?.dispose();
    image = next;
    size = s;
    scale = k;
    bleed = b;
    source = painter;
    return next;
  }

  void dispose() {
    image?.dispose();
    image = null;
  }
}

class _BakedPainter extends CustomPainter {
  _BakedPainter(this.source, this.scale, this.bleed, this.bake, this.tint);

  final CustomPainter source;
  final double scale;
  final double bleed;
  final _Bake bake;
  final Color? tint;

  static final _paint = Paint()..filterQuality = FilterQuality.low;
  static final _tinted = Paint()..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    final image = bake.imageFor(source, size, scale, bleed);
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(-bleed, -bleed, image.width / scale, image.height / scale),
      tint == null
          ? _paint
          : (_tinted
              ..colorFilter = ColorFilter.mode(tint!, BlendMode.modulate)),
    );
  }

  @override
  bool shouldRepaint(_BakedPainter old) =>
      old.scale != scale ||
      old.bleed != bleed ||
      old.bake != bake ||
      old.tint != tint ||
      (!identical(old.source, source) && source.shouldRepaint(old.source));
}
