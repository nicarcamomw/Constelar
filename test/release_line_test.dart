import 'package:constelar/l10n/l10n.dart';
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
}
