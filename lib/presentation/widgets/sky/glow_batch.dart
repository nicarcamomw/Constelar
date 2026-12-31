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

/// A star as a lens sees it: a hot core in a soft halo, with four thin
/// spikes of light (diffraction). Baked once, at [GlowSprite.side].
abstract final class StarSprite {
  static ui.Image? _image;

  static ui.Image get image => _image ??= _bake();

  static ui.Image _bake() {
    const side = GlowSprite.side, r = side / 2;
    const c = Offset(r, r);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawCircle(
      c,
      r * 0.55,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r * 0.55,
          const [Color(0x66FFFFFF), Color(0x14FFFFFF), Color(0x00FFFFFF)],
          const [0, 0.4, 1],
        ),
    );
    // The spikes: long and hair-thin across, short and fading up and down.
    for (final (along, len) in [(true, 1.0), (false, 0.8)]) {
      final rect = along
          ? Rect.fromCenter(center: c, width: side * len, height: 2.2)
          : Rect.fromCenter(center: c, width: 2.2, height: side * len);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            along ? rect.centerLeft : rect.topCenter,
            along ? rect.centerRight : rect.bottomCenter,
            const [Color(0x00FFFFFF), Color(0xB3FFFFFF), Color(0x00FFFFFF)],
            const [0, 0.5, 1],
          ),
      );
    }
    canvas.drawCircle(
      c,
      r * 0.16,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r * 0.16,
          const [Color(0xFFFFFFFF), Color(0xCCFFFFFF), Color(0x00FFFFFF)],
          const [0, 0.45, 1],
        ),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side.toInt(), side.toInt());
    picture.dispose();
    return image;
  }
}

/// Dust out of focus, close to the eye: a soft disc whose rim is a touch
/// brighter than its middle, the way a lens draws a speck of light.
abstract final class BokehSprite {
  static ui.Image? _image;

  static ui.Image get image => _image ??= _bake();

  static ui.Image _bake() {
    const side = GlowSprite.side, r = side / 2;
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
            Color(0x47FFFFFF),
            Color(0x5CFFFFFF),
            Color(0x85FFFFFF),
            Color(0x00FFFFFF),
          ],
          const [0, 0.6, 0.8, 1],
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
  GlowBatch(this.length, {bool additive = true, this.sprite})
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

  /// How many particles the batch holds.
  final int length;

  /// The picture stamped for each ([GlowSprite]'s if not given). It must be
  /// [GlowSprite.side] square.
  final ui.Image Function()? sprite;

  final Float32List _transforms;
  final Float32List _rects;
  final Int32List _colors;
  final Paint _paint;

  /// Places particle [i] at ([x], [y]) with [radius] (the glow's edge) and
  /// [rgb] at [alpha] 0..1. A radius or alpha of 0 hides it.
  void set(int i, double x, double y, double radius, int rgb, double alpha) {
    // Never of no size at all: a stamp scaled to nothing takes every one
    // after it with it. Hidden, it's a speck of no light.
    if (radius < 0.5) {
      if (radius <= 0) alpha = 0;
      radius = 0.5;
    }
    final scale = radius * 2 / GlowSprite.side;
    final o = i * 4;
    _transforms[o] = scale;
    _transforms[o + 1] = 0;
    _transforms[o + 2] = x - radius;
    _transforms[o + 3] = y - radius;
    final a = (alpha.clamp(0.0, 1.0) * 255).round();
    _colors[i] = (a << 24) | (rgb & 0xFFFFFF);
  }

  /// Draws them all, or only the first [count].
  void draw(Canvas canvas, [int? count]) {
    final n = count ?? length;
    if (n == 0) return;
    final all = n == length;
    canvas.drawRawAtlas(
      sprite?.call() ?? GlowSprite.image,
      all ? _transforms : Float32List.sublistView(_transforms, 0, n * 4),
      all ? _rects : Float32List.sublistView(_rects, 0, n * 4),
      all ? _colors : Int32List.sublistView(_colors, 0, n),
      BlendMode.modulate,
      null,
      _paint,
    );
  }
}

/// A color's red, green and blue as one int, for [GlowBatch.set].
int rgbOf(Color c) => c.toARGB32() & 0xFFFFFF;

/// A star's core: a small, nearly hard-edged disc, so a star reads as a
/// sharp point of light (what the eye sees in a night sky), not a soft
/// blob. Its halo is drawn apart, faint, with the [GlowSprite].
abstract final class CoreSprite {
  static ui.Image? _image;
  static ui.Image get image => _image ??= _bake();

  static ui.Image _bake() {
    const side = GlowSprite.side, r = side / 2;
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
            Color(0xFFFFFFFF),
            Color(0x66FFFFFF),
            Color(0x00FFFFFF),
          ],
          const [0, 0.42, 0.62, 1],
        ),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(side.toInt(), side.toInt());
    picture.dispose();
    return image;
  }
}

/// Specks of light caught by a shutter: each is a small hard core with a
/// tapering streak behind it, from where it is to where it was a moment ago.
/// What moves fast draws a line, what's still is a point, as in a photograph.
/// Two draw calls however many there are, and no allocation but the mesh.
class CometBatch {
  CometBatch(this.length)
    : _cores = GlowBatch(length, sprite: () => CoreSprite.image),
      _at = Float32List(length * 12),
      _cut = Float32List(length * 12),
      _colors = Int32List(length * 6),
      _order = Uint16List(length * 12) {
    const side = GlowSprite.side;
    // Six corners each: ahead of the head, at the head, at the tail. The
    // glow's own middle is the head, so the light falls off both ways.
    const cut = [0.0, 0.0, 0.0, side, side / 2, 0.0, side / 2, side];
    const tail = [side, 0.0, side, side];
    const order = [0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4];
    for (var i = 0; i < length; i++) {
      _cut
        ..setAll(i * 12, cut)
        ..setAll(i * 12 + 8, tail);
      for (var k = 0; k < 12; k++) {
        _order[i * 12 + k] = i * 6 + order[k];
      }
    }
  }

  final int length;
  final GlowBatch _cores;
  final Float32List _at, _cut;
  final Int32List _colors;
  final Uint16List _order;

  static final _paint = Paint()
    ..blendMode = BlendMode.plus
    ..shader = ui.ImageShader(
      GlowSprite.image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.low,
    );

  /// Speck [i], at [head] and a moment ago at [tail], its core [size] wide
  /// each way, of color [rgb] (its core nearly white) at [alpha] 0..1.
  void set(
    int i,
    Offset head,
    Offset tail,
    double size,
    int rgb,
    double alpha,
  ) {
    final a = (alpha.clamp(0.0, 1.0) * 255).round();
    if (a == 0) return hide(i);
    var way = tail - head;
    final long = way.distance;
    way = long < 0.01 ? const Offset(1, 0) : way / long;
    final wide = size * 2.6;
    final across = Offset(-way.dy, way.dx) * wide;
    final front = head - way * wide, back = tail + way * wide;
    final o = i * 12;
    void corner(int k, Offset p) {
      _at[o + k * 2] = p.dx;
      _at[o + k * 2 + 1] = p.dy;
    }

    corner(0, front - across);
    corner(1, front + across);
    corner(2, head - across);
    corner(3, head + across);
    corner(4, back - across);
    corner(5, back + across);
    _colors.fillRange(i * 6, i * 6 + 6, (a << 24) | rgb);
    final hot =
        0xFF000000 |
        ((((rgb >> 16) & 0xFF) + 2 * 255) ~/ 3 << 16) |
        ((((rgb >> 8) & 0xFF) + 2 * 255) ~/ 3 << 8) |
        (((rgb & 0xFF) + 2 * 255) ~/ 3);
    _cores.set(i, head.dx, head.dy, size, hot, alpha);
  }

  void hide(int i) {
    _colors.fillRange(i * 6, i * 6 + 6, 0);
    _cores.set(i, 0, 0, 0, 0, 0);
  }

  void draw(Canvas canvas) {
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      _at,
      textureCoordinates: _cut,
      colors: _colors,
      indices: _order,
    );
    canvas.drawVertices(mesh, BlendMode.modulate, _paint);
    mesh.dispose();
    _cores.draw(canvas);
  }
}
