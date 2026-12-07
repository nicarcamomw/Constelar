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
  const BakedPaint({super.key, required this.painter, this.maxScale = 2});

  final CustomPainter painter;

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
    return CustomPaint(painter: _BakedPainter(widget.painter, scale, _bake));
  }
}

class _Bake {
  ui.Image? image;
  Size? size;
  double? scale;
  CustomPainter? source;

  ui.Image? imageFor(CustomPainter painter, Size s, double k) {
    if (s.isEmpty) return null;
    final fresh =
        image != null &&
        s == size &&
        k == scale &&
        (identical(painter, source) || !painter.shouldRepaint(source!));
    if (fresh) return image;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(k);
    painter.paint(canvas, s);
    final picture = recorder.endRecording();
    final next = picture.toImageSync(
      (s.width * k).ceil(),
      (s.height * k).ceil(),
    );
    picture.dispose();
    image?.dispose();
    image = next;
    size = s;
    scale = k;
    source = painter;
    return next;
  }

  void dispose() {
    image?.dispose();
    image = null;
  }
}

class _BakedPainter extends CustomPainter {
  _BakedPainter(this.source, this.scale, this.bake);

  final CustomPainter source;
  final double scale;
  final _Bake bake;

  static final _paint = Paint()..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    final image = bake.imageFor(source, size, scale);
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(0, 0, image.width / scale, image.height / scale),
      _paint,
    );
  }

  @override
  bool shouldRepaint(_BakedPainter old) =>
      old.scale != scale ||
      old.bake != bake ||
      (!identical(old.source, source) && source.shouldRepaint(old.source));
}
