import 'dart:io';

import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/repositories/drift_game_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stops at the statement [at] says, as the app closed there would.
class _Cut extends QueryInterceptor {
  _Cut(this.at);
  final bool Function(String statement) at;

  // What an update runs doesn't come through here by itself.
  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      super.ensureOpen(executor, _CutUser(user, this));

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (at(statement)) throw StateError('closed here');
    return super.runCustom(executor, statement, args);
  }
}

class _CutUser implements QueryExecutorUser {
  _CutUser(this.user, this.cut);
  final QueryExecutorUser user;
  final _Cut cut;

  @override
  int get schemaVersion => user.schemaVersion;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) =>
      user.beforeOpen(executor.interceptWith(cut), details);
}

void main() {
  late Directory dir;
  late File file;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('constelar-db');
    file = File('${dir.path}/constelar.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Opens it, and is cut where [at] says.
  Future<void> cutAt(
    bool Function(String statement) at, {
    void Function(dynamic raw)? setup,
  }) async {
    final db = AppDatabase(
      NativeDatabase(file, setup: setup).interceptWith(_Cut(at)),
    );
    await expectLater(db.select(db.games).get(), throwsStateError);
    await db.close();
  }

  test('an update cut halfway starts over the next time, with everything '
      'still there', () async {
    await cutAt(
      // The last of its changes: the ones before it were made.
      (s) => s.contains('ALTER TABLE') && s.contains('movies'),
      setup: (raw) {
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
        raw.execute('PRAGMA user_version = 16');
      },
    );

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final games = await DriftGameRepository(db).watchAll().first;
    expect(games.single.title, 'Hades');
    expect(await DriftMovieRepository(db).watchAll().first, isEmpty);
  });

  test('a first opening cut halfway, too', () async {
    await cutAt((s) => s.contains('CREATE TABLE') && s.contains('cloud_docs'));
    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect(await DriftGameRepository(db).watchAll().first, isEmpty);
  });
}
