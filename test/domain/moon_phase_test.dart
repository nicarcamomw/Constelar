import 'package:constelar/presentation/widgets/sky/moon_phase.dart';
import 'package:flutter_test/flutter_test.dart';

/// How far [e] is from [target], both in degrees, the short way round.
double _off(double e, double target) {
  final d = (e - target) % 360;
  return d > 180 ? 360 - d : d;
}

void main() {
  // The sky's own quarters (USNO), to the minute, in UTC.
  final quarters = <(DateTime, double)>[
    (DateTime.utc(2000, 1, 6, 18, 14), 0),
    (DateTime.utc(2024, 1, 11, 11, 57), 0),
    (DateTime.utc(2024, 1, 18, 3, 52), 90),
    (DateTime.utc(2024, 1, 25, 17, 54), 180),
    (DateTime.utc(2024, 2, 2, 23, 18), 270),
    (DateTime.utc(2024, 4, 8, 18, 21), 0),
    (DateTime.utc(2025, 3, 14, 6, 55), 180),
  ];

  test('the Moon is where the sky has her: each quarter within a few '
      'minutes of the real one', () {
    for (final (at, target) in quarters) {
      // The Moon gains on the Sun about half a degree an hour.
      expect(
        _off(moonElongation(at), target),
        lessThan(0.05),
        reason: '$at',
      );
    }
  });

  test('phase and lit part follow her elongation', () {
    expect(moonPhase(DateTime.utc(2024, 1, 25, 17, 54)), closeTo(0.5, 0.002));
    expect(moonLit(0), closeTo(0, 1e-9));
    expect(moonLit(0.25), closeTo(0.5, 1e-9));
    expect(moonLit(0.5), closeTo(1, 1e-9));
  });
}
