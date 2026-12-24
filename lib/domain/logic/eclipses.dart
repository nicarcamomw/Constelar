import 'dart:math' as math;

/// What an eclipse hides, and how much of it.
enum EclipseKind {
  /// The Moon covers the whole Sun: only its corona shows.
  solarTotal,

  /// The Moon too small to cover it: a ring of fire.
  solarAnnular,

  /// The Moon covers part of the Sun.
  solarPartial,

  /// The Earth's shadow covers the whole Moon: she turns copper red.
  lunarTotal,

  /// The shadow covers part of her.
  lunarPartial;

  bool get solar =>
      this == solarTotal || this == solarAnnular || this == solarPartial;
}

/// A real eclipse: what it is, when it's greatest, and for a partial one how
/// much is covered (0..1).
class Eclipse {
  const Eclipse(this.kind, this.greatest, this.magnitude);

  final EclipseKind kind;

  /// The moment of greatest eclipse, in UTC.
  final DateTime greatest;

  /// How much of the body is covered at its greatest, 0..1 (1 for total
  /// and annular).
  final double magnitude;

  @override
  String toString() => 'Eclipse($kind, $greatest, $magnitude)';
}

/// The eclipse of the Sun or the Moon on the local day of [day], if there is
/// one: worked out from where the Sun and the Moon really are (Meeus,
/// Astronomical Algorithms, ch. 54), to within minutes, for any year. Only
/// those the eye would notice: lunar eclipses that are only penumbral (a
/// faint dimming) don't count.
///
/// The day is the phone's: an eclipse greatest at 02:00 UTC is on the day
/// before in Chile.
Eclipse? eclipseOn(DateTime day) {
  final local = day.toLocal();
  final start = DateTime(local.year, local.month, local.day);
  final end = DateTime(local.year, local.month, local.day + 1);
  // Lunations since January 2000's new moon, about the day's.
  final years = start.year + (start.month - 1) / 12 + (start.day - 1) / 365;
  final k0 = ((years - 2000) * 12.3685).floor();
  for (var k = k0 - 1; k <= k0 + 1; k++) {
    for (final full in const [false, true]) {
      final e = _eclipseAt(k + (full ? 0.5 : 0));
      if (e == null) continue;
      final at = e.greatest.toLocal();
      if (!at.isBefore(start) && at.isBefore(end)) return e;
    }
  }
  return null;
}

/// The eclipse of the Moon on the night [now] is in, noon to noon: one at
/// 03:00 belongs to the evening before it as much as to its own small
/// hours, and no longer to the evening after.
Eclipse? lunarEclipseTonight(DateTime now) {
  final local = now.toLocal();
  final first = local.hour >= 12 ? local.day : local.day - 1;
  final from = DateTime(local.year, local.month, first, 12);
  final to = DateTime(local.year, local.month, first + 1, 12);
  for (final day in [from, to]) {
    if (eclipseOn(day) case final e? when !e.kind.solar) {
      final at = e.greatest.toLocal();
      if (!at.isBefore(from) && at.isBefore(to)) return e;
    }
  }
  return null;
}

/// The eclipse at lunation [k] (whole: new moon; .5: full moon), if any.
Eclipse? _eclipseAt(double k) {
  double rad(double deg) => deg * math.pi / 180;
  double sin(double deg) => math.sin(rad(deg));
  double cos(double deg) => math.cos(rad(deg));

  final t = k / 1236.85;
  final t2 = t * t, t3 = t2 * t, t4 = t3 * t;
  final f =
      160.7108 +
      390.67050284 * k -
      0.0016118 * t2 -
      0.00000227 * t3 +
      0.000000011 * t4;
  // Too far from a node: the Moon passes above or below.
  if (sin(f).abs() > 0.36) return null;

  final jdeMean =
      2451550.09766 +
      29.530588861 * k +
      0.00015437 * t2 -
      0.000000150 * t3 +
      0.00000000073 * t4;
  final m = 2.5534 + 29.10535670 * k - 0.0000014 * t2 - 0.00000011 * t3;
  final mm =
      201.5643 +
      385.81693528 * k +
      0.0107582 * t2 +
      0.00001238 * t3 -
      0.000000058 * t4;
  final omega = 124.7746 - 1.56375588 * k + 0.0020672 * t2 + 0.00000215 * t3;
  final e = 1 - 0.002516 * t - 0.0000074 * t2;
  final f1 = f - 0.02665 * sin(omega);
  final a1 = 299.77 + 0.107408 * k - 0.009173 * t2;
  final full = k - k.floorToDouble() > 0.25;

  final jde =
      jdeMean +
      (full
          ? -0.4065 * sin(mm) + 0.1727 * e * sin(m)
          : -0.4075 * sin(mm) + 0.1721 * e * sin(m)) +
      0.0161 * sin(2 * mm) -
      0.0097 * sin(2 * f1) +
      0.0073 * e * sin(mm - m) -
      0.0050 * e * sin(mm + m) -
      0.0023 * sin(mm - 2 * f1) +
      0.0021 * e * sin(2 * m) +
      0.0012 * sin(mm + 2 * f1) +
      0.0006 * e * sin(2 * mm + m) -
      0.0004 * sin(3 * mm) -
      0.0003 * e * sin(m + 2 * f1) +
      0.0003 * sin(a1) -
      0.0002 * e * sin(m - 2 * f1) -
      0.0002 * e * sin(2 * mm - m) -
      0.0002 * sin(omega);

  final p =
      0.2070 * e * sin(m) +
      0.0024 * e * sin(2 * m) -
      0.0392 * sin(mm) +
      0.0116 * sin(2 * mm) -
      0.0073 * e * sin(mm + m) +
      0.0067 * e * sin(mm - m) +
      0.0118 * sin(2 * f1);
  final q =
      5.2207 -
      0.0048 * e * cos(m) +
      0.0020 * e * cos(2 * m) -
      0.3299 * cos(mm) -
      0.0060 * e * cos(mm + m) +
      0.0041 * e * cos(mm - m);
  final w = cos(f1).abs();
  // How far from the center of the Earth (or its shadow) the Moon's
  // shadow (or the Moon) passes, in Earth radii; and the shadow's size.
  final gamma = (p * cos(f1) + q * sin(f1)) * (1 - 0.0048 * w);
  final u =
      0.0059 +
      0.0046 * e * cos(m) -
      0.0182 * cos(mm) +
      0.0004 * cos(2 * mm) -
      0.0005 * cos(m + mm);
  final g = gamma.abs();

  // Terrestrial time to UTC: ~69 s these years, a few minutes at most.
  final greatest = DateTime.fromMillisecondsSinceEpoch(
    ((jde - 2440587.5) * Duration.millisecondsPerDay).round() - 69000,
    isUtc: true,
  );

  if (!full) {
    if (g > 1.5433 + u) return null;
    if (g < 0.9972) {
      // Central: total where the shadow's cone reaches the Earth, a ring
      // where it falls short (hybrid ones, total along most of their path,
      // count as total).
      final kind = u < 0.00464 * math.sqrt(1 - g * g)
          ? EclipseKind.solarTotal
          : EclipseKind.solarAnnular;
      return Eclipse(kind, greatest, 1);
    }
    // Only the edge of the shadow touches the Earth.
    final magnitude = ((1.5433 + u - g) / (0.5461 + 2 * u)).clamp(0.0, 1.0);
    return Eclipse(EclipseKind.solarPartial, greatest, magnitude);
  }

  final umbral = (1.0128 - u - g) / 0.5450;
  if (umbral <= 0) return null;
  if (umbral >= 1) return Eclipse(EclipseKind.lunarTotal, greatest, 1);
  return Eclipse(EclipseKind.lunarPartial, greatest, umbral);
}
