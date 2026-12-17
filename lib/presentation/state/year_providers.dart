import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/stats/year_review.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'seron_providers.dart';

/// The year to look back on (see [YearReview.yearAt]), and whether Inicio
/// offers it now: looked at again when the day turns.
final yearSeasonProvider = Provider<({int year, bool season})>((ref) {
  final today = ref.watch(todayProvider);
  return (year: YearReview.yearAt(today), season: YearReview.seasonAt(today));
});

/// The year in Constelar, once the library, Sunny's and the ledger have
/// all come; null until then. Worked out again only when one of them
/// changes.
final yearReviewProvider = Provider<YearReview?>((ref) {
  final games = ref.watch(gamesProvider).value;
  final movies = ref.watch(moviesProvider).value;
  final ledger = ref.watch(seronLedgerProvider).value;
  if (games == null || movies == null || ledger == null) return null;
  return YearReview.of(
    year: ref.watch(yearSeasonProvider.select((s) => s.year)),
    games: games,
    movies: movies,
    ledger: ledger,
  );
});

/// What Inicio's card shows of the year: its days with light (the ring),
/// and whether there's anything to look back on; null until the library
/// and the ledger have come. A fraction of the whole review, and nothing
/// to work out for a change that's on neither (a rating, a status): the
/// whole one is only asked for while no day has light yet.
final yearGlanceProvider = Provider<({int year, Set<int> active, bool empty})?>(
  (ref) {
    final games = ref.watch(gamesProvider).value;
    final ledger = ref.watch(seronLedgerProvider).value;
    if (games == null || ledger == null) return null;
    final year = ref.watch(yearSeasonProvider.select((s) => s.year));
    final active = YearReview.activeDaysOf(
      year: year,
      games: games,
      ledger: ledger,
    );
    if (active.isNotEmpty) return (year: year, active: active, empty: false);
    final review = ref.watch(yearReviewProvider);
    if (review == null) return null;
    return (year: year, active: active, empty: review.isEmpty);
  },
);
