import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../perf/lab.dart';
import '../sky/glow_batch.dart';

/// What each world brings with its wave as it opens over the other: toward
/// Sunny the day breaks (the old night warms ahead of the rim, light floods
/// in behind it in long rays); toward Tsuki night falls (a shade goes ahead
/// over the old day). Either way the rim stirs the dust of the sky it
/// brings: fine grains in wisps, swept along and left curling behind it.
///
/// Two meshes on a frame, from buffers made once: no gradient over the
/// screen, no layer.
abstract final class AmbientTide {
  /// Its dust and its rays, worked out ahead of the first wave: never on
  /// the touch that opens it.
  static void warm() {
    _dust;
    _rays;
    _quads;
    _stamp;
  }

  /// How much of the wave is left at [v]: whole across the screen, down
  /// only as it goes through its far edge. Fading from halfway, it reached
  /// the bottom as a bare cut between the two worlds.
  static double held(double v) => 1 - math.pow(v, 11).toDouble();

  /// Painted under the rim: [r] is where it is now, out of [reach], at [v]
  /// (0..1) of the opening, which was let go of at [after] (0 if touched);
  /// the night's shade left out if it's [shaded] already. The day shines out of
  /// the [drop] the wave is born as, if it's one.
  static void paint(
    Canvas canvas,
    Size size,
    Ambiente to, {
    required Offset origin,
    required double reach,
    required double v,
    double after = 0,
    bool shaded = false,
    ({double ball, double fall, double past})? drop,
  }) {
    // Grown from where it sets off, never there at once.
    final grown = ((v - after) * 14).clamp(0.0, 1.0);
    final fade = grown * math.pow(1 - v, 0.36).toDouble();
    if (fade <= 0) return;
    if (!Lab.unlit) {
      switch (to) {
        case Ambiente.sunny:
          _dawn(
            canvas,
            origin + Offset(0, drop?.fall ?? 0),
            drop?.ball ?? reach * v,
            v,
            fade,
            grown * held(v),
            drop == null ? null : reach * v,
          );
        case Ambiente.tsuki:
          if (!shaded) _dusk(canvas, origin, reach * v, grown * held(v));
      }
    }
    if (Lab.dustless) return;
    _stir(canvas, size, origin, reach, v, after, to, near: drop == null);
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
    (-90.0, SunnyColors.sol, 0.325, 0.7),
    (-150.0, SunnyColors.sol, 0.27, 0.85),
    (-230.0, SunnyColors.sol, 0.217, 0.92),
    (-330.0, SunnyColors.solDeep, 0.15, 1.0),
    (-560.0, SunnyColors.solDeep, 0.0, 1.0),
  ];

  /// The same with a liquid, which has a light of its own ahead of it: half
  /// as wide, for all of it is added over the whole screen on every frame,
  /// and its far ends were too faint to be seen.
  static const _liquidDay = [
    (44.0, SunnyColors.alba, 0.0, 0.0),
    (14.0, SunnyColors.solDeep, 0.22, 0.25),
    (0.0, SunnyColors.corazon, 0.46, 0.3),
    (-40.0, SunnyColors.sol, 0.38, 0.55),
    (-90.0, SunnyColors.sol, 0.325, 0.7),
    (-150.0, SunnyColors.sol, 0.26, 0.85),
    (-230.0, SunnyColors.sol, 0.16, 0.92),
    (-340.0, SunnyColors.solDeep, 0.0, 1.0),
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
  static final _liquidOrder = _ringsOf(_liquidDay.length);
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

  static double _ease(double x) {
    final t = x.clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  static void _dawn(
    Canvas canvas,
    Offset o,
    double r,
    double v,
    double fade,
    double edge,
    double? liquid,
  ) {
    final day = liquid == null ? _day : _liquidDay;
    for (final (ring, (off, color, strong, parted)) in day.indexed) {
      // From a liquid the light lies along its edge, and parts into rays only
      // there: none run together where it was touched, a star left behind it
      // that moved as the drop opened.
      final out = math.max(0.0, r + off);
      final close = liquid == null
          ? 1.0
          : _ease(out / 420) * _ease((liquid - 240) / 220);
      final lit = liquid == null || off > -40
          ? strong
          : strong * (0.3 + 0.7 * _ease(out / 300));
      final apart = parted * close;
      // The rays turn a little as they reach out.
      _ring(ring, o, out, 0.22 * v);
      final rgb = rgbOf(color);
      for (var i = 0; i < _around; i++) {
        final a =
            lit *
            (off >= -40 ? edge : fade) *
            (1 - apart + apart * _rays[i] * 1.5);
        _tint[ring * _around + i] =
            ((a.clamp(0.0, 1.0) * 255).round() << 24) | rgb;
      }
    }
    _mesh(
      canvas,
      day.length,
      liquid == null ? _dayOrder : _liquidOrder,
      _light,
    );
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

  // ── The dust ──

  /// Grains of dust, and the soft clouds of it they thicken into.
  static const _grains = 2400, _clouds = 22, _all = _grains + _clouds;

  /// Where each lies, as fractions of the screen, and what it's like.
  /// Gathered in wisps, as real dust is: thick here, none there.
  ///
  /// All in one flat list, [_told] numbers each: thousands are read on every
  /// frame of a wave.
  static const _told = 7;
  static final _dust = () {
    final rnd = math.Random(7);
    // Smooth noise over the screen, two sizes of it.
    final waves = [
      for (var i = 0; i < 7; i++)
        (
          x: (rnd.nextDouble() - 0.5) * (i < 4 ? 14 : 30),
          y: (rnd.nextDouble() - 0.5) * (i < 4 ? 26 : 52),
          at: rnd.nextDouble() * 2 * math.pi,
          most: i < 4 ? 1.0 : 0.55,
        ),
    ];
    double thick(double x, double y) {
      var sum = 0.0;
      for (final w in waves) {
        sum += w.most * math.sin(w.x * x + w.y * y + w.at);
      }
      // Bright where the waves cross zero: threads, not blots.
      return math.exp(-sum * sum * 3.2);
    }

    final all = Float32List(_all * _told);
    for (var i = 0; i < _all; i++) {
      final cloud = i >= _grains;
      var x = 0.0, y = 0.0;
      for (var tries = 0; tries < 16; tries++) {
        x = rnd.nextDouble() * 1.08 - 0.04;
        y = rnd.nextDouble() * 1.04 - 0.02;
        if (rnd.nextDouble() < 0.012 + thick(x, y)) break;
      }
      // Most of it is fine and faint; a grain in twenty catches light.
      final near = math.pow(rnd.nextDouble(), 5).toDouble();
      final tint = rnd.nextDouble();
      all.setAll(i * _told, [
        x,
        y,
        // Its size, how bright, and how long it lives once stirred.
        cloud ? 26 + rnd.nextDouble() * 34 : 1.35 + near * 3.4,
        cloud
            ? 0.13 + rnd.nextDouble() * 0.1
            : 0.36 + rnd.nextDouble() * 0.34 + near * 0.3,
        cloud ? 0.42 + rnd.nextDouble() * 0.2 : 0.3 + rnd.nextDouble() * 0.36,
        // How far it's carried: the nearer, the further.
        14 + rnd.nextDouble() * 26 + near * 44,
        // Which of its world's tints. Its clouds never white: the light of
        // the sky they're in.
        (cloud ? 2 + (tint * 2).floor() : (tint * tint * 4).floor()).toDouble(),
      ]);
    }
    return all;
  }();

  /// Each one's way out from the origin and when the rim reaches it: worked
  /// out once for a wave.
  static final _ways = Float32List(_all * 3);
  static (Size, Offset, double)? _waysFor;

  static final _corners = Float32List(_all * 8);
  static final _cut = Float32List(_all * 8);
  static final _shades = Int32List(_all * 4);
  static final _quads = () {
    final order = Uint16List(_all * 6);
    for (var i = 0, k = 0; i < _all; i++) {
      for (final p in const [0, 1, 2, 2, 1, 3]) {
        order[k++] = i * 4 + p;
      }
    }
    return order;
  }();

  /// The one soft grain all are stamped from.
  static final _stamp = Paint()
    ..blendMode = BlendMode.plus
    ..shader = ui.ImageShader(
      GlowSprite.image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      // Mostly drawn far smaller than it is.
      filterQuality: FilterQuality.medium,
    );

  static const _moondust = [0xFFFFFF, 0xCFE0FF, 0x8FBBFF, 0xA99BFF];
  static const _sundust = [0xFFF6E2, 0xFFD58A, 0xFFA04D, 0xFF8E86];

  /// The rim goes through the dust: each grain is swept out with it, drawn
  /// long by its speed, then left behind to curl away and go out.
  static void _stir(
    Canvas canvas,
    Size size,
    Offset o,
    double reach,
    double v,
    double after,
    Ambiente to, {
    required bool near,
  }) {
    if (_waysFor != (size, o, reach)) {
      _waysFor = (size, o, reach);
      for (var i = 0; i < _all; i++) {
        final way =
            Offset(
              _dust[i * _told] * size.width,
              _dust[i * _told + 1] * size.height,
            ) -
            o;
        final far = math.max(way.distance, 1.0);
        _ways[i * 3] = way.dx / far;
        _ways[i * 3 + 1] = way.dy / far;
        _ways[i * 3 + 2] = far / reach;
      }
    }
    final sunny = to == Ambiente.sunny;
    final tints = sunny ? _sundust : _moondust;
    final end = math.min(1.0, (1 - v) * 9);
    const side = GlowSprite.side;
    final dust = _dust, ways = _ways;
    var n = 0;
    // The soft clouds of it go unseen in the liquid day's own light.
    final all = sunny && !near ? _grains : _all;
    for (var i = 0; i < all; i++) {
      final born = ways[i * 3 + 2];
      if (born < after || born >= v) continue;
      final d = i * _told;
      final age = (v - born) / dust[d + 4];
      if (age >= 1) continue;
      final left = 1 - age;
      final cloud = i >= _grains;
      final fx = dust[d], fy = dust[d + 1], carried = dust[d + 5];
      // Swept off at the rim's pace, slowing at once.
      final slowed = 1 - left * left * left;
      final wx = ways[i * 3], wy = ways[i * 3 + 1];
      final out = carried * slowed;
      // Curling aside as it slows: its neighbours much the same way.
      final curl =
          math.sin(fx * 9 + fy * 13 + age * 2.6) * carried * 0.55 * slowed;
      final x = fx * size.width + wx * out - wy * curl;
      final y =
          fy * size.height +
          wy * out +
          wx * curl -
          // Warm air rises.
          (sunny ? 22 * age * age : 0);
      // Along its way, longer the faster it goes.
      final long = cloud ? 1.0 : 1 + 2.2 * left * left * left * left;
      final half = dust[d + 2] * (cloud ? 0.7 + 0.5 * slowed : 1);
      final ax = wx * half * long, ay = wy * half * long;
      final bx = -wy * half, by = wx * half;
      final lit =
          dust[d + 3] *
          math.min(1.0, age * 11) *
          left *
          (cloud ? 1 : 0.8 + 0.2 * math.sin(i + age * 11)) *
          // None by a drop: it's the wave that stirs it.
          (near ? 1 : math.min(1.0, math.pow(born * reach / 300, 3))) *
          end;
      if (lit < 0.004) continue;
      final k = n * 8;
      _corners[k] = x - ax - bx;
      _corners[k + 1] = y - ay - by;
      _corners[k + 2] = x + ax - bx;
      _corners[k + 3] = y + ay - by;
      _corners[k + 4] = x - ax + bx;
      _corners[k + 5] = y - ay + by;
      _corners[k + 6] = x + ax + bx;
      _corners[k + 7] = y + ay + by;
      _cut[k] = 0;
      _cut[k + 1] = 0;
      _cut[k + 2] = side;
      _cut[k + 3] = 0;
      _cut[k + 4] = 0;
      _cut[k + 5] = side;
      _cut[k + 6] = side;
      _cut[k + 7] = side;
      final tint = tints[dust[d + 6].toInt()];
      final argb = ((math.min(1.0, lit) * 255).round() << 24) | tint;
      _shades.fillRange(n * 4, n * 4 + 4, argb);
      n++;
    }
    if (n == 0) return;
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_corners, 0, n * 8),
      textureCoordinates: Float32List.sublistView(_cut, 0, n * 8),
      colors: Int32List.sublistView(_shades, 0, n * 4),
      indices: Uint16List.sublistView(_quads, 0, n * 6),
    );
    canvas.drawVertices(mesh, BlendMode.modulate, _stamp);
    mesh.dispose();
  }
}
