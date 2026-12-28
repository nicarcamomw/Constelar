import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/domain/logic/release_day.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 20, 15);

  test('a poster says the day of what is still to come, the year of the '
      'rest', () {
    expect(
      releaseLine(2027, DateTime(2027, 3, 12), now: now),
      formatDay(DateTime(2027, 3, 12), now: now),
    );
    expect(
      releaseLine(2027, DateTime(2027, 3, 12), now: now),
      contains('2027'),
    );
    expect(
      releaseLine(2026, DateTime(2026, 12, 25), now: now),
      allOf(contains('25'), isNot(contains('2026'))),
    );
    // Out today or before: its year.
    expect(releaseLine(2026, DateTime(2026, 12, 20), now: now), '2026');
    expect(releaseLine(2019, DateTime(2019, 5, 1), now: now), '2019');
    expect(releaseLine(2026, null, now: now), '2026');
    expect(releaseLine(null, null, now: now), isNull);
  });

  test('one of which only the year or the quarter is known says no day', () {
    final l = lookupAppLocalizations(const Locale('es'));
    final end = DateTime(2027, 12, 31), march = DateTime(2027, 3, 31);
    expect(gamePrecision(end), DatePrecision.year);
    expect(gamePrecision(end, DatePrecision.day), DatePrecision.day);
    expect(gamePrecision(march), DatePrecision.day);
    expect(
      releaseLine(2027, end, precision: DatePrecision.year, now: now),
      '2027',
    );
    expect(vagueDate(l, end, DatePrecision.year), 'Durante 2027');
    expect(
      vagueDate(l, march, DatePrecision.quarter),
      'Primer trimestre de 2027',
    );
    expect(
      vagueDate(l, end, DatePrecision.quarter),
      'Cuarto trimestre de 2027',
    );
    expect(formatRelease(l, end, DatePrecision.year), '2027');
  });
}
