import 'dart:math' as math;

/// The light a body wears at an hour: a tint ([r], [g], [b], each a
/// multiplier) over its own colors, after [wash] of them has gone to grey.
/// Neither moves nor changes the body: only its tone.
class BodyTone {
  const BodyTone(this.r, this.g, this.b, [this.wash = 0]);

  final double r, g, b;

  /// 0..1: how much of its color fades to grey (the Moon by day).
  final double wash;

  /// Its own colors, untouched.
  static const none = BodyTone(1, 1, 1);

  static BodyTone lerp(BodyTone a, BodyTone b, double t) => BodyTone(
    a.r + (b.r - a.r) * t,
    a.g + (b.g - a.g) * t,
    a.b + (b.b - a.b) * t,
    a.wash + (b.wash - a.wash) * t,
  );

  /// Tsuki at [at]'s hour: silver and cool all night; warm as she sets at
  /// dawn; pale and washed out by day, as the Moon seen in daylight; golden
  /// as she rises at dusk.
  static BodyTone moonAt(DateTime at) => _along(_moon, at);

  /// Sunny at [at]'s hour: rose at dawn, bright white gold at noon, golden
  /// through the afternoon, deep orange at sunset, a low amber at night.
  static BodyTone sunAt(DateTime at) => _along(_sun, at);

  static const _moon = <(double, BodyTone)>[
    (0, BodyTone(1.0, 1.04, 1.12)),
    (4.5, BodyTone(1.0, 1.04, 1.12)),
    (6.5, BodyTone(1.16, 0.96, 0.84, 0.06)),
    (9, BodyTone(0.96, 1.0, 1.08, 0.3)),
    (13, BodyTone(0.94, 0.99, 1.08, 0.38)),
    (17, BodyTone(0.98, 1.0, 1.05, 0.24)),
    (19.5, BodyTone(1.22, 0.95, 0.74, 0.04)),
    (21.5, BodyTone(1.0, 1.04, 1.12)),
  ];

  // More red than green even at noon: its darker plasma turned olive.
  static const _sun = <(double, BodyTone)>[
    (0, BodyTone(0.92, 0.7, 0.56, 0.06)),
    (5, BodyTone(0.92, 0.7, 0.56, 0.06)),
    (6.75, BodyTone(1.12, 0.82, 0.76)),
    (9, BodyTone(1.18, 0.97, 0.92)),
    (13, BodyTone(1.32, 1.08, 1.12, 0.1)),
    (17, BodyTone(1.07, 0.92, 0.74)),
    (19.5, BodyTone(1.1, 0.74, 0.55)),
    (21.5, BodyTone(0.92, 0.7, 0.56, 0.06)),
  ];

  /// Between the hours around [at], eased so no hour shows a seam; past the
  /// last, back round to the first.
  static BodyTone _along(List<(double, BodyTone)> keys, DateTime at) {
    final h = at.hour + at.minute / 60 + at.second / 3600;
    for (var i = 0; i < keys.length; i++) {
      final (from, a) = keys[i];
      final (to, b) = i + 1 < keys.length ? keys[i + 1] : (24.0, keys[0].$2);
      if (h >= from && h < to) {
        final t = (h - from) / (to - from);
        return lerp(a, b, (1 - math.cos(math.pi * t)) / 2);
      }
    }
    return keys[0].$2;
  }

  @override
  bool operator ==(Object other) =>
      other is BodyTone &&
      other.r == r &&
      other.g == g &&
      other.b == b &&
      other.wash == wash;

  @override
  int get hashCode => Object.hash(r, g, b, wash);
}
