import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/stats/week_review.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'seron_providers.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

const _dismissedKey = 'semana_cerrada';
const _noticeKey = 'semana_aviso';

/// Whether Inicio offers Tu semana now (Sunday afternoon): looked at again
/// on the hour.
final weekSeasonProvider = Provider<bool>((ref) {
  ref.watch(hourTurnProvider);
  return WeekReview.shownAt(ref.watch(clockProvider)());
});

final _dismissedRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_dismissedKey),
);

/// The week the Controller swiped away: it doesn't come back that Sunday.
final weekDismissedProvider = Provider<String?>(
  (ref) => ref.watch(_dismissedRawProvider).value,
);

/// What [weekDismissedProvider] holds for the week starting [start].
String weekKey(DateTime start) => '${start.year}-${start.month}-${start.day}';

Future<void> dismissWeek(WidgetRef ref, DateTime start) =>
    ref.read(prefsRepositoryProvider).set(_dismissedKey, weekKey(start));

final _noticeRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_noticeKey),
);

/// The Sunday notice that the week is ready: off unless turned on.
final weekNoticeProvider = Provider<bool>(
  (ref) => ref.watch(_noticeRawProvider).value == 'on',
);

Future<void> setWeekNotice(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_noticeKey, on ? 'on' : 'off');

/// This week and the one before, once the library, Sunny's and the ledger
/// have come; null until then. Worked out again only when one of them
/// changes or the day turns.
final weekReviewProvider = Provider<({WeekReview now, WeekReview before})?>((
  ref,
) {
  final games = ref.watch(gamesProvider).value;
  final movies = ref.watch(moviesProvider).value;
  final ledger = ref.watch(seronLedgerProvider).value;
  if (games == null || movies == null || ledger == null) return null;
  final start = WeekReview.weekOf(ref.watch(todayProvider));
  final before = DateTime(start.year, start.month, start.day - 7);
  return (
    now: WeekReview.of(
      start: start,
      games: games,
      movies: movies,
      ledger: ledger,
    ),
    before: WeekReview.of(
      start: before,
      games: games,
      movies: movies,
      ledger: ledger,
    ),
  );
});
