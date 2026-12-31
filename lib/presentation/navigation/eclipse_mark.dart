import 'dart:math' as math;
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

  static const _glide = Cubic(0.16, 1, 0.3, 1);
  static const _kindle = Cubic(0.4, 0, 0.2, 1);
  static const _run = Cubic(0.45, 0, 0.35, 1);

  /// When it's all in its place, in milliseconds from the start: from here on
  /// it lives (the lights breathe, the stars twinkle, a light runs along the
  /// crescent), on the phone's launch screen as in the app.
  static const settled = 1000.0;

  /// Half of each slow wave, in milliseconds: from its least to its most.
  static const _sunHalf = 1500.0, _moonHalf = 1960.0, _swayHalf = 3500.0;
  static const _sway = 3 * math.pi / 180;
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
  /// Taken from a picture of it, still ([fromStill]), its first gleam has
  /// gone by: at once, it would leap.
  static void draw(
    Canvas canvas, {
    required double ms,
    double gone = 0,
    EclipseLanding? into,
    bool fromStill = false,
  }) {
    final left = into == null ? (1 - gone * 1.25).clamp(0.0, 1.0) : 1.0;
    if (left == 0) return;
    final sunBreath = _wave(ms, _sunHalf), moonBreath = _wave(ms, _moonHalf);
    final glide = _part(ms, 0, 900, _glide);
    final rise = _part(ms, 60, 950, _glide);
    final lit = _part(ms, 250, 950, _kindle);

    // On its way out: what stays, what goes, and how much of each is left.
    final asSun = into?.sun ?? false;
    // It's in its place before the body under it shows: never two of them.
    final way = into == null
        ? 0.0
        : const Interval(0, 0.68, curve: Curves.easeInOutCubic).transform(gone);
    final other = into == null
        ? left
        : 1 - const Interval(0, 0.4, curve: Curves.easeOut).transform(gone);
    final self = into == null
        ? left
        : 1 - const Interval(0.68, 1, curve: Curves.easeInOut).transform(gone);
    final sunLeft = asSun ? self : other, moonLeft = asSun ? other : self;
    final spread = into == null ? 0.5 * gone : 0.0;

    canvas.save();
    if (into == null) {
      canvas.scale(1 + 0.08 * gone);
    } else {
      final (from, r) = asSun ? (_sun, _sunR) : (_moon, _moonR);
      final at = Offset.lerp(from, into.center, way)!;
      canvas
        ..translate(at.dx, at.dy)
        ..scale(1 + (into.radius / r - 1) * way)
        ..translate(-from.dx, -from.dy);
    }

    void light(Paint paint, Offset at, double radius, double alpha, double k) {
      if (alpha <= 0) return;
      paint.color = Color.fromRGBO(0, 0, 0, alpha.clamp(0, 1));
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(k)
        ..translate(-at.dx, -at.dy)
        ..drawCircle(at, radius, paint)
        ..restore();
    }

    light(
      _moonLight,
      _moon,
      94,
      lit * (0.8 + 0.2 * moonBreath) * moonLeft,
      1 + spread,
    );

    // The stars, one after another, opening out from behind it; as the app
    // opens they go on outwards, into its sky.
    if (other > 0) {
      canvas
        ..save()
        ..scale(0.72 + 0.28 * _part(ms, 250, 1000, _glide) + 0.5 * way);
      for (var i = 0; i < _stars.length; i++) {
        final (x, y, _, _) = _stars[i];
        final on = _part(ms, 330 + i * 20, 610 + i * 20, _kindle);
        if (on == 0) continue;
        final dim = _wave(ms, _starHalf(i));
        final paint = Paint()
          ..color = Color.fromRGBO(
            226,
            234,
            255,
            0.95 * on * (1 - 0.75 * dim) * other,
          );
        canvas
          ..save()
          ..translate(x, y)
          ..scale(1 - 0.3 * dim)
          ..drawPath(_starShapes[i], paint)
          ..restore();
      }
      canvas.restore();
    }

    // The sun, from behind the crescent to its place in it.
    if (sunLeft > 0) {
      // Turning into the moon, the sun draws in on itself as it goes.
      final size =
          (_small + (1 - _small) * rise) *
          (into == null || asSun ? 1 : 0.45 + 0.55 * other);
      final away = _behind * (1 - rise);
      canvas
        ..save()
        ..translate(_sun.dx + away.dx, _sun.dy + away.dy)
        ..scale(size)
        ..translate(-_sun.dx, -_sun.dy);
      light(
        _sunLight,
        _sun,
        64,
        lit * (0.8 + 0.2 * sunBreath) * sunLeft,
        1 + 0.05 * sunBreath + spread,
      );
      canvas
        ..drawCircle(
          _sun,
          _sunR,
          _sunFill..color = Color.fromRGBO(0, 0, 0, sunLeft),
        )
        ..restore();
    }

    // The crescent over it, turning into place.
    if (moonLeft > 0) {
      canvas
        ..save()
        ..translate(_moon.dx, _moon.dy)
        ..rotate(
          _turned * (1 - glide) +
              _sway * _wave(ms, _swayHalf) +
              (asSun ? -0.9 * way : 0),
        )
        ..translate(-_moon.dx, -_moon.dy);
      final run = _during(ms, _runs, _runLasts);
      final seen = run == null
          ? 0.0
          : math.min(run / 0.2, (1 - run) / 0.2).clamp(0.0, 1.0) * moonLeft;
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
          ..drawCircle(_edge, r, paint..color = Color.fromRGBO(0, 0, 0, seen))
          ..restore();
      }

      if (seen > 0) along(_edgeGlow, 30);
      canvas.drawPath(
        _crescent,
        _moonFill..color = Color.fromRGBO(0, 0, 0, moonLeft),
      );
      if (seen > 0) {
        canvas
          ..save()
          ..clipPath(_crescent);
        along(_edgeWhite, 26);
        canvas.restore();
      }
      for (final (at, starts) in const [
        (_top, _topGleams),
        (_end, _endGleams),
      ]) {
        final g = _during(ms, starts, _gleamLasts);
        if (g == null || g == 0) continue;
        if (fromStill && ms < _topGleams.first + _gleamLasts) continue;
        final now = g * _gleamLasts;
        final k = now < _gleamUp
            ? _kindle.transform(now / _gleamUp)
            : 1 -
                  _kindle.transform(
                    (now - _gleamUp) / (_gleamLasts - _gleamUp),
                  );
        canvas
          ..save()
          ..translate(at.dx, at.dy)
          ..scale(k)
          ..drawCircle(
            Offset.zero,
            13,
            _gleamGlow..color = Color.fromRGBO(0, 0, 0, moonLeft),
          )
          ..drawPath(
            _gleam,
            Paint()..color = Color.fromRGBO(255, 255, 255, moonLeft),
          )
          ..restore();
      }
      canvas.restore();
    }
    canvas.restore();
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

/// Where the eclipse goes as the app opens: onto the body that stands on
/// Inicio, from the middle of the eclipse.
typedef EclipseLanding = ({Offset center, double radius, bool sun});
