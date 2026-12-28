import 'dart:math' as math;

import '../entities/capsule.dart';
import 'movie_result.dart';

/// Where a movie or series stands in the Controller's library. Stored by
/// index: only add to its end.
enum MovieStatus {
  porVer,

  /// Seen (a series: finished).
  vista,
  abandonada,

  /// A series being watched.
  viendo;

  /// Seen movies (and finished series) are the ones that light the sun.
  bool get isSeen => this == vista;

  /// What a movie can be; a series can also be [viendo].
  static const forMovies = [porVer, vista, abandonada];
  static const forSeries = [porVer, viendo, vista, abandonada];
}

/// A movie or series in Sunny's library.
class Movie {
  const Movie({
    required this.id,
    required this.title,
    required this.status,
    required this.addedAt,
    required this.updatedAt,
    this.isSeries = false,
    this.seasons,
    this.episodes,
    this.episodesSeen = 0,
    this.episodesAt,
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
    this.viewingNotes = const {},
    this.again = false,
    this.capsule,
  });

  /// `tmdb:<id>` for movies from TMDB, `tv:<id>` for series, a random id
  /// for ones added by hand.
  final String id;
  final int? tmdbId;

  /// A series, not a movie.
  final bool isSeries;

  /// Series only: seasons and episodes it has (as TMDB last said), and how
  /// many the Controller has seen.
  final int? seasons;
  final int? episodes;
  final int episodesSeen;

  /// When the Controller last moved [episodesSeen]. What TMDB fills in later
  /// (the length of a series finished with no signal, an episode's minutes)
  /// belongs to that day. Null: from before it was kept.
  final DateTime? episodesAt;
  final String title;
  final String? originalTitle;
  final int? year;

  /// TMDB image paths (MovieResult.image).
  final String? poster;
  final String? backdrop;
  final List<String> genres;

  /// Minutes (a series: one episode's).
  final int? runtime;

  /// A series': its creators.
  final List<String> directors;
  final String? imdbId;

  final MovieStatus status;

  /// 0.5..5 in halves, or null if not rated.
  final double? rating;
  final String? review;

  /// Each time it was seen, oldest first. A seen movie has at least one.
  final List<DateTime> viewings;

  /// What was said of a viewing, by its moment in milliseconds (the cloud's
  /// precision): see [noteOf].
  final Map<int, String> viewingNotes;

  /// Marked to be seen once more. Only what's seen can be; seeing it again
  /// takes the mark off.
  final bool again;

  /// What was expected of it, sealed until it's seen.
  final Capsule? capsule;

  /// The longest a viewing's note can be, in letters.
  static const maxViewingNote = 500;

  final DateTime addedAt;
  final DateTime updatedAt;

  static String idFor(int tmdbId, {bool series = false}) =>
      series ? 'tv:$tmdbId' : 'tmdb:$tmdbId';

  /// A new library movie from a TMDB result.
  factory Movie.fromResult(
    MovieResult r, {
    required MovieStatus status,
    required DateTime now,
  }) => Movie(
    id: idFor(r.id, series: r.isSeries),
    tmdbId: r.id,
    isSeries: r.isSeries,
    seasons: r.seasons,
    episodes: r.episodes,
    // A finished series: all of it seen.
    episodesSeen: r.isSeries && status.isSeen ? r.episodes ?? 0 : 0,
    episodesAt: r.isSeries && status.isSeen ? now : null,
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

  /// Its TMDB title, if it came from TMDB.
  TitleRef? get ref => tmdbId == null ? null : (id: tmdbId!, series: isSeries);

  String? get posterUrl => MovieResult.image(poster);
  String? get backdropUrl => MovieResult.image(backdrop, 'w780');
  String? get imdbUrl =>
      imdbId == null ? null : 'https://www.imdb.com/title/$imdbId/';

  /// What was said of the viewing on [at], if anything.
  String? noteOf(DateTime at) => viewingNotes[at.millisecondsSinceEpoch];

  /// When it was first seen.
  DateTime? get seenAt => viewings.isEmpty ? null : viewings.first;

  /// Minutes spent on it: its runtime for every viewing (a series: for
  /// every episode seen).
  int get minutesWatched => isSeries
      ? (runtime ?? 0) * episodesSeen
      : (runtime ?? 0) * viewings.length;

  /// 0..1 through a series, when its length is known.
  double? get seriesProgress => !isSeries || episodes == null || episodes == 0
      ? null
      : (episodesSeen / episodes!).clamp(0.0, 1.0);

  /// The minutes it still asks for: a film's own, a series' episodes not
  /// seen (all of them, once it's seen whole). Null when it isn't known.
  int? get minutesAhead {
    final each = runtime;
    if (each == null || each <= 0) return null;
    if (!isSeries) return each;
    final all = episodes;
    if (all == null || all <= 0) return null;
    return each * (episodesSeen < all ? all - episodesSeen : all);
  }

  static const _keep = Object();

  /// Equal when every field is: a copy read back from the phone that
  /// changed nothing redraws nothing.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Movie &&
          other.id == id &&
          other.tmdbId == tmdbId &&
          other.isSeries == isSeries &&
          other.seasons == seasons &&
          other.episodes == episodes &&
          other.episodesSeen == episodesSeen &&
          other.episodesAt == episodesAt &&
          other.title == title &&
          other.originalTitle == originalTitle &&
          other.year == year &&
          other.poster == poster &&
          other.backdrop == backdrop &&
          _same(other.genres, genres) &&
          other.runtime == runtime &&
          _same(other.directors, directors) &&
          other.imdbId == imdbId &&
          other.status == status &&
          other.rating == rating &&
          other.review == review &&
          _same(other.viewings, viewings) &&
          _sameNotes(other.viewingNotes, viewingNotes) &&
          other.again == again &&
          other.capsule == capsule &&
          other.addedAt == addedAt &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(id, status, rating, episodesSeen, viewings.length, updatedAt);

  static bool _same<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _sameNotes(Map<int, String> a, Map<int, String> b) =>
      identical(a, b) ||
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  Movie copyWith({
    MovieStatus? status,
    Object? rating = _keep,
    Object? review = _keep,
    List<DateTime>? viewings,
    Map<int, String>? viewingNotes,
    bool? again,
    Object? capsule = _keep,
    DateTime? updatedAt,
    int? runtime,
    List<String>? directors,
    Object? imdbId = _keep,
    List<String>? genres,
    Object? backdrop = _keep,
    int? seasons,
    int? episodes,
    int? episodesSeen,
    Object? episodesAt = _keep,
  }) => Movie(
    id: id,
    tmdbId: tmdbId,
    isSeries: isSeries,
    seasons: seasons ?? this.seasons,
    episodes: episodes ?? this.episodes,
    episodesSeen: episodesSeen ?? this.episodesSeen,
    episodesAt: identical(episodesAt, _keep)
        ? this.episodesAt
        : episodesAt as DateTime?,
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
    rating: identical(rating, _keep)
        ? this.rating
        : (rating as num?)?.toDouble(),
    review: identical(review, _keep) ? this.review : review as String?,
    viewings: viewings ?? this.viewings,
    viewingNotes: viewingNotes ?? this.viewingNotes,
    again: again ?? this.again,
    capsule: identical(capsule, _keep) ? this.capsule : capsule as Capsule?,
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
      again: next.isSeen ? null : false,
      // Finishing a series sees the rest of it.
      episodesSeen: isSeries && next.isSeen && episodes != null
          ? math.max(episodesSeen, episodes!)
          : null,
      // Its length still unknown: the rest, when it comes, is today's.
      episodesAt:
          isSeries &&
              next.isSeen &&
              (episodes == null || episodesSeen < episodes!)
          ? now
          : _keep,
    );
  }

  /// A series at [count] episodes seen. The first one starts it (Viendo);
  /// the last one finishes it (Vista), and going back reopens it (back to
  /// none, it waits again: Por ver).
  Movie withEpisodesSeen(int count, DateTime now) {
    final n = math.max(
      0,
      episodes == null ? count : math.min(count, episodes!),
    );
    if (!isSeries || n == episodesSeen) return this;
    final done = episodes != null && episodes! > 0 && n >= episodes!;
    final next = done
        ? MovieStatus.vista
        : n > 0 && (status == MovieStatus.porVer || status.isSeen)
        ? MovieStatus.viendo
        // None left of one seen whole: not started. Still "seen" with no
        // episodes, it would read as one whose count is yet to come
        // ([enrichedWith]) and be marked whole again.
        : n == 0 && status.isSeen
        ? MovieStatus.porVer
        : status;
    return copyWith(
      episodesSeen: n,
      episodesAt: now,
      status: next,
      viewings: next.isSeen && viewings.isEmpty ? [now] : null,
      again: next.isSeen ? null : false,
      updatedAt: now,
    );
  }

  /// This title with the step from [before] to [moved] (a status, an
  /// episode) taken back: only what that step changed, and only where it
  /// still stands. What was done since (a note, a review) stays. Nothing
  /// done since: as it was, its place in the lists too.
  Movie takenBack(Movie before, Movie moved, DateTime now) {
    final back = copyWith(
      status: status == moved.status ? before.status : null,
      episodesSeen: episodesSeen == moved.episodesSeen
          ? before.episodesSeen
          : null,
      episodesAt: episodesSeen == moved.episodesSeen
          ? before.episodesAt
          : _keep,
      viewings: viewings.length == moved.viewings.length
          ? before.viewings
          : null,
      again: status == moved.status && again == moved.again
          ? before.again
          : null,
      updatedAt: before.updatedAt,
    );
    return back == before ? back : back.copyWith(updatedAt: now);
  }

  /// "I saw it again": one more viewing, and it's seen.
  Movie seenAgain(DateTime at) => copyWith(
    status: MovieStatus.vista,
    viewings: [...viewings, at]..sort(),
    again: false,
    updatedAt: at,
  );

  /// Marked (or not) to be seen once more; only what's seen can be.
  Movie wantedAgain(bool wanted, DateTime now) =>
      wanted == again || (wanted && !status.isSeen)
      ? this
      : copyWith(again: wanted, updatedAt: now);

  /// With [text] as what's said of the viewing on [at] (blank: nothing).
  Movie withViewingNote(DateTime at, String? text, DateTime now) {
    final key = at.millisecondsSinceEpoch;
    if (!viewings.any((v) => v.millisecondsSinceEpoch == key)) return this;
    final t = text?.trim() ?? '';
    if (t == (viewingNotes[key] ?? '')) return this;
    return copyWith(
      viewingNotes: {
        for (final e in viewingNotes.entries)
          if (e.key != key) e.key: e.value,
        if (t.isNotEmpty) key: t,
      },
      updatedAt: now,
    );
  }

  /// The viewing on [at] put back, with what was said of it: the undo of
  /// [withoutViewing]. Whether it's wanted again doesn't move.
  Movie withViewingBack(DateTime at, String? note, DateTime now) =>
      viewings.contains(at)
      ? this
      : copyWith(
          viewings: [...viewings, at]..sort(),
          updatedAt: now,
        ).withViewingNote(at, note, now);

  /// Takes back the viewing on [at]. The last one can't go while the movie
  /// is seen.
  Movie withoutViewing(DateTime at, DateTime now) {
    if (status.isSeen && viewings.length <= 1) return this;
    final i = viewings.indexOf(at);
    if (i < 0) return this;
    final left = [...viewings]..removeAt(i);
    final kept = {for (final v in left) v.millisecondsSinceEpoch};
    return copyWith(
      viewings: left,
      // What was said of it goes with it.
      viewingNotes: {
        for (final e in viewingNotes.entries)
          if (kept.contains(e.key)) e.key: e.value,
      },
      updatedAt: now,
    );
  }

  /// Fills in what TMDB's details know and the movie lacks (it was added
  /// from a list): runtime, directors, IMDb id; a series' seasons and
  /// episodes, which grow. Null when nothing's new.
  Movie? enrichedWith(MovieResult d, DateTime now) {
    final next = copyWith(
      runtime: runtime ?? d.runtime,
      directors: directors.isEmpty ? d.directors : null,
      imdbId: imdbId ?? d.imdbId,
      genres: genres.isEmpty ? d.genres : null,
      backdrop: backdrop ?? d.backdrop,
      seasons: isSeries ? d.seasons : null,
      episodes: isSeries ? d.episodes : null,
      // A series finished before its length was known: all of it.
      episodesSeen:
          isSeries &&
              status.isSeen &&
              d.episodes != null &&
              (episodes == null || episodesSeen == 0)
          ? math.max(episodesSeen, d.episodes!)
          : null,
      // Seen when it was seen, not when TMDB answered.
      episodesAt: isSeries && (episodesSeen > 0 || status.isSeen)
          ? episodesAt ??
                (status.isSeen ? viewings.lastOrNull : null) ??
                updatedAt
          : _keep,
    );
    final changed =
        next.runtime != runtime ||
        next.directors.length != directors.length ||
        next.imdbId != imdbId ||
        next.genres.length != genres.length ||
        next.backdrop != backdrop ||
        next.seasons != seasons ||
        next.episodes != episodes ||
        next.episodesSeen != episodesSeen;
    return changed ? next.copyWith(updatedAt: now) : null;
  }
}
