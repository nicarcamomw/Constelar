import '../entities/game_filters.dart' show GameEra;
import '../logic/fuzzy.dart';
import '../logic/library_query.dart' show normalize;
import 'movie.dart';

enum MovieSort { recientes, titulo, anio, nota, corto }

/// What Sunny's library shows: by status and genre, searched and sorted.
class MovieQuery {
  const MovieQuery({
    this.status,
    this.genres = const {},
    this.series,
    this.again = false,
    this.maxMinutes,
    this.era,
    this.search = '',
    this.sort = MovieSort.recientes,
  });

  /// The longest that can be asked for, in minutes.
  static const lengths = [90, 120, 150];

  /// The ones asked for here: what's still to come has its own place.
  static const eras = [
    GameEra.y2020s,
    GameEra.y2010s,
    GameEra.y2000s,
    GameEra.y1990s,
    GameEra.classic,
  ];

  /// null shows every movie.
  final MovieStatus? status;

  /// Genre keys: a title with any of them shows; none shows every genre.
  final Set<String> genres;

  /// Only series (true), only movies (false), or both (null).
  final bool? series;

  /// Only what's marked to be seen once more.
  final bool again;

  /// Only what takes this many minutes or fewer: a film whole, a series
  /// what's left of it. One that doesn't say how long it is stays out.
  final int? maxMinutes;

  /// Only what came out then: one of [eras].
  final GameEra? era;
  final String search;
  final MovieSort sort;

  /// The filters that are on, as something to compare: the same ones, the
  /// same id (not the status, the words nor the order).
  String get filtersId =>
      [series, again, maxMinutes, era?.name, ...genres].join('|');

  /// How many filters are on: not the status, the words nor the order.
  int get narrowing =>
      (series == null ? 0 : 1) +
      (again ? 1 : 0) +
      (maxMinutes == null ? 0 : 1) +
      (era == null ? 0 : 1) +
      genres.length;

  /// Every filter and the order off: the status and the words stay.
  MovieQuery get cleared => MovieQuery(status: status, search: search);

  bool _fits(Movie m) {
    final most = maxMinutes;
    if (most == null) return true;
    final ahead = m.minutesAhead;
    return ahead != null && ahead <= most;
  }

  static const _keep = Object();

  MovieQuery copyWith({
    Object? status = _keep,
    Set<String>? genres,
    Object? series = _keep,
    bool? again,
    Object? maxMinutes = _keep,
    Object? era = _keep,
    String? search,
    MovieSort? sort,
  }) => MovieQuery(
    status: identical(status, _keep) ? this.status : status as MovieStatus?,
    genres: genres ?? this.genres,
    series: identical(series, _keep) ? this.series : series as bool?,
    again: again ?? this.again,
    maxMinutes: identical(maxMinutes, _keep)
        ? this.maxMinutes
        : maxMinutes as int?,
    era: identical(era, _keep) ? this.era : era as GameEra?,
    search: search ?? this.search,
    sort: sort ?? this.sort,
  );

  List<Movie> apply(List<Movie> movies) {
    final needle = normalize(search);
    final out = [
      for (final m in movies)
        if ((status == null || m.status == status) &&
            (genres.isEmpty || m.genres.any(genres.contains)) &&
            (series == null || m.isSeries == series) &&
            (!again || m.again) &&
            _fits(m) &&
            (era == null || era!.holds(m.year, 9999)) &&
            (needle.isEmpty ||
                normalize(m.title).contains(needle) ||
                normalize(m.originalTitle ?? '').contains(needle) ||
                m.directors.any((d) => normalize(d).contains(needle)) ||
                '${m.year ?? ''}' == needle ||
                // Mistyped: "intersteler" still finds Interstellar.
                fuzzyMatches(search, m.title) ||
                (m.originalTitle != null &&
                    fuzzyMatches(search, m.originalTitle!))))
          m,
    ];
    int byTitle(Movie a, Movie b) =>
        normalize(a.title).compareTo(normalize(b.title));
    // Searched, and in no order of their own: the title that fits the words
    // best comes first.
    final fit = needle.isEmpty || sort != MovieSort.recientes
        ? const <Movie, int>{}
        : (Map<Movie, int>.identity()..addAll({
            for (final m in out)
              m: fuzzyFit(search, [m.title, ?m.originalTitle]),
          }));
    out.sort(switch (sort) {
      MovieSort.recientes => (a, b) {
        final c = (fit[b] ?? 0).compareTo(fit[a] ?? 0);
        return c != 0 ? c : b.updatedAt.compareTo(a.updatedAt);
      },
      MovieSort.titulo => byTitle,
      MovieSort.anio => (a, b) {
        final c = (b.year ?? 0).compareTo(a.year ?? 0);
        return c != 0 ? c : byTitle(a, b);
      },
      MovieSort.nota => (a, b) {
        final c = (b.rating ?? 0).compareTo(a.rating ?? 0);
        return c != 0 ? c : byTitle(a, b);
      },
      // What takes least first; what doesn't say, last.
      MovieSort.corto => (a, b) {
        final x = a.minutesAhead, y = b.minutesAhead;
        final c = x == null || y == null
            ? (x == null ? 1 : 0) - (y == null ? 1 : 0)
            : x.compareTo(y);
        return c != 0 ? c : byTitle(a, b);
      },
    });
    return out;
  }
}

/// Sunny's library in numbers.
class MovieStats {
  const MovieStats({
    required this.total,
    required this.seen,
    required this.toSee,
    required this.viewings,
    required this.minutes,
    required this.topGenre,
  });

  final int total;
  final int seen;
  final int toSee;

  /// Every viewing, rewatches included.
  final int viewings;

  /// Minutes watched, rewatches included.
  final int minutes;

  /// The genre seen most, if any.
  final String? topGenre;

  factory MovieStats.of(List<Movie> movies) {
    final genres = <String, int>{};
    var seen = 0, toSee = 0, viewings = 0, minutes = 0;
    for (final m in movies) {
      if (m.status.isSeen) {
        seen++;
        for (final g in m.genres) {
          genres[g] = (genres[g] ?? 0) + 1;
        }
      }
      if (m.status == MovieStatus.porVer) toSee++;
      viewings += m.viewings.length;
      minutes += m.minutesWatched;
    }
    String? top;
    for (final e in genres.entries) {
      if (top == null || e.value > genres[top]!) top = e.key;
    }
    return MovieStats(
      total: movies.length,
      seen: seen,
      toSee: toSee,
      viewings: viewings,
      minutes: minutes,
      topGenre: top,
    );
  }
}
