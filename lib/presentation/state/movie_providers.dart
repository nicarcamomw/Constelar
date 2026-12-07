import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/movie_search_service.dart';
import '../../data/repositories/movie_repositories.dart';
import '../../domain/logic/library_query.dart' show normalize;
import '../../domain/repositories/movie_repository.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_query.dart';
import '../../domain/sunny/movie_result.dart';
import 'language_providers.dart';
import 'library_providers.dart' show clockProvider, databaseProvider;
import 'search_providers.dart' show noRetry;
import 'sky_providers.dart' show prefsRepositoryProvider;

/// Set at build time: --dart-define=TMDB_PROXY_URL=https://.../tmdb
const tmdbProxyUrl = String.fromEnvironment('TMDB_PROXY_URL');

final movieSearchServiceProvider = Provider<MovieSearchService>((ref) {
  if (tmdbProxyUrl.isNotEmpty) {
    // Titles and summaries in the language the app speaks.
    final lang =
        ref.watch(appLanguageProvider).code ??
        PlatformDispatcher.instance.locale.languageCode;
    final region = PlatformDispatcher.instance.locale.countryCode;
    return HttpMovieSearch(
      tmdbProxyUrl,
      lang: lang,
      region: region == null || region.length != 2 ? 'CL' : region,
    );
  }
  if (kDebugMode || kIsWeb) return const DemoMovieSearch();
  return const UnconfiguredMovieSearch();
});

/// SQLite on the phone; in memory on the web preview.
final movieRepositoryProvider = Provider<MovieRepository>((ref) {
  if (kIsWeb) {
    final repo = MemoryMovieRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  return DriftMovieRepository(ref.watch(databaseProvider));
});

final moviesProvider = StreamProvider<List<Movie>>(
  (ref) => ref.watch(movieRepositoryProvider).watchAll(),
);

final movieProvider = StreamProvider.family<Movie?, String>(
  (ref, id) => ref.watch(movieRepositoryProvider).watch(id),
);

final movieStatsProvider = Provider<MovieStats>(
  (ref) => MovieStats.of(ref.watch(moviesProvider).value ?? const []),
);

class MovieQueryNotifier extends Notifier<MovieQuery> {
  @override
  MovieQuery build() => const MovieQuery();

  void setStatus(MovieStatus? status) => state = state.copyWith(status: status);
  void setGenre(String? genre) => state = state.copyWith(genre: genre);
  void setSeries(bool? series) => state = state.copyWith(series: series);
  void setSearch(String search) => state = state.copyWith(search: search);
  void setSort(MovieSort sort) => state = state.copyWith(sort: sort);
}

final movieQueryProvider = NotifierProvider<MovieQueryNotifier, MovieQuery>(
  MovieQueryNotifier.new,
);

/// The library as the filters show it.
final shownMoviesProvider = Provider<List<Movie>>(
  (ref) => ref
      .watch(movieQueryProvider)
      .apply(ref.watch(moviesProvider).value ?? const []),
);

final movieTrendingProvider = FutureProvider<List<MovieResult>>(
  (ref) => ref
      .watch(movieSearchServiceProvider)
      .trending(series: ref.watch(movieSearchKindProvider)),
  retry: noRetry,
);

class MovieSearchTextNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String value) => state = value;
}

final movieSearchTextProvider =
    NotifierProvider<MovieSearchTextNotifier, String>(
      MovieSearchTextNotifier.new,
    );

/// What search shows: movies and series (null), only movies, only series.
class MovieSearchKindNotifier extends Notifier<bool?> {
  @override
  bool? build() => null;
  void set(bool? series) => state = series;
}

final movieSearchKindProvider =
    NotifierProvider<MovieSearchKindNotifier, bool?>(
      MovieSearchKindNotifier.new,
    );

String? _lastMovieQuery;

/// Results for the current text, debounced. null when the text is too
/// short to search (the screen shows this week's movies).
final movieSearchResultsProvider = FutureProvider<List<MovieResult>?>((
  ref,
) async {
  final q = ref.watch(movieSearchTextProvider).trim();
  if (q.length < 2) return null;
  var cancelled = false;
  ref.onDispose(() => cancelled = true);
  final kind = ref.watch(movieSearchKindProvider);
  // The pause is for typing: the same words with another kind (a filter
  // tapped) go at once.
  if (q != _lastMovieQuery) {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (cancelled) return null;
  }
  _lastMovieQuery = q;
  return ref.watch(movieSearchServiceProvider).search(q, series: kind);
}, retry: noRetry);

const _recentKey = 'movie_recent';

/// The last searches that led somewhere, newest first (kept on the phone).
final movieRecentSearchesProvider = StreamProvider<List<String>>(
  (ref) => ref
      .watch(prefsRepositoryProvider)
      .watch(_recentKey)
      .map(
        (raw) =>
            raw == null || raw.isEmpty ? const <String>[] : raw.split('\n'),
      ),
);

/// Keeps [query] at the head of the recent searches (at most 8).
Future<void> rememberMovieSearch(WidgetRef ref, String query) async {
  final q = query.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (q.length < 2) return;
  final prefs = ref.read(prefsRepositoryProvider);
  final now = await prefs.watch(_recentKey).first;
  final list = [
    q,
    for (final r
        in (now == null || now.isEmpty ? const <String>[] : now.split('\n')))
      if (r.toLowerCase() != q.toLowerCase()) r,
  ].take(8);
  await prefs.set(_recentKey, list.join('\n'));
}

Future<void> forgetMovieSearches(WidgetRef ref) =>
    ref.read(prefsRepositoryProvider).set(_recentKey, '');

/// One movie's (or series') details from TMDB, and IMDb's rating.
final movieDetailsProvider = FutureProvider.family<MovieResult?, TitleRef>(
  (ref, t) =>
      ref.watch(movieSearchServiceProvider).movie(t.id, series: t.series),
  retry: noRetry,
);

final movieSimilarProvider = FutureProvider.family<List<MovieResult>, TitleRef>(
  (ref, t) =>
      ref.watch(movieSearchServiceProvider).similar(t.id, series: t.series),
  retry: noRetry,
);

/// The library title a TMDB result is, if any: by TMDB id (a movie and a
/// series never mix), or by title and year for ones added by hand.
final ownedMovieProvider = Provider<Movie? Function(MovieResult)>((ref) {
  final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
  final byTmdb = {
    for (final m in movies)
      if (m.tmdbId != null) m.id: m,
  };
  final byTitle = {
    for (final m in movies)
      if (m.tmdbId == null) '${m.isSeries}|${normalize(m.title)}|${m.year}': m,
  };
  return (r) =>
      byTmdb[Movie.idFor(r.id, series: r.isSeries)] ??
      byTitle['${r.isSeries}|${normalize(r.title)}|${r.year}'];
});

class MovieActions {
  MovieActions(this._ref);
  final Ref _ref;

  MovieRepository get _repo => _ref.read(movieRepositoryProvider);
  DateTime _now() => _ref.read(clockProvider)();

  /// Adds [r] to the library as [status] (or moves it, if it's there), then
  /// fills in what TMDB's details know.
  Future<Movie> add(MovieResult r, MovieStatus status) async {
    final owned = _ref.read(ownedMovieProvider)(r);
    final now = _now();
    final movie = owned == null
        ? Movie.fromResult(r, status: status, now: now)
        : owned.withStatus(status, now);
    await _repo.save(movie);
    unawaited(_enrich(movie));
    return movie;
  }

  /// A movie (or series) TMDB doesn't know, by hand.
  Future<Movie> addByHand({
    required String title,
    int? year,
    int? runtime,
    String? director,
    List<String> genres = const [],
    required MovieStatus status,
    bool series = false,
    int? episodes,
  }) async {
    final now = _now();
    final movie = Movie(
      id: 'hand:${now.microsecondsSinceEpoch}',
      isSeries: series,
      episodes: series ? episodes : null,
      episodesSeen: series && status.isSeen ? episodes ?? 0 : 0,
      title: title.trim(),
      year: year,
      runtime: runtime,
      directors: [
        if (director != null && director.trim().isNotEmpty) director.trim(),
      ],
      genres: genres,
      status: status,
      viewings: status.isSeen ? [now] : const [],
      addedAt: now,
      updatedAt: now,
    );
    await _repo.save(movie);
    return movie;
  }

  Future<void> _enrich(Movie movie) async {
    final t = movie.ref;
    if (t == null) return;
    try {
      final d = await _ref
          .read(movieSearchServiceProvider)
          .movie(t.id, series: t.series);
      if (d == null) return;
      final latest = await _repo.watch(movie.id).first;
      final next = latest?.enrichedWith(d, _now());
      if (next != null) await _repo.save(next);
    } on Object {
      // Details are a bonus: the movie is already in the library.
    }
  }

  /// Fills in what [d] (TMDB's details) knows and [m] lacks.
  Future<void> fillIn(Movie m, MovieResult d) async {
    final next = m.enrichedWith(d, _now());
    if (next != null) await _repo.save(next);
  }

  Future<void> setStatus(Movie m, MovieStatus status) =>
      _repo.save(m.withStatus(status, _now()));

  Future<void> rate(Movie m, int? stars) =>
      _repo.save(m.copyWith(rating: stars, updatedAt: _now()));

  Future<void> review(Movie m, String? text) {
    final t = text?.trim();
    return _repo.save(
      m.copyWith(review: t == null || t.isEmpty ? null : t, updatedAt: _now()),
    );
  }

  /// A series at [count] episodes seen.
  Future<void> setEpisodes(Movie m, int count) =>
      _repo.save(m.withEpisodesSeen(count, _now()));

  Future<void> seenAgain(Movie m, [DateTime? at]) =>
      _repo.save(m.seenAgain(at ?? _now()));

  Future<void> removeViewing(Movie m, DateTime at) =>
      _repo.save(m.withoutViewing(at, _now()));

  Future<void> delete(Movie m) => _repo.delete(m.id);

  /// Brings back a deleted movie (the undo of [delete]).
  Future<void> restore(Movie m) => _repo.save(m);
}

final movieActionsProvider = Provider<MovieActions>(MovieActions.new);
