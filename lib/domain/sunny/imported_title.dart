import '../logic/library_query.dart' show normalize;
import '../logic/rating.dart';
import 'movie.dart';
import 'movie_result.dart';

/// A film or series as another app's export tells it: what was seen and
/// when, the stars, the review, or only that it waits in the watchlist.
class ImportedTitle {
  ImportedTitle({
    required this.name,
    this.year,
    this.originalName,
    this.imdbId,
    this.isSeries = false,
  });

  final String name;
  final String? originalName;
  final int? year;

  /// IMDb's id (`tt1160419`), when the export says it: then it's known for
  /// sure, not told by its name and year.
  final String? imdbId;
  final bool isSeries;

  /// Days it was seen (a diary's), oldest first, one per day.
  final viewings = <DateTime>[];

  /// When it was logged or rated, for one seen with no day of its own.
  DateTime? logged;

  /// When it went into the watchlist (or was first logged at all).
  DateTime? added;

  /// Its stars, 0.5..5.
  double? stars;
  String? review;
  bool watchlist = false;

  bool get seen => viewings.isNotEmpty || logged != null;

  /// Its stars as Sunny keeps them: the same, in halves.
  double? get rating => Rating.of(stars);

  /// The days it was seen: the diary's, or the day it was logged.
  List<DateTime> get seenOn => viewings.isNotEmpty ? viewings : [?logged];

  /// "Name (year)", for what couldn't be found.
  String get label => year == null ? name : '$name ($year)';

  /// What the library may know it by.
  Iterable<String> get keys => [
    for (final n in [name, ?originalName]) keyOf(n, year, isSeries: isSeries),
  ];

  static String keyOf(String name, int? year, {bool isSeries = false}) =>
      '${normalize(name)}|${year ?? ''}${isSeries ? '|tv' : ''}';

  /// Of TMDB's [results] for its name, the one it is: the same title and
  /// year first, then the most popular of its year, then a near year with
  /// a title alike. Null when none is it (better missing than wrong).
  MovieResult? pick(List<MovieResult> results) {
    final same = [
      for (final r in results)
        if (r.isSeries == isSeries) r,
    ];
    if (same.isEmpty) return null;
    final names = {
      for (final n in [name, ?originalName]) _plain(n),
    };
    bool titled(MovieResult r) =>
        [r.title, ?r.originalTitle].any((t) => names.contains(_plain(t)));
    bool alike(MovieResult r) => [r.title, ?r.originalTitle].any((title) {
      final t = _plain(title);
      return t.isNotEmpty &&
          names.any((n) => n.isNotEmpty && (t.contains(n) || n.contains(t)));
    });

    final year = this.year;
    if (year == null) return same.where(titled).firstOrNull;
    return same.where((r) => r.year == year && titled(r)).firstOrNull ??
        same.where((r) => r.year == year && alike(r)).firstOrNull ??
        // By another of its names, which TMDB knows and doesn't say: only if
        // no other came of that year. The search answers with the best known
        // first, and one of those isn't the one that was seen.
        same.where((r) => r.year == year).singleOrNull ??
        same
            .where(
              (r) => r.year != null && (r.year! - year).abs() <= 1 && alike(r),
            )
            .firstOrNull;
  }

  /// Letters and digits only, of any script: "Amélie" is "amelie",
  /// "Se7en." is "se7en", "千と千尋の神隠し" stays. A title with none ("!!!")
  /// is itself.
  static String _plain(String s) {
    final n = normalize(s);
    final plain = n.replaceAll(_notText, '');
    return plain.isEmpty ? n : plain;
  }

  static final _notText = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

  /// It as a title of the library, from TMDB's [r]: seen on its days (or
  /// waiting), with its stars and review. [owned] is the same one already
  /// in the library: it keeps what it has and gains what the export adds
  /// (days seen, stars and a review it lacked). Null when the export adds
  /// nothing to it.
  Movie? toMovie(MovieResult? r, {Movie? owned, required DateTime now}) {
    // An export's days have no hour, and are taken for that evening: today's,
    // brought before then, is now, not still to come.
    final days = [
      for (final d in seenOn)
        if (!d.isAfter(now)) d else if (_sameDay(d, now)) now,
    ];
    final seen = days.isNotEmpty;
    if (!seen && !watchlist) return null;
    if (owned != null) return _onto(owned, days, now);
    if (r == null) return null;
    final first = [
      ?added,
      if (seen) days.first,
    ].fold<DateTime?>(null, (a, d) => a == null || d.isBefore(a) ? d : a);
    final at = first == null || first.isAfter(now) ? now : first;
    final base = Movie.fromResult(
      r,
      status: seen ? MovieStatus.vista : MovieStatus.porVer,
      now: seen ? days.last : at,
    );
    return Movie(
      id: base.id,
      tmdbId: base.tmdbId,
      isSeries: base.isSeries,
      seasons: base.seasons,
      episodes: base.episodes,
      episodesSeen: base.episodesSeen,
      episodesAt: base.episodesAt,
      title: base.title,
      originalTitle: base.originalTitle,
      year: base.year,
      poster: base.poster,
      backdrop: base.backdrop,
      genres: base.genres,
      runtime: base.runtime,
      directors: base.directors,
      imdbId: base.imdbId ?? imdbId,
      status: base.status,
      rating: seen ? rating : null,
      review: review,
      viewings: days,
      addedAt: at,
      updatedAt: seen ? days.last : at,
    );
  }

  Movie? _onto(Movie owned, List<DateTime> days, DateTime now) {
    // A series being watched, or let go, stays so: its stars don't say it
    // was finished.
    final status =
        days.isNotEmpty &&
            !owned.status.isSeen &&
            (!owned.isSeries || owned.status == MovieStatus.porVer)
        ? MovieStatus.vista
        : owned.status;
    final viewings = [...owned.viewings];
    // The day it was logged is only a guess at when it was seen: it says
    // nothing to one with days of its own.
    if (status.isSeen && (this.viewings.isNotEmpty || viewings.isEmpty)) {
      for (final d in days) {
        if (!viewings.any((v) => _sameDay(v, d))) viewings.add(d);
      }
      viewings.sort();
    }
    final rating = owned.rating ?? (days.isEmpty ? null : this.rating);
    final review = owned.review ?? this.review;
    if (viewings.length == owned.viewings.length &&
        status == owned.status &&
        rating == owned.rating &&
        review == owned.review) {
      return null;
    }
    final finished = owned.isSeries && status != owned.status;
    return owned.copyWith(
      status: status,
      viewings: viewings,
      rating: rating,
      review: review,
      episodesSeen: finished ? owned.episodes : null,
      episodesAt: finished ? days.last : owned.episodesAt,
      updatedAt: now,
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
