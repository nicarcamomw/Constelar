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
  });

  final CustomPainter painter;

  /// How far, in logical pixels, the painter's glows reach past its box:
  /// kept in the picture instead of cut at the edge.
  final double bleed;

  /// At most this many pixels per logical pixel: soft skies don't need
  /// the screen's full density.
  final double maxScale;

  @override
  State<BakedPaint> createState() => _BakedPaintState();
}

class _BakedPaintState extends State<BakedPaint> {
  final _bake = _Bake();

  @override
  void dispose() {
    _bake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = math.min(
      MediaQuery.devicePixelRatioOf(context),
      widget.maxScale,
    );
    return CustomPaint(
      painter: _BakedPainter(widget.painter, scale, widget.bleed, _bake),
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
  _BakedPainter(this.source, this.scale, this.bleed, this.bake);

  final CustomPainter source;
  final double scale;
  final double bleed;
  final _Bake bake;

  static final _paint = Paint()..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    final image = bake.imageFor(source, size, scale, bleed);
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(-bleed, -bleed, image.width / scale, image.height / scale),
      _paint,
    );
  }

  @override
  bool shouldRepaint(_BakedPainter old) =>
      old.scale != scale ||
      old.bleed != bleed ||
      old.bake != bake ||
      (!identical(old.source, source) && source.shouldRepaint(old.source));
}
