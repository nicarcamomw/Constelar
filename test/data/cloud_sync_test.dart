import 'package:constelar/domain/logic/set_aside.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';

import 'dart:async';
import 'dart:convert';

import 'package:constelar/data/cloud/cloud_mirror.dart';
import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/data/repositories/boveda_repositories.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/data/repositories/travesia_repositories.dart';
import 'package:constelar/domain/entities/boveda.dart';
import 'package:constelar/domain/entities/camino.dart';
import 'package:constelar/domain/entities/capsule.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/domain/entities/rango.dart';
import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/domain/stats/metas.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// One phone: its own storage, and the shared cloud.
class Phone {
  Phone(this.cloud, {DateTime? now})
    : clock = now ?? DateTime(2026, 11, 30, 12);
  final MemoryCloudStore cloud;
  DateTime clock;
  final games = MemoryGameRepository();
  final seron = MemorySeronRepository();
  final trophies = MemoryTrophyRepository();
  final prefs = MemoryPrefsRepository();
  final bovedas = MemoryBovedaRepository();
  final movies = MemoryMovieRepository();
  final travesias = MemoryTravesiaRepository();
  final mirror = MemoryCloudMirror();
  late final sync = CloudSync(
    games: games,
    seron: seron,
    trophies: trophies,
    prefs: prefs,
    store: cloud,
    now: () => clock,
    bovedas: bovedas,
    movies: movies,
    travesias: travesias,
    mirror: mirror,
    debounce: const Duration(milliseconds: 50),
  );
}

/// A cloud that refuses writes while [down].
class FlakyCloudStore extends MemoryCloudStore {
  bool down = false;

  @override
  Future<void> writeAll(
    String uid,
    String collection,
    Map<String, Map<String, Object?>> docs,
  ) async {
    if (down) throw StateError('offline');
    return super.writeAll(uid, collection, docs);
  }
}

/// A slow cloud: its answers wait until told, or never come (a phone with no
/// connection).
class SlowCloudStore extends MemoryCloudStore {
  Completer<void>? reading;
  Completer<void>? writing;

  @override
  Future<Map<String, Map<String, Object?>>> readAll(
    String uid,
    String collection,
  ) async {
    final docs = await super.readAll(uid, collection);
    await reading?.future;
    return docs;
  }

  @override
  Future<void> writeAll(
    String uid,
    String collection,
    Map<String, Map<String, Object?>> docs,
  ) async {
    await writing?.future;
    return super.writeAll(uid, collection, docs);
  }
}

/// A cloud during whose first change the Controller taps something.
class _Tapped extends MemoryCloudStore {
  _Tapped(this.cloud, this.tap);
  final MemoryCloudStore cloud;
  final Future<void> Function() tap;
  var _done = false;

  @override
  Future<void> update(
    String uid,
    String collection,
    Iterable<String> ids,
    Map<String, Object?>? Function(String id, Map<String, Object?>? theirs)
    change,
  ) async {
    await cloud.update(uid, collection, ids, change);
    if (_done) return;
    _done = true;
    await tap();
  }
}

void main() {
  const uid = 'u1';
  final t0 = DateTime(2026, 11, 20, 10);
  Game game(
    String id, {
    String title = 'Hades',
    DateTime? updated,
    GameStatus status = GameStatus.jugando,
  }) => Game(
    id: id,
    title: title,
    status: status,
    genres: const ['Roguelike'],
    hours: 12.5,
    igdbId: 113112,
    addedAt: t0,
    updatedAt: updated ?? t0,
  );

  test(
    'a phone\'s library goes up, and comes back whole on a new phone',
    () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      await a.games.save(game('h'));
      await a.games.addEvent(
        GameEvent(
          gameId: 'h',
          kind: GameEventKind.added,
          status: GameStatus.pendiente,
          at: t0,
        ),
      );
      await a.games.addEvent(
        GameEvent(
          gameId: 'h',
          kind: GameEventKind.review,
          status: GameStatus.jugando,
          rating: 5,
          text: 'Sí',
          at: t0.add(const Duration(days: 1)),
        ),
      );
      await a.seron.credit([
        SeronCredit(
          key: 'mundo:igdb:113112',
          source: SeronSource.mundo,
          amount: 20,
          title: 'Hades',
          at: t0,
        ),
      ]);
      await a.seron.credit([
        SeronCredit(
          key: 'horas:igdb:113112',
          source: SeronSource.horas,
          amount: 125,
          title: 'Hades',
          at: t0,
        ),
      ]);
      await a.trophies.earn('akane', t0);
      await a.prefs.set('avatar', 'akane');
      await a.prefs.set('seen_standing', '3:viajero'); // not synced
      await a.sync.syncAll(uid);

      final b = Phone(cloud);
      await b.sync.syncAll(uid);
      expect((await b.games.watchAll().first).single.title, 'Hades');
      final events = await b.games.watchAllEvents().first;
      expect(
        events.map((e) => e.kind),
        containsAll([GameEventKind.added, GameEventKind.review]),
      );
      expect(events.firstWhere((e) => e.isReview).text, 'Sí');
      final seron = await b.seron.watchEntries().first;
      expect(seron.fold(0, (s, e) => s + e.amount), 145);
      final t = (await b.trophies.watchAll().first).single;
      expect(t.id, 'akane');
      expect(t.earnedAt, t0);
      expect(
        t.seenAt,
        isNotNull,
        reason: 'restored trophies are not revealed again',
      );
      expect(await b.prefs.watch('avatar').first, 'akane');
      expect(await b.prefs.watch('seen_standing').first, isNull);
    },
  );

  test('syncing twice changes nothing and counts no Seron twice', () async {
    final cloud = MemoryCloudStore();
    final a = Phone(cloud);
    await a.seron.credit([
      SeronCredit(
        key: 'mundo:x',
        source: SeronSource.mundo,
        amount: 20,
        title: 'X',
        at: t0,
      ),
    ]);
    await a.sync.syncAll(uid);
    final b = Phone(cloud);
    await b.sync.syncAll(uid);
    await b.sync.syncAll(uid);
    await a.sync.syncAll(uid);
    expect(
      (await a.seron.watchEntries().first).fold(0, (s, e) => s + e.amount),
      20,
    );
    expect(
      (await b.seron.watchEntries().first).fold(0, (s, e) => s + e.amount),
      20,
    );
  });

  test('the most recent edit wins, from either phone', () async {
    final cloud = MemoryCloudStore();
    final a = Phone(cloud);
    final b = Phone(cloud);
    await a.games.save(game('h'));
    await a.sync.syncAll(uid);
    await b.sync.syncAll(uid);
    await b.games.save(
      game(
        'h',
        status: GameStatus.terminado,
        updated: t0.add(const Duration(hours: 2)),
      ),
    );
    await a.games.save(
      game(
        'h',
        status: GameStatus.abandonado,
        updated: t0.add(const Duration(hours: 1)),
      ),
    );
    await b.sync.syncAll(uid);
    await a.sync.syncAll(uid);
    expect((await a.games.watch('h').first)!.status, GameStatus.terminado);
  });

  test('a world deleted on one phone does not come back from the other', () {
    fakeAsync((async) {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      final b = Phone(cloud);
      a.games.save(game('h'));
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      b.sync.syncAll(uid);
      async.flushMicrotasks();
      a.sync.start(uid);
      async.flushMicrotasks();
      a.clock = t0.add(const Duration(days: 1));
      a.games.delete('h');
      async.elapse(const Duration(milliseconds: 100));
      expect(cloud.data['$uid/games']!['h']!['deleted'], isTrue);
      b.sync.syncAll(uid);
      async.flushMicrotasks();
      List<Game>? left;
      b.games.watchAll().first.then((g) => left = g);
      async.flushMicrotasks();
      expect(left, isEmpty);
      a.sync.stop();
      async.flushMicrotasks();
    });
  });

  /// What [phone]'s library holds now.
  List<String> ids(FakeAsync async, Phone phone) {
    List<Game>? list;
    phone.games.watchAll().first.then((g) => list = g);
    async.flushMicrotasks();
    return [for (final g in list!) g.id];
  }

  test('a world deleted just before the app closes stays deleted', () {
    fakeAsync((async) {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      a.games.save(game('h'));
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      a.sync.start(uid);
      async.flushMicrotasks();
      a.clock = t0.add(const Duration(days: 1));
      a.games.delete('h');
      // Closed before the change went up: nothing reaches the cloud.
      async.elapse(const Duration(milliseconds: 10));
      expect(cloud.data['$uid/games']!['h']!['deleted'], isNot(true));
      // Opened again: a new sync on the same phone.
      final again = CloudSync(
        games: a.games,
        seron: a.seron,
        trophies: a.trophies,
        prefs: a.prefs,
        store: cloud,
        now: () => a.clock,
        debounce: const Duration(milliseconds: 50),
      );
      again.syncAll(uid);
      async.flushMicrotasks();
      expect(ids(async, a), isEmpty);
      expect(cloud.data['$uid/games']!['h']!['deleted'], isTrue);
    });
  });

  test('a world deleted offline stays deleted when the cloud is back', () {
    fakeAsync((async) {
      final cloud = FlakyCloudStore();
      final a = Phone(cloud);
      a.games.save(game('h'));
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      a.sync.start(uid);
      async.flushMicrotasks();
      cloud.down = true;
      a.clock = t0.add(const Duration(days: 1));
      a.games.delete('h');
      async.elapse(const Duration(milliseconds: 100));
      a.sync.stop();
      async.flushMicrotasks();
      cloud.down = false;
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      expect(ids(async, a), isEmpty);
      expect(cloud.data['$uid/games']!['h']!['deleted'], isTrue);
    });
  });

  /// The same phone, the app opened again.
  CloudSync reopened(Phone p, {bool publishes = true}) => CloudSync(
    publishes: publishes,
    games: p.games,
    seron: p.seron,
    trophies: p.trophies,
    prefs: p.prefs,
    store: p.cloud,
    now: () => p.clock,
    bovedas: p.bovedas,
    movies: p.movies,
    debounce: const Duration(milliseconds: 50),
  );

  test('a world deleted while the cloud is being read stays deleted', () {
    fakeAsync((async) {
      final cloud = SlowCloudStore();
      cloud.data['$uid/games'] = {'h': CloudSync.gameToDoc(game('h'))};
      final a = Phone(cloud)..games.save(game('h'));
      final answer = cloud.reading = Completer<void>();
      a.sync.syncAll(uid, onMerged: () => a.sync.start(uid));
      async.flushMicrotasks();
      a.clock = t0.add(const Duration(days: 1));
      a.games.delete('h');
      async.flushMicrotasks();
      answer.complete();
      async.elapse(const Duration(milliseconds: 200));
      expect(ids(async, a), isEmpty);
      expect(cloud.data['$uid/games']!['h']!['deleted'], isTrue);
    });
  });

  test('a world deleted while the merge goes up (or never does, with no '
      'connection) stays deleted', () {
    fakeAsync((async) {
      final cloud = SlowCloudStore();
      cloud.data['$uid/games'] = {'h': CloudSync.gameToDoc(game('h'))};
      final a = Phone(cloud)
        ..games.save(game('h'))
        ..games.save(game('c', title: 'Celeste'));
      cloud.writing = Completer<void>();
      a.sync.syncAll(uid, onMerged: () => a.sync.start(uid));
      async.flushMicrotasks();
      a.clock = t0.add(const Duration(days: 1));
      a.games.delete('h');
      async.elapse(const Duration(seconds: 1));
      expect(cloud.data['$uid/games']!['h']!['deleted'], isNot(true));

      // Closed there; opened again with a connection.
      cloud.writing = null;
      reopened(a).syncAll(uid);
      async.flushMicrotasks();
      expect(ids(async, a), ['c']);
      expect(cloud.data['$uid/games']!['h']!['deleted'], isTrue);
    });
  });

  test('a world deleted after a sync that failed stays deleted', () {
    fakeAsync((async) {
      final cloud = SlowCloudStore();
      cloud.data['$uid/games'] = {'h': CloudSync.gameToDoc(game('h'))};
      final a = Phone(cloud)..games.save(game('h'));
      cloud.reading = Completer<void>();
      Object? failed;
      a.sync.syncAll(uid).catchError((Object e) => failed = e);
      async.flushMicrotasks();
      cloud.reading!.completeError(StateError('no cloud'));
      async.flushMicrotasks();
      expect(failed, isNotNull);
      a.clock = t0.add(const Duration(days: 1));
      a.games.delete('h');
      async.flushMicrotasks();

      cloud.reading = null;
      reopened(a).syncAll(uid);
      async.flushMicrotasks();
      expect(ids(async, a), isEmpty);
      expect(cloud.data['$uid/games']!['h']!['deleted'], isTrue);
    });
  });

  test('what the merge takes away (deleted elsewhere) is not noted as '
      'deleted here', () {
    fakeAsync((async) {
      final cloud = MemoryCloudStore();
      final at = t0.add(const Duration(days: 1)).millisecondsSinceEpoch;
      cloud.data['$uid/games'] = {
        'h': {'deleted': true, 'updatedAt': at},
      };
      final a = Phone(cloud)..games.save(game('h'));
      a.sync.syncAll(uid, onMerged: () => a.sync.start(uid));
      async.elapse(const Duration(milliseconds: 200));
      expect(ids(async, a), isEmpty);
      // Its tombstone stays the other phone's, with its own day.
      expect(cloud.data['$uid/games']!['h']!['updatedAt'], at);
      String? unsent;
      a.prefs.watch(CloudSync.unsentKey).first.then((v) => unsent = v);
      async.flushMicrotasks();
      expect(unsent ?? '', isEmpty);
    });
  });

  test('a world back from a backup is not deleted by a deletion from '
      'before it that never went up', () {
    fakeAsync((async) {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud)..games.save(game('h'));
      a.prefs.set(
        CloudSync.unsentKey,
        jsonEncode({
          'games': {
            'h': t0.add(const Duration(days: 1)).millisecondsSinceEpoch,
          },
        }),
      );
      async.flushMicrotasks();
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      expect(ids(async, a), ['h']);
      expect(cloud.data['$uid/games']!['h']!['title'], 'Hades');
    });
  });

  test('stopping with no connection does not wait for it', () {
    fakeAsync((async) {
      final cloud = SlowCloudStore();
      final a = Phone(cloud);
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      a.sync.start(uid);
      async.flushMicrotasks();
      cloud.writing = Completer<void>();
      a.games.save(game('h'));
      async.flushMicrotasks();
      var stopped = false;
      a.sync.stop().then((_) => stopped = true);
      async.elapse(const Duration(seconds: 10));
      expect(stopped, isTrue);
    });
  });

  test('undo right after deleting keeps the world', () {
    fakeAsync((async) {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      final h = game('h');
      a.games.save(h);
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      a.sync.start(uid);
      async.flushMicrotasks();
      a.games.delete('h');
      async.elapse(const Duration(milliseconds: 10));
      a.games.save(h);
      async.elapse(const Duration(milliseconds: 100));
      a.sync.stop();
      async.flushMicrotasks();
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      expect(ids(async, a), ['h']);
      expect(cloud.data['$uid/games']!['h']!['deleted'], isNot(true));
    });
  });

  test('a new phone: the library lands as one change, trophies and Seron '
      'before it, and all of it before anything goes up', () {
    fakeAsync((async) {
      final cloud = FlakyCloudStore();
      final a = Phone(cloud);
      for (var i = 0; i < 20; i++) {
        a.games.save(game('g$i'));
        a.games.addEvent(
          GameEvent(
            gameId: 'g$i',
            kind: GameEventKind.review,
            text: 'Fresa',
            at: t0,
          ),
        );
      }
      a.trophies.earn('kael', t0);
      a.sync.syncAll(uid);
      async.flushMicrotasks();

      final b = Phone(cloud);
      b.games.save(game('mine'));
      final libraries = <int>[];
      List<EarnedTrophy>? trophies, trophiesThen;
      b.trophies.watchAll().listen((t) => trophies = t);
      b.games.watchAll().listen((g) {
        libraries.add(g.length);
        if (g.length > 1) trophiesThen ??= trophies;
      });
      async.flushMicrotasks();
      expect(libraries, [1]);

      var merged = false;
      Object? failed;
      cloud.down = true;
      b.sync
          .syncAll(uid, onMerged: () => merged = true)
          .catchError((Object e) => failed = e);
      async.flushMicrotasks();
      // The worlds in one go, then their journal in another.
      expect(libraries, [1, 21, 21]);
      expect(trophiesThen!.single.id, 'kael');
      expect(trophiesThen!.single.seenAt, isNotNull);
      expect(merged, isTrue);
      expect(failed, isA<StateError>());
    });
  });

  test('every change goes up on its own, shortly after', () {
    fakeAsync((async) {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      a.sync.start(uid);
      async.flushMicrotasks();
      a.games.save(game('c', title: 'Celeste'));
      a.games.addEvent(
        GameEvent(
          gameId: 'c',
          kind: GameEventKind.review,
          text: 'Fresa',
          at: t0,
        ),
      );
      a.trophies.earn('kael', t0);
      a.prefs.set('language', 'en');
      async.elapse(const Duration(milliseconds: 20));
      expect(cloud.data['$uid/games'], isNull, reason: 'debounced');
      async.elapse(const Duration(milliseconds: 100));
      expect(cloud.data['$uid/games']!['c']!['title'], 'Celeste');
      expect(cloud.data['$uid/events']!.values.single['text'], 'Fresa');
      expect(cloud.data['$uid/trophies']!.keys, ['kael']);
      expect(cloud.data['$uid/prefs']!['language']!['value'], 'en');
      a.sync.stop();
      async.flushMicrotasks();
    });
  });

  test('only the world that changed goes up, whatever field changed', () {
    fakeAsync((async) {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      a.games
        ..save(game('h'))
        ..save(game('c', title: 'Celeste'));
      async.flushMicrotasks();
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      a.sync.start(uid);
      async.flushMicrotasks();
      cloud.data['$uid/games']!.clear();

      // Only the day it was finished: still a change.
      final c = game('c', title: 'Celeste');
      a.games.save(
        Game(
          id: c.id,
          title: c.title,
          status: c.status,
          genres: c.genres,
          hours: c.hours,
          igdbId: c.igdbId,
          addedAt: c.addedAt,
          updatedAt: c.updatedAt,
          finishedAt: t0.add(const Duration(days: 3)),
        ),
      );
      async.elapse(const Duration(milliseconds: 200));
      expect(cloud.data['$uid/games']!.keys, ['c']);
      expect(
        cloud.data['$uid/games']!['c']!['finishedAt'],
        t0.add(const Duration(days: 3)).millisecondsSinceEpoch,
      );
      a.sync.stop();
      async.flushMicrotasks();
    });
  });

  test(
    'owned travels to the cloud and back; old documents read as not owned',
    () {
      final g = Game(
        id: 'h',
        title: 'Hades',
        status: GameStatus.jugando,
        addedAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 2),
        owned: true,
      );
      final doc = CloudSync.gameToDoc(g);
      expect(CloudSync.gameFromDoc('h', doc), g);
      expect(
        CloudSync.gameFromDoc('h', {...doc}..remove('owned'))!.owned,
        isFalse,
      );
    },
  );

  test('a ledger key with "/" still makes a valid document id', () {
    final id = CloudSync.seronDocId('titulo:half-life 2 / episode one');
    expect(id.contains('/'), isFalse);
  });

  test('an earned trophy restored here keeps its own dates', () async {
    final repo = MemoryTrophyRepository();
    await repo.restore(EarnedTrophy(id: 'akane', earnedAt: t0, seenAt: t0));
    await repo.restore(
      EarnedTrophy(id: 'akane', earnedAt: DateTime(2030), seenAt: null),
    );
    expect((await repo.watchAll().first).single.earnedAt, t0);
  });

  test('each account its own: a second account on the same phone doesn\'t get the first one\'s worlds', () async {
    final cloud = MemoryCloudStore();
    final phone = Phone(cloud);
    // Worlds added before signing in belong to the first account.
    await phone.games.save(game('h', title: 'Hades'));
    await phone.trophies.earn('akane', t0);
    await phone.prefs.set('avatar', 'akane');
    await phone.sync.claim('ana');
    await phone.sync.syncAll('ana');
    expect(cloud.data['ana/games']!.keys, ['h']);
    // About her, not about the phone.
    await phone.prefs.set('steam_user', 'ana76');
    await phone.prefs.set('seen_standing', '300:archivista');
    await phone.prefs.set('language', 'es');

    // Someone else signs in on this phone.
    final other = Phone(cloud);
    await other.games.save(game('c', title: 'Celeste'));
    await other.prefs.set('avatar', 'kael');
    await other.sync.syncAll('bea');

    await phone.sync.claim('bea');
    await phone.sync.syncAll('bea');
    expect((await phone.games.watchAll().first).map((g) => g.title), [
      'Celeste',
    ]);
    expect(await phone.trophies.watchAll().first, isEmpty);
    expect(await phone.prefs.watch('avatar').first, 'kael');
    expect(cloud.data['bea/games']!.keys, [
      'c',
    ], reason: 'Ana\'s worlds never reach Bea');
    expect(cloud.data['ana/games']!.keys, [
      'h',
    ], reason: 'and stay safe in Ana\'s cloud');

    expect(await phone.prefs.watch('steam_user').first, isNull);
    expect(await phone.prefs.watch('seen_standing').first, isNull);
    expect(await phone.prefs.watch('language').first, 'es');

    // Ana comes back: hers again.
    await phone.sync.claim('ana');
    await phone.sync.syncAll('ana');
    expect((await phone.games.watchAll().first).map((g) => g.title), ['Hades']);
  });

  test('the streaming services one has come to a new phone, and go with the '
      'account', () async {
    const mine = '[{"id":8,"name":"Netflix","logo":null}]';
    final cloud = MemoryCloudStore();
    final a = Phone(cloud), b = Phone(cloud);
    await a.sync.claim('ana');
    await a.prefs.set('my_streamers', mine);
    await a.sync.syncAll('ana');
    await b.sync.claim('ana');
    await b.sync.syncAll('ana');
    expect(await b.prefs.watch('my_streamers').first, mine);
    await b.sync.claim('bea');
    await b.sync.syncAll('bea');
    expect(await b.prefs.watch('my_streamers').first, isNull);
    expect(cloud.data['bea/prefs']?['my_streamers'], isNull);
  });

  test('an account with nothing chosen starts with nothing of the last '
      'one\'s', () async {
    final cloud = MemoryCloudStore();
    final phone = Phone(cloud);
    await phone.sync.claim('ana');
    await phone.prefs.set('avatar', 'akane');
    await phone.prefs.set('sky_theme', 'aurora');
    await phone.sync.syncAll('ana');
    await phone.sync.claim('bea');
    await phone.sync.syncAll('bea');
    expect(cloud.data['bea/prefs']?['avatar'], isNull);
    expect(cloud.data['bea/prefs']?['sky_theme'], isNull);
    expect(cloud.data['ana/prefs']!['avatar']!['value'], 'akane');
  });

  test(
    'Bóvedas go up, come back on a new phone, and a deleted one stays gone',
    () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      await a.bovedas.save(
        Boveda(
          id: 'b1',
          name: 'Para volver',
          gameIds: const ['h', 'c'],
          createdAt: t0,
          updatedAt: t0,
        ),
      );
      await a.bovedas.save(
        Boveda(id: 'b2', name: 'Vacía', createdAt: t0, updatedAt: t0),
      );
      await a.sync.syncAll(uid);

      final b = Phone(cloud);
      await b.sync.syncAll(uid);
      final there = await b.bovedas.watchAll().first;
      expect(there.map((x) => x.name), ['Para volver', 'Vacía']);
      expect(there.first.gameIds, ['h', 'c']);

      // Deleted on A while watching: a tombstone keeps it off B.
      await a.sync.start(uid);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      a.clock = t0.add(const Duration(hours: 1));
      await a.bovedas.delete('b2');
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await a.sync.stop();
      await b.sync.syncAll(uid);
      expect((await b.bovedas.watchAll().first).map((x) => x.id), ['b1']);
    },
  );

  test(
    'public Bóvedas: a readable copy goes up; made private, it comes down',
    () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud)..sync.ownerName = 'Nico';
      await a.games.save(game('h'));
      await a.prefs.set('avatar', 'kitsune');
      await a.bovedas.save(
        Boveda(
          id: 'b1',
          name: 'Para volver',
          gameIds: const ['h', 'gone'],
          isPublic: true,
          createdAt: t0,
          updatedAt: t0,
        ),
      );
      await a.bovedas.save(
        Boveda(
          id: 'b2',
          name: 'Secreta',
          gameIds: const ['h'],
          isPublic: false,
          createdAt: t0,
          updatedAt: t0,
        ),
      );
      await a.sync.syncAll(uid);

      expect(cloud.public.keys, ['${uid}_b1']);
      final doc = cloud.public['${uid}_b1']!;
      expect(doc['ownerUid'], uid);
      expect(doc['ownerName'], 'Nico');
      expect(doc['ownerAvatar'], 'kitsune');
      expect(
        doc['count'],
        1,
        reason: 'a world no longer in the library is left out',
      );
      expect(doc['games'], [
        {'title': 'Hades', 'coverUrl': null, 'igdbId': 113112},
      ]);

      // Watching: made private, the public copy goes; made public, it's back.
      await a.sync.start(uid);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final b1 = (await a.bovedas.watchAll().first).first;
      await a.bovedas.save(b1.copyWith(isPublic: false));
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(cloud.public, isEmpty);
      await a.bovedas.save(b1.copyWith(name: 'Para siempre'));
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(cloud.public['${uid}_b1']?['name'], 'Para siempre');
      await a.sync.stop();
    },
  );

  test("Sunny's Bóvedas travel too, and their open copy has its titles, "
      'kept up as the library changes', () async {
    final cloud = MemoryCloudStore();
    final a = Phone(cloud);
    Movie title(String id, String name, {bool series = false}) => Movie(
      id: id,
      tmdbId: int.parse(id.split(':').last),
      isSeries: series,
      title: name,
      poster: '/p.jpg',
      status: MovieStatus.vista,
      addedAt: t0,
      updatedAt: t0,
    );
    await a.movies.save(title('tmdb:603', 'Matrix'));
    await a.bovedas.save(
      Boveda(
        id: 'sunnyb1',
        name: 'De noche',
        gameIds: const ['tmdb:603', 'tv:1399'],
        isPublic: true,
        note: 'Con la luz apagada',
        coverId: 'tmdb:603',
        createdAt: t0,
        updatedAt: t0,
      ),
    );
    await a.sync.syncAll(uid);
    final doc = cloud.public['${uid}_sunnyb1']!;
    expect(doc['ambiente'], 'sunny');
    expect(doc['count'], 1);
    expect(doc['games'], [
      {
        'title': 'Matrix',
        'coverUrl': 'https://image.tmdb.org/t/p/w342/p.jpg',
        'tmdbId': 603,
        'series': false,
      },
    ]);
    final read = PublicBoveda.fromDoc('x', doc)!;
    expect(read.ambiente, Ambiente.sunny);
    expect(read.worlds.single.tmdbId, 603);
    expect((read.note, read.cover), ('Con la luz apagada', 0));

    final b = Phone(cloud);
    await b.sync.syncAll(uid);
    final there = (await b.bovedas.watchAll().first).single;
    expect(there.isSunny, isTrue);
    expect(there.gameIds, ['tmdb:603', 'tv:1399']);

    await a.sync.start(uid);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await a.movies.save(title('tv:1399', 'Tronos', series: true));
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(cloud.public['${uid}_sunnyb1']!['count'], 2);
    // The one chosen, wherever it is in the list.
    final two = PublicBoveda.fromDoc('x', cloud.public['${uid}_sunnyb1']!)!;
    expect(two.worlds.first.title, 'Tronos');
    expect(two.faces.first.title, 'Matrix');
    await a.sync.stop();
  });

  test('while public Bóvedas are closed none goes up, and those there come '
      'down', () {
    fakeAsync((async) {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      final b1 = Boveda(
        id: 'b1',
        name: 'Para siempre',
        isPublic: true,
        createdAt: t0,
        updatedAt: t0,
      );
      a.bovedas.save(b1);
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      expect(cloud.public, hasLength(1));

      final closed = reopened(a, publishes: false)..syncAll(uid);
      async.flushMicrotasks();
      expect(cloud.public, isEmpty);
      closed.start(uid);
      async.flushMicrotasks();
      a.bovedas.save(
        b1.copyWith(name: 'Otra', updatedAt: t0.add(const Duration(days: 1))),
      );
      async.elapse(const Duration(seconds: 1));
      expect(cloud.public, isEmpty);
      // The Controller's own copy goes on as always.
      expect(cloud.data['$uid/bovedas']!['b1']!['name'], 'Otra');
      closed.stop();
      async.flushMicrotasks();
    });
  });

  group('a public Bóveda deleted with nobody watching', () {
    late MemoryCloudStore cloud;
    late Phone a;
    setUp(() async {
      cloud = MemoryCloudStore();
      a = Phone(cloud);
      for (final id in ['b1', 'b2']) {
        await a.bovedas.save(
          Boveda(
            id: id,
            name: 'Sala',
            isPublic: true,
            createdAt: t0,
            updatedAt: t0,
          ),
        );
      }
      await a.sync.syncAll(uid);
      expect(cloud.public, hasLength(2));
      await a.sync.stop();
    });

    test('comes down with a sync that reads it all', () async {
      await a.bovedas.delete('b1');
      await a.sync.syncAll(uid, full: true);
      expect(cloud.public.keys, ['${uid}_b2']);
    });

    test('comes down from a phone that never knew of its copy', () async {
      // Deleted, but its copy left up (as the versions before did).
      final left = Map.of(cloud.public);
      await a.bovedas.delete('b1');
      await a.sync.syncAll(uid);
      cloud.public.addAll(left);
      final b = Phone(cloud);
      await b.sync.syncAll(uid);
      expect(cloud.public.keys, ['${uid}_b2']);
    });

    test("another account's copies are left alone", () async {
      await a.mirror.write({
        '_publicas': {
          'otra_b9': {'doc': '{}'},
        },
      });
      cloud.public['otra_b9'] = {'ownerUid': 'otra', 'updatedAt': 1};
      await a.sync.syncAll(uid, full: true);
      expect(cloud.public, contains('otra_b9'));
    });
  });

  test('a change the cloud refuses is not lost: it goes with the next', () {
    fakeAsync((async) {
      final cloud = FlakyCloudStore();
      final a = Phone(cloud);
      final errors = <Object>[];
      a.sync.onError = errors.add;
      a.sync.syncAll(uid);
      async.flushMicrotasks();
      a.sync.start(uid);
      async.flushMicrotasks();

      cloud.down = true;
      a.games.save(game('c', title: 'Celeste'));
      async.elapse(const Duration(milliseconds: 100));
      expect(errors, hasLength(1));
      expect(cloud.data['$uid/games']?['c'], isNull);

      cloud.down = false;
      a.games.save(game('h', title: 'Hades'));
      async.elapse(const Duration(milliseconds: 100));
      expect(cloud.data['$uid/games']!['c']!['title'], 'Celeste');
      expect(cloud.data['$uid/games']!['h']!['title'], 'Hades');
      a.sync.stop();
      async.flushMicrotasks();
    });
  });

  group('two phones at once', () {
    late MemoryCloudStore cloud;
    late Phone a, b;
    DateTime day(int n) => t0.add(Duration(days: n));
    Future<Game?> of(Phone p) => p.games.watch('h').first;

    setUp(() => cloud = MemoryCloudStore());

    /// Both with the same world, as the cloud has it.
    Future<void> both() async {
      a = Phone(cloud);
      b = Phone(cloud);
      await a.games.save(game('h'));
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
    }

    Future<void> live(Phone p) async {
      await p.sync.start(uid);
      await pumpEventQueue();
    }

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 150));

    test('each changed something else: both changes stay, on both', () async {
      await both();
      await live(b);
      await a.games.save(game('h').copyWith(notes: 'De A', updatedAt: day(1)));
      await a.sync.syncAll(uid);
      // B, open since before, never saw it.
      await b.games.save(game('h').copyWith(rating: 5, updatedAt: day(2)));
      await settle();
      for (final p in [a, b]) {
        await p.sync.stop();
        await p.sync.syncAll(uid);
        final g = (await of(p))!;
        expect((g.notes, g.rating), ('De A', 5));
      }
      final writes = cloud.writes;
      await b.sync.syncAll(uid);
      await a.sync.syncAll(uid);
      expect(cloud.writes, writes, reason: 'nothing left to tell');
    });

    test('an old change that goes up late does not undo a newer one', () async {
      await both();
      // B changes the same thing, before A, but with no connection.
      await b.games.save(game('h', title: 'De B', updated: day(1)));
      await a.games.save(game('h', title: 'De A', updated: day(2)));
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.sync.syncAll(uid);
      expect(cloud.data['$uid/games']!['h']!['title'], 'De A');
      expect((await of(a))!.title, 'De A');
      expect((await of(b))!.title, 'De A');
    });

    test('while watching too: the newer one comes back instead', () async {
      await both();
      await live(b);
      await a.games.save(game('h', title: 'De A', updated: day(3)));
      await a.sync.syncAll(uid);
      await b.games.save(game('h', title: 'De B', updated: day(2)));
      await settle();
      expect(cloud.data['$uid/games']!['h']!['title'], 'De A');
      expect((await of(b))!.title, 'De A');
      await b.sync.stop();
    });

    test('a world deleted on one does not come back from an older change on '
        'the other', () async {
      await both();
      await live(b);
      a.clock = day(3);
      await a.games.delete('h');
      await a.sync.syncAll(uid);
      expect(cloud.data['$uid/games']!['h']!['deleted'], isTrue);
      await b.games.save(game('h', title: 'De B', updated: day(2)));
      await settle();
      expect(cloud.data['$uid/games']!['h']!['deleted'], isTrue);
      expect(await of(b), isNull);
      await b.sync.stop();
    });

    test('deleted and put back at once stays, whatever its date', () async {
      await both();
      await live(a);
      a.clock = day(3);
      await a.games.delete('h');
      await settle();
      expect(cloud.data['$uid/games']!['h']!['deleted'], isTrue);
      await a.games.save(game('h')); // The undo: as it was.
      await settle();
      await a.sync.stop();
      expect(cloud.data['$uid/games']!['h']!['deleted'], isFalse);
      await a.sync.syncAll(uid);
      expect(await of(a), isNotNull);
    });

    test('a Bóveda put in order on one and added to on the other', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud), b = Phone(cloud);
      Boveda room(List<String> ids, DateTime at) => Boveda(
        id: 'b1',
        name: 'Sala',
        gameIds: ids,
        createdAt: t0,
        updatedAt: at,
      );
      await a.bovedas.save(room(['x', 'y', 'z'], t0));
      await a.sync.syncAll('u');
      await b.sync.syncAll('u');
      await a.bovedas.save(room(['z', 'x', 'y'], day(3)));
      await b.bovedas.save(room(['x', 'y', 'z', 'nuevo'], day(4)));
      for (final p in [a, b, a]) {
        await p.sync.syncAll('u');
      }
      for (final p in [a, b]) {
        expect((await p.bovedas.watchAll().first).single.gameIds, [
          'z',
          'x',
          'y',
          'nuevo',
        ]);
      }
    });

    test(
      'a phone with an older version leaves the note and the cover',
      () async {
        final cloud = MemoryCloudStore();
        final a = Phone(cloud);
        await a.bovedas.save(
          Boveda(
            id: 'b1',
            name: 'Sala',
            gameIds: const ['x'],
            note: 'Para el invierno',
            coverId: 'x',
            createdAt: t0,
            updatedAt: t0,
          ),
        );
        await a.sync.syncAll('u');
        // It writes the whole doc, without what it doesn't know of.
        final doc = {...(await cloud.readAll('u', 'bovedas'))['b1']!}
          ..remove('note')
          ..remove('cover')
          ..['name'] = 'Sala de estar'
          ..['updatedAt'] = day(3).millisecondsSinceEpoch;
        await cloud.writeAll('u', 'bovedas', {'b1': doc});
        await a.sync.syncAll('u');
        final b = (await a.bovedas.watchAll().first).single;
        expect(b.name, 'Sala de estar');
        expect((b.note, b.coverId), ('Para el invierno', 'x'));
        final back = (await cloud.readAll('u', 'bovedas'))['b1']!;
        expect((back['note'], back['cover']), ('Para el invierno', 'x'));
      },
    );

    test('hours grown on both: the furthest; how it stands goes together, '
        'and what is in a room or seen on a day adds up', () async {
      await both();
      final base = game('h');
      await a.games.save(
        base
            .withStatus(GameStatus.completo, day(1))
            .copyWith(hours: 20, updatedAt: day(1)),
      );
      await b.games.save(base.copyWith(hours: 14, updatedAt: day(2)));
      Boveda room(List<String> ids, DateTime at) => Boveda(
        id: 'b',
        name: 'Sala',
        gameIds: ids,
        createdAt: t0,
        updatedAt: at,
      );
      await a.bovedas.save(room(['x', 'y'], t0));
      await a.sync.syncAll(uid);
      // Hours settled as B comes in; the room arrives there.
      await b.sync.syncAll(uid);
      await a.bovedas.save(room(['x', 'y', 'de-a'], day(3)));
      await b.bovedas.save(room(['y', 'de-b'], day(4)));
      for (final p in [a, b, a]) {
        await p.sync.syncAll(uid);
      }
      for (final p in [a, b]) {
        final g = (await of(p))!;
        expect((g.hours, g.status, g.progress), (20, GameStatus.completo, 100));
        expect(g.finishedAt, day(1));
        expect((await p.bovedas.watchAll().first).single.gameIds, [
          'y',
          'de-a',
          'de-b',
        ]);
      }
    });

    test('seen again and noted on both: every note; an older version leaves '
        'them and the mark', () async {
      final a = Phone(cloud), b = Phone(cloud);
      final first = t0.millisecondsSinceEpoch;
      final m = Movie(
        id: 'tmdb:1',
        tmdbId: 1,
        title: 'Dune',
        status: MovieStatus.vista,
        viewings: [t0, day(1)],
        addedAt: t0,
        updatedAt: t0,
      );
      await a.movies.save(m);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.movies.save(m.withViewingNote(t0, 'En el cine', day(3)));
      await b.movies.save(
        m.withViewingNote(day(1), 'En casa', day(4)).wantedAgain(true, day(4)),
      );
      for (final p in [a, b, a]) {
        await p.sync.syncAll(uid);
      }
      for (final p in [a, b]) {
        final now = (await p.movies.watchAll().first).single;
        expect(now.again, isTrue);
        expect((now.noteOf(t0), now.noteOf(day(1))), ('En el cine', 'En casa'));
      }

      final doc = {...(await cloud.readAll(uid, 'movies'))['tmdb:1']!}
        ..remove('viewingNotes')
        ..remove('again')
        ..['rating'] = 4.5
        ..['updatedAt'] = day(6).millisecondsSinceEpoch;
      await cloud.writeAll(uid, 'movies', {'tmdb:1': doc});
      await a.sync.syncAll(uid);
      final now = (await a.movies.watchAll().first).single;
      expect(
        (now.rating, now.again, now.noteOf(t0)),
        (4.5, true, 'En el cine'),
      );
      final back = (await cloud.readAll(uid, 'movies'))['tmdb:1']!;
      expect((back['viewingNotes']! as Map)['$first'], 'En el cine');
    });

    test('a capsule sealed here and hours added there: both; an older '
        'version leaves it', () async {
      final a = Phone(cloud), b = Phone(cloud);
      final g = Game(
        id: 'h',
        title: 'Hades',
        status: GameStatus.jugando,
        addedAt: t0,
        updatedAt: t0,
      );
      final capsule = Capsule.seal('Que me atrape', day(1));
      await a.games.save(g);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.games.save(g.copyWith(capsule: capsule, updatedAt: day(1)));
      await b.games.save(g.copyWith(hours: 3, updatedAt: day(2)));
      for (final p in [a, b, a]) {
        await p.sync.syncAll(uid);
      }
      for (final p in [a, b]) {
        final now = (await p.games.watchAll().first).single;
        expect((now.capsule, now.hours), (capsule, 3));
      }

      final doc = {...(await cloud.readAll(uid, 'games'))['h']!}
        ..remove('capsule')
        ..['hours'] = 5
        ..['updatedAt'] = day(6).millisecondsSinceEpoch;
      await cloud.writeAll(uid, 'games', {'h': doc});
      await a.sync.syncAll(uid);
      final now = (await a.games.watchAll().first).single;
      expect((now.capsule, now.hours), (capsule, 5));

      // Let go on one: gone on both.
      await a.games.save(now.copyWith(capsule: null, updatedAt: day(7)));
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      expect((await b.games.watchAll().first).single.capsule, isNull);
    });

    test('a stop reached here and a note there: both; an older version '
        'leaves the way', () async {
      final a = Phone(cloud), b = Phone(cloud);
      final g = Game(
        id: 'r',
        title: 'Resident Evil 2',
        status: GameStatus.jugando,
        addedAt: t0,
        updatedAt: t0,
      );
      final way = Camino.start(
        now: day(1),
        hours: 2,
        name: 'La comisaría',
      ).arrive(now: day(1), hours: 3, name: 'El laboratorio');
      await a.games.save(g);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.games.save(g.copyWith(camino: way, updatedAt: day(1)));
      await b.games.save(g.copyWith(notes: 'Con Leon', updatedAt: day(2)));
      for (final p in [a, b, a]) {
        await p.sync.syncAll(uid);
      }
      for (final p in [a, b]) {
        final now = (await p.games.watchAll().first).single;
        expect((now.camino, now.notes), (way, 'Con Leon'));
      }

      final doc = {...(await cloud.readAll(uid, 'games'))['r']!}
        ..remove('camino')
        ..['hours'] = 5
        ..['updatedAt'] = day(6).millisecondsSinceEpoch;
      await cloud.writeAll(uid, 'games', {'r': doc});
      await a.sync.syncAll(uid);
      final now = (await a.games.watchAll().first).single;
      expect((now.camino, now.hours), (way, 5));
    });

    test('a rank told here and a note there: both; an older version leaves '
        'it, and cleared, gone', () async {
      final a = Phone(cloud), b = Phone(cloud);
      final g = Game(
        id: 'r',
        title: 'Street Fighter 6',
        status: GameStatus.jugando,
        addedAt: t0,
        updatedAt: t0,
      );
      final rango = Rango.start(
        RangoKind.rango,
        Marca(at: day(1), tier: 4, level: 2, season: 4),
      ).told(Marca(at: day(1), tier: 5, level: 1, season: 4, note: 'Juri'));
      await a.games.save(g);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.games.save(g.copyWith(rango: rango, updatedAt: day(1)));
      await b.games.save(g.copyWith(notes: 'Con Cammy', updatedAt: day(2)));
      for (final p in [a, b, a]) {
        await p.sync.syncAll(uid);
      }
      for (final p in [a, b]) {
        final now = (await p.games.watchAll().first).single;
        expect((now.rango, now.notes), (rango, 'Con Cammy'));
      }

      final doc = {...(await cloud.readAll(uid, 'games'))['r']!}
        ..remove('rango')
        ..['hours'] = 5
        ..['updatedAt'] = day(6).millisecondsSinceEpoch;
      await cloud.writeAll(uid, 'games', {'r': doc});
      await a.sync.syncAll(uid);
      final now = (await a.games.watchAll().first).single;
      expect((now.rango, now.hours), (rango, 5));

      await a.games.save(now.copyWith(rango: null, updatedAt: day(7)));
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      expect((await b.games.watchAll().first).single.rango, isNull);
    });

    test('achievements marked on two phones: both; one taken back, gone; an '
        'older version leaves them', () async {
      final a = Phone(cloud), b = Phone(cloud);
      final g = Game(
        id: 'r',
        title: 'Resident Evil 2',
        status: GameStatus.jugando,
        addedAt: t0,
        updatedAt: t0,
      ).withLogro('llega', day(1));
      Future<Set<String>> got(Phone p) async =>
          (await p.games.watchAll().first).single.logros.keys.toSet();
      await a.games.save(g);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.games.save(
        g.withLogro('sal', day(2)).copyWith(updatedAt: day(2)),
      );
      await b.games.save(
        g
            .withLogro('llega', null)
            .withLogro('sombrero', day(3))
            .copyWith(updatedAt: day(3)),
      );
      for (final p in [a, b, a]) {
        await p.sync.syncAll(uid);
      }
      expect(await got(a), {'sal', 'sombrero'});
      expect(await got(b), {'sal', 'sombrero'});

      final doc = {...(await cloud.readAll(uid, 'games'))['r']!}
        ..remove('logros')
        ..['hours'] = 5
        ..['updatedAt'] = day(6).millisecondsSinceEpoch;
      await cloud.writeAll(uid, 'games', {'r': doc});
      await a.sync.syncAll(uid);
      expect(await got(a), {'sal', 'sombrero'});
    });

    test('what was found, counted on two phones: all of it', () async {
      final a = Phone(cloud), b = Phone(cloud);
      final g = Game(
        id: 'r',
        title: 'Resident Evil 2',
        status: GameStatus.jugando,
        addedAt: t0,
        updatedAt: t0,
      ).withHallado('c:raccoons', 3).withHallado('j:tyrant', 1);
      Future<Map<String, int>> found(Phone p) async =>
          (await p.games.watchAll().first).single.hallados;
      await a.games.save(g);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.games.save(
        g.withHallado('c:raccoons', 5).copyWith(updatedAt: day(2)),
      );
      await b.games.save(
        g
            .withHallado('j:tyrant', 0)
            .withHallado('f:leon', 1)
            .copyWith(updatedAt: day(3)),
      );
      for (final p in [a, b, a]) {
        await p.sync.syncAll(uid);
      }
      expect(await found(a), {'c:raccoons': 5, 'f:leon': 1});
      expect(await found(b), {'c:raccoons': 5, 'f:leon': 1});

      final doc = {...(await cloud.readAll(uid, 'games'))['r']!}
        ..remove('hallados')
        ..['hours'] = 5
        ..['updatedAt'] = day(6).millisecondsSinceEpoch;
      await cloud.writeAll(uid, 'games', {'r': doc});
      await a.sync.syncAll(uid);
      expect(await found(a), {'c:raccoons': 5, 'f:leon': 1});
    });

    test('goals set on two phones: both; another account starts with '
        'none', () async {
      final a = Phone(cloud), b = Phone(cloud);
      const films = Meta(2027, MetaKind.peliculas, 50);
      const hours = Meta(2027, MetaKind.horas, 200);
      const series = Meta(2027, MetaKind.series, 6);
      Future<Set<Meta>> of(Phone p) async =>
          Metas.parse(await p.prefs.watch(CloudSync.metasKey).first).all
              .toSet();
      Future<void> put(Phone p, Metas m) =>
          p.prefs.set(CloudSync.metasKey, m.encode());
      await a.sync.claim(uid);
      await put(a, const Metas().withMeta(films));
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      expect(await of(b), {films});
      await put(a, const Metas().withMeta(films).withMeta(hours));
      await put(b, const Metas().withMeta(films).withMeta(series));
      for (final p in [a, b, a]) {
        await p.sync.syncAll(uid);
      }
      for (final p in [a, b]) {
        expect(await of(p), {films, hours, series});
      }
      await a.sync.claim('other');
      await a.sync.syncAll('other');
      expect(await of(a), isEmpty);
      // The first one's stay in its cloud.
      await b.sync.syncAll(uid);
      expect(await of(b), {films, hours, series});
    });

    test('put aside on two phones: both; brought back on one, on both; '
        'another account has none of it', () async {
      final a = Phone(cloud), b = Phone(cloud);
      const one = AsideTitle(id: 1, title: 'Uno', art: '/1.jpg');
      const two = AsideTitle(id: 2, title: 'Dos', series: true);
      const three = AsideTitle(id: 3, title: 'Tres');
      Future<Set<AsideTitle>> of(Phone p) async =>
          SetAside.parse(await p.prefs.watch(SetAside.sunnyKey).first).titles
              .toSet();
      Future<void> put(Phone p, List<AsideTitle> all) =>
          p.prefs.set(SetAside.sunnyKey, SetAside(all).encode());
      Future<void> both() async {
        for (final p in [a, b, a]) {
          await p.sync.syncAll(uid);
        }
      }

      await a.sync.claim(uid);
      await b.sync.claim(uid);
      await put(a, [one]);
      await both();
      expect(await of(b), {one});
      await put(a, [two, one]);
      await put(b, [three]);
      await both();
      for (final p in [a, b]) {
        expect(await of(p), {two, three});
      }
      await a.sync.claim('other');
      await a.sync.syncAll('other');
      expect(await of(a), isEmpty);
    });

    test('the white wall goes on where the phone that got further left it; '
        'another account starts at the beginning', () async {
      final a = Phone(cloud), b = Phone(cloud);
      const key = CloudSync.paredKey;
      Future<String?> of(Phone p) => p.prefs.watch(key).first;
      await a.sync.claim(uid);
      await a.prefs.set(key, '9+12');
      await b.prefs.set(key, '10');
      for (final p in [a, b, a]) {
        await p.sync.syncAll(uid);
      }
      expect([await of(a), await of(b)], ['10+12', '10+12']);
      await a.sync.claim('other');
      await a.sync.syncAll('other');
      expect(await of(a), isNull);
    });

    test(
      'Inicio arranged: Tsuki on one, Sunny on the other, both stay',
      () async {
        final a = Phone(cloud), b = Phone(cloud);
        final tsuki = CloudSync.homeKey(Ambiente.tsuki);
        final sunny = CloudSync.homeKey(Ambiente.sunny);
        // Every world's goes up.
        for (final w in Ambiente.values) {
          expect(CloudSync.syncedPrefs, contains(CloudSync.homeKey(w)));
        }
        await a.sync.claim(uid);
        await a.sync.syncAll(uid);
        await b.sync.syncAll(uid);
        await a.prefs.set(tsuki, 'travesias,-glance');
        await b.prefs.set(sunny, '-week');
        for (final p in [a, b, a]) {
          await p.sync.syncAll(uid);
        }
        // Put back as it came: that goes over too.
        await b.prefs.set(tsuki, '');
        for (final p in [b, a]) {
          await p.sync.syncAll(uid);
        }
        for (final p in [a, b]) {
          expect(await p.prefs.watch(tsuki).first, '');
          expect(await p.prefs.watch(sunny).first, '-week');
        }
      },
    );

    test('a tap while the change goes up is not lost', () async {
      await both();
      await live(b);
      await a.games.save(game('h').copyWith(notes: 'De A', updatedAt: day(1)));
      await a.sync.syncAll(uid);
      final slow = _Tapped(cloud, () async {
        await b.games.save(
          game('h').copyWith(rating: 5, hours: 13.5, updatedAt: day(3)),
        );
      });
      final sync = CloudSync(
        games: b.games,
        seron: b.seron,
        trophies: b.trophies,
        prefs: b.prefs,
        store: slow,
        now: () => day(3),
        mirror: b.mirror,
        debounce: const Duration(milliseconds: 20),
      );
      await b.sync.stop();
      await sync.start(uid);
      await pumpEventQueue();
      await b.games.save(game('h').copyWith(rating: 5, updatedAt: day(2)));
      await settle();
      await sync.stop();
      final g = (await of(b))!;
      expect((g.notes, g.rating, g.hours), ('De A', 5, 13.5));
      expect(cloud.data['$uid/games']!['h'], CloudSync.gameToDoc(g));
    });

    test('the ledger grown on both keeps the higher total', () async {
      a = Phone(cloud);
      b = Phone(cloud);
      SeronCredit credit(int amount, DateTime at) => SeronCredit(
        key: 'horas:igdb:1',
        source: SeronSource.horas,
        amount: amount,
        title: 'h',
        at: at,
      );
      await a.seron.credit([credit(10, t0)]);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await live(b);
      await a.seron.credit([credit(50, day(1))]);
      await a.sync.syncAll(uid);
      await b.seron.credit([credit(30, day(2))]);
      await settle();
      final doc = cloud.data['$uid/seron']!.values.single;
      expect(doc['amount'], 50);
      await b.sync.stop();
      await b.sync.syncAll(uid);
      expect(
        (await b.seron.watchEntries().first).fold(0, (s, e) => s + e.amount),
        50,
      );
    });

    test(
      'a choice made on the other phone is not undone by this one',
      () async {
        a = Phone(cloud);
        b = Phone(cloud);
        await a.prefs.set('avatar', 'luna');
        await a.sync.syncAll(uid);
        await b.sync.syncAll(uid);
        await b.prefs.set('avatar', 'sol');
        await b.sync.syncAll(uid);
        await a.sync.syncAll(uid);
        expect(await a.prefs.watch('avatar').first, 'sol');
        expect(cloud.data['$uid/prefs']!['avatar']!['value'], 'sol');
      },
    );
  });

  group('deleted with nobody watching (signed out)', () {
    test('stays deleted on signing in again, here and there', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud), b = Phone(cloud);
      await a.games.saveAll([game('h'), game('c')]);
      await a.games.addEvent(
        GameEvent(gameId: 'c', kind: GameEventKind.review, text: 'Sí', at: t0),
      );
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.sync.stop();
      await a.games.delete('h');
      await a.games.deleteEvent(
        (await a.games.watchAllEvents().first).single.id!,
      );
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      for (final p in [a, b]) {
        expect((await p.games.watchAll().first).single.id, 'c');
        expect(await p.games.watchAllEvents().first, isEmpty);
      }
    });

    test('but changed on another phone since, it comes back', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud), b = Phone(cloud);
      await a.games.save(game('h'));
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.sync.stop();
      await a.games.delete('h');
      await b.games.save(
        game('h', title: 'De B', updated: t0.add(const Duration(days: 1))),
      );
      await b.sync.syncAll(uid);
      await a.sync.syncAll(uid);
      expect((await a.games.watchAll().first).single.title, 'De B');
    });

    test('a phone emptied for another account deletes nothing', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      await a.sync.claim(uid);
      await a.games.save(game('h'));
      await a.sync.syncAll(uid);
      await a.sync.claim('u2');
      await a.sync.syncAll('u2');
      await a.sync.claim(uid);
      await a.sync.syncAll(uid);
      expect((await a.games.watchAll().first).single.id, 'h');
      expect(cloud.data['$uid/games']!['h']!['deleted'], isFalse);
    });

    test('nor one that lost everything at once', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      await a.games.saveAll([for (var i = 0; i < 12; i++) game('g$i')]);
      await a.sync.syncAll(uid);
      await a.sync.stop();
      await a.games.clearAll();
      await a.sync.syncAll(uid);
      expect(await a.games.watchAll().first, hasLength(12));
    });
  });

  group('reading only what is new', () {
    late MemoryCloudStore cloud;
    late Phone a, b;
    late DateTime at;
    Future<int> reads(Phone p, {bool full = false}) async {
      final before = cloud.reads;
      await p.sync.syncAll(uid, full: full);
      return cloud.reads - before;
    }

    void pass(Duration time) {
      at = at.add(time);
      a.clock = at;
      b.clock = at;
    }

    setUp(() async {
      at = t0;
      cloud = MemoryCloudStore()..clock = () => at;
      a = Phone(cloud, now: at);
      b = Phone(cloud, now: at);
      await a.games.saveAll([for (var i = 0; i < 100; i++) game('g$i')]);
      await a.sync.syncAll(uid);
      expect(await reads(b), 100, reason: 'a new phone reads it all');
      pass(const Duration(hours: 1));
      // Once more, for what could have been landing just then.
      await reads(b);
      pass(const Duration(hours: 1));
    });

    test('nothing new, nothing read; one change, one document', () async {
      expect(await reads(b), 0);
      await a.sync.syncAll(uid);
      pass(const Duration(hours: 1));
      await a.games.save(game('g7', title: 'Otro', updated: at));
      await a.sync.syncAll(uid);
      pass(const Duration(hours: 1));
      expect(await reads(b), 1);
      expect((await b.games.watch('g7').first)!.title, 'Otro');
      expect(await b.games.watchAll().first, hasLength(100));
    });

    test('one that lands late, stamped just before, is not missed', () async {
      await a.sync.syncAll(uid);
      pass(const Duration(hours: 1));
      await a.games.save(game('g1', title: 'Uno', updated: at));
      await a.sync.syncAll(uid);
      expect(await reads(b), 1);
      // Stamped a second before that one, seen only now.
      final now = at;
      at = at.subtract(const Duration(seconds: 1));
      await cloud.writeAll(uid, 'games', {
        'g2': CloudSync.gameToDoc(game('g2', title: 'Dos', updated: now)),
      });
      at = now;
      pass(const Duration(seconds: 30));
      await reads(b);
      expect((await b.games.watch('g2').first)!.title, 'Dos');
    });

    test('all of it once a week, or when asked; and what went without a '
        'stamp (an older version) comes then', () async {
      cloud.data['$uid/games']!['g3'] = CloudSync.gameToDoc(
        game('g3', title: 'Tres', updated: t0.add(const Duration(days: 1))),
      );
      expect(await reads(b), 0);
      expect((await b.games.watch('g3').first)!.title, 'Hades');
      pass(const Duration(days: 7));
      expect(await reads(b), 100);
      expect((await b.games.watch('g3').first)!.title, 'Tres');
      expect(await reads(b, full: true), 100);
    });

    test('a sync that fails midway knows no more than it brought', () async {
      await a.sync.syncAll(uid);
      pass(const Duration(hours: 1));
      await a.games.save(game('g7', title: 'Otro', updated: at));
      await a.sync.syncAll(uid);
      pass(const Duration(hours: 1));
      // Stopped while the cloud answered.
      final going = b.sync.syncAll(uid);
      await b.sync.stop();
      await going;
      await b.sync.syncAll(uid);
      expect((await b.games.watch('g7').first)!.title, 'Otro');
    });

    test('public Bóvedas are written again only when they change', () async {
      final room = Boveda(
        id: 'b',
        name: 'Sala',
        gameIds: const ['g1'],
        isPublic: true,
        createdAt: t0,
        updatedAt: at,
      );
      await b.bovedas.save(room);
      await b.sync.syncAll(uid);
      expect(cloud.public, hasLength(1));
      final writes = cloud.writes;
      await b.sync.syncAll(uid);
      expect(cloud.writes, writes);
      await b.sync.stop();
      await b.bovedas.delete('b');
      await b.sync.syncAll(uid);
      expect(cloud.public, isEmpty);
    });
  });

  group('a review rewritten', () {
    GameEvent review() => GameEvent(
      gameId: 'h',
      kind: GameEventKind.review,
      status: GameStatus.jugando,
      rating: 3,
      text: 'Bien',
      at: t0,
    );
    Future<GameEvent> of(Phone p) async =>
        (await p.games.watchAllEvents().first).single;
    Future<void> rewrite(Phone p, String text, DateTime at) async =>
        p.games.updateEvent((await of(p)).copyWith(text: text, editedAt: at));

    /// Both phones with the same review, as first written.
    Future<(Phone, Phone)> both() async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud), b = Phone(cloud);
      await a.games.addEvent(review());
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      expect((await of(b)).text, 'Bien');
      return (a, b);
    }

    test('reaches the phone that already had it', () async {
      final (a, b) = await both();
      await a.games.updateEvent(
        (await of(a)).copyWith(
          text: 'Mejor aún',
          clearRating: true,
          editedAt: t0.add(const Duration(days: 1)),
        ),
      );
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      final got = await of(b);
      expect(got.text, 'Mejor aún');
      expect(got.rating, isNull);
      expect(got.at, t0, reason: 'the same line, in its place');
    });

    test('on both: the last one written stays, whoever syncs first', () async {
      for (final newestFirst in [true, false]) {
        final (a, b) = await both();
        await rewrite(a, 'Antes', t0.add(const Duration(days: 1)));
        await rewrite(b, 'Después', t0.add(const Duration(days: 2)));
        for (final p in newestFirst ? [b, a, b] : [a, b, a]) {
          await p.sync.syncAll(uid);
        }
        expect((await of(a)).text, 'Después');
        expect((await of(b)).text, 'Después');
      }
    });

    test(
      'words that differ with no date of either are left as they are',
      () async {
        final (a, b) = await both();
        await b.games.updateEvent((await of(b)).copyWith(text: 'De antes'));
        await b.sync.syncAll(uid);
        expect((await of(b)).text, 'De antes');
        expect((await of(a)).text, 'Bien');
      },
    );
  });

  group('Travesías', () {
    final week = TravesiaPeriod.week(DateTime(2026, 11, 25));
    Travesia hours(int target, {DateTime? done, DateTime? seen}) => Travesia(
      id: '${week.key}:0',
      span: TravesiaSpan.semana,
      kind: TravesiaKind.horas,
      target: target,
      reward: target * 25,
      start: week.start,
      end: week.end,
      completedAt: done,
      seenAt: seen,
    );
    Future<Travesia> of(Phone p) async =>
        (await p.travesias.watchAll().first).single;

    test('travel to another phone, done and told included', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud), b = Phone(cloud);
      final t = hours(9, done: t0, seen: t0.add(const Duration(minutes: 1)));
      await a.travesias.addAll([t]);
      await a.sync.syncAll(uid);
      // Planned there on its own, easier, before the cloud arrived.
      await b.travesias.addAll([hours(5)]);
      await b.sync.syncAll(uid);
      expect(await of(b), t);
      final writes = cloud.writes;
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      expect(cloud.writes, writes, reason: 'nothing left to tell');
    });

    test('planned apart, all phones end up with the same; the one done '
        'counts', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud), b = Phone(cloud);
      await a.travesias.addAll([hours(9)]);
      await b.travesias.addAll([hours(5)]);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      expect((await of(b)).target, 9, reason: "the cloud's");

      await b.travesias.complete('${week.key}:0', t0);
      await b.sync.syncAll(uid);
      await a.sync.syncAll(uid);
      expect((await of(a)).completedAt, t0);
    });

    test('one completed while watching goes up on its own', () {
      fakeAsync((async) {
        final cloud = MemoryCloudStore();
        final a = Phone(cloud);
        a.travesias.addAll([hours(5)]);
        a.sync.syncAll(uid).then((_) => a.sync.start(uid));
        async.elapse(const Duration(seconds: 1));
        a.travesias.complete('${week.key}:0', t0);
        async.elapse(const Duration(seconds: 1));
        final doc = cloud.data['$uid/travesias']!['${week.key}:0']!;
        expect(doc['completedAt'], t0.millisecondsSinceEpoch);
        a.sync.stop();
        async.elapse(const Duration(seconds: 1));
      });
    });

    test('another account on this phone sets them aside', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      await a.sync.claim(uid);
      await a.travesias.addAll([hours(5)]);
      await a.sync.syncAll(uid);
      await a.sync.claim('u2');
      await a.sync.syncAll('u2');
      expect(await a.travesias.watchAll().first, isEmpty);
      expect(cloud.data['u2/travesias'], isNull);
    });
  });

  group('Sunny movies', () {
    Movie movie(String id, {DateTime? updated, double? rating}) => Movie(
      id: id,
      tmdbId: 129,
      title: 'El viaje de Chihiro',
      genres: const ['animacion'],
      directors: const ['Hayao Miyazaki'],
      runtime: 125,
      status: MovieStatus.vista,
      rating: rating,
      viewings: [t0, t0.add(const Duration(days: 30))],
      addedAt: t0,
      updatedAt: updated ?? t0,
    );

    test('a series travels with its episodes', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      await a.movies.save(
        Movie(
          id: 'tv:1396',
          tmdbId: 1396,
          isSeries: true,
          seasons: 5,
          episodes: 62,
          episodesSeen: 20,
          title: 'Breaking Bad',
          status: MovieStatus.viendo,
          addedAt: t0,
          updatedAt: t0,
        ),
      );
      await a.sync.syncAll(uid);
      final b = Phone(cloud);
      await b.sync.syncAll(uid);
      final got = (await b.movies.watch('tv:1396').first)!;
      expect(got.isSeries, isTrue);
      expect(got.episodesSeen, 20);
      expect(got.episodes, 62);
      expect(got.status, MovieStatus.viendo);
    });

    test("a series' episodes keep the day they were seen", () async {
      final day = t0.add(const Duration(days: 1));
      final later = t0.add(const Duration(days: 9));
      Movie series({
        int seen = 0,
        DateTime? at,
        double? rating,
        DateTime? up,
      }) => Movie(
        id: 'tv:1396',
        tmdbId: 1396,
        isSeries: true,
        episodes: 62,
        episodesSeen: seen,
        episodesAt: at,
        title: 'Breaking Bad',
        rating: rating,
        status: MovieStatus.viendo,
        addedAt: t0,
        updatedAt: up ?? t0,
      );
      int? ms(DateTime? d) => d?.millisecondsSinceEpoch;
      final cloud = MemoryCloudStore();
      final a = Phone(cloud), b = Phone(cloud);
      await a.movies.save(series());
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      // Episodes on one, a rating later on the other: both stay, and the
      // episodes on their own day.
      await a.movies.save(series(seen: 20, at: day, up: day));
      await b.movies.save(series(rating: 4, up: later));
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.sync.syncAll(uid);
      for (final p in [a, b]) {
        final got = (await p.movies.watch('tv:1396').first)!;
        expect((got.episodesSeen, got.rating), (20, 4));
        expect(ms(got.episodesAt), ms(day));
      }
      // Moved on both: the furthest count, on its own day, not on that of
      // the one that saw fewer later.
      final far = t0.add(const Duration(days: 10));
      final fewer = t0.add(const Duration(days: 12));
      await a.movies.save(series(seen: 40, at: far, rating: 4, up: far));
      await b.movies.save(series(seen: 25, at: fewer, rating: 4, up: fewer));
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.sync.syncAll(uid);
      for (final p in [a, b]) {
        final got = (await p.movies.watch('tv:1396').first)!;
        expect(got.episodesSeen, 40);
        expect(ms(got.episodesAt), ms(far));
      }
    });

    test('travel to another phone whole, viewings included', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      await a.movies.save(movie('tmdb:129', rating: 5));
      await a.sync.syncAll(uid);

      final b = Phone(cloud);
      await b.sync.syncAll(uid);
      final got = (await b.movies.watch('tmdb:129').first)!;
      expect(got.rating, 5);
      expect(got.directors, ['Hayao Miyazaki']);
      expect(got.viewings, hasLength(2));
      expect(
        got.viewings.first.millisecondsSinceEpoch,
        t0.millisecondsSinceEpoch,
      );
    });

    test('the newest wins, and a deletion stays deleted', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      final b = Phone(cloud);
      await a.movies.save(movie('tmdb:129', rating: 3));
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);

      await b.movies.save(
        movie('tmdb:129', rating: 4, updated: t0.add(const Duration(hours: 1))),
      );
      await b.sync.syncAll(uid);
      await a.sync.syncAll(uid);
      expect((await a.movies.watch('tmdb:129').first)!.rating, 4);

      // What it watches from here is told inside the made-up time.
      await a.sync.stop();
      fakeAsync((async) {
        a.sync.start(uid);
        async.flushMicrotasks();
        a.clock = t0.add(const Duration(hours: 2));
        a.movies.delete('tmdb:129');
        async.elapse(const Duration(milliseconds: 100));
        a.sync.stop();
        async.flushMicrotasks();
      });
      await b.sync.syncAll(uid);
      expect(await b.movies.watch('tmdb:129').first, isNull);
    });

    test('another account on this phone sets the movies aside', () async {
      final a = Phone(MemoryCloudStore());
      await a.sync.claim('first');
      await a.movies.save(movie('tmdb:129'));
      await a.sync.claim('second');
      expect(await a.movies.watchAll().first, isEmpty);
    });
  });

  group('the days of the ledger', () {
    SeronCredit credit(int amount, int day) => SeronCredit(
      key: 'horas:igdb:113112',
      source: SeronSource.horas,
      amount: amount,
      title: 'Hades',
      at: t0.add(Duration(days: day)),
    );
    Future<List<(int, DateTime)>> lines(Phone p) async => [
      for (final e in (await p.seron.watchEntries().first).reversed)
        (e.amount, e.at),
    ];

    test('a new phone keeps the streak, not only the total', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud);
      for (var d = 0; d < 5; d++) {
        await a.seron.credit([credit(10 * (d + 1), d)]);
      }
      await a.sync.syncAll(uid);
      final b = Phone(cloud);
      await b.sync.syncAll(uid);
      expect(await lines(b), await lines(a));
      final today = t0.add(const Duration(days: 4));
      final ledger = await b.seron.watchEntries().first;
      expect(Racha.of(ledger, const [], today).length, 5);

      // And there's nothing left to say, from either side.
      final writes = cloud.writes;
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      expect(cloud.writes, writes);
    });

    test('a phone that only had the total, from before, gets its days '
        'back', () async {
      final cloud = MemoryCloudStore();
      // As older versions wrote it: no steps.
      cloud.data['$uid/seron'] = {
        CloudSync.seronDocId('horas:igdb:113112'): {
          'key': 'horas:igdb:113112',
          'source': 'horas',
          'amount': 30,
          'title': 'Hades',
          'at': t0.add(const Duration(days: 2)).millisecondsSinceEpoch,
        },
      };
      final b = Phone(cloud);
      await b.sync.syncAll(uid);
      expect(await lines(b), hasLength(1));
      final a = Phone(cloud);
      for (var d = 0; d < 3; d++) {
        await a.seron.credit([credit(10 * (d + 1), d)]);
      }
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      expect(await lines(b), await lines(a));
      expect(await lines(b), hasLength(3));
    });

    test('hours added on two phones apart: both days, the higher total, '
        'nothing twice', () async {
      final cloud = MemoryCloudStore();
      final a = Phone(cloud), b = Phone(cloud);
      await a.seron.credit([credit(10, 0)]);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.seron.credit([credit(20, 1)]);
      await b.seron.credit([credit(50, 2)]);
      await a.sync.syncAll(uid);
      await b.sync.syncAll(uid);
      await a.sync.syncAll(uid);
      expect([for (final l in await lines(a)) l.$1], [10, 10, 30]);
      expect(await lines(b), await lines(a));
    });

    test('a day added while watching goes up with the ones before', () {
      fakeAsync((async) {
        final cloud = MemoryCloudStore();
        final a = Phone(cloud);
        a.seron.credit([credit(10, 0)]);
        a.sync.syncAll(uid).then((_) => a.sync.start(uid));
        async.flushMicrotasks();
        a.seron.credit([credit(20, 1)]);
        async.elapse(const Duration(milliseconds: 100));
        final doc = cloud.data['$uid/seron']!.values.single;
        expect(doc['amount'], 20);
        expect(doc['steps'], hasLength(4));
        a.sync.stop();
        async.flushMicrotasks();
      });
    });
  });
}
