import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// A soft white dot, baked once for the whole app and stamped many times.
abstract final class GlowSprite {
  /// The sprite's side, in pixels. Stamps scale it to any radius.
  static const double side = 64;

  static ui.Image? _image;

  static ui.Image get image => _image ??= _bake();

  static ui.Image _bake() {
    const r = side / 2;
    const c = Offset(r, r);
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r,
          const [
            Color(0xFFFFFFFF),
            Color(0x8CFFFFFF),
            Color(0x1FFFFFFF),
            Color(0x00FFFFFF),
          ],
          const [0, 0.16, 0.5, 1],
        ),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side.toInt(), side.toInt());
    picture.dispose();
    return image;
  }
}

/// Glowing particles drawn in a single atlas call, with no allocation per
/// frame: the buffers are made once, at the batch's fixed size, and only
/// their numbers change.
///
/// Each particle is the [GlowSprite] scaled to its radius and tinted with its
/// color; with [additive] the light adds up where particles cross, like real
/// light on a dark sky.
class GlowBatch {
  GlowBatch(this.length, {bool additive = true})
    : _transforms = Float32List(length * 4),
      _rects = Float32List(length * 4),
      _colors = Int32List(length),
      _paint = Paint()
        ..filterQuality = FilterQuality.low
        ..blendMode = additive ? BlendMode.plus : BlendMode.srcOver {
    for (var i = 0; i < length; i++) {
      _rects[i * 4 + 2] = GlowSprite.side;
      _rects[i * 4 + 3] = GlowSprite.side;
    }
  }

  /// How many particles the batch holds; all of them are drawn.
  final int length;

  final Float32List _transforms;
  final Float32List _rects;
  final Int32List _colors;
  final Paint _paint;

  /// Places particle [i] at ([x], [y]) with [radius] (the glow's edge) and
  /// [rgb] at [alpha] 0..1. A radius or alpha of 0 hides it.
  void set(int i, double x, double y, double radius, int rgb, double alpha) {
    final scale = radius * 2 / GlowSprite.side;
    final o = i * 4;
    _transforms[o] = scale;
    _transforms[o + 1] = 0;
    _transforms[o + 2] = x - radius;
    _transforms[o + 3] = y - radius;
    final a = (alpha.clamp(0.0, 1.0) * 255).round();
    _colors[i] = (a << 24) | (rgb & 0xFFFFFF);
  }

  void draw(Canvas canvas) {
    if (length == 0) return;
    canvas.drawRawAtlas(
      GlowSprite.image,
      _transforms,
      _rects,
      _colors,
      BlendMode.modulate,
      null,
      _paint,
    );
  }
}

/// A color's red, green and blue as one int, for [GlowBatch.set].
int rgbOf(Color c) => c.toARGB32() & 0xFFFFFF;
