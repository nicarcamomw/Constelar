import 'package:constelar/data/cloud/cloud_mirror.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:constelar/data/repositories/travesia_repositories.dart';
import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/repositories/drift_game_repository.dart';
import 'package:constelar/data/repositories/drift_seron_repository.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Bóvedas as phones had them from schema 8 to 14.
const _bovedasBefore15 =
    'CREATE TABLE bovedas (id TEXT NOT NULL, name TEXT NOT NULL, '
    "game_ids TEXT NOT NULL DEFAULT '[]', "
    'is_public INTEGER NOT NULL DEFAULT 1 CHECK (is_public IN (0, 1)), '
    'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, '
    'PRIMARY KEY (id))';

/// Sunny's movies as phones had them from schema 10 to 13.
const _moviesBefore14 =
    "CREATE TABLE movies (id TEXT NOT NULL PRIMARY KEY, tmdb_id INTEGER, title TEXT NOT NULL, original_title TEXT, year INTEGER, poster TEXT, backdrop TEXT, genres TEXT NOT NULL DEFAULT '[]', runtime INTEGER, directors TEXT NOT NULL DEFAULT '[]', imdb_id TEXT, status INTEGER NOT NULL, rating REAL, review TEXT, viewings TEXT NOT NULL DEFAULT '[]', added_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, is_series INTEGER NOT NULL DEFAULT 0, seasons INTEGER, episodes INTEGER, episodes_seen INTEGER NOT NULL DEFAULT 0)";

/// The worlds, as every phone from before schema 17 has them.
const _gamesBefore17 =
    'CREATE TABLE games (id TEXT NOT NULL PRIMARY KEY, title TEXT NOT NULL)';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  final at = DateTime(2026, 11, 28, 20, 15);
  SeronCredit credit(String key, int amount) => SeronCredit(
    key: key,
    source: SeronSource.horas,
    amount: amount,
    title: 'Hades',
    at: at,
  );

  group('ledger and trophies', () {
    late AppDatabase db;
    late DriftSeronRepository ledger;
    late DriftTrophyRepository trophies;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      ledger = DriftSeronRepository(db);
      trophies = DriftTrophyRepository(db);
    });
    tearDown(() => db.close());

    test("another phone's days join these, in one change", () async {
      SeronEntry line(String key, int amount, int day) => SeronEntry(
        key: key,
        source: SeronSource.horas,
        amount: amount,
        title: 'Hades',
        at: at.add(Duration(days: day)),
      );
      await ledger.weave([line('horas:a', 30, 2), line('horas:b', 5, 0)]);
      final changes = <int>[];
      final sub = ledger.watchEntries().listen((e) => changes.add(e.length));
      await pumpEventQueue();
      final days = [for (var d = 0; d < 3; d++) line('horas:a', 10, d)];
      await ledger.weave(days);
      await ledger.weave(days);
      await pumpEventQueue();
      await sub.cancel();
      expect(changes.toSet(), {2, 4});
      final after = await ledger.watchEntries().first;
      expect(after.reversed.where((e) => e.key == 'horas:a'), days);
      expect(after.where((e) => e.key == 'horas:b').single.amount, 5);
    });

    test('tops each key up and never pays twice', () async {
      expect(
        await ledger.credit([credit('horas:a', 100), credit('horas:b', 50)]),
        hasLength(2),
      );
      expect(await ledger.credit([credit('horas:a', 100)]), isEmpty);
      final more = await ledger.credit([
        credit('horas:a', 130),
        credit('horas:b', 10),
      ]);
      expect(more.single.amount, 30);
      final entries = await ledger.watchEntries().first;
      expect(entries.fold(0, (s, e) => s + e.amount), 180);
    });

    test('lines read back whole, newest first', () async {
      await ledger.credit([credit('horas:a', 100)]);
      await ledger.credit([
        SeronCredit(
          key: 'estrella:a',
          source: SeronSource.estrella,
          amount: 500,
          title: 'Hades',
          at: at.add(const Duration(hours: 1)),
        ),
      ]);
      final entries = await ledger.watchEntries().first;
      expect(
        entries.first,
        SeronEntry(
          key: 'estrella:a',
          source: SeronSource.estrella,
          amount: 500,
          title: 'Hades',
          at: at.add(const Duration(hours: 1)),
        ),
      );
      expect(entries.last.key, 'horas:a');
    });

    test('a trophy is earned once and seen once', () async {
      await trophies.earn('getsumen', at);
      await trophies.earn('getsumen', at.add(const Duration(days: 1)));
      expect(await trophies.watchAll().first, [
        EarnedTrophy(id: 'getsumen', earnedAt: at),
      ]);
      await trophies.markSeen('getsumen', at);
      await trophies.markSeen('getsumen', at.add(const Duration(days: 2)));
      expect((await trophies.watchAll().first).single.seenAt, at);
    });
  });

  test('a version 1 library upgrades and keeps its games', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
        CREATE TABLE games (
          id TEXT NOT NULL PRIMARY KEY, title TEXT NOT NULL, status INTEGER NOT NULL,
          genres TEXT NOT NULL DEFAULT '[]', platform TEXT, hours REAL NOT NULL DEFAULT 0,
          progress INTEGER NOT NULL DEFAULT 0, rating INTEGER, notes TEXT, cover_url TEXT,
          igdb_id INTEGER, added_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, finished_at INTEGER
        )''');
          raw.execute(
            "INSERT INTO games (id, title, status, added_at, updated_at) VALUES ('h', 'Hades', 0, 1764360000, 1764360000)",
          );
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(db.close);
    final games = await DriftGameRepository(db).watchAll().first;
    expect(games.single.title, 'Hades');
    expect(games.single.status, GameStatus.jugando);
    final added = await DriftSeronRepository(db)
        .credit(SeronRules.creditsForAll(games, DateTime(2026, 12)));
    expect(added.single.amount, SeronRules.added);
    await DriftTrophyRepository(db).earn('getsumen', DateTime(2026, 12));
    expect(await DriftTrophyRepository(db).watchAll().first, hasLength(1));
    // Schema 6: the journal exists after upgrading.
    final journal = DriftGameRepository(db);
    await journal.addEvent(
      GameEvent(
        gameId: 'h',
        kind: GameEventKind.review,
        text: 'Sí',
        at: DateTime(2026, 12),
      ),
    );
    expect(await journal.watchEvents('h').first, hasLength(1));
  });

  test(
    'schema 5: Getsumen became Celes, and keeps its trophy and the avatar',
    () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute('''
        CREATE TABLE games (
          id TEXT NOT NULL PRIMARY KEY, title TEXT NOT NULL, status INTEGER NOT NULL,
          genres TEXT NOT NULL DEFAULT '[]', platform TEXT, hours REAL NOT NULL DEFAULT 0,
          progress INTEGER NOT NULL DEFAULT 0, rating INTEGER, notes TEXT, cover_url TEXT,
          igdb_id INTEGER, added_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, finished_at INTEGER
        )''');
            raw.execute(
              'CREATE TABLE seron_entries (id INTEGER PRIMARY KEY AUTOINCREMENT, key TEXT NOT NULL, source INTEGER NOT NULL, amount INTEGER NOT NULL, title TEXT NOT NULL, at INTEGER NOT NULL)',
            );
            raw.execute(
              'CREATE TABLE trophies (id TEXT NOT NULL PRIMARY KEY, earned_at INTEGER NOT NULL, seen_at INTEGER)',
            );
            raw.execute(
              'CREATE TABLE prefs (key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)',
            );
            raw.execute(
              "INSERT INTO trophies (id, earned_at) VALUES ('getsumen', 1764360000)",
            );
            raw.execute(
              "INSERT INTO prefs (key, value) VALUES ('avatar', 'getsumen')",
            );
            raw.execute('PRAGMA user_version = 3');
          },
        ),
      );
      addTearDown(db.close);
      expect(
        (await DriftTrophyRepository(db).watchAll().first).single.id,
        'celes',
      );
      expect(await DriftPrefsRepository(db).watch('avatar').first, 'celes');
    },
  );

  test('schema 12: the journal kept, and its reviews remember when they were '
      'rewritten', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE game_events (id INTEGER PRIMARY KEY AUTOINCREMENT, game_id TEXT NOT NULL, kind INTEGER NOT NULL, status INTEGER, rating REAL, body TEXT, at INTEGER NOT NULL)',
          );
          raw.execute(
            "INSERT INTO game_events (game_id, kind, body, at) VALUES ('h', 2, 'Sí', 1764360000)",
          );
          raw.execute(_moviesBefore14);
          raw.execute(_gamesBefore17);
          raw.execute(_bovedasBefore15);
          raw.execute('PRAGMA user_version = 11');
        },
      ),
    );
    addTearDown(db.close);
    final journal = DriftGameRepository(db);
    final old = (await journal.watchEvents('h').first).single;
    expect((old.text, old.editedAt), ('Sí', null));
    final at = DateTime(2026, 12, 23, 10);
    await journal.updateEvent(old.copyWith(text: 'Sí, mucho', editedAt: at));
    final now = (await journal.watchEvents('h').first).single;
    expect((now.text, now.editedAt), ('Sí, mucho', at));
    // Schema 13: room for what the cloud has.
    expect(await DriftCloudMirror(db).read('games'), isEmpty);
  });

  test("schema 14: a series kept, and its episodes' day from now on", () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(_moviesBefore14);
          raw.execute(_gamesBefore17);
          raw.execute(
            "INSERT INTO movies (id, tmdb_id, title, status, added_at, updated_at, is_series, episodes, episodes_seen) VALUES ('tv:1', 1, 'Uno', ${MovieStatus.viendo.index}, 1764360000, 1764360000, 1, 10, 3)",
          );
          raw.execute(_bovedasBefore15);
          raw.execute('PRAGMA user_version = 13');
        },
      ),
    );
    addTearDown(db.close);
    final movies = DriftMovieRepository(db);
    final old = (await movies.watchAll().first).single;
    expect((old.episodesSeen, old.episodesAt), (3, null));
    final at = DateTime(2026, 12, 23, 10);
    await movies.save(old.withEpisodesSeen(4, at));
    final now = (await movies.watchAll().first).single;
    expect((now.episodesSeen, now.episodesAt), (4, at));
    // Schema 16: seen, wanted again, and what was said of the day.
    expect(now.again, isFalse);
    expect(now.viewingNotes, isEmpty);
    final whole = now
        .withStatus(MovieStatus.vista, at)
        .wantedAgain(true, at)
        .withViewingNote(at, 'De una sentada', at);
    await movies.save(whole);
    expect((await movies.watchAll().first).single, whole);
  });

  test('what the cloud had is kept, replaced and forgotten', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final mirror = DriftCloudMirror(db);
    await mirror.write({
      'games': {
        for (var i = 0; i < 1200; i++) 'g$i': {'title': 'Ñ$i', 'hours': 12.5},
      },
      'movies': {
        'm': {'deleted': true},
      },
    });
    expect(await mirror.read('games'), hasLength(1200));
    expect(
      await mirror.read('games', [for (var i = 0; i < 1100; i++) 'g$i', 'no']),
      hasLength(1100),
    );
    await mirror.write({
      'games': {
        'g1': {'title': 'Uno'},
      },
    });
    expect((await mirror.read('games', ['g1']))['g1'], {'title': 'Uno'});
    await mirror.write(
      {
        'games': {
          'g2': {'title': 'Dos'},
        },
      },
      replace: {'games'},
    );
    expect((await mirror.read('games')).keys, ['g2']);
    expect(await mirror.read('movies'), hasLength(1));
    await mirror.clear();
    expect(await mirror.read('movies'), isEmpty);
  });

  test('Travesías from the cloud go over the ones here', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DriftTravesiaRepository(db);
    final at = DateTime(2026, 12, 23, 10);
    final plan = TravesiaPlanner.plan(
      TravesiaPeriod.week(at),
      const [],
      const [],
    );
    await repo.addAll(plan);
    final done = plan.first.completed(at);
    await repo.saveAll([done]);
    final all = await repo.watchAll().first;
    expect(all, hasLength(plan.length));
    expect(all.firstWhere((t) => t.id == done.id), done);
    await repo.clearAll();
    expect(await repo.watchAll().first, isEmpty);
  });
}
