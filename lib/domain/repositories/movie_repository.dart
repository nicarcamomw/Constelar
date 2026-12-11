import '../sunny/movie.dart';

/// Sunny's library storage. Local first, like Tsuki's.
abstract interface class MovieRepository {
  /// Every movie, re-emitted on each change.
  Stream<List<Movie>> watchAll();

  Stream<Movie?> watch(String id);

  Future<void> save(Movie movie);

  /// Saves many at once, told as a single change (a library coming in from
  /// the cloud).
  Future<void> saveAll(Iterable<Movie> movies);

  Future<void> delete(String id);

  /// Empties the library (another account is coming in).
  Future<void> clearAll();
}
