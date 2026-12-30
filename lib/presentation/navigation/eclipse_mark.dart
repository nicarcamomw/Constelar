import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Constelar's eclipse, drawn: the crescent, the sun held in it, their light
/// and a few stars. In logical pixels round the middle of a box of [box], as
/// on the phone's launch screen, sharp at any size.
///
/// The phone draws the same one by itself as the app opens, arriving
/// (`drawable-v31/splash_eclipse.xml`, made with the same numbers by
/// `tool/splash_eclipse.py`): change one, change the other. The app takes it
/// from there already in place, and breathing ([draw]).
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
    (-12.7, -91.6, 0.8, false),
    (46.6, -79.8, 0.75, false),
    (-34.7, -65.0, 0.8, false),
    (-0.3, -74.5, 0.7, false),
    (-12.8, -52.0, 0.75, false),
    (-15.9, 8.6, 0.7, false),
    (71.9, -39.7, 0.85, false),
    (-17.6, 78.4, 0.85, false),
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

  /// How long it takes to arrive on the phone's launch screen.
  static const arrival = Duration(milliseconds: 950);

  static double _part(double ms, double from, double to, Curve curve) =>
      curve.transform(((ms - from) / (to - from)).clamp(0.0, 1.0));

  /// Draws it round the origin: [ms] into its [arrival], and then [seconds]
  /// into its rest, where the two lights breathe in turns, the crescent
  /// sways and the stars twinkle. [left] is how much of it is left as it
  /// goes, and its light spreads by [spread].
  static void draw(
    Canvas canvas, {
    double ms = 950,
    double seconds = 0,
    double left = 1,
    double spread = 0,
  }) {
    // Both from nothing at rest's start, so it goes on from where it was.
    final sunBreath = (1 - math.cos(seconds * 2.1)) / 2;
    final moonBreath = (1 - math.cos(seconds * 1.6)) / 2;
    final glide = _part(ms, 0, 900, _glide);
    final rise = _part(ms, 60, 950, _glide);
    final lit = _part(ms, 250, 950, _kindle);

    void light(Paint paint, Offset at, double radius, double alpha, double k) {
      paint.color = Color.fromRGBO(0, 0, 0, (alpha * left).clamp(0, 1));
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(k)
        ..translate(-at.dx, -at.dy)
        ..drawCircle(at, radius, paint)
        ..restore();
    }

    light(_moonLight, _moon, 94, lit * (0.8 + 0.2 * moonBreath), 1 + spread);

    // The stars, one after another.
    for (var i = 0; i < _stars.length; i++) {
      final (x, y, r, rays) = _stars[i];
      final on = _part(ms, 330 + i * 20, 610 + i * 20, _kindle);
      if (on == 0) continue;
      final twinkle =
          1 - 0.65 * (1 - math.cos(seconds * (1.4 + (i * 0.37) % 1.9))) / 2;
      final paint = Paint()
        ..color = Color.fromRGBO(226, 234, 255, 0.85 * on * twinkle * left);
      canvas.drawCircle(Offset(x, y), r, paint);
      if (rays) {
        final l = r * 3.6 * (0.7 + 0.3 * twinkle);
        canvas.drawPath(_rays(x, y, l, r * 0.32), paint);
      }
    }

    // The sun, from behind the crescent to its place in it.
    final size = _small + (1 - _small) * rise;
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
      lit * (0.8 + 0.2 * sunBreath),
      1 + 0.05 * sunBreath + spread,
    );
    canvas
      ..drawCircle(_sun, _sunR, _sunFill..color = Color.fromRGBO(0, 0, 0, left))
      ..restore();

    // The crescent over it, turning into place.
    canvas
      ..save()
      ..translate(_moon.dx, _moon.dy)
      ..rotate(_turned * (1 - glide) + 0.04 * math.sin(seconds * 0.9))
      ..translate(-_moon.dx, -_moon.dy)
      ..drawPath(_crescent, _moonFill..color = Color.fromRGBO(0, 0, 0, left))
      ..restore();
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
