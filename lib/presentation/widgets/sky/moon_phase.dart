import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Where the Moon is in its month at [at], from 0 (new) through 0.5 (full)
/// back to 1: days since a known new moon (6 January 2000, 18:14 UTC),
/// over the synodic month. Within a few hours of the sky's own, which at
/// an icon's size is the same moon.
double moonPhase(DateTime at) {
  const month = 29.530588853;
  final days =
      at.toUtc().difference(DateTime.utc(2000, 1, 6, 18, 14)).inMinutes /
      Duration.minutesPerDay;
  final p = (days / month) % 1;
  return p < 0 ? p + 1 : p;
}

/// Countries wholly (or nearly) south of the equator: the Moon is seen
/// the other way round there, lit on the left while it grows.
const _south = {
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
  'NZ',
  'PE',
  'PY',
  'SZ',
  'UY',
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
