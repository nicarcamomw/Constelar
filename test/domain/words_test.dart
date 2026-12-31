import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_visuals.dart'
    show formatRuntime, formatVotes;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('es'));
  setUp(() => Intl.defaultLocale = 'es');
  tearDown(() => Intl.defaultLocale = null);

  test('the days left are dates apart, whatever the clocks do', () {
    // Every day of a year, so also those the clocks change where this runs
    // (Chile's, early in September and in April).
    for (var d = 1; d <= 365; d++) {
      final now = DateTime(2026, 1, d, 9);
      expect(l.timeLeft(DateTime(2026, 1, d + 3), now), l.daysLeft(3));
      expect(l.timeLeft(DateTime(2026, 1, d + 1), now), l.lastDay);
    }
  });

  test('hours, and what is almost one', () {
    expect(formatHours(0.75), '45\u00a0min');
    expect(formatHours(0.995), '1\u00a0h');
    expect(formatHours(12.5), '12,5\u00a0h');
  });

  test("a movie's length and its votes", () {
    expect(formatRuntime(l, 45), '45\u00a0min');
    expect(formatRuntime(l, 120), '2\u00a0h');
    expect(formatRuntime(l, 155), '2\u00a0h 35\u00a0min');
    expect(formatVotes(912000), '912 k');
    expect(formatVotes(999700), '1 M');
    expect(formatVotes(1240000, decimal: ','), '1,2 M');
  });
}
