import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/repositories/drift_game_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/entities/capsule.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t = DateTime(2026, 12);
  final capsule = Capsule.seal('Que me "sorprenda"\ny me ría', t)!;
  final game = Game(
    id: 'h',
    title: 'Hades',
    status: GameStatus.pendiente,
    addedAt: t,
    updatedAt: t,
    capsule: capsule,
  );
  final movie = Movie(
    id: 'tmdb:129',
    title: 'Chihiro',
    status: MovieStatus.porVer,
    addedAt: t,
    updatedAt: t,
    capsule: capsule,
  );

  test('kept on the phone, and let go', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final games = DriftGameRepository(db), movies = DriftMovieRepository(db);
    await games.save(game);
    await movies.save(movie);
    expect((await games.watchAll().first).single, game);
    expect((await movies.watchAll().first).single, movie);
    await games.save(game.copyWith(capsule: null));
    await movies.save(movie.copyWith(capsule: null));
    expect((await games.watchAll().first).single.capsule, isNull);
    expect((await movies.watchAll().first).single.capsule, isNull);
  });

  test('a phone from before it opens as it was, with room for one', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          // As schema 16 made them.
          raw.execute(
            'CREATE TABLE games (id TEXT NOT NULL PRIMARY KEY, '
            'title TEXT NOT NULL, status INTEGER NOT NULL, '
            "genres TEXT NOT NULL DEFAULT '[]', platform TEXT, "
            'hours REAL NOT NULL DEFAULT 0, '
            'progress INTEGER NOT NULL DEFAULT 0, rating REAL, notes TEXT, '
            'cover_url TEXT, igdb_id INTEGER, added_at INTEGER NOT NULL, '
            'updated_at INTEGER NOT NULL, finished_at INTEGER, '
            'owned INTEGER NOT NULL DEFAULT 0)',
          );
          raw.execute(
            'CREATE TABLE movies (id TEXT NOT NULL PRIMARY KEY, '
            'tmdb_id INTEGER, title TEXT NOT NULL, original_title TEXT, '
            'year INTEGER, poster TEXT, backdrop TEXT, '
            "genres TEXT NOT NULL DEFAULT '[]', runtime INTEGER, "
            "directors TEXT NOT NULL DEFAULT '[]', imdb_id TEXT, "
            'status INTEGER NOT NULL, rating REAL, review TEXT, '
            "viewings TEXT NOT NULL DEFAULT '[]', added_at INTEGER NOT NULL, "
            'updated_at INTEGER NOT NULL, '
            'is_series INTEGER NOT NULL DEFAULT 0, seasons INTEGER, '
            'episodes INTEGER, episodes_seen INTEGER NOT NULL DEFAULT 0, '
            "episodes_at INTEGER, viewing_notes TEXT NOT NULL DEFAULT '{}', "
            'again INTEGER NOT NULL DEFAULT 0)',
          );
          raw.execute(
            'INSERT INTO games (id, title, status, added_at, updated_at) '
            "VALUES ('h', 'Hades', 3, 1764360000, 1764360000)",
          );
          raw.execute(
            'INSERT INTO movies (id, title, status, added_at, updated_at) '
            "VALUES ('m', 'Alien', 0, 1764360000, 1764360000)",
          );
          raw.execute('PRAGMA user_version = 16');
        },
      ),
    );
    addTearDown(db.close);
    final games = DriftGameRepository(db), movies = DriftMovieRepository(db);
    final g = (await games.watchAll().first).single;
    final m = (await movies.watchAll().first).single;
    expect((g.title, g.capsule), ('Hades', null));
    expect((m.title, m.capsule), ('Alien', null));
    await games.save(g.copyWith(capsule: capsule));
    await movies.save(m.copyWith(capsule: capsule));
    expect((await games.watchAll().first).single.capsule, capsule);
    expect((await movies.watchAll().first).single.capsule, capsule);
  });

  test('through the cloud (and the backup), the same', () {
    expect(CloudSync.gameFromDoc('h', CloudSync.gameToDoc(game)), game);
    expect(
      CloudSync.movieFromDoc('tmdb:129', CloudSync.movieToDoc(movie)),
      movie,
    );
  });
}
