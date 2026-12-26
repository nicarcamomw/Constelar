import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("a film's note, review and episodes' day taken off stay off", () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final movies = DriftMovieRepository(db);
    final t = DateTime(2026, 12);
    final whole = Movie(
      id: 'tmdb:129',
      title: 'Chihiro',
      status: MovieStatus.vista,
      rating: 4,
      review: 'Bella',
      episodesAt: t,
      addedAt: t,
      updatedAt: t,
    );
    await movies.save(whole);
    final bare = whole.copyWith(rating: null, review: null, episodesAt: null);
    await movies.save(bare);
    expect((await movies.watchAll().first).single, bare);
    await movies.saveAll([whole]);
    await movies.saveAll([bare]);
    expect((await movies.watchAll().first).single, bare);
  });
}
