import 'dart:math' as math;

/// A yearly meteor shower: the Earth crossing a comet's dust on the same
/// nights every year, every meteor seeming to fly out of one point of the
/// sky (its radiant).
class MeteorShower {
  const MeteorShower({
    required this.id,
    required this.month,
    required this.day,
    required this.width,
    required this.zhr,
    required this.radiantX,
    required this.radiantY,
    this.north = 1,
    this.south = 1,
  });

  final String id;

  /// Its peak, at noon of this day (a shower's peak moves a few hours year
  /// to year: noon misses it by half a day at most).
  final int month, day;

  /// How many days either side of the peak it stays strong (the rate falls
  /// as a bell around the peak, to a third here).
  final double width;

  /// Meteors an hour at its peak, under a perfect dark sky.
  final int zhr;

  /// Where its radiant stands on the screen, as fractions of it.
  final double radiantX, radiantY;

  /// How well it's seen from each half of the world (its radiant high in
  /// one sky, low or never risen in the other), 0..1.
  final double north, south;

  /// The ones worth seeing, through the year.
  static const all = [
    MeteorShower(
      id: 'cuadrantidas',
      month: 1,
      day: 4,
      width: 0.8,
      zhr: 110,
      radiantX: 0.24,
      radiantY: 0.10,
      south: 0.1,
    ),
    MeteorShower(
      id: 'liridas',
      month: 4,
      day: 22,
      width: 1.5,
      zhr: 18,
      radiantX: 0.66,
      radiantY: 0.14,
      south: 0.6,
    ),
    MeteorShower(
      id: 'eta-acuaridas',
      month: 5,
      day: 6,
      width: 3,
      zhr: 50,
      radiantX: 0.18,
      radiantY: 0.22,
      north: 0.5,
    ),
    MeteorShower(
      id: 'perseidas',
      month: 8,
      day: 12,
      width: 2.5,
      zhr: 100,
      radiantX: 0.78,
      radiantY: 0.08,
      south: 0.35,
    ),
    MeteorShower(
      id: 'orionidas',
      month: 10,
      day: 21,
      width: 3,
      zhr: 20,
      radiantX: 0.30,
      radiantY: 0.16,
    ),
    MeteorShower(
      id: 'leonidas',
      month: 11,
      day: 17,
      width: 1.5,
      zhr: 15,
      radiantX: 0.62,
      radiantY: 0.18,
    ),
    MeteorShower(
      id: 'geminidas',
      month: 12,
      day: 14,
      width: 1.6,
      zhr: 150,
      radiantX: 0.72,
      radiantY: 0.13,
      south: 0.75,
    ),
  ];

  /// The strongest of them all: its peak is a [strength] of 1.
  static const _strongest = 150;

  /// Below this a shower isn't told apart from an ordinary night.
  static const _faint = 0.06;

  /// The shower in the sky at [now], and how strong, 0..1 in steps of
  /// 0.05; null on an ordinary night. Stronger at night than by day (the
  /// radiant climbs after midnight), seen from the [south] or the north.
  static ({MeteorShower shower, double strength})? at(
    DateTime now, {
    bool south = false,
  }) {
    MeteorShower? best;
    var strength = 0.0;
    for (final s in all) {
      final k = s.strengthAt(now, south: south);
      if (k > strength) {
        strength = k;
        best = s;
      }
    }
    final stepped = (strength * 20).round() / 20;
    if (best == null || stepped < _faint) return null;
    return (shower: best, strength: stepped);
  }

  /// How strong it is at [now], 0..1, not stepped.
  double strengthAt(DateTime now, {bool south = false}) {
    // Days from the nearest peak: this year's, or the next or last (the
    // Cuadrántidas peak days after new year).
    var days = double.infinity;
    for (final year in [now.year - 1, now.year, now.year + 1]) {
      final peak = DateTime(year, month, day, 12);
      final d = now.difference(peak).inMinutes / Duration.minutesPerDay;
      if (d.abs() < days.abs()) days = d;
    }
    final bell = math.exp(-math.pow(days / width, 2));
    final size = math.pow(zhr / _strongest, 0.6);
    final seen = south ? this.south : north;
    return (bell * size * seen * nightOf(now)).clamp(0.0, 1.0);
  }

  /// How much of the night's rate shows at [now]: all of it from 22 h to
  /// 5 h, a little over half at midday, easing between.
  static double nightOf(DateTime now) {
    final h = now.hour + now.minute / 60;
    // Hours from 1:30, the middle of the dark (either side of midnight).
    final off = ((h - 1.5 + 12) % 24 - 12).abs();
    if (off <= 3.5) return 1;
    final k = ((off - 3.5) / 5).clamp(0.0, 1.0);
    return 1 - 0.45 * (1 - math.cos(math.pi * k)) / 2;
  }
}
