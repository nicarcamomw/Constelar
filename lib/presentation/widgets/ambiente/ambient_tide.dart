import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../sky/glow_batch.dart';

/// What each world brings with its wave as it opens over the other: toward
/// Sunny the day breaks (the old night warms ahead of the rim, light floods
/// in behind it in long rays, embers rise off it); toward Tsuki night falls
/// (a shade goes ahead over the old day, and the stars light one by one as
/// the rim passes over them).
///
/// One mesh and two or three atlas calls on a frame, from buffers made
/// once: no gradient over the screen, no layer.
abstract final class AmbientTide {
  /// Painted under the rim: [r] is where it is now, out of [reach], at [v]
  /// (0..1) of the opening, which was let go of at [after] (0 if touched).
  static void paint(
    Canvas canvas,
    Size size,
    Ambiente to, {
    required Offset origin,
    required double reach,
    required double v,
    double after = 0,
  }) {
    // Grown from where it sets off, never there at once.
    final grown = ((v - after) * 6).clamp(0.0, 1.0);
    final fade = grown * math.pow(1 - v, 0.36).toDouble();
    if (fade <= 0) return;
    switch (to) {
      case Ambiente.sunny:
        _dawn(canvas, origin, reach * v, v, fade);
        _embers(canvas, origin, reach, v, after);
      case Ambiente.tsuki:
        _dusk(canvas, origin, reach * v, fade);
        _stars(canvas, size, origin, reach, v, after);
    }
  }

  // ── The light and the shade ──

  static const _around = 120;

  /// Each ring of the day's light: how far from the rim, its color, how
  /// strong, and how much the rays part it.
  static const _day = [
    (170.0, SunnyColors.alba, 0.0, 0.0),
    (70.0, SunnyColors.alba, 0.10, 0.15),
    (14.0, SunnyColors.solDeep, 0.24, 0.25),
    (0.0, SunnyColors.corazon, 0.46, 0.3),
    (-40.0, SunnyColors.sol, 0.38, 0.55),
    (-150.0, SunnyColors.sol, 0.27, 0.85),
    (-330.0, SunnyColors.solDeep, 0.15, 1.0),
    (-560.0, SunnyColors.solDeep, 0.0, 1.0),
  ];

  /// The night's shade, only ahead of the rim: behind it, the night itself.
  static const _shade = Color(0xFF030716);
  static const _night = [(330.0, 0.0), (180.0, 0.22), (70.0, 0.5), (0.0, 0.68)];

  /// How bright each way out from the origin is: a few long rays among
  /// fainter ones. It ends as it starts.
  static final _rays = () {
    final rnd = math.Random(23);
    final rays = [
      for (var i = 0; i < 15; i++)
        (
          at: (i + rnd.nextDouble() * 0.7) / 15 * _around,
          wide: 1.1 + rnd.nextDouble() * 2.2,
          light: 0.45 + rnd.nextDouble() * 0.55,
        ),
    ];
    return Float32List.fromList([
      for (var i = 0; i < _around; i++)
        rays.fold(0.0, (most, ray) {
          var d = (i - ray.at).abs();
          d = math.min(d, _around - d);
          return math.max(
            most,
            ray.light * math.exp(-d * d / (ray.wide * ray.wide)),
          );
        }),
    ]);
  }();

  static final _most = math.max(_day.length, _night.length);
  static final _at = Float32List(_most * _around * 2);
  static final _tint = Int32List(_most * _around);
  static final _dayOrder = _ringsOf(_day.length);
  static final _nightOrder = _ringsOf(_night.length);
  static final _light = Paint()..blendMode = BlendMode.plus;
  static final _dark = Paint();

  static Uint16List _ringsOf(int rings) {
    final order = Uint16List((rings - 1) * _around * 6);
    var k = 0;
    for (var ring = 0; ring < rings - 1; ring++) {
      for (var i = 0; i < _around; i++) {
        final a = ring * _around + i, b = ring * _around + (i + 1) % _around;
        for (final p in [a, b, a + _around, b, b + _around, a + _around]) {
          order[k++] = p;
        }
      }
    }
    return order;
  }

  static void _ring(int ring, Offset o, double out, double turn) {
    var k = ring * _around * 2;
    for (var i = 0; i < _around; i++) {
      final a = turn + i * 2 * math.pi / _around;
      _at[k++] = o.dx + math.cos(a) * out;
      _at[k++] = o.dy + math.sin(a) * out;
    }
  }

  static void _mesh(Canvas canvas, int rings, Uint16List order, Paint paint) {
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_at, 0, rings * _around * 2),
      colors: Int32List.sublistView(_tint, 0, rings * _around),
      indices: order,
    );
    canvas.drawVertices(mesh, BlendMode.dst, paint);
    mesh.dispose();
  }

  static void _dawn(Canvas canvas, Offset o, double r, double v, double fade) {
    for (final (ring, (off, color, strong, parted)) in _day.indexed) {
      // The rays turn a little as they reach out.
      _ring(ring, o, math.max(0, r + off), 0.22 * v);
      final rgb = rgbOf(color);
      for (var i = 0; i < _around; i++) {
        final a = strong * fade * (1 - parted + parted * _rays[i] * 1.5);
        _tint[ring * _around + i] =
            ((a.clamp(0.0, 1.0) * 255).round() << 24) | rgb;
      }
    }
    _mesh(canvas, _day.length, _dayOrder, _light);
  }

  static void _dusk(Canvas canvas, Offset o, double r, double fade) {
    final rgb = rgbOf(_shade);
    for (final (ring, (off, strong)) in _night.indexed) {
      _ring(ring, o, r + off, 0);
      final argb = ((strong * fade * 255).round() << 24) | rgb;
      _tint.fillRange(ring * _around, (ring + 1) * _around, argb);
    }
    _mesh(canvas, _night.length, _nightOrder, _dark);
  }

  // ── What each leaves behind ──

  /// Embers the day sheds: born on the rim, then rising as they cool.
  static final _shed = () {
    final rnd = math.Random(17);
    return List.generate(
      34,
      (_) => (
        angle: rnd.nextDouble() * math.pi * 2,
        born: 0.05 + rnd.nextDouble() * 0.68,
        life: 0.2 + rnd.nextDouble() * 0.18,
        rise: 26 + rnd.nextDouble() * 54,
        sway: (rnd.nextDouble() - 0.5) * 26,
        size: 0.7 + rnd.nextDouble() * 1.1,
      ),
    );
  }();
  static final _emberGlows = GlowBatch(_shed.length);
  static final _emberCores = GlowBatch(
    _shed.length,
    sprite: () => CoreSprite.image,
  );

  static void _embers(
    Canvas canvas,
    Offset o,
    double reach,
    double v,
    double after,
  ) {
    for (final (i, e) in _shed.indexed) {
      final age = (v - e.born) / e.life;
      if (age <= 0 || age >= 1 || e.born < after) {
        _emberGlows.set(i, 0, 0, 0, 0, 0);
        _emberCores.set(i, 0, 0, 0, 0, 0);
        continue;
      }
      final x =
          o.dx +
          math.cos(e.angle) * reach * e.born +
          e.sway * math.sin(age * math.pi * 0.8);
      final y =
          o.dy + math.sin(e.angle) * reach * e.born - e.rise * age * (2 - age);
      final a = math.sin(math.pi * math.pow(age, 0.6)) * (1 - age * 0.3);
      final rgb = rgbOf(
        Color.lerp(SunnyColors.corazon, SunnyColors.solDeep, age)!,
      );
      _emberGlows.set(i, x, y, e.size * 6.5, rgb, 0.55 * a);
      _emberCores.set(i, x, y, e.size * 1.5, rgb, 0.95 * a);
    }
    _emberGlows.draw(canvas);
    _emberCores.draw(canvas);
  }

  /// The stars that light as the night passes over them: spread over the
  /// screen, one to each patch of it so none is left empty.
  static const _across = 6, _down = 9;
  static final _lit = () {
    final rnd = math.Random(41);
    return [
      for (var row = 0; row < _down; row++)
        for (var col = 0; col < _across; col++)
          (
            x: (col + 0.12 + rnd.nextDouble() * 0.76) / _across,
            y: (row + 0.12 + rnd.nextDouble() * 0.76) / _down,
            size: 0.9 + math.pow(rnd.nextDouble(), 2.0).toDouble() * 1.7,
            life: 0.3 + rnd.nextDouble() * 0.28,
            warm: rnd.nextDouble() < 0.2,
          ),
    ];
  }();
  static final _starGlows = GlowBatch(_lit.length);
  static final _starCores = GlowBatch(
    _lit.length,
    sprite: () => CoreSprite.image,
  );
  static final _starSpikes = GlowBatch(
    _lit.length,
    sprite: () => StarSprite.image,
  );

  static void _stars(
    Canvas canvas,
    Size size,
    Offset o,
    double reach,
    double v,
    double after,
  ) {
    for (final (i, s) in _lit.indexed) {
      final x = s.x * size.width, y = s.y * size.height;
      final born = (Offset(x, y) - o).distance / reach;
      final age = (v - born) / s.life;
      if (age <= 0 || age >= 1 || born < after) {
        _starGlows.set(i, 0, 0, 0, 0, 0);
        _starCores.set(i, 0, 0, 0, 0, 0);
        _starSpikes.set(i, 0, 0, 0, 0, 0);
        continue;
      }
      // Struck at once, then dying down to where the sky's own stars are,
      // with a flicker on the way.
      final struck = math.min(1.0, age / 0.12);
      final a =
          struck *
          math.pow(1 - age, 1.25) *
          (0.86 + 0.14 * math.sin(age * 26 + i)) *
          math.min(1.0, (1 - v) * 14);
      final rgb = s.warm ? 0xFFE3BE : 0xBFD6FF;
      _starGlows.set(i, x, y, s.size * 9, rgb, 0.5 * a);
      _starCores.set(i, x, y, s.size * 1.7, 0xFFFFFF, a);
      _starSpikes.set(i, x, y, s.size * (7 + 11 * (1 - age)), rgb, 0.9 * a);
    }
    _starGlows.draw(canvas);
    _starSpikes.draw(canvas);
    _starCores.draw(canvas);
  }
}
