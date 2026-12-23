import 'dart:async';
import 'dart:convert';

import '../../dev/perf_seed.dart'
    show PerfSeed, markRevoked, readRevoked, revokeUnearned;
import '../../domain/entities/boveda.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_event.dart';
import '../../domain/logic/seron.dart';
import '../../domain/logic/rating.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/travesias/travesia.dart';
import '../../domain/repositories/boveda_repository.dart';
import '../../domain/repositories/game_repository.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../domain/repositories/prefs_repository.dart';
import '../../domain/repositories/seron_repository.dart';
import '../../domain/repositories/travesia_repository.dart';
import 'cloud_store.dart';

/// Keeps a copy of the library in the cloud and brings it back on another
/// phone. Local first: the phone is always the truth for what changes on it;
/// the cloud fills in what this phone doesn't have.
///
/// - Worlds: the most recently updated wins. A deleted world leaves a
///   tombstone, so it doesn't come back from another phone.
/// - Journal (history, reviews): joined from both sides; deletions leave
///   tombstones too, and a review rewritten on two phones stays as it was
///   last written.
/// - Seron: per ledger key, the highest total wins (it never goes down, and
///   is never counted twice), with the days it grew on, which the streak is
///   made of.
/// - Usurpadores: joined, keeping when each was earned, with no reveal.
/// - Bóvedas: like worlds, the most recently updated wins, with tombstones.
/// - Sunny's movies: like worlds, the most recently updated wins, with
///   tombstones; viewings travel with their movie.
/// - Travesías: joined; the same one on two phones is done if it was on
///   either, and otherwise it's the cloud's.
/// - Public Bóvedas: a copy anyone can read (name, owner, the worlds' titles
///   and covers), kept in step; made private or deleted, the copy goes.
/// - A few choices (avatar, frame, language, sky): the cloud fills the gaps.
class CloudSync {
  CloudSync({
    required this.games,
    required this.seron,
    required this.trophies,
    required this.prefs,
    required this.store,
    required this.now,
    this.bovedas,
    this.movies,
    this.travesias,
    this.debounce = const Duration(seconds: 2),
    this.stopWait = const Duration(seconds: 5),
  });

  final GameRepository games;
  final SeronRepository seron;
  final TrophyRepository trophies;
  final PrefsRepository prefs;
  final CloudStore store;
  final BovedaRepository? bovedas;
  final MovieRepository? movies;
  final TravesiaRepository? travesias;

  /// How the owner signs public Bóvedas (set before [syncAll]).
  String? ownerName;

  /// Told when a change could not be sent (it stays queued and goes with
  /// the next one, or the next full sync).
  void Function(Object error)? onError;

  /// Told when a change went up and nothing else waits.
  void Function()? onSent;
  final DateTime Function() now;
  final Duration debounce;

  /// How long [stop] waits for what's still going up. With no connection a
  /// write only answers once it's back: it isn't waited for that long.
  final Duration stopWait;

  /// Bumped by [stop]: a merge that finds it changed leaves the rest undone.
  int _life = 0;

  static const syncedPrefs = [
    'avatar',
    'avatar_frame',
    'language',
    'sky_theme',
  ];

  /// Whose data this phone holds (not synced).
  static const ownerKey = 'cloud_owner';

  var _preferCloudPrefs = false;

  /// Before merging: this phone's data is [uid]'s. The first account to sign
  /// in on a phone keeps what was there; a different account later doesn't
  /// get it: the phone sets the old data aside (it's safe in that account's
  /// cloud) and brings only the new account's.
  Future<void> claim(String uid) async {
    final owner = await prefs.watch(ownerKey).first;
    _preferCloudPrefs = false;
    if (owner != null && owner.isNotEmpty && owner != uid) {
      await clearLocal();
      _preferCloudPrefs = true;
    }
    await prefs.set(ownerKey, uid);
  }

  /// Empties the library, the ledger, the trophies, the Bóvedas, the cinema
  /// and the Travesías on this phone.
  Future<void> clearLocal() async {
    await games.clearAll();
    await seron.clearAll();
    await trophies.clearAll();
    await bovedas?.clearAll();
    await movies?.clearAll();
    await travesias?.clearAll();
    // Another account's deletions mean nothing to this one, nor what came
    // back from a file.
    await _editUnsent((u) => u.clear());
    await _editReturned((r) => r.clear());
  }

  /// Every collection a Controller has under users/{uid}.
  static const collections = [
    _games,
    _events,
    _seron,
    _trophies,
    _prefs,
    _bovedas,
    _movies,
    _travesias,
  ];

  /// The collections whose deletions leave a tombstone.
  static const _withTombstones = [_games, _events, _bovedas, _movies];

  static const _games = 'games';
  static const _events = 'events';
  static const _seron = 'seron';
  static const _trophies = 'trophies';
  static const _prefs = 'prefs';
  static const _bovedas = 'bovedas';
  static const _movies = 'movies';
  static const _travesias = 'travesias';

  // ── The whole merge, once (on sign-in and on opening the app) ──

  /// Brings what the cloud has, then sends what it lacks. Everything is asked
  /// for at once, and [onMerged] tells when it's all on this phone, before
  /// anything goes up: whoever just signed in needn't wait for the upload.
  ///
  /// The trophies and the ledger come in before the worlds they came from:
  /// the other way round, a whole library landing on a new phone would earn
  /// every Usurpador again, one reveal after another.
  ///
  /// From here on (and until [stop]) every deletion on this phone is noted,
  /// also while this runs or if it fails: a world deleted meanwhile neither
  /// comes back with what the cloud had of it nor on the next open.
  Future<void> syncAll(String uid, {void Function()? onMerged}) async {
    final life = _life;
    keepDeletions();
    await _lookForDeletions();
    final wanted = [
      for (final c in collections)
        if ((c != _bovedas || bovedas != null) &&
            (c != _movies || movies != null) &&
            (c != _travesias || travesias != null))
          c,
    ];
    final read = Map.fromIterables(
      wanted,
      await Future.wait([for (final c in wanted) store.readAll(uid, c)]),
    );
    if (life != _life) return;
    final dropped = await _dropPerfSeed(uid, read);
    await _lookForDeletions();
    await _dropReturned();
    await _unsentLock;
    _since.clear();
    final unsent = await _readUnsent();
    _sending = unsent;
    final returned = await _readIds(returnedKey);
    for (final MapEntry(key: c, value: ids) in returned.entries) {
      // Deleted before it came back from a file: as if the cloud had
      // nothing of it, so it stays and goes up again.
      read[c]?.removeWhere(
        (id, doc) =>
            doc['deleted'] == true &&
            (_here[c]?.contains(id) ?? false) &&
            ((doc['updatedAt'] as num?) ?? 0) <= (ids[id] ?? -1),
      );
    }
    final tombs = {
      for (final c in _withTombstones)
        if (read[c] case final docs?) c: _tombs(docs, unsent[c] ?? const {}),
    };
    Map<String, Map<String, Object?>> remote(String c) => {
      ...read[c]!,
      ...?tombs[c],
    };

    final push = {
      // Before the ledger that would pay the ones planned here meanwhile.
      if (travesias case final repo?)
        _travesias: await _mergeTravesias(repo, remote(_travesias)),
      _trophies: await _mergeTrophies(remote(_trophies)),
      _seron: await _mergeSeron(remote(_seron)),
      _games: await _mergeGames(remote(_games)),
      _events: await _mergeEvents(remote(_events)),
      if (bovedas case final repo?)
        _bovedas: await _mergeBovedas(repo, remote(_bovedas)),
      if (movies case final repo?)
        _movies: await _mergeMovies(repo, remote(_movies)),
      _prefs: await _mergePrefs(remote(_prefs)),
    };
    // With the made-up library gone, what it won goes too: the trophies
    // the real one doesn't reach (and the cloud learns which).
    if (dropped) {
      await revokeUnearned(
        games: games,
        seron: seron,
        trophies: trophies,
        prefs: prefs,
        at: now(),
      );
      push[_trophies] = await _mergeTrophies(remote(_trophies));
    }
    if (life != _life) return;
    onMerged?.call();

    await Future.wait([
      for (final MapEntry(key: c, value: docs) in push.entries)
        _send(uid, c, {...?tombs[c], ...docs}, unsent[c] ?? const {}),
    ]);
    if (returned.isNotEmpty) {
      await _editReturned((r) {
        for (final MapEntry(key: c, value: ids) in returned.entries) {
          // Brought back again since, it waits for the next one.
          r[c]?.removeWhere((id, at) => ids[id] == at);
        }
      });
    }
    if (life != _life) return;
    await _publishAll(uid);
  }

  /// What a measuring build filled in by mistake ([PerfSeed]) goes from the
  /// cloud too: its worlds and movies as tombstones (so no phone brings them
  /// back), its ledger lines deleted. [read] is left without them. True if
  /// there was any.
  Future<bool> _dropPerfSeed(
    String uid,
    Map<String, Map<String, Map<String, Object?>>> read,
  ) async {
    final at = DateTime.now().millisecondsSinceEpoch;
    var found = false;
    for (final (c, seed) in [
      (_games, PerfSeed.game),
      (_movies, PerfSeed.movie),
    ]) {
      final docs = read[c];
      if (docs == null) continue;
      final dead = {
        for (final MapEntry(key: id, value: d) in docs.entries)
          if (d['deleted'] != true && seed(id, d['title'] as String?))
            id: <String, Object?>{'deleted': true, 'updatedAt': at},
      };
      if (dead.isEmpty) continue;
      await store.writeAll(uid, c, dead);
      docs.addAll(dead);
      found = true;
    }
    final ledger = read[_seron];
    if (ledger == null) return found;
    final gone = [
      for (final MapEntry(key: id, value: d) in ledger.entries)
        if (seronFromDoc(d).any((e) => PerfSeed.line(e.key, e.title))) id,
    ];
    if (gone.isEmpty) return found;
    await store.deleteDocs(uid, _seron, gone);
    ledger.removeWhere((id, _) => gone.contains(id));
    return true;
  }

  /// Sends [docs]; with them went the deletions [waiting] in that collection.
  Future<void> _send(
    String uid,
    String collection,
    Map<String, Map<String, Object?>> docs,
    Map<String, int> waiting,
  ) async {
    if (docs.isNotEmpty) await store.writeAll(uid, collection, docs);
    if (waiting.isEmpty) return;
    await _editUnsent(
      // Deleted again since, it waits again.
      (u) => u[collection]?.removeWhere((id, at) => waiting[id] == at),
    );
  }

  Future<Map<String, Map<String, Object?>>> _mergeMovies(
    MovieRepository repo,
    Map<String, Map<String, Object?>> remote,
  ) async {
    final local = {for (final m in await repo.watchAll().first) m.id: m};
    final incoming = <Movie>[];
    for (final MapEntry(key: id, value: doc) in remote.entries) {
      final at = _date(doc['updatedAt']);
      final mine = local[id];
      if (doc['deleted'] == true) {
        if (mine != null && at != null && !mine.updatedAt.isAfter(at)) {
          _takeAway(_movies, id);
          await repo.delete(id);
          local.remove(id);
        }
      } else if (mine == null && _goneSince(_movies, id)) {
        // Deleted here a moment ago: its tombstone is on its way.
      } else if (mine == null || (at != null && at.isAfter(mine.updatedAt))) {
        final m = movieFromDoc(id, doc);
        if (m != null) {
          incoming.add(m);
          local[id] = m;
        }
      }
    }
    if (incoming.isNotEmpty) await repo.saveAll(incoming);
    final push = <String, Map<String, Object?>>{};
    for (final m in local.values) {
      final doc = remote[m.id];
      final at = _date(doc?['updatedAt']);
      if (doc == null || at == null || m.updatedAt.isAfter(at)) {
        push[m.id] = movieToDoc(m);
      }
    }
    return push;
  }

  Future<Map<String, Map<String, Object?>>> _mergeGames(
    Map<String, Map<String, Object?>> remote,
  ) async {
    final local = {for (final g in await games.watchAll().first) g.id: g};
    final incoming = <Game>[];
    for (final MapEntry(key: id, value: doc) in remote.entries) {
      final at = _date(doc['updatedAt']);
      final mine = local[id];
      if (doc['deleted'] == true) {
        if (mine != null && at != null && !mine.updatedAt.isAfter(at)) {
          _takeAway(_games, id);
          await games.delete(id);
          local.remove(id);
        }
      } else if (mine == null && _goneSince(_games, id)) {
        // Deleted here a moment ago: its tombstone is on its way.
      } else if (mine == null || (at != null && at.isAfter(mine.updatedAt))) {
        final g = gameFromDoc(id, doc);
        if (g != null) {
          incoming.add(g);
          local[id] = g;
        }
      }
    }
    if (incoming.isNotEmpty) await games.saveAll(incoming);
    final push = <String, Map<String, Object?>>{};
    for (final g in local.values) {
      final doc = remote[g.id];
      final at = _date(doc?['updatedAt']);
      if (doc == null || at == null || g.updatedAt.isAfter(at)) {
        push[g.id] = gameToDoc(g);
      }
    }
    return push;
  }

  Future<Map<String, Map<String, Object?>>> _mergeBovedas(
    BovedaRepository repo,
    Map<String, Map<String, Object?>> remote,
  ) async {
    final local = {for (final b in await repo.watchAll().first) b.id: b};
    for (final MapEntry(key: id, value: doc) in remote.entries) {
      final at = _date(doc['updatedAt']);
      final mine = local[id];
      if (doc['deleted'] == true) {
        if (mine != null && at != null && !mine.updatedAt.isAfter(at)) {
          _takeAway(_bovedas, id);
          await repo.delete(id);
          local.remove(id);
        }
      } else if (mine == null && _goneSince(_bovedas, id)) {
        // Deleted here a moment ago: its tombstone is on its way.
      } else if (mine == null || (at != null && at.isAfter(mine.updatedAt))) {
        final b = bovedaFromDoc(id, doc);
        if (b != null) {
          await repo.save(b);
          local[id] = b;
        }
      }
    }
    return {
      for (final b in local.values)
        if (_date(remote[b.id]?['updatedAt']) case final at
            when at == null || b.updatedAt.isAfter(at))
          b.id: bovedaToDoc(b),
    };
  }

  // ── Public Bóvedas ──

  /// The public copies this phone last wrote: id → encoded doc.
  final _published = <String, String>{};

  Future<Map<String, Map<String, Object?>>> _publicDocs(
    String uid,
    List<Boveda> list,
    List<Game> library,
  ) async {
    final avatar = await prefs.watch('avatar').first;
    final byId = {for (final g in library) g.id: g};
    return {
      for (final b in list)
        if (b.isPublic)
          publicDocId(uid, b.id): publicDoc(
            uid,
            b,
            byId,
            ownerName: ownerName,
            ownerAvatar: avatar,
          ),
    };
  }

  /// Writes what changed and removes what's no longer public.
  Future<void> _publish(
    String uid,
    Map<String, Map<String, Object?>> docs, {
    Iterable<String> alsoRemove = const [],
  }) async {
    final encoded = {
      for (final e in docs.entries) e.key: jsonEncode(_stable(e.value)),
    };
    final write = {
      for (final e in docs.entries)
        if (_published[e.key] != encoded[e.key]) e.key: e.value,
    };
    final remove = {
      for (final id in _published.keys)
        if (!docs.containsKey(id)) id,
      for (final id in alsoRemove)
        if (!docs.containsKey(id)) id,
    };
    if (write.isNotEmpty) await store.writePublic(write);
    if (remove.isNotEmpty) await store.deletePublic(remove);
    _published
      ..removeWhere((id, _) => remove.contains(id))
      ..addAll({for (final id in write.keys) id: encoded[id]!});
  }

  /// The doc without its timestamp, to tell real changes apart.
  static Map<String, Object?> _stable(Map<String, Object?> d) =>
      Map.of(d)..remove('updatedAt');

  Future<void> _publishAll(String uid) async {
    final repo = bovedas;
    if (repo == null) return;
    final list = await repo.watchAll().first;
    _published.clear();
    await _publish(
      uid,
      await _publicDocs(uid, list, await games.watchAll().first),
      alsoRemove: [
        for (final b in list)
          if (!b.isPublic) publicDocId(uid, b.id),
      ],
    );
  }

  Future<Map<String, Map<String, Object?>>> _mergeEvents(
    Map<String, Map<String, Object?>> remote,
  ) async {
    final local = {
      for (final e in await games.watchAllEvents().first) eventKey(e): e,
    };
    final incoming = <GameEvent>[];
    for (final MapEntry(key: key, value: doc) in remote.entries) {
      final mine = local[key];
      if (doc['deleted'] == true) {
        if (mine?.id != null) {
          _takeAway(_events, key);
          await games.deleteEvent(mine!.id!);
          local.remove(key);
        }
      } else if (mine == null && !_goneSince(_events, key)) {
        final e = eventFromDoc(doc);
        if (e != null) incoming.add(e);
      } else if (mine != null && _editedAfter(_date(doc['editedAt']), mine)) {
        // Rewritten on another phone.
        final e = eventFromDoc(doc)?.copyWith(id: mine.id);
        if (e != null) {
          await games.updateEvent(e);
          local[key] = e;
        }
      }
    }
    if (incoming.isNotEmpty) await games.addEvents(incoming);
    return {
      for (final MapEntry(:key, :value) in local.entries)
        if (remote[key] case final doc
            when doc == null ||
                (value.editedAt != null &&
                    (_date(doc['editedAt'])?.isBefore(value.editedAt!) ??
                        true)))
          key: eventToDoc(value),
    };
  }

  static bool _editedAfter(DateTime? theirs, GameEvent mine) =>
      theirs != null && (mine.editedAt?.isBefore(theirs) ?? true);

  Future<Map<String, Map<String, Object?>>> _mergeTravesias(
    TravesiaRepository repo,
    Map<String, Map<String, Object?>> remote,
  ) async {
    final local = {for (final t in await repo.watchAll().first) t.id: t};
    final theirs = {
      for (final MapEntry(key: id, value: doc) in remote.entries)
        id: ?travesiaFromDoc(id, doc),
    };
    final joined = {
      ...local,
      for (final MapEntry(key: id, value: t) in theirs.entries)
        id: switch (local[id]) {
          null => t,
          final mine => Travesia.join(mine, t),
        },
    };
    final incoming = [
      for (final MapEntry(key: id, value: t) in joined.entries)
        if (local[id] != t) t,
    ];
    if (incoming.isNotEmpty) await repo.saveAll(incoming);
    return {
      for (final MapEntry(key: id, value: t) in joined.entries)
        if (theirs[id] != t) id: travesiaToDoc(t),
    };
  }

  Future<Map<String, Map<String, Object?>>> _mergeSeron(
    Map<String, Map<String, Object?>> remote,
  ) async {
    final local = seronTotals(await seron.watchEntries().first);
    final theirs = {
      for (final doc in remote.values)
        if (seronFromDoc(doc) case final lines when lines.isNotEmpty)
          lines.first.key: lines,
    };
    final news = [
      for (final MapEntry(:key, value: lines) in theirs.entries)
        if (local[key]?.lines ?? const <SeronEntry>[] case final mine
            when !SeronRules.sameGrowth(mine, SeronRules.weave(mine, lines)))
          ...lines,
    ];
    if (news.isNotEmpty) await seron.weave(news);
    final after = news.isEmpty
        ? local
        : seronTotals(await seron.watchEntries().first);
    return {
      for (final t in after.values)
        if (!SeronRules.sameGrowth(t.lines, theirs[t.key] ?? const []))
          seronDocId(t.key): seronToDoc(t),
    };
  }

  /// Trophies only add up, except those taken back ([revokeUnearned]): a
  /// phone that took one back leaves `revokedAt` in its place, and every
  /// phone that holds it from before lets it go. Won again later, it's back.
  Future<Map<String, Map<String, Object?>>> _mergeTrophies(
    Map<String, Map<String, Object?>> remote,
  ) async {
    final held = {for (final t in await trophies.watchAll().first) t.id: t};
    final elsewhere = <String, int>{
      for (final MapEntry(key: id, value: doc) in remote.entries)
        if ((doc['revokedAt'], held[id]) case (final num r, final t?)
            when t.earnedAt.millisecondsSinceEpoch <= r)
          id: r.toInt(),
    };
    if (elsewhere.isNotEmpty) {
      await trophies.forget(elsewhere.keys.toSet());
      await markRevoked(prefs, elsewhere);
    }
    final revoked = await readRevoked(prefs);
    bool takenBack(String id, DateTime earned) =>
        earned.millisecondsSinceEpoch <= (revoked[id] ?? -1);

    final local = {for (final t in await trophies.watchAll().first) t.id};
    for (final MapEntry(key: id, value: doc) in remote.entries) {
      final earned = _date(doc['earnedAt']);
      if (!local.contains(id) && earned != null && !takenBack(id, earned)) {
        await trophies.restore(
          EarnedTrophy(id: id, earnedAt: earned, seenAt: _date(doc['seenAt'])),
        );
      }
    }
    return {
      for (final t in await trophies.watchAll().first)
        if (remote[t.id]?['earnedAt'] == null) t.id: trophyToDoc(t),
      for (final MapEntry(key: id, value: r) in revoked.entries)
        if (_date(remote[id]?['earnedAt']) case final earned?
            when !local.contains(id) && takenBack(id, earned))
          id: {'revokedAt': r},
    };
  }

  Future<Map<String, Map<String, Object?>>> _mergePrefs(
    Map<String, Map<String, Object?>> remote,
  ) async {
    final push = <String, Map<String, Object?>>{};
    for (final key in syncedPrefs) {
      final mine = await prefs.watch(key).first;
      final theirs = remote[key]?['value'];
      if (theirs is String && (mine == null || _preferCloudPrefs)) {
        await prefs.set(key, theirs);
      } else if (mine != null && mine != theirs) {
        push[key] = {'value': mine, 'updatedAt': now().millisecondsSinceEpoch};
      }
    }
    return push;
  }

  // ── Deletions not yet in the cloud ──

  /// Where deletions wait until the cloud has them: collection → id → when.
  /// Kept on the phone, so a world deleted just before the app closes, or
  /// with no connection, doesn't come back from the cloud on the next open.
  static const unsentKey = 'cloud_unsent_deletions';

  Future<void> _unsentLock = Future.value();

  /// The deletions this run has seen waiting, per collection.
  final _waiting = <String, Set<String>>{};

  /// What's on this phone, by id, as last seen: what's missing from it the
  /// next time was deleted.
  final _here = <String, Set<String>>{};

  /// Noted since the merge read the waiting deletions: not to be brought
  /// back by it.
  final _since = <(String, String)>{};

  /// Taken away by the merge itself (deleted on another phone): not this
  /// phone's deletions.
  final _taken = <(String, String)>{};

  /// The deletions the merge itself sends.
  var _sending = const <String, Map<String, int>>{};

  final _keepers = <StreamSubscription<Object?>>[];

  /// The ids of everything whose deletion leaves a tombstone.
  Map<String, Stream<Set<String>>> _ids() => {
    _games: games.watchAll().map((l) => {for (final g in l) g.id}),
    _events: games.watchAllEvents().map(
      (l) => {for (final e in l) eventKey(e)},
    ),
    if (bovedas case final repo?)
      _bovedas: repo.watchAll().map((l) => {for (final b in l) b.id}),
    if (movies case final repo?)
      _movies: repo.watchAll().map((l) => {for (final m in l) m.id}),
  };

  /// Notes every deletion on this phone, until [stop], for the cloud to
  /// learn of it: at once while watching, or with the next merge.
  void keepDeletions() {
    if (_keepers.isNotEmpty) return;
    for (final MapEntry(key: c, value: ids) in _ids().entries) {
      _keepers.add(ids.listen((now) => _noteDeletions(c, now)));
    }
  }

  /// The same, looked at right now instead of when the change is told.
  Future<void> _lookForDeletions() async {
    for (final MapEntry(key: c, value: ids) in _ids().entries) {
      _noteDeletions(c, await ids.first);
    }
  }

  void _noteDeletions(String collection, Set<String> ids) {
    final before = _here[collection];
    _here[collection] = ids;
    if (before == null) return;
    final at = now().millisecondsSinceEpoch;
    final gone = {
      for (final id in before)
        if (!ids.contains(id) && !_taken.remove((collection, id))) id: at,
    };
    // Back again (an undo) before the deletion went: it no longer waits to
    // be deleted.
    final waiting = _waiting[collection] ??= {};
    final back = {
      for (final id in ids)
        if (!before.contains(id) && waiting.contains(id)) id,
    };
    if (gone.isEmpty && back.isEmpty) return;
    waiting
      ..removeAll(back)
      ..addAll(gone.keys);
    _since
      ..removeAll([for (final id in back) (collection, id)])
      ..addAll([for (final id in gone.keys) (collection, id)]);
    _pending[collection]?.removeWhere(
      (id, doc) => back.contains(id) && doc['deleted'] == true,
    );
    unawaited(
      _editUnsent((u) {
        final ids = u[collection] ??= {};
        ids.addAll(gone);
        back.forEach(ids.remove);
      }).catchError((Object e) => onError?.call(e)),
    );
    if (_uid != null && gone.isNotEmpty) _queueTombs(collection, gone);
  }

  void _queueTombs(String collection, Map<String, int> gone) =>
      _queue(collection, {
        for (final MapEntry(key: id, value: at) in gone.entries)
          id: {'deleted': true, 'updatedAt': at},
      });

  void _takeAway(String collection, String id) => _taken.add((collection, id));

  bool _goneSince(String collection, String id) =>
      _since.contains((collection, id));

  /// What waits to be deleted but is on this phone again (put back from a
  /// backup while nobody was looking) no longer waits.
  Future<void> _dropReturned() => _editUnsent((u) {
    for (final MapEntry(key: c, value: ids) in u.entries) {
      ids.removeWhere((id, _) => _here[c]?.contains(id) ?? false);
    }
  });

  // ── What came back from a file ──

  /// What a file brought back to this phone ([noteReturned]) and the cloud
  /// doesn't know yet: collection → id → when. A deletion from before that
  /// (its tombstone, waiting in the cloud) no longer counts.
  static const returnedKey = 'cloud_returned';

  /// Notes the [ids] (per collection) that aren't on this phone now: they're
  /// about to come back from a file, whatever was deleted before.
  Future<void> noteReturned(Map<String, Iterable<String>> ids) async {
    final at = now().millisecondsSinceEpoch;
    final back = <String, Map<String, int>>{};
    for (final MapEntry(key: c, value: here) in _ids().entries) {
      final now = await here.first;
      final missing = {
        for (final id in ids[c] ?? const <String>[])
          if (!now.contains(id)) id: at,
      };
      if (missing.isNotEmpty) back[c] = missing;
    }
    if (back.isEmpty) return;
    await _editReturned((r) {
      for (final MapEntry(key: c, value: ids) in back.entries) {
        (r[c] ??= {}).addAll(ids);
      }
    });
  }

  Future<void> _editReturned(
    void Function(Map<String, Map<String, int>> returned) edit,
  ) => _editIds(returnedKey, edit);

  Future<Map<String, Map<String, int>>> _readUnsent() => _readIds(unsentKey);

  Future<Map<String, Map<String, int>>> _readIds(String pref) async {
    final raw = await prefs.watch(pref).first;
    if (raw == null || raw.isEmpty) return {};
    try {
      final json = jsonDecode(raw) as Map<String, Object?>;
      return {
        for (final MapEntry(:key, :value) in json.entries)
          if (value is Map)
            key: {
              for (final MapEntry(key: id, value: at) in value.entries)
                if (id is String && at is num) id: at.toInt(),
            },
      };
    } catch (_) {
      return {};
    }
  }

  /// Changes the waiting deletions one at a time.
  Future<void> _editUnsent(
    void Function(Map<String, Map<String, int>> unsent) edit,
  ) => _editIds(unsentKey, edit);

  Future<void> _editIds(
    String pref,
    void Function(Map<String, Map<String, int>> ids) edit,
  ) {
    final next = _unsentLock.then((_) async {
      final ids = await _readIds(pref);
      edit(ids);
      ids.removeWhere((_, of) => of.isEmpty);
      await prefs.set(pref, ids.isEmpty ? '' : jsonEncode(ids));
    });
    _unsentLock = next.catchError((Object _) {});
    return next;
  }

  /// The tombstones of this phone's [waiting] deletions over the cloud's
  /// [docs]: a deleted world reads as deleted, unless it already is there, or
  /// it was changed somewhere after the deletion.
  static Map<String, Map<String, Object?>> _tombs(
    Map<String, Map<String, Object?>> docs,
    Map<String, int> waiting,
  ) {
    final tombs = <String, Map<String, Object?>>{};
    for (final MapEntry(key: id, value: at) in waiting.entries) {
      final doc = docs[id];
      final theirs = _date(doc?['updatedAt']);
      if (doc?['deleted'] == true) continue;
      if (theirs != null && theirs.millisecondsSinceEpoch > at) continue;
      tombs[id] = {'deleted': true, 'updatedAt': at};
    }
    return tombs;
  }

  // ── Every change after that, as it happens ──

  final _subs = <StreamSubscription<Object?>>[];
  final _timers = <String, Timer>{};
  final _pending = <String, Map<String, Map<String, Object?>>>{};
  final _last = <String, Map<String, String>>{};

  /// The items last seen per slot, for those whose == compares everything
  /// their doc holds: an unchanged one isn't encoded again.
  final _seen = <String, Map<String, Object?>>{};
  String? _uid;

  bool get watching => _uid != null;

  /// Pushes each local change (debounced) until [stop]. Call once [syncAll]
  /// has merged: what's there now counts as already in the cloud, or on its
  /// way there.
  Future<void> start(String uid) async {
    await _unwatch();
    _uid = uid;
    keepDeletions();
    _watch<Game>(
      _games,
      games.watchAll(),
      (g) => g.id,
      gameToDoc,
      equalMeansSame: true,
    );
    _watch<GameEvent>(
      _events,
      games.watchAllEvents(),
      eventKey,
      eventToDoc,
      equalMeansSame: true,
    );
    _watch<SeronTotal>(
      _seron,
      seron.watchEntries().map((e) => seronTotals(e).values.toList()),
      (t) => seronDocId(t.key),
      seronToDoc,
      equalMeansSame: true,
    );
    _watch<EarnedTrophy>(
      _trophies,
      trophies.watchAll(),
      (t) => t.id,
      trophyToDoc,
    );
    if (bovedas case final repo?) {
      _watch<Boveda>(_bovedas, repo.watchAll(), (b) => b.id, bovedaToDoc);
      _watchPublic(uid, repo);
    }
    if (movies case final repo?) {
      _watch<Movie>(_movies, repo.watchAll(), (m) => m.id, movieToDoc);
    }
    if (travesias case final repo?) {
      _watch<Travesia>(
        _travesias,
        repo.watchAll(),
        (t) => t.id,
        travesiaToDoc,
        equalMeansSame: true,
      );
    }
    for (final key in syncedPrefs) {
      _watch<String>(
        '$_prefs:$key',
        prefs.watch(key).map((v) => v == null ? <String>[] : [v]),
        (_) => key,
        (v) => {'value': v},
        collection: _prefs,
      );
    }
    // What was deleted while the merge ran: up too.
    await _unsentLock;
    final waiting = await _readUnsent();
    if (_uid != uid) return;
    for (final MapEntry(key: c, value: ids) in waiting.entries) {
      final gone = {
        for (final MapEntry(key: id, value: at) in ids.entries)
          if (_sending[c]?[id] != at) id: at,
      };
      if (gone.isNotEmpty) _queueTombs(c, gone);
    }
  }

  void _watch<T>(
    String slot,
    Stream<List<T>> items,
    String Function(T) idOf,
    Map<String, Object?> Function(T) toDoc, {
    String? collection,
    bool equalMeansSame = false,
  }) {
    var first = true;
    _subs.add(
      items.listen((list) {
        // Every change brings the whole list (the library, every event
        // ever): only what changed is turned into JSON again.
        final before = _last[slot];
        final seen = equalMeansSame ? _seen[slot] : null;
        final objects = <String, Object?>{};
        final docs = <String, Map<String, Object?>>{};
        final encoded = <String, String>{};
        for (final x in list) {
          final id = idOf(x);
          final old = before?[id];
          if (equalMeansSame) objects[id] = x;
          if (old != null && seen != null && seen[id] == x) {
            encoded[id] = old;
            continue;
          }
          final doc = docs[id] = toDoc(x);
          encoded[id] = jsonEncode(doc);
        }
        _last[slot] = encoded;
        if (equalMeansSame) _seen[slot] = objects;
        if (first || before == null) {
          first = false;
          return;
        }
        final changes = <String, Map<String, Object?>>{
          for (final e in docs.entries)
            if (before[e.key] != encoded[e.key]) e.key: e.value,
        };
        if (changes.isEmpty) return;
        _queue(collection ?? slot, changes);
      }),
    );
  }

  /// Republishes public Bóvedas when they or their worlds change.
  void _watchPublic(String uid, BovedaRepository repo) {
    List<Boveda>? list;
    List<Game>? library;
    Timer? timer;
    void changed() {
      if (list == null || library == null) return;
      timer?.cancel();
      timer = Timer(debounce, () async {
        if (_uid != uid) return;
        try {
          await _publish(uid, await _publicDocs(uid, list!, library!));
        } catch (e) {
          onError?.call(e);
        }
      });
      _timers['$publicBovedas:timer'] = timer!;
    }

    _subs
      ..add(
        repo.watchAll().listen((x) {
          list = x;
          changed();
        }),
      )
      ..add(
        games.watchAll().listen((x) {
          library = x;
          changed();
        }),
      );
  }

  void _queue(String collection, Map<String, Map<String, Object?>> changes) {
    (_pending[collection] ??= {}).addAll(changes);
    _timers[collection]?.cancel();
    _timers[collection] = Timer(debounce, () => _flush(collection));
  }

  Future<void> _flush(String collection) async {
    final uid = _uid;
    final docs = _pending.remove(collection);
    if (uid == null || docs == null || docs.isEmpty) return;
    try {
      await store.writeAll(uid, collection, docs);
      final sent = {
        for (final e in docs.entries)
          if (e.value['deleted'] == true) e.key: e.value['updatedAt'],
      };
      if (sent.isNotEmpty) {
        await _editUnsent((u) {
          // Only what was sent: deleted again since, it waits again.
          u[collection]?.removeWhere((id, at) => sent[id] == at);
        });
      }
      if (_uid == uid && _pending.isEmpty) onSent?.call();
    } catch (e) {
      // Not lost: back in the queue, under anything newer that came since.
      if (_uid == uid) {
        _pending[collection] = {...docs, ...?_pending[collection]};
      }
      onError?.call(e);
    }
  }

  /// Sends what's waiting and stops watching, and noting deletions. A merge
  /// still running leaves the rest undone.
  Future<void> stop() async {
    _life++;
    await _unwatch();
    for (final s in _keepers) {
      unawaited(s.cancel());
    }
    _keepers.clear();
    _here.clear();
    _since.clear();
    _taken.clear();
  }

  Future<void> _unwatch() async {
    // Not awaited: a cancelled watch may only confirm on its next event,
    // and nothing here depends on that.
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    if (_pending.isNotEmpty) {
      await Future.wait([for (final c in _pending.keys.toList()) _flush(c)])
          .timeout(stopWait, onTimeout: () => const []);
    }
    _last.clear();
    _seen.clear();
    _uid = null;
  }

  // ── Documents ──

  static Map<String, Object?> gameToDoc(Game g) => {
    'title': g.title,
    'status': g.status.name,
    'genres': g.genres,
    'platform': g.platform,
    'hours': g.hours,
    'progress': g.progress,
    'rating': g.rating,
    'notes': g.notes,
    'coverUrl': g.coverUrl,
    'igdbId': g.igdbId,
    'addedAt': g.addedAt.millisecondsSinceEpoch,
    'updatedAt': g.updatedAt.millisecondsSinceEpoch,
    'finishedAt': g.finishedAt?.millisecondsSinceEpoch,
    'owned': g.owned,
    'deleted': false,
  };

  static Game? gameFromDoc(String id, Map<String, Object?> d) {
    final status = _enum(GameStatus.values, d['status']);
    final added = _date(d['addedAt']);
    final updated = _date(d['updatedAt']);
    if (d['title'] is! String ||
        status == null ||
        added == null ||
        updated == null) {
      return null;
    }
    return Game(
      id: id,
      title: d['title'] as String,
      status: status,
      genres: [
        for (final x in (d['genres'] as List? ?? const [])) x.toString(),
      ],
      platform: d['platform'] as String?,
      hours: (d['hours'] as num?)?.toDouble() ?? 0,
      progress: (d['progress'] as num?)?.toInt() ?? 0,
      rating: Rating.of(d['rating'] as num?),
      notes: d['notes'] as String?,
      coverUrl: d['coverUrl'] as String?,
      igdbId: (d['igdbId'] as num?)?.toInt(),
      addedAt: added,
      updatedAt: updated,
      finishedAt: _date(d['finishedAt']),
      owned: d['owned'] == true,
    );
  }

  static Map<String, Object?> movieToDoc(Movie m) => {
    'tmdbId': m.tmdbId,
    'isSeries': m.isSeries,
    'seasons': m.seasons,
    'episodes': m.episodes,
    'episodesSeen': m.episodesSeen,
    'title': m.title,
    'originalTitle': m.originalTitle,
    'year': m.year,
    'poster': m.poster,
    'backdrop': m.backdrop,
    'genres': m.genres,
    'runtime': m.runtime,
    'directors': m.directors,
    'imdbId': m.imdbId,
    'status': m.status.name,
    'rating': m.rating,
    'review': m.review,
    'viewings': [for (final v in m.viewings) v.millisecondsSinceEpoch],
    'addedAt': m.addedAt.millisecondsSinceEpoch,
    'updatedAt': m.updatedAt.millisecondsSinceEpoch,
    'deleted': false,
  };

  static Movie? movieFromDoc(String id, Map<String, Object?> d) {
    final status = _enum(MovieStatus.values, d['status']);
    final added = _date(d['addedAt']);
    final updated = _date(d['updatedAt']);
    if (d['title'] is! String ||
        status == null ||
        added == null ||
        updated == null) {
      return null;
    }
    List<String> strings(Object? raw) => [
      for (final x in (raw as List? ?? const [])) x.toString(),
    ];
    return Movie(
      id: id,
      tmdbId: (d['tmdbId'] as num?)?.toInt(),
      isSeries: d['isSeries'] == true,
      seasons: (d['seasons'] as num?)?.toInt(),
      episodes: (d['episodes'] as num?)?.toInt(),
      episodesSeen: (d['episodesSeen'] as num?)?.toInt() ?? 0,
      title: d['title'] as String,
      originalTitle: d['originalTitle'] as String?,
      year: (d['year'] as num?)?.toInt(),
      poster: d['poster'] as String?,
      backdrop: d['backdrop'] as String?,
      genres: strings(d['genres']),
      runtime: (d['runtime'] as num?)?.toInt(),
      directors: strings(d['directors']),
      imdbId: d['imdbId'] as String?,
      status: status,
      rating: Rating.of(d['rating'] as num?),
      review: d['review'] as String?,
      viewings: [
        for (final v in (d['viewings'] as List? ?? const [])) ?_date(v),
      ]..sort(),
      addedAt: added,
      updatedAt: updated,
    );
  }

  static Map<String, Object?> bovedaToDoc(Boveda b) => {
    'name': b.name,
    'gameIds': b.gameIds,
    'public': b.isPublic,
    'createdAt': b.createdAt.millisecondsSinceEpoch,
    'updatedAt': b.updatedAt.millisecondsSinceEpoch,
    'deleted': false,
  };

  static Boveda? bovedaFromDoc(String id, Map<String, Object?> d) {
    final created = _date(d['createdAt']);
    final updated = _date(d['updatedAt']);
    if (d['name'] is! String || created == null || updated == null) {
      return null;
    }
    return Boveda(
      id: id,
      name: d['name'] as String,
      gameIds: [
        for (final x in (d['gameIds'] as List? ?? const [])) x.toString(),
      ],
      isPublic: d['public'] != false,
      createdAt: created,
      updatedAt: updated,
    );
  }

  static String publicDocId(String uid, String bovedaId) => '${uid}_$bovedaId';

  /// At most this many worlds go in a public copy.
  static const publicLimit = 60;

  /// A public Bóveda: enough to see it without the owner's library.
  static Map<String, Object?> publicDoc(
    String uid,
    Boveda b,
    Map<String, Game> library, {
    String? ownerName,
    String? ownerAvatar,
  }) {
    final worlds = [for (final id in b.gameIds.reversed) ?library[id]];
    return {
      'ownerUid': uid,
      'ownerName': ownerName,
      'ownerAvatar': ownerAvatar,
      'name': b.name,
      'count': worlds.length,
      'games': [
        for (final g in worlds.take(publicLimit))
          {'title': g.title, 'coverUrl': g.coverUrl, 'igdbId': g.igdbId},
      ],
      'createdAt': b.createdAt.millisecondsSinceEpoch,
      'updatedAt': b.updatedAt.millisecondsSinceEpoch,
    };
  }

  /// The same line on every phone: its world, kind and moment.
  static String eventKey(GameEvent e) =>
      '${e.gameId}_${e.kind.name}_${e.at.microsecondsSinceEpoch}';

  static Map<String, Object?> eventToDoc(GameEvent e) => {
    'gameId': e.gameId,
    'kind': e.kind.name,
    'status': e.status?.name,
    'rating': e.rating,
    'text': e.text,
    'at': e.at.microsecondsSinceEpoch,
    if (e.editedAt case final at?) 'editedAt': at.millisecondsSinceEpoch,
    'deleted': false,
  };

  static GameEvent? eventFromDoc(Map<String, Object?> d) {
    final kind = _enum(GameEventKind.values, d['kind']);
    final at = d['at'];
    if (d['gameId'] is! String || kind == null || at is! num) return null;
    return GameEvent(
      gameId: d['gameId'] as String,
      kind: kind,
      status: _enum(GameStatus.values, d['status']),
      rating: Rating.of(d['rating'] as num?),
      text: d['text'] as String?,
      at: DateTime.fromMicrosecondsSinceEpoch(at.toInt()),
      editedAt: _date(d['editedAt']),
    );
  }

  static Map<String, Object?> travesiaToDoc(Travesia t) => {
    'span': t.span.name,
    'kind': t.kind.name,
    'target': t.target,
    'reward': t.reward,
    'genre': t.genre,
    'start': t.start.millisecondsSinceEpoch,
    'end': t.end.millisecondsSinceEpoch,
    'completedAt': t.completedAt?.millisecondsSinceEpoch,
    'seenAt': t.seenAt?.millisecondsSinceEpoch,
  };

  static Travesia? travesiaFromDoc(String id, Map<String, Object?> d) {
    final span = _enum(TravesiaSpan.values, d['span']);
    final kind = _enum(TravesiaKind.values, d['kind']);
    final target = d['target'], reward = d['reward'];
    final start = _date(d['start']), end = _date(d['end']);
    if (span == null ||
        kind == null ||
        target is! num ||
        reward is! num ||
        start == null ||
        end == null) {
      return null;
    }
    return Travesia(
      id: id,
      span: span,
      kind: kind,
      target: target.toInt(),
      reward: reward.toInt(),
      start: start,
      end: end,
      genre: d['genre'] as String?,
      completedAt: _date(d['completedAt']),
      seenAt: _date(d['seenAt']),
    );
  }

  /// Ledger keys can hold "/" (titles): document ids can't.
  static String seronDocId(String key) =>
      base64Url.encode(utf8.encode(key)).replaceAll('=', '');

  static Map<String, SeronTotal> seronTotals(List<SeronEntry> entries) {
    final lines = <String, List<SeronEntry>>{};
    for (final e in entries) {
      (lines[e.key] ??= []).add(e);
    }
    return {
      for (final MapEntry(:key, :value) in lines.entries)
        key: SeronTotal(SeronRules.weave(value, const [])),
    };
  }

  /// The total and when it last grew; and, if it grew more than once, each
  /// step (when, up to how much): the days the streak is made of.
  static Map<String, Object?> seronToDoc(SeronTotal t) {
    var sum = 0;
    return {
      'key': t.key,
      'source': t.lines.last.source.name,
      'amount': t.amount,
      'title': t.lines.last.title,
      'at': t.lines.last.at.millisecondsSinceEpoch,
      if (t.lines.length > 1)
        'steps': [
          for (final e in t.lines) ...[
            e.at.millisecondsSinceEpoch,
            sum += e.amount,
          ],
        ],
    };
  }

  /// A key's lines as the cloud has them; empty if it can't be read.
  List<SeronEntry> seronFromDoc(Map<String, Object?> d) {
    final key = d['key'], amount = d['amount'];
    final source = _enum(SeronSource.values, d['source']);
    if (key is! String || amount is! num || source == null) return const [];
    SeronEntry line(int amount, DateTime at) => SeronEntry(
      key: key,
      source: source,
      amount: amount,
      title: d['title'] as String? ?? '',
      at: at,
    );
    final steps = [
      for (final x in d['steps'] as List? ?? const [])
        if (x is num) x.toInt(),
    ];
    final lines = <SeronEntry>[];
    var sum = 0;
    for (var i = 0; i + 1 < steps.length; i += 2) {
      if (steps[i + 1] <= sum) continue;
      lines.add(line(steps[i + 1] - sum, _date(steps[i])!));
      sum = steps[i + 1];
    }
    // An older version of the app writes the total alone.
    if (amount > sum) {
      lines.add(line(amount.toInt() - sum, _date(d['at']) ?? now()));
    }
    return lines;
  }

  static Map<String, Object?> trophyToDoc(EarnedTrophy t) => {
    'earnedAt': t.earnedAt.millisecondsSinceEpoch,
    'seenAt': t.seenAt?.millisecondsSinceEpoch,
  };

  static DateTime? _date(Object? ms) =>
      ms is num ? DateTime.fromMillisecondsSinceEpoch(ms.toInt()) : null;

  static T? _enum<T extends Enum>(List<T> values, Object? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }
}

/// A ledger key's Seron, all its [lines] together, oldest first.
class SeronTotal {
  SeronTotal(this.lines);

  final List<SeronEntry> lines;
  String get key => lines.first.key;
  late final int amount = lines.fold(0, (sum, e) => sum + e.amount);

  @override
  bool operator ==(Object other) =>
      other is SeronTotal &&
      other.lines.length == lines.length &&
      other.lines.indexed.every((x) => x.$2 == lines[x.$1]);

  @override
  int get hashCode => Object.hashAll(lines);
}
