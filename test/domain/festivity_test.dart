import 'package:constelar/domain/logic/festivity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each season on its days, and none the rest of the year', () {
    Festivity? on(int m, int d) => Festivity.at(DateTime(2026, m, d, 13));
    expect(on(11, 30), isNull);
    expect(on(12, 1), Festivity.christmas);
    expect(on(12, 26), Festivity.christmas);
    expect(on(12, 27), Festivity.newYear);
    expect(on(1, 2), Festivity.newYear);
    expect(on(1, 3), isNull);
    expect(on(2, 6), isNull);
    expect(on(2, 14), Festivity.valentine);
    expect(on(2, 15), isNull);
    expect(on(10, 16), isNull);
    expect(on(10, 31), Festivity.halloween);
    expect(on(11, 1), Festivity.halloween);
    expect(on(11, 2), isNull);
    expect(on(7, 1), isNull);
  });

  test('it snows on Christmas Day only', () {
    Festivity? sky(int m, int d) => Festivity.inTheSky(DateTime(2026, m, d));
    expect(sky(12, 24), isNull);
    expect(sky(12, 25), Festivity.christmas);
    expect(sky(12, 26), isNull);
    expect(sky(12, 30), isNull);
    expect(sky(12, 31), Festivity.newYear);
    expect(sky(1, 1), Festivity.newYear);
    expect(sky(1, 2), isNull);
  });

  test('the sky and the greeting keep to days that have a row too', () {
    for (
      var d = DateTime(2026);
      d.year < 2028;
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final wished = Festivity.wishedOn(d), sky = Festivity.inTheSky(d);
      if (wished != null) expect(Festivity.at(d), wished, reason: '$d');
      if (sky != null) expect(Festivity.at(d), isNotNull, reason: '$d');
    }
  });
}
