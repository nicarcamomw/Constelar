import 'dart:async';

import 'package:drift/drift.dart';

import 'live_stream.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../domain/sunny/movie.dart';
import '../local/database.dart';
import 'kept_rows.dart';

class DriftMovieRepository implements MovieRepository {
  DriftMovieRepository(this._db);

  final AppDatabase _db;

  late final _kept = KeptById<Movie>(
    _db,
    _db.movies,
    idOf: (x) => x.id,
    all: () => _db.select(_db.movies).map(_toMovie).get(),
    // The new ones in the order the table has them.
    some: (ids) =>
        (_db.select(_db.movies)
              ..where((x) => x.id.isIn(ids))
              ..orderBy([(x) => OrderingTerm.asc(x.rowId)]))
            .map(_toMovie)
            .get(),
  );

  @override
  Stream<List<Movie>> watchAll() => _kept.watch();

  @override
  Stream<Movie?> watch(String id) =>
      (_db.select(_db.movies)..where((m) => m.id.equals(id)))
          .watchSingleOrNull()
          .map((r) => r == null ? null : _toMovie(r));

  @override
  Future<void> save(Movie movie) => _kept.writing([
    movie.id,
  ], () => _db.into(_db.movies).insertOnConflictUpdate(_toRow(movie)));

  @override
  Future<void> saveAll(Iterable<Movie> movies) {
    final all = [...movies];
    return _kept.writing(
      [for (final m in all) m.id],
      () => _db.batch(
        (b) => b.insertAllOnConflictUpdate(_db.movies, [...all.map(_toRow)]),
      ),
    );
  }

  @override
  Future<void> delete(String id) => _kept.writing([
    id,
  ], () => (_db.delete(_db.movies)..where((m) => m.id.equals(id))).go());

  @override
  Future<void> clearAll() =>
      _kept.writing(null, () => _db.delete(_db.movies).go());

  static Movie _toMovie(MovieRow r) => Movie(
    id: r.id,
    tmdbId: r.tmdbId,
    isSeries: r.isSeries,
    seasons: r.seasons,
    episodes: r.episodes,
    episodesSeen: r.episodesSeen,
    episodesAt: r.episodesAt,
    title: r.title,
    originalTitle: r.originalTitle,
    year: r.year,
    poster: r.poster,
    backdrop: r.backdrop,
    genres: r.genres,
    runtime: r.runtime,
    directors: r.directors,
    imdbId: r.imdbId,
    status: r.status,
    rating: r.rating,
    review: r.review,
    viewings: r.viewings,
    viewingNotes: r.viewingNotes,
    again: r.again,
    capsule: r.capsule,
    addedAt: r.addedAt,
    updatedAt: r.updatedAt,
  );

  /// Every column said, the empty ones too: a bare row leaves its nulls out
  /// of the update, and a note or a review taken off would come back.
  static MoviesCompanion _toRow(Movie m) => MovieRow(
    id: m.id,
    tmdbId: m.tmdbId,
    isSeries: m.isSeries,
    seasons: m.seasons,
    episodes: m.episodes,
    episodesSeen: m.episodesSeen,
    episodesAt: m.episodesAt,
    title: m.title,
    originalTitle: m.originalTitle,
    year: m.year,
    poster: m.poster,
    backdrop: m.backdrop,
    genres: m.genres,
    runtime: m.runtime,
    directors: m.directors,
    imdbId: m.imdbId,
    status: m.status,
    rating: m.rating,
    review: m.review,
    viewings: m.viewings,
    viewingNotes: m.viewingNotes,
    again: m.again,
    capsule: m.capsule,
    addedAt: m.addedAt,
    updatedAt: m.updatedAt,
  ).toCompanion(false);
}

/// A library that lives only in memory: for the web preview and tests.
class MemoryMovieRepository implements MovieRepository {
  MemoryMovieRepository([Iterable<Movie> initial = const []]) {
    for (final m in initial) {
      _movies[m.id] = m;
    }
  }

  final _movies = <String, Movie>{};
  final _changes = StreamController<void>.broadcast();

  List<Movie> get _snapshot => List.unmodifiable(_movies.values);

  @override
  Stream<List<Movie>> watchAll() => liveValue(_changes.stream, () => _snapshot);

  @override
  Stream<Movie?> watch(String id) =>
      liveValue(_changes.stream, () => _movies[id]);

  @override
  Future<void> save(Movie movie) async {
    _movies[movie.id] = movie;
    _changes.add(null);
  }

  @override
  Future<void> saveAll(Iterable<Movie> movies) async {
    for (final m in movies) {
      _movies[m.id] = m;
    }
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _movies.remove(id);
    _changes.add(null);
  }

  @override
  Future<void> clearAll() async {
    _movies.clear();
    _changes.add(null);
  }

  void dispose() => _changes.close();
}
