import 'package:constelar/domain/logic/greeting_moment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  GreetingKind kind(DateTime now, {bool south = false, DateTime? firstDay}) =>
      GreetingMoment.at(now, south: south, firstDay: firstDay).kind;

  group('the greeting', () {
    test('an ordinary day goes by the hour', () {
      final day = DateTime(2026, 12, 4);
      expect(kind(day.add(const Duration(hours: 5))), GreetingKind.morning);
      expect(kind(day.add(const Duration(hours: 12))), GreetingKind.afternoon);
      expect(kind(day.add(const Duration(hours: 20))), GreetingKind.night);
      expect(
        kind(day.add(const Duration(hours: 23, minutes: 59))),
        GreetingKind.night,
      );
    });

    test('from midnight to 5 the Controller is still up', () {
      expect(kind(DateTime(2026, 12, 5)), GreetingKind.lateNight);
      expect(kind(DateTime(2026, 12, 5, 4, 59)), GreetingKind.lateNight);
      expect(kind(DateTime(2026, 12, 5, 5)), GreetingKind.morning);
    });

    test('the night of a great meteor shower, all of it', () {
      // The Gemínidas peak on the 14th: the night from the 13th to the 14th.
      expect(kind(DateTime(2026, 12, 13, 20)), GreetingKind.meteors);
      expect(kind(DateTime(2026, 12, 14, 3)), GreetingKind.meteors);
      // Not by day, and not on an ordinary night.
      expect(kind(DateTime(2026, 12, 14, 10)), GreetingKind.morning);
      expect(kind(DateTime(2026, 12, 4, 22)), GreetingKind.night);
    });

    test('a shower is greeted where it is seen', () {
      // The Perseidas climb high in the north, barely in the south.
      final peak = DateTime(2026, 8, 12, 22);
      expect(kind(peak), GreetingKind.meteors);
      expect(kind(peak, south: true), GreetingKind.night);
      // The Eta Acuáridas, the other way round.
      final eta = DateTime(2026, 5, 5, 22);
      expect(kind(eta, south: true), GreetingKind.meteors);
      expect(kind(eta), GreetingKind.night);
    });

    test('only a few nights a year say so', () {
      for (final south in [false, true]) {
        var nights = 0;
        for (
          var d = DateTime(2026, 1, 1);
          d.year == 2026;
          d = DateTime(d.year, d.month, d.day + 1)
        ) {
          if (GreetingMoment.meteorsTonight(
            DateTime(d.year, d.month, d.day, 21),
            south: south,
          )) {
            nights++;
          }
        }
        expect(nights, inInclusiveRange(3, 10), reason: 'south: $south');
      }
    });

    test('an eclipse of the Sun by day, one of the Moon by night', () {
      // 12 Aug 2026: total eclipse of the Sun.
      expect(kind(DateTime(2026, 8, 12, 13)), GreetingKind.eclipseDay);
      expect(kind(DateTime(2026, 8, 11, 13)), GreetingKind.afternoon);
    });

    test('an eclipse of the Moon is greeted all of its night, and not the '
        'evening after', () {
      // 14 Mar 2025, greatest about 06:59 UTC.
      final greatest = DateTime.utc(2025, 3, 14, 6, 59).toLocal();
      final evening = greatest.hour >= 12 ? greatest.day : greatest.day - 1;
      DateTime at(int day, int hour) => DateTime(2025, 3, evening + day, hour);
      expect(kind(at(0, 22)), GreetingKind.eclipseNight);
      expect(kind(at(1, 2)), GreetingKind.eclipseNight);
      expect(kind(at(1, 10)), GreetingKind.morning);
      expect(kind(at(1, 22)), GreetingKind.night, reason: 'long over');
      expect(
        kind(at(0, 2)),
        GreetingKind.lateNight,
        reason: 'the night before',
      );
    });

    test('the day they came, a year on and every year after', () {
      final first = DateTime(2025, 12, 15, 18, 30);
      final day = GreetingMoment.at(DateTime(2026, 12, 15, 9), firstDay: first);
      expect(day.kind, GreetingKind.anniversary);
      expect(day.years, 1);
      expect(
        GreetingMoment.at(DateTime(2028, 12, 15, 23), firstDay: first).years,
        3,
      );
      // Above everything else, all day long.
      expect(
        kind(DateTime(2026, 12, 15, 2), firstDay: first),
        GreetingKind.anniversary,
      );
      // Not the first day itself, nor the day after.
      expect(
        kind(DateTime(2025, 12, 15, 9), firstDay: first),
        isNot(GreetingKind.anniversary),
      );
      expect(
        kind(DateTime(2026, 12, 16, 9), firstDay: first),
        GreetingKind.morning,
      );
      expect(kind(DateTime(2026, 12, 15, 9)), GreetingKind.morning);
    });

    test('a first day on 29 February comes back on the 28th', () {
      final leap = DateTime(2028, 2, 29);
      expect(GreetingMoment.anniversaryYears(DateTime(2029, 2, 28), leap), 1);
      expect(GreetingMoment.anniversaryYears(DateTime(2029, 3, 1), leap), 0);
      expect(GreetingMoment.anniversaryYears(DateTime(2032, 2, 29), leap), 4);
      expect(GreetingMoment.anniversaryYears(DateTime(2032, 2, 28), leap), 0);
    });
  });
}
