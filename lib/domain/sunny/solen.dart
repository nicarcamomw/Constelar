import '../logic/library_query.dart' show normalize;
import '../logic/seron.dart';
import 'movie.dart';

/// Solen: the light Sunny keeps from the worlds that are watched (movies
/// and series). Like Seron, it only accumulates: the ledger keeps the most
/// each work was ever worth, so deleting a movie or unmarking it never takes
/// Solen back.
///
/// Sunny has its own level, on the same curve as Tsuki's. Nv. 100 is
/// 495.000 Solen: some 2.000 movies seen. Almost impossible, on purpose.
abstract final class SolenRules {
  /// A work entered the library.
  static const added = 10;

  /// Seeing a movie: this, plus a Solen a minute.
  static const seen = 100;

  /// Minutes that count for one viewing (a 5-hour cut is not 5 movies).
  static const maxMinutes = 240;

  /// When the runtime is unknown.
  static const defaultMinutes = 100;

  /// Each viewing after the first, up to [maxRewatches].
  static const rewatch = 40;
  static const maxRewatches = 3;

  /// A review with something to say ([reviewMinLength] characters or more).
  static const review = 30;
  static const reviewMinLength = 20;

  /// A series, per episode seen: a Solen a minute of it.
  static const defaultEpisodeMinutes = 40;

  /// A series finished, on top of its episodes.
  static const seriesFinished = 300;

  /// The same work twice is one work.
  static String workKey(Movie m) => m.tmdbId != null
      ? '${m.isSeries ? 'tv' : 'tmdb'}:${m.tmdbId}'
      : 'titulo:${normalize(m.title)}${m.year == null ? '' : ':${m.year}'}';

  static List<SeronCredit> creditsFor(Movie m, DateTime now) {
    final w = workKey(m);
    DateTime when(DateTime d) => d.isAfter(now) ? now : d;
    SeronCredit credit(SeronSource s, int amount, DateTime at) => SeronCredit(
      key: '${s.name}:$w',
      source: s,
      amount: amount,
      title: m.title,
      at: when(at),
    );
    final seenAt = m.seenAt ?? m.updatedAt;
    final review = m.review?.trim() ?? '';
    final List<SeronCredit> watched;
    if (m.isSeries) {
      final minutes = m.episodesSeen * (m.runtime ?? defaultEpisodeMinutes);
      watched = [
        if (minutes > 0)
          credit(
            SeronSource.solenEpisodios,
            minutes,
            m.episodesAt ?? m.updatedAt,
          ),
        if (m.status.isSeen)
          credit(SeronSource.solenVista, seriesFinished, seenAt),
      ];
    } else {
      final minutes = (m.runtime ?? defaultMinutes).clamp(0, maxMinutes);
      final again = (m.viewings.length - 1).clamp(0, maxRewatches);
      watched = [
        if (m.status.isSeen)
          credit(SeronSource.solenVista, seen + minutes, seenAt),
        if (again > 0)
          credit(SeronSource.solenRevista, again * rewatch, m.viewings.last),
      ];
    }
    return [
      credit(SeronSource.solenObra, added, m.addedAt),
      ...watched,
      if (review.length >= reviewMinLength)
        credit(SeronSource.solenResena, SolenRules.review, m.updatedAt),
    ];
  }

  /// Every work's credits; one in the library twice counts once, at its best.
  static List<SeronCredit> creditsForAll(Iterable<Movie> works, DateTime now) {
    final best = <String, SeronCredit>{};
    for (final m in works) {
      for (final c in creditsFor(m, now)) {
        final old = best[c.key];
        if (old == null || c.amount > old.amount) best[c.key] = c;
      }
    }
    return best.values.toList();
  }

  /// What the library would be worth from scratch.
  static int of(Iterable<Movie> works) =>
      creditsForAll(works, DateTime(9999)).fold(0, (sum, c) => sum + c.amount);
}
