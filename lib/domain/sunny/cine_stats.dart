import '../logic/seron.dart';
import '../stats/insights.dart' show Bar;
import 'movie.dart';

/// Sunny's cinema, read as numbers: what was watched, how long, what kind,
/// by whom, from when, and where the Solen came from.
class CineStats {
  const CineStats({
    required this.works,
    required this.moviesSeen,
    required this.seriesFinished,
    required this.episodesSeen,
    required this.minutes,
    required this.rewatches,
    required this.viewingsByMonth,
    required this.minutesByGenre,
    required this.directors,
    required this.decades,
    required this.statuses,
    required this.averageRating,
    required this.rated,
    required this.favorite,
    required this.longest,
    required this.solenBySource,
  });

  /// Everything in the library, to see or seen.
  final int works;
  final int moviesSeen;
  final int seriesFinished;

  /// Episodes seen, in every series (finished or not).
  final int episodesSeen;

  /// Minutes watched, rewatches and episodes included.
  final int minutes;

  /// Viewings after the first one.
  final int rewatches;

  /// Viewings per month, the last 12 months, oldest first. Label: "2026-11".
  final List<Bar> viewingsByMonth;

  /// Minutes per genre, most first; a work counts in each of its genres.
  /// The rest fold into [others].
  final List<Bar> minutesByGenre;

  /// Works seen per director (or creator), most first.
  final List<Bar> directors;

  /// Works seen per decade, oldest first. Label: "1990".
  final List<Bar> decades;

  /// Works per status, in the statuses' own order.
  final Map<MovieStatus, int> statuses;

  /// 1..5, or null with nothing rated.
  final double? averageRating;
  final int rated;

  /// The best rated (the latest of a tie), if any is rated 4 or more.
  final Movie? favorite;

  /// The longest movie seen, if any has a runtime.
  final Movie? longest;

  /// Solen per source, most first (from the ledger).
  final List<(SeronSource, int)> solenBySource;

  static const others = 'otros';
  static const _maxGenres = 6;
  static const _maxDirectors = 6;

  bool get isEmpty =>
      moviesSeen == 0 && seriesFinished == 0 && episodesSeen == 0;

  double get hours => minutes / 60;

  static CineStats of(
    List<Movie> movies,
    Iterable<SeronEntry> ledger,
    DateTime now,
  ) {
    final statuses = {for (final s in MovieStatus.values) s: 0};
    final genreMinutes = <String, int>{};
    final directors = <String, int>{};
    final decades = <int, int>{};
    final ratings = <double>[];
    var moviesSeen = 0, seriesFinished = 0, episodes = 0, minutes = 0;
    var rewatches = 0;
    Movie? favorite, longest;

    // The last 12 months, this one included.
    final months = [
      for (var i = 11; i >= 0; i--) DateTime(now.year, now.month - i),
    ];
    String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
    final perMonth = {for (final m in months) key(m): 0};

    for (final m in movies) {
      statuses[m.status] = statuses[m.status]! + 1;
      final watched = m.minutesWatched;
      minutes += watched;
      if (m.isSeries) episodes += m.episodesSeen;
      for (final g in m.genres) {
        if (watched > 0) genreMinutes[g] = (genreMinutes[g] ?? 0) + watched;
      }
      for (final v in m.viewings) {
        final k = key(v);
        if (perMonth.containsKey(k)) perMonth[k] = perMonth[k]! + 1;
      }
      if (m.viewings.length > 1) rewatches += m.viewings.length - 1;

      final seen = m.status.isSeen;
      // A series under way already says something of who made it.
      final counts = seen || (m.isSeries && m.episodesSeen > 0);
      if (seen) m.isSeries ? seriesFinished++ : moviesSeen++;
      if (counts) {
        for (final d in m.directors) {
          directors[d] = (directors[d] ?? 0) + 1;
        }
        if (m.year != null) {
          final decade = m.year! ~/ 10 * 10;
          decades[decade] = (decades[decade] ?? 0) + 1;
        }
      }
      if (m.rating != null) {
        ratings.add(m.rating!);
        if (m.rating! >= 4 &&
            (favorite == null ||
                m.rating! > favorite.rating! ||
                (m.rating == favorite.rating &&
                    m.updatedAt.isAfter(favorite.updatedAt)))) {
          favorite = m;
        }
      }
      if (seen &&
          !m.isSeries &&
          m.runtime != null &&
          (longest == null || m.runtime! > longest.runtime!)) {
        longest = m;
      }
    }

    int byValue(MapEntry<String, int> a, MapEntry<String, int> b) =>
        b.value != a.value
        ? b.value.compareTo(a.value)
        : a.key.compareTo(b.key);

    final genreList = genreMinutes.entries.toList()..sort(byValue);
    final genres = [
      for (final e in genreList.take(_maxGenres))
        Bar(e.key, e.value.toDouble()),
    ];
    final rest = genreList.skip(_maxGenres).fold(0, (s, e) => s + e.value);
    if (rest > 0) genres.add(Bar(others, rest.toDouble()));

    final directorList = directors.entries.toList()..sort(byValue);
    final decadeList = decades.keys.toList()..sort();

    final bySource = <SeronSource, int>{};
    for (final e in ledger) {
      if (!e.source.isSolen) continue;
      bySource[e.source] = (bySource[e.source] ?? 0) + e.amount;
    }
    final sources = [for (final e in bySource.entries) (e.key, e.value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));

    return CineStats(
      works: movies.length,
      moviesSeen: moviesSeen,
      seriesFinished: seriesFinished,
      episodesSeen: episodes,
      minutes: minutes,
      rewatches: rewatches,
      viewingsByMonth: [
        for (final m in months) Bar(key(m), perMonth[key(m)]!.toDouble()),
      ],
      minutesByGenre: genres,
      directors: [
        for (final e in directorList.take(_maxDirectors))
          Bar(e.key, e.value.toDouble()),
      ],
      decades: [for (final d in decadeList) Bar('$d', decades[d]!.toDouble())],
      statuses: statuses,
      averageRating: ratings.isEmpty
          ? null
          : ratings.reduce((a, b) => a + b) / ratings.length,
      rated: ratings.length,
      favorite: favorite,
      longest: longest,
      solenBySource: sources,
    );
  }
}
