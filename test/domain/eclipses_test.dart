import 'package:constelar/domain/logic/eclipses.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Greatest eclipse, from NASA's eclipse catalogs (UTC).
  final known = <(DateTime, EclipseKind)>[
    (DateTime.utc(2017, 8, 21, 18, 25), EclipseKind.solarTotal),
    (DateTime.utc(2019, 7, 2, 19, 23), EclipseKind.solarTotal),
    (DateTime.utc(2020, 12, 14, 16, 13), EclipseKind.solarTotal),
    (DateTime.utc(2023, 4, 20, 4, 16), EclipseKind.solarTotal), // hybrid
    (DateTime.utc(2023, 10, 14, 18, 0), EclipseKind.solarAnnular),
    (DateTime.utc(2024, 4, 8, 18, 17), EclipseKind.solarTotal),
    (DateTime.utc(2024, 10, 2, 18, 45), EclipseKind.solarAnnular),
    (DateTime.utc(2025, 3, 29, 10, 47), EclipseKind.solarPartial),
    (DateTime.utc(2025, 9, 21, 19, 42), EclipseKind.solarPartial),
    (DateTime.utc(2026, 2, 17, 12, 12), EclipseKind.solarAnnular),
    (DateTime.utc(2026, 8, 12, 17, 46), EclipseKind.solarTotal),
    (DateTime.utc(2027, 2, 6, 16, 0), EclipseKind.solarAnnular),
    (DateTime.utc(2027, 8, 2, 10, 7), EclipseKind.solarTotal),
    (DateTime.utc(2022, 5, 16, 4, 11), EclipseKind.lunarTotal),
    (DateTime.utc(2022, 11, 8, 10, 59), EclipseKind.lunarTotal),
    (DateTime.utc(2023, 10, 28, 20, 14), EclipseKind.lunarPartial),
    (DateTime.utc(2024, 9, 18, 2, 44), EclipseKind.lunarPartial),
    (DateTime.utc(2025, 3, 14, 6, 58), EclipseKind.lunarTotal),
    (DateTime.utc(2025, 9, 7, 18, 11), EclipseKind.lunarTotal),
    (DateTime.utc(2026, 3, 3, 11, 33), EclipseKind.lunarTotal),
    (DateTime.utc(2026, 8, 28, 4, 12), EclipseKind.lunarPartial),
  ];

  test('finds the real eclipses, what they are and when', () {
    for (final (at, kind) in known) {
      final e = eclipseOn(at);
      expect(e?.kind, kind, reason: '$at');
      expect(
        e!.greatest.difference(at).inMinutes.abs(),
        lessThanOrEqualTo(6),
        reason: '$at: ${e.greatest}',
      );
    }
  });

  test('a partial one says how much it covers', () {
    // 2025-03-29: 0.94 of the Sun; 2023-10-28: 0.12 of the Moon.
    expect(
      eclipseOn(DateTime.utc(2025, 3, 29, 12))!.magnitude,
      closeTo(0.94, 0.03),
    );
    expect(
      eclipseOn(DateTime.utc(2023, 10, 28, 12))!.magnitude,
      closeTo(0.12, 0.03),
    );
  });

  test('nothing on other days, nor for a penumbral one', () {
    var found = 0;
    for (
      var d = DateTime.utc(2026, 1, 1);
      d.year == 2026;
      d = d.add(const Duration(days: 1))
    ) {
      if (eclipseOn(d) != null) found++;
    }
    // 2026: two of the Sun and two of the Moon.
    expect(found, 4);
    expect(eclipseOn(DateTime.utc(2026, 12, 14)), isNull);
    // 2024-03-25: penumbral only.
    expect(eclipseOn(DateTime.utc(2024, 3, 25, 7)), isNull);
  });
}
