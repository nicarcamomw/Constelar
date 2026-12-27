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
    this.search = '',
    this.sort = MovieSort.recientes,
  });

  /// null shows every movie.
  final MovieStatus? status;

  /// Genre keys: a title with any of them shows; none shows every genre.
  final Set<String> genres;

  /// Only series (true), only movies (false), or both (null).
  final bool? series;

  /// Only what's marked to be seen once more.
  final bool again;
  final String search;
  final MovieSort sort;

  static const _keep = Object();

  MovieQuery copyWith({
    Object? status = _keep,
    Set<String>? genres,
    Object? series = _keep,
    bool? again,
    String? search,
    MovieSort? sort,
  }) => MovieQuery(
    status: identical(status, _keep) ? this.status : status as MovieStatus?,
    genres: genres ?? this.genres,
    series: identical(series, _keep) ? this.series : series as bool?,
    again: again ?? this.again,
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
    out.sort(switch (sort) {
      MovieSort.recientes => (a, b) => b.updatedAt.compareTo(a.updatedAt),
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
