import 'movie_result.dart';

/// Where a movie stands in the Controller's library. Stored by index: only
/// add to its end.
enum MovieStatus {
  porVer,
  vista,
  abandonada;

  /// Seen movies are the ones that light the sun.
  bool get isSeen => this == vista;
}

/// A movie in Sunny's library.
class Movie {
  const Movie({
    required this.id,
    required this.title,
    required this.status,
    required this.addedAt,
    required this.updatedAt,
    this.tmdbId,
    this.originalTitle,
    this.year,
    this.poster,
    this.backdrop,
    this.genres = const [],
    this.runtime,
    this.directors = const [],
    this.imdbId,
    this.rating,
    this.review,
    this.viewings = const [],
  });

  /// `tmdb:<id>` for movies from TMDB, a random id for ones added by hand.
  final String id;
  final int? tmdbId;
  final String title;
  final String? originalTitle;
  final int? year;

  /// TMDB image paths (MovieResult.image).
  final String? poster;
  final String? backdrop;
  final List<String> genres;

  /// Minutes.
  final int? runtime;
  final List<String> directors;
  final String? imdbId;

  final MovieStatus status;

  /// 1..5 stars, or null if not rated.
  final int? rating;
  final String? review;

  /// Each time it was seen, oldest first. A seen movie has at least one.
  final List<DateTime> viewings;

  final DateTime addedAt;
  final DateTime updatedAt;

  static String idFor(int tmdbId) => 'tmdb:$tmdbId';

  /// A new library movie from a TMDB result.
  factory Movie.fromResult(
    MovieResult r, {
    required MovieStatus status,
    required DateTime now,
  }) => Movie(
    id: idFor(r.id),
    tmdbId: r.id,
    title: r.title,
    originalTitle: r.originalTitle,
    year: r.year,
    poster: r.poster,
    backdrop: r.backdrop,
    genres: r.genres,
    runtime: r.runtime,
    directors: r.directors,
    imdbId: r.imdbId,
    status: status,
    viewings: status.isSeen ? [now] : const [],
    addedAt: now,
    updatedAt: now,
  );

  String? get posterUrl => MovieResult.image(poster);
  String? get backdropUrl => MovieResult.image(backdrop, 'w780');
  String? get imdbUrl =>
      imdbId == null ? null : 'https://www.imdb.com/title/$imdbId/';

  /// When it was first seen.
  DateTime? get seenAt => viewings.isEmpty ? null : viewings.first;

  /// Minutes spent on it: its runtime for every viewing.
  int get minutesWatched => (runtime ?? 0) * viewings.length;

  static const _keep = Object();

  Movie copyWith({
    MovieStatus? status,
    Object? rating = _keep,
    Object? review = _keep,
    List<DateTime>? viewings,
    DateTime? updatedAt,
    int? runtime,
    List<String>? directors,
    Object? imdbId = _keep,
    List<String>? genres,
    Object? backdrop = _keep,
  }) => Movie(
    id: id,
    tmdbId: tmdbId,
    title: title,
    originalTitle: originalTitle,
    year: year,
    poster: poster,
    backdrop: identical(backdrop, _keep) ? this.backdrop : backdrop as String?,
    genres: genres ?? this.genres,
    runtime: runtime ?? this.runtime,
    directors: directors ?? this.directors,
    imdbId: identical(imdbId, _keep) ? this.imdbId : imdbId as String?,
    status: status ?? this.status,
    rating: identical(rating, _keep) ? this.rating : rating as int?,
    review: identical(review, _keep) ? this.review : review as String?,
    viewings: viewings ?? this.viewings,
    addedAt: addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// Moves it to [next], keeping the viewings honest: becoming seen counts
  /// the first viewing (if none yet); the others keep the viewings it had.
  Movie withStatus(MovieStatus next, DateTime now) {
    if (next == status) return this;
    return copyWith(
      status: next,
      updatedAt: now,
      viewings: next.isSeen && viewings.isEmpty ? [now] : null,
    );
  }

  /// "I saw it again": one more viewing, and it's seen.
  Movie seenAgain(DateTime at) => copyWith(
    status: MovieStatus.vista,
    viewings: [...viewings, at]..sort(),
    updatedAt: at,
  );

  /// Takes back the viewing on [at]. The last one can't go while the movie
  /// is seen.
  Movie withoutViewing(DateTime at, DateTime now) {
    if (status.isSeen && viewings.length <= 1) return this;
    final i = viewings.indexOf(at);
    if (i < 0) return this;
    return copyWith(viewings: [...viewings]..removeAt(i), updatedAt: now);
  }

  /// Fills in what TMDB's details know and the movie lacks (it was added
  /// from a list): runtime, directors, IMDb id. Null when nothing's new.
  Movie? enrichedWith(MovieResult d, DateTime now) {
    final next = copyWith(
      runtime: runtime ?? d.runtime,
      directors: directors.isEmpty ? d.directors : null,
      imdbId: imdbId ?? d.imdbId,
      genres: genres.isEmpty ? d.genres : null,
      backdrop: backdrop ?? d.backdrop,
    );
    final changed =
        next.runtime != runtime ||
        next.directors.length != directors.length ||
        next.imdbId != imdbId ||
        next.genres.length != genres.length ||
        next.backdrop != backdrop;
    return changed ? next.copyWith(updatedAt: now) : null;
  }
}
