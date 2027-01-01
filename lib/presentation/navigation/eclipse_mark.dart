import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Constelar's eclipse, drawn: the crescent, the sun held in it, their light
/// and a few stars. In logical pixels round the middle of a box of [box], as
/// on the phone's launch screen, sharp at any size.
///
/// The phone draws the same one by itself as the app opens, arriving
/// (`drawable-v31/splash_eclipse.xml`, made with the same numbers by
/// `tool/splash_eclipse.py`): change one, change the other
/// (`launch_mark_test.dart` draws both and compares them). There it already
/// twinkles and breathes, and the app takes it from the very moment it's in.
abstract final class EclipseMark {
  static const box = 288.0;

  static const _moon = Offset(-0.85, -0.12), _moonR = 64.88;
  static const _biteR = 58.99;
  static const _sun = Offset(24.96, -18.54), _sunR = 41.27;

  /// The crescent's two tips.
  static const _top = Offset(-13.53, -63.75), _end = Offset(55.89, 31.35);

  /// Where the sun comes from: behind the crescent, smaller.
  static const _behind = Offset(-35.5, 25.9), _small = 0.72;
  static const _turned = -50 * math.pi / 180;

  static final _crescent = Path()
    ..moveTo(_top.dx, _top.dy)
    ..arcToPoint(
      _end,
      radius: const Radius.circular(_moonR),
      largeArc: true,
      clockwise: false,
    )
    ..arcToPoint(_top, radius: const Radius.circular(_biteR))
    ..close();

  /// Where each star is, its size, and whether it has rays.
  static const _stars = <(double, double, double, bool)>[
    (-70.7, 40.2, 1.25, true),
    (62.0, 45.5, 1.2, true),
    (-63.5, 61.5, 1.0, true),
    (-12.7, -90.6, 0.95, true),
    (46.6, -79.8, 0.75, false),
    (-34.7, -65.0, 1.0, true),
    (-0.3, -74.5, 0.7, false),
    (-12.8, -52.0, 0.75, false),
    (-15.9, 8.6, 0.7, false),
    (71.9, -39.7, 1.05, true),
    (-17.6, 78.4, 0.95, true),
    (24.2, 33.9, 0.8, false),
    (-87.5, 22.7, 0.9, false),
    (-41.1, -73.2, 0.65, false),
    (45.3, -64.7, 0.7, false),
    (73.0, 57.9, 0.7, false),
    (8.1, 90.1, 0.6, false),
    (85.2, -8.7, 0.6, false),
  ];

  static final _moonLight = _lit(_moon, 94, const [
    (0, 0x1A3C78C8),
    (0.5, 0x293C78C8),
    (0.69, 0x703C78C8),
    (0.78, 0x383468B4),
    (0.88, 0x142A569C),
    (1, 0x002A569C),
  ]);
  static final _sunLight = _lit(_sun, 64, const [
    (0, 0x99FFA834),
    (0.645, 0x99FFA834),
    (0.72, 0x52F5962A),
    (0.83, 0x1FE0801E),
    (1, 0x00D07018),
  ]);
  static final _moonFill = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(-10, -60),
      const Offset(-26, 62),
      const [Color(0xFFFDFDFC), Color(0xFFDCDAE2), Color(0xFFC0C8D2)],
      const [0, 0.55, 1],
    );
  static final _sunFill = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(52, -46),
      const Offset(-2, 9),
      const [Color(0xFFFFCD5E), Color(0xFFFABC54), Color(0xFFE78F2C)],
      const [0, 0.45, 1],
    );

  static Paint _lit(Offset at, double radius, List<(double, int)> stops) =>
      Paint()
        ..shader = ui.Gradient.radial(
          at,
          radius,
          [for (final (_, c) in stops) Color(c)],
          [for (final (s, _) in stops) s],
        );

  /// The sun lights up as it fits in: white hot, its light past its edge.
  static final _sunHot = _lit(_sun, 66, const [
    (0, 0x99FFECBE),
    (0.58, 0x99FFECBE),
    (0.7, 0x57FFCE78),
    (1, 0x00FFB040),
  ]);

  /// The light that opens out from it then, gold first and the moon's blue
  /// after: soft, brightest near its edge.
  static final _ringGold = _lit(_moon, 94, const [
    (0, 0x00FFE2A6),
    (0.74, 0x00FFE2A6),
    (0.86, 0x1FFFE2A6),
    (0.93, 0x80FFE2A6),
    (1, 0x00FFE2A6),
  ]);
  static final _ringBlue = _lit(_moon, 94, const [
    (0, 0x008CCBFF),
    (0.74, 0x008CCBFF),
    (0.86, 0x1F8CCBFF),
    (0.93, 0x808CCBFF),
    (1, 0x008CCBFF),
  ]);

  static const _glide = Cubic(0.16, 1, 0.3, 1);
  static const _kindle = Cubic(0.4, 0, 0.2, 1);
  static const _run = Cubic(0.45, 0, 0.35, 1);
  static const _open = Curves.easeOutCubic;

  /// When it's all in its place, in milliseconds from the start: from here on
  /// it lives (the lights breathe, the stars twinkle, a light runs along the
  /// crescent), on the phone's launch screen as in the app.
  static const settled = 1000.0;

  /// The last of its arrival (the stars coming to rest) goes on a little
  /// longer, over that life: by now it's over.
  static const _over = 1500.0;

  /// Half of each slow wave, in milliseconds: from its least to its most.
  static const _sunHalf = 1500.0, _moonHalf = 1960.0, _swayHalf = 3500.0;
  static const _sway = 3 * math.pi / 180;

  /// The stars come out of its middle, turning, and go on swaying.
  static const _whirl = -132 * math.pi / 180, _near = 0.25;
  static const _skyHalf = 5500.0, _skySway = 3 * math.pi / 180;
  static double _starHalf(int i) => 700.0 + i * 271 % 900;

  /// A light runs along the crescent's edge from its upper tip to the lower
  /// one, and each tip gleams: it starts there, and there it ends.
  static const _runs = [1150.0, 4550.0, 7950.0];
  static const _runLasts = 950.0, _around = -229.7 * math.pi / 180;
  static const _topGleams = [760.0, 4350.0, 7750.0];
  static const _endGleams = [1950.0, 5350.0, 8750.0];
  static const _gleamUp = 200.0, _gleamLasts = 720.0;

  /// Each star round its middle, rays and all in one: drawn over one another
  /// they'd show through.
  static final _starShapes = [
    for (final (_, _, r, rays) in _stars)
      (rays ? _rays(0, 0, r * 3.6, r * 0.32) : Path())
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
  ];

  static final _gleam = _rays(0, 0, 17, 1.05);
  static final _gleamGlow = _lit(Offset.zero, 13, const [
    (0, 0xE6FFFFFF),
    (0.3, 0x66BFE0FF),
    (1, 0x007FB8FF),
  ]);
  static const _edge = Offset(-13, -61.5);
  static const _lies = -11.2 * math.pi / 180, _long = 1.7, _thin = 0.66;
  static final _edgeGlow = _lit(_edge, 30, const [
    (0, 0xF2BFE2FF),
    (0.35, 0x806FB4FF),
    (1, 0x003C78C8),
  ]);
  static final _edgeWhite = _lit(_edge, 26, const [
    (0, 0xFFFFFFFF),
    (0.4, 0xB3FFFFFF),
    (1, 0x00FFFFFF),
  ]);

  static double _part(double ms, double from, double to, Curve curve) =>
      curve.transform(((ms - from) / (to - from)).clamp(0.0, 1.0));

  /// 0..1 and back, softly, from [settled] on.
  static double _wave(double ms, double half) =>
      ms <= settled ? 0 : (1 - math.cos(math.pi * (ms - settled) / half)) / 2;

  /// Draws it round the origin as it is [ms] after it started to arrive.
  ///
  /// As the app opens ([gone] 0..1) it turns into the body of the world it
  /// opens in: the moon into Tsuki's, or the sun into Sunny's ([into]). With
  /// none in sight it only fades, its light spreading.
  ///
  /// Taken from a picture of it, still ([fromStill]), its arrival has gone by:
  /// at once, its first gleam and its stars would leap.
  static void draw(
    Canvas canvas, {
    required double ms,
    double gone = 0,
    EclipseLanding? into,
    bool fromStill = false,
  }) {
    final now = _Moment(ms, came: fromStill ? math.max(ms, _over) : ms);
    if (into != null && gone > 0) return _become(canvas, now, gone, into);
    final left = (1 - gone * 1.25).clamp(0.0, 1.0);
    if (left == 0) return;
    final spread = 0.5 * gone;
    canvas
      ..save()
      ..scale(1 + 0.08 * gone);
    _drawMoonLight(canvas, now, left, spread);
    _drawStars(canvas, now, left);
    _drawRing(canvas, now, left);
    _drawSunLight(canvas, now, left, spread);
    _drawSun(canvas, now, left);
    _drawMoon(canvas, now, left);
    canvas.restore();
  }

  static void _light(
    Canvas canvas,
    Paint paint,
    Offset at,
    double radius,
    double alpha, [
    double k = 1,
  ]) {
    if (alpha <= 0) return;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(k)
      ..translate(-at.dx, -at.dy)
      ..drawCircle(at, radius, paint..color = _only(alpha))
      ..restore();
  }

  /// For what has its colors already: how much of it is left.
  static Color _only(double alpha) =>
      Color.fromRGBO(0, 0, 0, alpha.clamp(0.0, 1.0));

  static double _lights(_Moment now) => _part(now.ms, 250, 950, _kindle);

  static void _drawMoonLight(
    Canvas canvas,
    _Moment now,
    double left, [
    double spread = 0,
  ]) => _light(
    canvas,
    _moonLight,
    _moon,
    94,
    _lights(now) * (0.8 + 0.2 * _wave(now.ms, _moonHalf)) * left,
    1 + spread,
  );

  /// The stars, one after another, whirling out of its middle to where each
  /// one stays.
  static void _drawStars(Canvas canvas, _Moment now, double left) {
    if (left <= 0) return;
    final ms = now.ms;
    canvas
      ..save()
      ..rotate(
        _whirl * (1 - _part(now.came, 100, _over, _open)) +
            _skySway * _wave(ms, _skyHalf),
      )
      ..scale(_near + (1 - _near) * _part(now.came, 100, 1250, _open));
    for (var i = 0; i < _stars.length; i++) {
      final (x, y, _, _) = _stars[i];
      final on = _part(ms, 120 + i * 18, 360 + i * 18, _kindle);
      if (on == 0) continue;
      final dim = _wave(ms, _starHalf(i));
      canvas
        ..save()
        ..translate(x, y)
        ..scale(1 - 0.3 * dim)
        ..drawPath(
          _starShapes[i],
          Paint()
            ..color = Color.fromRGBO(
              226,
              234,
              255,
              0.95 * on * (1 - 0.75 * dim) * left,
            ),
        )
        ..restore();
    }
    canvas.restore();
  }

  /// The light that opens out as the sun fits in.
  static void _drawRing(Canvas canvas, _Moment now, double left) {
    final ms = now.came;
    if (ms <= 400 || ms >= 1130) return;
    final k = _ringFrom + (1 - _ringFrom) * _part(ms, 430, 1130, _glide);
    final gold =
        _part(ms, 400, 460, _kindle) * (1 - _part(ms, 460, 700, _kindle));
    final blue =
        0.5 *
        _part(ms, 430, 560, _kindle) *
        (1 - _part(ms, 560, 1130, _kindle));
    _light(canvas, _ringGold, _moon, 94, gold * left, k);
    _light(canvas, _ringBlue, _moon, 94, blue * left, k);
  }

  static const _ringFrom = 0.53;

  /// The sun, from behind the crescent to its place in it.
  static void _atSun(Canvas canvas, _Moment now) {
    final rise = _part(now.ms, 60, 950, _glide);
    final away = _behind * (1 - rise);
    canvas
      ..save()
      ..translate(_sun.dx + away.dx, _sun.dy + away.dy)
      ..scale(_small + (1 - _small) * rise)
      ..translate(-_sun.dx, -_sun.dy);
  }

  static void _drawSunLight(
    Canvas canvas,
    _Moment now,
    double left, [
    double spread = 0,
  ]) {
    if (left <= 0) return;
    final breath = _wave(now.ms, _sunHalf);
    _atSun(canvas, now);
    _light(
      canvas,
      _sunLight,
      _sun,
      64,
      _lights(now) * (0.8 + 0.2 * breath) * left,
      1 + 0.05 * breath + spread,
    );
    canvas.restore();
  }

  static void _drawSun(Canvas canvas, _Moment now, double left) {
    if (left <= 0) return;
    _atSun(canvas, now);
    canvas.drawCircle(_sun, _sunR, _sunFill..color = _only(left));
    // White hot as it fits in, cooling to its own gold.
    final hot =
        _part(now.came, 300, 520, _kindle) *
        (1 - _part(now.came, 520, 1150, _kindle)) *
        left;
    if (hot > 0) {
      canvas
        ..drawCircle(_sun, 66, _sunHot..color = _only(hot))
        ..drawCircle(
          _sun,
          _sunR,
          Paint()..color = Color.fromRGBO(255, 248, 228, 0.62 * hot),
        );
    }
    canvas.restore();
  }

  /// The crescent, turning into place.
  static void _atMoon(Canvas canvas, _Moment now) => canvas
    ..save()
    ..translate(_moon.dx, _moon.dy)
    ..rotate(
      _turned * (1 - _part(now.ms, 0, 900, _glide)) +
          _sway * _wave(now.ms, _swayHalf),
    )
    ..translate(-_moon.dx, -_moon.dy);

  static void _drawMoon(Canvas canvas, _Moment now, double left) {
    if (left <= 0) return;
    final ms = now.ms;
    _atMoon(canvas, now);
    final run = _during(ms, _runs, _runLasts);
    final seen = run == null
        ? 0.0
        : math.min(run / 0.2, (1 - run) / 0.2).clamp(0.0, 1.0) * left;
    void along(Paint paint, double r) {
      canvas
        ..save()
        ..translate(_moon.dx, _moon.dy)
        ..rotate(_around * _run.transform(run!))
        ..translate(-_moon.dx, -_moon.dy)
        // Long along the edge, thin across it.
        ..translate(_edge.dx, _edge.dy)
        ..rotate(_lies)
        ..scale(_long, _thin)
        ..translate(-_edge.dx, -_edge.dy)
        ..drawCircle(_edge, r, paint..color = _only(seen))
        ..restore();
    }

    if (seen > 0) along(_edgeGlow, 30);
    canvas.drawPath(_crescent, _moonFill..color = _only(left));
    if (seen > 0) {
      canvas
        ..save()
        ..clipPath(_crescent);
      along(_edgeWhite, 26);
      canvas.restore();
    }
    for (final (at, starts) in const [(_top, _topGleams), (_end, _endGleams)]) {
      final g = _during(ms, starts, _gleamLasts);
      if (g == null || g == 0) continue;
      // The first is of its arrival.
      if (now.came > ms && ms < _topGleams.first + _gleamLasts) continue;
      final t = g * _gleamLasts;
      final k = t < _gleamUp
          ? _kindle.transform(t / _gleamUp)
          : 1 - _kindle.transform((t - _gleamUp) / (_gleamLasts - _gleamUp));
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(k)
        ..drawCircle(Offset.zero, 13, _gleamGlow..color = _only(left))
        ..drawPath(_gleam, Paint()..color = Color.fromRGBO(255, 255, 255, left))
        ..restore();
    }
    canvas.restore();
  }

  /// A body of Inicio's for the eclipse to turn into: a picture of it
  /// ([look], [radius] wide from its middle, in its own pixels), laid where
  /// the eclipse has its moon or its [sun].
  static Paint face(ui.Image look, double radius, {required bool sun}) {
    final (at, r) = sun ? (_sun, _sunR) : (_moon, _moonR);
    final k = r / radius;
    return Paint()
      ..shader = ui.ImageShader(
        look,
        TileMode.clamp,
        TileMode.clamp,
        Float64List.fromList([
          ...[k, 0, 0, 0],
          ...[0, k, 0, 0],
          ...[0, 0, 1, 0],
          ...[at.dx - look.width / 2 * k, at.dy - look.height / 2 * k, 0, 1],
        ]),
        filterQuality: FilterQuality.low,
      );
  }

  /// From here on the body on Inicio is the one seen, whole: the void has
  /// cleared, and its picture goes.
  static const _there = 0.94;

  static double _in(double gone, double from, double to, [Curve? curve]) =>
      _part(gone, from, to, curve ?? Curves.easeInOut);

  /// Its moon and the real one become one on the way up, or its sun and the
  /// real sun: by the time it's there it's the one on Inicio, and never one
  /// over the other. What's of the other world only goes out.
  static void _become(
    Canvas canvas,
    _Moment now,
    double gone,
    EclipseLanding into,
  ) {
    final (from, r) = into.sun ? (_sun, _sunR) : (_moon, _moonR);
    final way = _in(gone, 0, 0.6, Curves.easeInOutCubic);
    final at = Offset.lerp(from, into.center, way)!;
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(1 + (into.radius / r - 1) * way)
      ..translate(-from.dx, -from.dy);
    (into.sun ? _becomeSun : _becomeMoon)(canvas, now, gone, into.face);
    canvas.restore();
  }

  /// A light crosses her from her lit side: behind it she's the real one,
  /// ahead of it still the eclipse's.
  static void _becomeMoon(Canvas canvas, _Moment now, double gone, Paint face) {
    const r = _moonR, far = r * 3.2;
    final from = _moon - const Offset(0.808, -0.59) * (r * 1.5);
    final crossed = _in(gone, 0.06, 0.66, Curves.easeInOutSine);
    final front = (0.36 + 2.55 * crossed) * r / far;
    Paint ahead(Color color) => Paint()
      ..shader = ui.Gradient.radial(
        from,
        far,
        [color.withValues(alpha: 0), color],
        [math.max(0, front - 0.13), math.min(1, front + 0.13)],
      );

    final there = 1 - _in(gone, _there, 1);
    canvas.drawCircle(
      _moon,
      r,
      face..color = _only(_in(gone, 0, 0.04) * there),
    );
    if (crossed < 1) canvas.drawCircle(_moon, r, ahead(_dark));
    _drawMoonLight(canvas, now, 1 - _in(gone, 0.45, 0.8));
    _gather(canvas, now, gone, 0.8);
    final sun = 1 - _in(gone, 0, 0.26);
    if (sun > 0) {
      canvas
        ..save()
        ..translate(_sun.dx, _sun.dy)
        ..scale(0.8 + 0.2 * sun)
        ..translate(-_sun.dx, -_sun.dy);
      _drawSunLight(canvas, now, sun);
      _drawSun(canvas, now, sun);
      canvas.restore();
    }
    _drawMoon(canvas, now, 1 - _in(gone, 0.02, 0.1));
    if (crossed < 1) {
      _atMoon(canvas, now);
      canvas
        ..drawPath(
          _crescent,
          ahead(_pale.withValues(alpha: _in(gone, 0, 0.06))),
        )
        ..restore();
    }
    final lit = math.sin(math.pi * _in(gone, 0.04, 0.84));
    if (lit > 0.003) {
      canvas.drawCircle(
        _moon,
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            from,
            far,
            [
              _crossing.withValues(alpha: 0),
              _crossing.withValues(alpha: 0.16 * lit),
              _crossing.withValues(alpha: 0.62 * lit),
              _crossing.withValues(alpha: 0),
            ],
            [
              math.max(0, front - 0.42),
              math.max(0, front - 0.14),
              front,
              math.min(1, front + 0.13),
            ],
          ),
      );
    }
    _drawHalo(
      canvas,
      _moon,
      r,
      1.75,
      const Color(0xFF78B8FF),
      0.5 * _in(gone, 0.2, 0.62) * (1 - _in(gone, 0.64, 0.98)),
    );
  }

  /// The launch screen's void, the pale of the crescent and the light that
  /// crosses it.
  static const _dark = Color(0xFF04060D), _pale = Color(0xFFE2E5EE);
  static const _crossing = Color(0xFF9CCBFF);

  /// He catches fire on his way up, his real face coming through it, and
  /// cools to his own color once there.
  static void _becomeSun(Canvas canvas, _Moment now, double gone, Paint face) {
    const r = _sunR;
    final moon = 1 - _in(gone, 0, 0.26);
    _drawMoonLight(canvas, now, moon);
    _gather(canvas, now, gone, -1);
    _drawSunLight(canvas, now, 1 - _in(gone, 0.25, 0.65));
    final heat =
        _in(gone, 0.14, 0.48, Curves.easeOut) *
        (1 - _in(gone, 0.48, 0.96, Curves.easeInOutSine));
    _drawHalo(canvas, _sun, r, 1.9, const Color(0xFFFF8A34), 0.62 * heat);
    _drawSun(canvas, now, 1 - _in(gone, 0.46, 0.5));
    final there = 1 - _in(gone, _there, 1);
    canvas.drawCircle(
      _sun,
      r,
      face..color = _only(_in(gone, 0.14, 0.46) * there),
    );
    if (heat > 0.003) {
      canvas.drawCircle(
        _sun,
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            _sun,
            r,
            [
              const Color(0xFFB04038).withValues(alpha: 0.72 * heat),
              const Color(0xFFC04A3A).withValues(alpha: 0.95 * heat),
            ],
            const [0.2, 1],
          ),
      );
    }
    _drawMoon(canvas, now, moon);
  }

  /// The stars, drawn in towards it and out, a [turn] in radians on the way;
  /// with them, what's left of the light of its arrival.
  static void _gather(Canvas canvas, _Moment now, double gone, double turn) {
    final left = 1 - _in(gone, 0, 0.42);
    if (left <= 0) return;
    final t = _in(gone, 0, 0.45, Curves.easeIn);
    canvas
      ..save()
      ..rotate(turn * t)
      ..scale(1 - 0.5 * t);
    _drawStars(canvas, now, left);
    canvas.restore();
    _drawRing(canvas, now, left);
  }

  /// Its light from its edge out to [reach] times its radius.
  static void _drawHalo(
    Canvas canvas,
    Offset at,
    double r,
    double reach,
    Color color,
    double alpha,
  ) {
    if (alpha <= 0.003) return;
    canvas.drawCircle(
      at,
      r * reach,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          at,
          r * reach,
          [
            color.withValues(alpha: 0),
            color.withValues(alpha: 0),
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0.3 * alpha),
            color.withValues(alpha: 0),
          ],
          [0, 0.96 / reach, 1 / reach, (0.6 + 0.4 * reach) / reach, 1],
        ),
    );
  }

  /// How far into the one of [starts] under way, 0..1; null between them.
  static double? _during(double ms, List<double> starts, double lasts) {
    for (final from in starts) {
      if (ms >= from && ms < from + lasts) return (ms - from) / lasts;
    }
    return null;
  }

  static Path _rays(double x, double y, double l, double w) => Path()
    ..moveTo(x, y - l)
    ..lineTo(x + w, y - w)
    ..lineTo(x + l, y)
    ..lineTo(x + w, y + w)
    ..lineTo(x, y + l)
    ..lineTo(x - w, y + w)
    ..lineTo(x - l, y)
    ..lineTo(x - w, y - w)
    ..close();
}

/// When in its life: [ms] since it started to arrive, and how far it has
/// [came], later than that when it was there already.
class _Moment {
  const _Moment(this.ms, {required this.came});

  final double ms, came;
}

/// Where the eclipse goes as the app opens: onto the body that stands on
/// Inicio, from the middle of the eclipse, with its [EclipseMark.face].
typedef EclipseLanding = ({Offset center, double radius, bool sun, Paint face});
