import 'package:constelar/domain/sky/meteor_showers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('meteor showers', () {
    test('the Gemínidas on their peak night, strong', () {
      final s = MeteorShower.at(DateTime(2026, 12, 14, 23));
      expect(s?.shower.id, 'geminidas');
      expect(s!.strength, greaterThanOrEqualTo(0.85));
    });

    test('an ordinary night has none', () {
      expect(MeteorShower.at(DateTime(2026, 12, 4, 23)), isNull);
      expect(MeteorShower.at(DateTime(2026, 3, 10, 1)), isNull);
    });

    test('fades either side of the peak', () {
      double at(DateTime t) => MeteorShower.at(t)?.strength ?? 0;
      final peak = at(DateTime(2026, 8, 12, 23));
      final after = at(DateTime(2026, 8, 14, 23));
      final later = at(DateTime(2026, 8, 18, 23));
      expect(peak, greaterThan(after));
      expect(after, greaterThan(later));
      expect(
        MeteorShower.at(DateTime(2026, 8, 12, 23))?.shower.id,
        'perseidas',
      );
    });

    test('stronger at night than at midday', () {
      final night = MeteorShower.at(DateTime(2026, 12, 14, 2))!.strength;
      final noon = MeteorShower.at(DateTime(2026, 12, 14, 13))!.strength;
      expect(noon, lessThan(night));
      expect(MeteorShower.nightOf(DateTime(2026, 1, 1, 23)), 1);
      expect(
        MeteorShower.nightOf(DateTime(2026, 1, 1, 13, 30)),
        closeTo(0.55, 0.01),
      );
    });

    test('the Cuadrántidas across new year, barely from the south', () {
      final north = MeteorShower.at(DateTime(2027, 1, 3, 23));
      expect(north?.shower.id, 'cuadrantidas');
      final south = MeteorShower.at(DateTime(2027, 1, 3, 23), south: true);
      expect(south?.strength ?? 0, lessThan(north!.strength / 4));
      // The last days of December already feel next year's peak.
      final cu = MeteorShower.all.firstWhere((s) => s.id == 'cuadrantidas');
      expect(cu.strengthAt(DateTime(2026, 12, 31, 12)), greaterThan(0));
    });

    test('steps of a twentieth: the sky repaints its rate rarely', () {
      for (var h = 0; h < 48; h++) {
        final s = MeteorShower.at(
          DateTime(2026, 12, 13).add(Duration(hours: h)),
        );
        if (s == null) continue;
        expect(
          (s.strength * 20 - (s.strength * 20).round()).abs(),
          lessThan(1e-9),
        );
      }
    });
  });
}
