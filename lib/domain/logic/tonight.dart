import 'dart:math' as math;

import '../entities/game.dart';
import '../sunny/movie.dart';

/// The part of the day the picks are for: it names them, and at night it
/// also bounds how long they can last.
enum DayPart { morning, afternoon, night }

DayPart dayPartOf(DateTime now) => now.hour >= 5 && now.hour < 12
    ? DayPart.morning
    : now.hour >= 12 && now.hour < 19
    ? DayPart.afternoon
    : DayPart.night;

/// Minutes left tonight before half past one, at least an hour: how long a
/// pick can last. Null by day, when anything fits.
int? minutesLeftTonight(DateTime now) {
  if (dayPartOf(now) != DayPart.night) return null;
  // Past midnight the half past one is today's; before it, tomorrow's.
  final end = DateTime(
    now.year,
    now.month,
    now.day + (now.hour >= 5 ? 1 : 0),
    1,
    30,
  );
  return math.max(60, end.difference(now).inMinutes);
}

/// Kept this long without being started, it's been waiting.
const waitingAfter = Duration(days: 60);

/// Why a pick was picked: what the line under it says.
enum TonightWhy {
  /// A series under way: its next episode ([TonightPick.n]).
  nextEpisode,

  /// A series not begun: one episode lasts [TonightPick.minutes].
  startSeries,

  /// It fits in what's left of the night ([TonightPick.minutes]).
  fits,

  /// The genre most seen ([TonightPick.genre]).
  genre,

  /// Kept since [TonightPick.since].
  waiting,

  /// How long it lasts, by day ([TonightPick.minutes]).
  runtime,

  /// Seen, and marked to be seen once more.
  again,

  /// A world under way, [TonightPick.n] % along.
  progress,

  /// A world under way, [TonightPick.hours] in.
  hours,

  /// A world under way, nothing counted yet.
  started,

  /// A world the Controller already has.
  owned,
}

class TonightPick<T> {
  const TonightPick(
    this.item,
    this.why, {
    this.n,
    this.minutes,
    this.since,
    this.genre,
    this.hours,
  });

  final T item;
  final TonightWhy why;
  final int? n;
  final int? minutes;
  final DateTime? since;
  final String? genre;
  final double? hours;
}

/// A shuffle that holds all day and changes overnight: the same picks
/// each time the library opens today, others tomorrow.
int _dayOrder(String id, DateTime now) {
  var h = now.year * 10000 + now.month * 100 + now.day;
  for (final c in id.codeUnits) {
    h = (h * 31 + c) & 0x3fffffff;
  }
  // Mixed once more, so close ids don't keep close places.
  h = ((h ^ (h >> 13)) * 0x5bd1e995) & 0x3fffffff;
  return h ^ (h >> 15);
}

/// Up to [count] of [movies] for now: the series under way first (their
/// next episode, at most two), then what waits to be seen and fits the
/// time left, the most seen genre and the longest kept ahead. What's marked
/// to be seen again takes the last place every other day, and the ones left
/// empty. [notYet] (not out yet) are left out.
List<TonightPick<Movie>> tonightMovies(
  List<Movie> movies,
  DateTime now, {
  Set<String> notYet = const {},
  String? topGenre,
  int count = 3,
}) {
  final left = minutesLeftTonight(now);
  bool fits(int? minutes) =>
      left == null || (minutes != null && minutes <= left);
  final picks = <TonightPick<Movie>>[];

  final going = [
    for (final m in movies)
      // One whose length TMDB doesn't say goes all the same: an episode
      // rarely fills a night, and it's what they're watching.
      // Seen whole and put back to Viendo, it has no next one.
      if (m.isSeries &&
          m.status == MovieStatus.viendo &&
          (m.episodes == null || m.episodesSeen < m.episodes!) &&
          (m.runtime == null || fits(m.runtime)))
        m,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  for (final m in going.take(math.min(2, count))) {
    picks.add(
      TonightPick(
        m,
        TonightWhy.nextEpisode,
        n: m.episodesSeen + 1,
        minutes: m.runtime,
      ),
    );
  }

  bool waited(Movie m) => now.difference(m.addedAt) >= waitingAfter;
  bool theirs(Movie m) => topGenre != null && m.genres.contains(topGenre);
  int score(Movie m) => (theirs(m) ? 2 : 0) + (waited(m) ? 1 : 0);
  final waiting =
      [
        for (final m in movies)
          if (m.status == MovieStatus.porVer &&
              !notYet.contains(m.id) &&
              fits(m.runtime))
            m,
      ]..sort((a, b) {
        final c = score(b).compareTo(score(a));
        return c != 0
            ? c
            : _dayOrder(a.id, now).compareTo(_dayOrder(b.id, now));
      });
  final again = [
    for (final m in movies)
      if (m.again && m.status.isSeen && fits(m.runtime)) m,
  ]..sort((a, b) => _dayOrder(a.id, now).compareTo(_dayOrder(b.id, now)));
  final room = again.isNotEmpty && now.day.isEven ? count - 1 : count;
  for (final m in waiting) {
    if (picks.length >= room) break;
    picks.add(switch (m) {
      _ when waited(m) => TonightPick(m, TonightWhy.waiting, since: m.addedAt),
      _ when theirs(m) => TonightPick(m, TonightWhy.genre, genre: topGenre),
      _ when m.isSeries && m.runtime != null => TonightPick(
        m,
        TonightWhy.startSeries,
        minutes: m.runtime,
      ),
      _ when left != null => TonightPick(
        m,
        TonightWhy.fits,
        minutes: m.runtime,
      ),
      _ when m.runtime != null => TonightPick(
        m,
        TonightWhy.runtime,
        minutes: m.runtime,
      ),
      _ => TonightPick(m, TonightWhy.waiting, since: m.addedAt),
    });
  }
  for (final m in again) {
    if (picks.length >= count) break;
    picks.add(TonightPick(m, TonightWhy.again, minutes: m.runtime));
  }
  return picks;
}

/// Up to [count] of [games] for now: the worlds under way first (the
/// latest touched, at most two), then the ones waiting, those already the
/// Controller's and the longest kept ahead. [notYet] (not out yet) are left
/// out.
List<TonightPick<Game>> tonightGames(
  List<Game> games,
  DateTime now, {
  Set<String> notYet = const {},
  int count = 3,
}) {
  final picks = <TonightPick<Game>>[];
  final going = [
    for (final g in games)
      if (g.status == GameStatus.jugando) g,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  for (final g in going.take(math.min(2, count))) {
    picks.add(
      g.progress > 0
          ? TonightPick(g, TonightWhy.progress, n: g.progress)
          : g.hours > 0
          ? TonightPick(g, TonightWhy.hours, hours: g.hours)
          : TonightPick(g, TonightWhy.started),
    );
  }

  bool waited(Game g) => now.difference(g.addedAt) >= waitingAfter;
  int score(Game g) => (g.owned ? 2 : 0) + (waited(g) ? 1 : 0);
  final waiting =
      [
        for (final g in games)
          if (g.status == GameStatus.pendiente && !notYet.contains(g.id)) g,
      ]..sort((a, b) {
        final c = score(b).compareTo(score(a));
        return c != 0
            ? c
            : _dayOrder(a.id, now).compareTo(_dayOrder(b.id, now));
      });
  for (final g in waiting) {
    if (picks.length >= count) break;
    picks.add(
      g.owned
          ? TonightPick(g, TonightWhy.owned, since: g.addedAt)
          : TonightPick(g, TonightWhy.waiting, since: g.addedAt),
    );
  }
  return picks;
}

/// The one of [items] kept longest without being started, if it's been
/// waiting: the shelf's quiet reminder.
T? longestWaiting<T>(
  Iterable<T> items,
  DateTime Function(T) addedAt,
  DateTime now,
) {
  T? oldest;
  for (final x in items) {
    if (oldest == null || addedAt(x).isBefore(addedAt(oldest))) oldest = x;
  }
  if (oldest == null || now.difference(addedAt(oldest)) < waitingAfter) {
    return null;
  }
  return oldest;
}
