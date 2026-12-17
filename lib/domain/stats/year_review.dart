import '../entities/game.dart';
import '../logic/racha.dart';
import '../logic/seron.dart';
import '../sunny/movie.dart';

/// A light of the year's sky: a world that became a star (Tsuki) or a
/// movie seen, a series finished (Sunny), on its day.
class YearStar {
  const YearStar({
    required this.day,
    required this.sunny,
    required this.title,
    this.rating,
  });

  /// Days since January 1st (0..365).
  final int day;
  final bool sunny;
  final String title;

  /// 1..5 when it was rated: the better, the brighter.
  final double? rating;
}

/// The year in Constelar, from the library and the ledger: only what they
/// really know. Hours in Tsuki are the ones the ledger saw added this year
/// (not what a world brought when it arrived); time in Sunny is each
/// viewing's runtime and the minutes of episodes seen.
class YearReview {
  const YearReview({
    required this.year,
    required this.stars,
    required this.hours,
    required this.genre,
    required this.platform,
    required this.bestWorld,
    required this.seron,
    required this.seen,
    required this.moviesSeen,
    required this.seriesFinished,
    required this.minutes,
    required this.byMonth,
    required this.director,
    required this.directorWorks,
    required this.bestWork,
    required this.solen,
    required this.activeDays,
    required this.longestStreak,
    required this.sky,
  });

  final int year;

  // ── Tsuki ──

  /// Worlds that became stars this year, in the order they did.
  final List<Game> stars;

  /// Hours crossing worlds this year.
  final double hours;

  /// The constellation (genre) and platform with the most hours this year
  /// (or, without hours, the most stars).
  final String? genre;
  final String? platform;

  /// The best rated of this year's stars.
  final Game? bestWorld;

  /// Seron gathered this year.
  final int seron;

  // ── Sunny ──

  /// Movies seen (each first viewing this year) and series finished, in
  /// the order they were.
  final List<Movie> seen;
  final int moviesSeen;
  final int seriesFinished;

  /// Minutes watched this year: viewings (rewatches too) and episodes.
  final int minutes;

  /// Viewings and series finished per month, January first.
  final List<int> byMonth;

  /// The director (or creator) seen most this year, and how many works.
  final String? director;
  final int directorWorks;

  /// The best rated of what was seen this year.
  final Movie? bestWork;

  /// Solen gathered this year.
  final int solen;

  // ── Both ──

  /// The days with progress in either world, as days since January 1st.
  final Set<int> activeDays;

  /// The longest streak inside this year.
  final int longestStreak;

  /// Every star of the year, in the order they lit.
  final List<YearStar> sky;

  bool get hasTsuki => stars.isNotEmpty || hours >= 1;
  bool get hasSunny => seen.isNotEmpty || minutes > 0;
  bool get isEmpty => !hasTsuki && !hasSunny && activeDays.isEmpty;

  /// The month with the most viewings (0 = January), or null with none.
  int? get peakMonth {
    var best = -1, at = -1;
    for (var i = 0; i < byMonth.length; i++) {
      if (byMonth[i] > best) {
        best = byMonth[i];
        at = i;
      }
    }
    return best > 0 ? at : null;
  }

  /// Days in [year].
  int get length => lengthOf(year);

  /// Days in [year].
  static int lengthOf(int year) =>
      DateTime.utc(year + 1).difference(DateTime.utc(year)).inDays;

  /// The days of [year] with light (0 = January 1st): Inicio's card needs
  /// only these, not the whole review.
  static Set<int> activeDaysOf({
    required int year,
    required Iterable<Game> games,
    required Iterable<SeronEntry> ledger,
  }) => {
    for (final d in Racha.activeDates(ledger, games))
      if (d.year == year)
        DateTime.utc(
          d.year,
          d.month,
          d.day,
        ).difference(DateTime.utc(year)).inDays,
  };

  /// The year to look back on at [now]: this one, except in the first
  /// half of January, when it's the one just gone.
  static int yearAt(DateTime now) =>
      now.month == 1 && now.day <= 15 ? now.year - 1 : now.year;

  /// Whether Inicio offers it at [now]: from December 1st to January 15th.
  static bool seasonAt(DateTime now) =>
      now.month == 12 || (now.month == 1 && now.day <= 15);

  static YearReview of({
    required int year,
    required Iterable<Game> games,
    required Iterable<Movie> movies,
    required Iterable<SeronEntry> ledger,
  }) {
    bool inYear(DateTime d) => d.year == year;
    int dayOf(DateTime d) => DateTime.utc(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime.utc(year)).inDays;

    // Tsuki: the stars, and the hours the ledger saw added.
    final stars = [
      for (final g in games)
        if (g.status.isStar && g.finishedAt != null && inYear(g.finishedAt!)) g,
    ]..sort((a, b) => a.finishedAt!.compareTo(b.finishedAt!));
    final arrivals = ArrivalFilter.of(games, ledger);
    final hoursByWorld = <String, double>{};
    var seron = 0, solen = 0;
    var episodeMinutes = 0;
    for (final e in ledger) {
      if (!inYear(e.at)) continue;
      if (e.source.isSolen) {
        solen += e.amount;
        if (e.source == SeronSource.solenEpisodios) episodeMinutes += e.amount;
      } else {
        seron += e.amount;
        if (e.source == SeronSource.horas && !arrivals.brought(e)) {
          final world = e.key.substring(e.key.indexOf(':') + 1);
          hoursByWorld[world] =
              (hoursByWorld[world] ?? 0) + e.amount / SeronRules.perHour;
        }
      }
    }
    final hours = hoursByWorld.values.fold(0.0, (a, b) => a + b);
    final byKey = {for (final g in games) SeronRules.worldKey(g): g};
    final genreWeight = <String, double>{};
    final platformWeight = <String, double>{};
    void weigh(Game g, double w) {
      for (final genre in g.genres) {
        genreWeight[genre] = (genreWeight[genre] ?? 0) + w;
      }
      final p = g.platform;
      if (p != null && p.isNotEmpty) {
        platformWeight[p] = (platformWeight[p] ?? 0) + w;
      }
    }

    if (hours >= 1) {
      hoursByWorld.forEach((world, h) {
        final g = byKey[world];
        if (g != null) weigh(g, h);
      });
    } else {
      for (final g in stars) {
        weigh(g, 1);
      }
    }
    String? top(Map<String, double> m) {
      String? best;
      var most = 0.0;
      m.forEach((k, v) {
        if (v > most) {
          most = v;
          best = k;
        }
      });
      return best;
    }

    final rated = [
      for (final g in stars)
        if (g.rating != null) g,
    ];
    rated.sort((a, b) {
      final byRating = b.rating!.compareTo(a.rating!);
      return byRating != 0 ? byRating : b.hours.compareTo(a.hours);
    });

    // Sunny: viewings this year, series finished this year.
    final seen = <(DateTime, Movie)>[];
    final byMonth = List<int>.filled(12, 0);
    var movieMinutes = 0;
    var moviesSeen = 0, seriesFinished = 0;
    final byDirector = <String, int>{};
    for (final m in movies) {
      if (m.isSeries) {
        final at = m.seenAt;
        if (m.status.isSeen && at != null && inYear(at)) {
          seriesFinished++;
          byMonth[at.month - 1]++;
          seen.add((at, m));
        }
        continue;
      }
      final views = [
        for (final v in m.viewings)
          if (inYear(v)) v,
      ];
      if (views.isEmpty) continue;
      movieMinutes += (m.runtime ?? 0) * views.length;
      for (final v in views) {
        byMonth[v.month - 1]++;
      }
      // Seen for the first time this year, or again: it's in this year's.
      moviesSeen++;
      seen.add((views.first, m));
    }
    seen.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, m) in seen) {
      for (final d in m.directors) {
        byDirector[d] = (byDirector[d] ?? 0) + 1;
      }
    }
    String? director;
    var directorWorks = 0;
    byDirector.forEach((d, n) {
      if (n > directorWorks) {
        directorWorks = n;
        director = d;
      }
    });
    final ratedWorks = [
      for (final (_, m) in seen)
        if (m.rating != null) m,
    ]..sort((a, b) => b.rating!.compareTo(a.rating!));

    // Both: the days with light, and the longest run of them.
    final active = activeDaysOf(year: year, games: games, ledger: ledger);
    var longest = 0;
    for (final d in active) {
      if (active.contains(d - 1)) continue;
      var end = d;
      while (active.contains(end + 1)) {
        end++;
      }
      if (end - d + 1 > longest) longest = end - d + 1;
    }

    final sky = <(DateTime, YearStar)>[
      for (final g in stars)
        (
          g.finishedAt!,
          YearStar(
            day: dayOf(g.finishedAt!),
            sunny: false,
            title: g.title,
            rating: g.rating,
          ),
        ),
      for (final (at, m) in seen)
        (
          at,
          YearStar(
            day: dayOf(at),
            sunny: true,
            title: m.title,
            rating: m.rating,
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    return YearReview(
      year: year,
      stars: stars,
      hours: hours,
      genre: top(genreWeight),
      platform: top(platformWeight),
      bestWorld: rated.isEmpty ? null : rated.first,
      seron: seron,
      seen: [for (final (_, m) in seen) m],
      moviesSeen: moviesSeen,
      seriesFinished: seriesFinished,
      minutes: movieMinutes + episodeMinutes,
      byMonth: byMonth,
      director: directorWorks >= 2 ? director : null,
      directorWorks: directorWorks,
      bestWork: ratedWorks.isEmpty ? null : ratedWorks.first,
      solen: solen,
      activeDays: active,
      longestStreak: longest,
      sky: [for (final (_, s) in sky) s],
    );
  }
}
