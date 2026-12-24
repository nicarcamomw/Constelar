import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Where the Moon is in its month at [at], from 0 (new) through 0.5 (full)
/// back to 1: how far she is from the Sun along the sky ([moonElongation]),
/// over a full turn.
double moonPhase(DateTime at) => moonElongation(at) / 360;

/// How far the Moon is from the Sun along the ecliptic at [at], in degrees
/// (0 new, 90 first quarter, 180 full, 270 last quarter): both worked out
/// from where they really are (Meeus, Astronomical Algorithms, ch. 25 and
/// 47, the Moon's largest terms), not from an average month. Within a few
/// minutes of the sky's own quarters, where an average month can miss by
/// half a day.
double moonElongation(DateTime at) {
  // Julian centuries since J2000.0.
  final jd =
      at.toUtc().millisecondsSinceEpoch / Duration.millisecondsPerDay +
      2440587.5;
  final t = (jd - 2451545.0) / 36525;
  double rad(double deg) => deg * math.pi / 180;
  double sin(double deg) => math.sin(rad(deg));

  // The Sun: its mean longitude and anomaly, and its equation of center.
  final m = 357.5291092 + 35999.0502909 * t;
  final sun =
      280.46646 +
      36000.76983 * t +
      (1.914602 - 0.004817 * t) * sin(m) +
      (0.019993 - 0.000101 * t) * sin(2 * m) +
      0.000289 * sin(3 * m);

  // The Moon: her mean longitude, elongation, anomaly and argument of
  // latitude, then the terms that move her most.
  final l = 218.3164477 + 481267.88123421 * t;
  final d = 297.8501921 + 445267.1114034 * t;
  final mm = 134.9633964 + 477198.8675055 * t;
  final f = 93.2720950 + 483202.0175233 * t;
  final moon =
      l +
      6.288774 * sin(mm) +
      1.274027 * sin(2 * d - mm) +
      0.658314 * sin(2 * d) +
      0.213618 * sin(2 * mm) -
      0.185116 * sin(m) -
      0.114332 * sin(2 * f) +
      0.058793 * sin(2 * d - 2 * mm) +
      0.057066 * sin(2 * d - m - mm) +
      0.053322 * sin(2 * d + mm) +
      0.045758 * sin(2 * d - m) -
      0.040923 * sin(m - mm) -
      0.034720 * sin(d) -
      0.030383 * sin(m + mm) +
      0.015327 * sin(2 * d - 2 * f) -
      0.012528 * sin(mm + 2 * f) +
      0.010980 * sin(mm - 2 * f) +
      0.010675 * sin(4 * d - mm) +
      0.010034 * sin(3 * mm);
  final e = (moon - sun) % 360;
  return e < 0 ? e + 360 : e;
}

/// How much of the Moon's face is lit at [phase] (see [moonPhase]), 0..1.
double moonLit(double phase) => (1 - math.cos(2 * math.pi * phase)) / 2;

/// Where the Sun is, seen from the Moon at [phase] (see [moonPhase]), in
/// the view's space (x right, y down, z toward the viewer): behind her when
/// new, behind us when full, to the side that's lit between (the right
/// while she grows, seen from the north; the left from the [south]). A
/// little from above, so the shadow's edge isn't drawn plumb.
({double x, double y, double z}) moonSunlight(
  double phase, {
  bool south = false,
}) {
  final e = 2 * math.pi * phase;
  final side = math.sin(e);
  return (x: south ? -side : side, y: -0.18 * side.abs(), z: -math.cos(e));
}

/// The part of a Moon of [radius] at [c] that's in shadow at [phase]: her
/// disc less the lit part, whose edge is half an ellipse as wide as the
/// cosine of the phase. Mirrored when seen from the [south].
Path moonShadow(Offset c, double radius, double phase, {bool south = false}) {
  final disc = Rect.fromCircle(center: c, radius: radius);
  final k = math.cos(2 * math.pi * phase);
  var lit = Path()
    ..moveTo(c.dx, c.dy - radius)
    ..arcTo(disc, -math.pi / 2, math.pi, false)
    ..arcTo(
      Rect.fromCenter(
        center: c,
        width: 2 * radius * k.abs(),
        height: 2 * radius,
      ),
      math.pi / 2,
      k > 0 ? -math.pi : math.pi,
      false,
    )
    ..close();
  if ((phase >= 0.5) != south) {
    lit = lit.transform(
      (Matrix4.translationValues(
        2 * c.dx,
        0,
        0,
      )..multiply(Matrix4.diagonal3Values(-1, 1, 1))).storage,
    );
  }
  return Path.combine(PathOperation.difference, Path()..addOval(disc), lit);
}

/// Countries wholly (or nearly) south of the equator: the Moon is seen
/// the other way round there, lit on the left while it grows.
const _south = {
  'AO',
  'AR',
  'AU',
  'BO',
  'BR',
  'BW',
  'CL',
  'FJ',
  'LS',
  'MG',
  'MU',
  'MW',
  'MZ',
  'NA',
  'NC',
  'NZ',
  'PE',
  'PF',
  'PY',
  'RE',
  'SZ',
  'TZ',
  'UY',
  'VU',
  'ZA',
  'ZM',
  'ZW',
};

/// Whether the phone is set to a country south of the equator.
bool phoneInTheSouth() => _south.contains(
  WidgetsBinding.instance.platformDispatcher.locale.countryCode,
);

/// Tonight's Moon, as the sky shows it: the dark disc and its lit part
/// with the real shape of the [phase] (see [moonPhase]), turned as it's
/// seen from the [south] or the north. A path or two, no picture.
class MoonPhaseIcon extends StatelessWidget {
  const MoonPhaseIcon({
    super.key,
    required this.phase,
    required this.color,
    this.size = 15,
    this.south = false,
  });

  final double phase;
  final Color color;
  final double size;
  final bool south;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _MoonPhasePainter(phase, color, south),
  );
}

class _MoonPhasePainter extends CustomPainter {
  _MoonPhasePainter(this.phase, this.color, this.south);
  final double phase;
  final Color color;
  final bool south;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.86;
    final disc = Rect.fromCircle(center: c, radius: r);
    // The unlit Moon still shows, faintly, with its rim.
    canvas
      ..drawCircle(c, r, Paint()..color = color.withValues(alpha: 0.18))
      ..drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.12
          ..color = color.withValues(alpha: 0.45),
      );
    // Lit on the right while it grows (seen from the north); the shadow's
    // edge is half an ellipse, as wide as the cosine of the phase.
    final k = math.cos(2 * math.pi * phase);
    final lit = Path()
      ..moveTo(c.dx, c.dy - r)
      ..arcTo(disc, -math.pi / 2, math.pi, false)
      ..arcTo(
        Rect.fromCenter(center: c, width: 2 * r * k.abs(), height: 2 * r),
        math.pi / 2,
        k > 0 ? -math.pi : math.pi,
        false,
      )
      ..close();
    final mirrored = (phase >= 0.5) != south;
    if (mirrored) {
      canvas
        ..save()
        ..translate(2 * c.dx, 0)
        ..scale(-1, 1);
    }
    canvas.drawPath(lit, Paint()..color = color);
    if (mirrored) canvas.restore();
  }

  @override
  bool shouldRepaint(_MoonPhasePainter old) =>
      old.phase != phase || old.color != color || old.south != south;
}
