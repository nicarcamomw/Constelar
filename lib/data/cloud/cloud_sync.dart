import 'dart:async';
import 'dart:convert';

import '../../dev/perf_seed.dart'
    show PerfSeed, markRevoked, readRevoked, revokeUnearned, revokedTrophiesKey;
import '../../domain/entities/boveda.dart';
import '../../domain/entities/capsule.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_event.dart';
import '../../domain/logic/seron.dart';
import '../../domain/logic/rating.dart';
import '../../domain/ambiente/ambiente.dart';
import '../../domain/ambiente/home_layout.dart' show HomeLayout;
import '../../domain/lore/read_chapters.dart';
import '../../domain/stats/metas.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/travesias/travesia.dart';
import '../../domain/repositories/boveda_repository.dart';
import '../../domain/repositories/game_repository.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../domain/repositories/prefs_repository.dart';
import '../../domain/repositories/seron_repository.dart';
import '../../domain/repositories/travesia_repository.dart';
import 'cloud_mirror.dart';
import 'cloud_store.dart';

/// Keeps a copy of the library in the cloud and brings it back on another
/// phone. Local first: the phone is always the truth for what changes on it;
/// the cloud fills in what this phone doesn't have.
///
/// - Worlds: the most recently updated wins; changed on two phones since they
///   last agreed, each keeps what it changed ([_join]). A deleted world leaves
///   a tombstone, so it doesn't come back from another phone.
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
///
/// With a [mirror] of what the cloud had, a sync reads only what changed
/// since, and what was deleted here with nobody watching (signed out) is
/// deleted there too. Nothing is written without looking at what the cloud
/// has at that moment.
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
    this.mirror,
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

  /// What the cloud had the last time; without one, everything is read every
  /// time.
  final CloudMirror? mirror;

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
    metasKey,
    paredKey,
    cronicaKey,
    'inicio_tsuki',
    'inicio_sunny',
    // The streaming services they have.
    'my_streamers',
  ];

  /// Words written and not saved yet.
  static const wordsKey = 'palabras_sin_guardar';

  /// What's kept on the phone about one Controller, not about the phone:
  /// it goes when another takes it. How the app looks and what it may do
  /// (language, notices, animations, views) stays.
  static const ownPrefs = [
    // What they were writing.
    wordsKey,
    // Theirs in the cloud too: brought back when they return.
    'avatar',
    'avatar_frame',
    'sky_theme',
    metasKey,
    paredKey,
    cronicaKey,
    'inicio_tsuki',
    'inicio_sunny',
    'my_streamers',
    // Who they are elsewhere, and what they looked for.
    'steam_user',
    'game_recent',
    'movie_recent',
    'search_seen_tsuki',
    'search_seen_sunny',
    // The world they left lit.
    'world_session',
    // What they were told of: with another's levels kept, the new one would
    // hear of none of theirs until past them.
    'seen_standing',
    'seen_solen_level',
    'seen_profile',
    'seen_library',
    'lore_nombre_verdadero',
    'sunny_ciclo',
    'sunny_ciclo_celebrado',
    'metas_invitacion',
    'semana_cerrada',
    'racha_encendida_vista',
    'primer_dia',
    // Launch days and where things stream: of their titles, not looked at
    // again for hours.
    'estrenos',
    'llegadas_vistas',
    'llegadas_revisadas',
    'llegadas_servicios',
    // The Usurpadores taken back from them: the next one's own were taken
    // for those, and out of their cloud.
    revokedTrophiesKey,
  ];

  /// How a world's Inicio is arranged (see [HomeLayout]): each on its own,
  /// so one changed here and the other on another phone both stay.
  static String homeKey(Ambiente a) => 'inicio_${a.name}';

  /// The year goals (see [Metas]): joined, not one phone's or the other's.
  static const metasKey = 'metas';

  /// The last chapter of the Crónica read to its end.
  static const cronicaKey = 'cronica_ultimo';

  /// The chapters of the white wall read (see [ReadChapters]): on either.
  static const paredKey = 'pared_vistos';

  /// What both phones say of a preference where neither simply wins, or null
  /// if [key] is one where the last choice does.
  static String? _joined(String key, String mine, Object? was, String theirs) {
    if (key == metasKey) {
      return Metas.join(
        Metas.parse(mine),
        Metas.parse(was is String ? was : null),
        Metas.parse(theirs),
      ).encode();
    }
    if (key == paredKey) {
      return ReadChapters.parse(mine).join(ReadChapters.parse(theirs)).encode();
    }
    return null;
  }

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
    // First of all: with it still here, an emptied phone would pass for one
    // whose Controller deleted everything.
    await forgetCloud();
    await games.clearAll();
    await seron.clearAll();
    await trophies.clearAll();
    await bovedas?.clearAll();
    await movies?.clearAll();
    await travesias?.clearAll();
    // Nor is what one Controller chose, read or looked for the next one's.
    for (final key in ownPrefs) {
      await prefs.remove(key);
    }
    // Another account's deletions mean nothing to this one, nor what came
    // back from a file.
    await _editUnsent((u) => u.clear());
    await _editReturned((r) => r.clear());
  }

  /// Forgets what the cloud had: the next sync reads it whole.
  Future<void> forgetCloud() async => mirror?.clear();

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
  ///
  /// Only what changed in the cloud since the last time is read; everything,
  /// with [full], and once in a while.
  Future<void> syncAll(
    String uid, {
    void Function()? onMerged,
    bool full = false,
  }) async {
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
    final known = await _recall(uid, wanted, full: full);
    final base = known.docs;
    final news = Map.fromIterables(
      wanted,
      await Future.wait([
        for (final c in wanted) store.readNew(uid, c, since: known.since[c]),
      ]),
    );
    if (life != _life) return;
    // The cloud as it is now: what it had, and over it what's new.
    final read = {
      for (final c in wanted)
        c: {if (known.since[c] != null) ...base[c]!, ...news[c]!.docs},
    };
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
        if (read[c] case final docs?)
          c: _tombs(docs, unsent[c] ?? const {}, base[c]!),
    };
    Map<String, Map<String, Object?>> remote(String c) => {
      ...read[c]!,
      ...?tombs[c],
    };

    final look = await _anythingHere(base);
    final push = {
      // Before the ledger that would pay the ones planned here meanwhile.
      if (travesias case final repo?)
        _travesias: await _mergeTravesias(repo, remote(_travesias)),
      _trophies: await _mergeTrophies(remote(_trophies)),
      _seron: await _mergeSeron(remote(_seron)),
      _games: await _mergeKept(_games, remote(_games), base, look: look),
      _events: await _mergeEvents(remote(_events), base[_events]!, look: look),
      for (final c in [_bovedas, _movies])
        if (_kept.containsKey(c))
          c: await _mergeKept(c, remote(c), base, look: look),
      _prefs: await _mergePrefs(remote(_prefs), base[_prefs]!),
    };
    // With the made-up library gone, what it won goes too: the trophies
    // the real one doesn't reach (and the cloud learns which).
    if (dropped) {
      await revokeUnearned(
        games: games,
        movies: movies,
        seron: seron,
        trophies: trophies,
        prefs: prefs,
        at: now(),
      );
      push[_trophies] = await _mergeTrophies(remote(_trophies));
    }
    if (life != _life) return;
    // It's all on this phone: now it can be taken for known.
    await _keepKnown(uid, known, news, dropped ? read : null);
    if (life != _life) return;
    onMerged?.call();

    await Future.wait([
      for (final MapEntry(key: c, value: docs) in push.entries)
        _send(uid, c, {...?tombs[c], ...docs}, unsent[c] ?? const {}, read[c]!),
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
    await _publishAll(
      uid,
      whole: known.since.values.every((s) => s == null),
      gone: [
        for (final MapEntry(key: id, value: doc)
            in (read[_bovedas] ?? const <String, Never>{}).entries)
          if (_deleted(doc)) id,
      ],
    );
  }

  // ── What the cloud had ──

  /// Where the mirror keeps whose it is and how far each collection was read.
  static const _state = '_estado';

  /// Everything is read again once in this long, whatever is known: a phone
  /// with an older version writes without a stamp, and what's erased for good
  /// leaves none.
  static const _wholeEvery = Duration(days: 7);

  /// A write is stamped when the cloud receives it, a moment before it can be
  /// read: until this long after a stamp was first seen, another from just
  /// before it may still show up, and is asked for again.
  static const _late = Duration(minutes: 2);

  Future<_Known> _recall(
    String uid,
    List<String> wanted, {
    required bool full,
  }) async {
    var states = await mirror?.read(_state) ?? const <String, Never>{};
    if (states.isNotEmpty && states['']?['uid'] != uid) {
      await forgetCloud();
      states = const {};
    }
    final at = now().millisecondsSinceEpoch;
    int? since(String c) {
      final s = states[c];
      if (full || s == null) return null;
      if ((s['newest'], s['whole']) case (final int newest, final int whole)
          when at >= whole && at - whole < _wholeEvery.inMilliseconds) {
        return s['sure'] == true ? newest : newest - _late.inMicroseconds;
      }
      return null;
    }

    return _Known(
      docs: {
        for (final c in wanted) c: states.isEmpty ? {} : await mirror!.read(c),
      },
      since: {for (final c in wanted) c: since(c)},
      states: states,
    );
  }

  /// The cloud's [news], known from now on; or all of it, as [read] has it.
  Future<void> _keepKnown(
    String uid,
    _Known known,
    Map<String, CloudNews> news,
    Map<String, Docs>? read,
  ) async {
    final mirror = this.mirror;
    if (mirror == null) return;
    final at = now().millisecondsSinceEpoch;
    Map<String, Object?> state(String c) {
      final before = known.states[c];
      final whole = known.since[c] == null ? at : before!['whole'];
      final last = before?['newest'] as int?;
      // None of it stamped (from before there were stamps): from now on,
      // whatever is.
      final newest = news[c]!.newest ?? (last == null ? 0 : null);
      if (last == null || (newest != null && newest > last)) {
        return {'newest': newest, 'seen': at, 'sure': false, 'whole': whole};
      }
      final seen = before!['seen'] as int? ?? at;
      return {
        'newest': last,
        'seen': seen,
        'sure': before['sure'] == true || at - seen >= _late.inMilliseconds,
        'whole': whole,
      };
    }

    await mirror.write(
      {
        for (final c in news.keys) c: read?[c] ?? news[c]!.docs,
        _state: {
          '': {'uid': uid},
          for (final c in news.keys) c: state(c),
        },
      },
      replace: {
        for (final c in news.keys)
          if (read != null || known.since[c] == null) c,
      },
    );
  }

  /// Whether what's missing on this phone may be taken for deleted. A phone
  /// with nothing at all, when there was plenty, lost it some other way:
  /// the cloud brings it back, instead of being emptied too.
  Future<bool> _anythingHere(Map<String, Docs> base) async {
    final before = [
      for (final c in _withTombstones)
        ...?base[c]?.values.where((d) => d['deleted'] != true),
    ].length;
    if (before < 10) return true;
    for (final ids in _ids().values) {
      if ((await ids.first).isNotEmpty) return true;
    }
    return false;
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

  /// Sends [docs]; with them go the deletions [waiting] in that collection.
  /// [read]: what the cloud was just seen to have there.
  Future<void> _send(
    String uid,
    String collection,
    Docs docs,
    Map<String, int> waiting,
    Docs read,
  ) async {
    final era = _era;
    await _inLine(collection, () async {
      final fresh = {
        for (final MapEntry(key: id, value: doc) in docs.entries)
          if (!read.containsKey(id)) id: doc,
      };
      // A whole library the cloud has nothing of goes at once.
      if (fresh.isNotEmpty) {
        await store.writeAll(uid, collection, fresh);
        if (era != _era) return;
        await mirror?.write({collection: fresh});
      }
      await _update(
        uid,
        collection,
        {
          for (final MapEntry(key: id, value: doc) in docs.entries)
            if (!fresh.containsKey(id)) id: doc,
        },
        read,
        era,
      );
    });
    if (waiting.isEmpty) return;
    await _editUnsent(
      // Deleted again since, it waits again.
      (u) => u[collection]?.removeWhere((id, at) => waiting[id] == at),
    );
  }

  /// What's going up now, per collection: one at a time, each knowing what
  /// the one before it left there.
  final _line = <String, Future<void>>{};

  Future<void> _inLine(String collection, Future<void> Function() job) {
    final before = _line[collection];
    final next = before == null ? job() : before.then((_) => job());
    late final Future<void> done;
    done = _line[collection] = next.catchError((Object _) {}).whenComplete(() {
      if (identical(_line[collection], done)) _line.remove(collection);
    });
    return next;
  }

  /// Bumped once stopped for good: what was still going up then is no longer
  /// written down here.
  int _era = 0;

  /// Writes [docs], each settled with what the cloud has of it at that very
  /// moment. [base]: what this phone knew the cloud to have. What another
  /// phone had changed meanwhile comes to this one.
  Future<void> _update(
    String uid,
    String collection,
    Docs docs,
    Docs base,
    int era,
  ) async {
    if (docs.isEmpty) return;
    final settled = <String, Map<String, Object?>>{};
    await store.update(uid, collection, docs.keys, (id, theirs) {
      final out = _settle(collection, id, docs[id]!, base[id], theirs);
      settled[id] = out;
      return theirs != null && _same(out, theirs) ? null : out;
    });
    if (era != _era) return;
    await _adopt(collection, docs, settled);
    await mirror?.write({collection: settled});
  }

  /// Brings to this phone what came out of settling [sent] with the cloud,
  /// where it isn't what was sent.
  Future<void> _adopt(String collection, Docs sent, Docs settled) async {
    final changed = {
      for (final MapEntry(key: id, value: out) in settled.entries)
        if (!_same(out, sent[id])) id: out,
    };
    // The ledger, the Travesías and the rest only add up: the next merge
    // brings them, from the mirror.
    if (changed.isEmpty) return;
    if (collection == _events) return _adoptEvents(changed);
    if (collection == _prefs) return _adoptPrefs(sent, changed);
    final kept = _kept[collection];
    if (kept == null) return;
    final local = await kept.docs();
    final save = <String, Map<String, Object?>>{};
    for (final MapEntry(key: id, value: doc) in changed.entries) {
      final out = kept.plain(id, doc);
      final mine = local[id];
      if (out == null) continue;
      if (_deleted(out)) {
        if (mine == null || _at(mine) > _at(out)) continue;
        _takeAway(collection, id);
        await kept.delete(id);
      } else if (mine == null) {
        // Changed elsewhere after it was deleted here: back. Deleted here
        // since it was sent: its tombstone is on its way.
        if (_deleted(sent[id]!)) save[id] = out;
      } else {
        // Touched again since it was sent: that stays, over the rest.
        final next = _join(mine, sent[id], out);
        if (!_same(next, mine)) save[id] = next;
        if (!_same(next, out)) continue;
      }
      _last[collection]?[id] = jsonEncode(save[id] ?? out);
    }
    if (save.isNotEmpty) await kept.save(save);
  }

  /// What another phone had added to a choice both make together (the year
  /// goals): here too. Left out, the next merge would take it for let go of
  /// on this phone, and out of the cloud with it.
  Future<void> _adoptPrefs(Docs sent, Docs changed) async {
    for (final MapEntry(key: id, value: doc) in changed.entries) {
      final was = sent[id]!['value'], out = doc['value'];
      if (out is! String || out == was) continue;
      final mine = await prefs.watch(id).first;
      if (mine == null || mine == out) continue;
      // Touched again since it was sent: that stays, over the rest.
      final next = mine == was ? out : _joined(id, mine, was, out);
      if (next != null && next != mine) await prefs.set(id, next);
    }
  }

  Future<void> _adoptEvents(Docs changed) async {
    final local = {
      for (final e in await games.watchAllEvents().first) eventKey(e): e,
    };
    for (final MapEntry(:key, value: doc) in changed.entries) {
      final mine = local[key];
      if (mine?.id == null) continue;
      if (_deleted(doc)) {
        _takeAway(_events, key);
        await games.deleteEvent(mine!.id!);
      } else if (_editedAfter(_date(doc['editedAt']), mine!)) {
        final e = eventFromDoc(doc)?.copyWith(id: mine.id);
        if (e == null) continue;
        _last[_events]?[key] = jsonEncode(eventToDoc(e));
        await games.updateEvent(e);
      }
    }
  }

  // ── The same thing on two phones ──

  /// The collections where the most recently updated wins, and which joins
  /// what each phone changed.
  late final Map<String, _Kept<Object>> _kept = {
    _games: _Kept<Game>(
      all: () => games.watchAll().first,
      idOf: (g) => g.id,
      toDoc: gameToDoc,
      fromDoc: gameFromDoc,
      saveAll: games.saveAll,
      delete: games.delete,
    ),
    if (bovedas case final repo?)
      _bovedas: _Kept<Boveda>(
        all: () => repo.watchAll().first,
        idOf: (b) => b.id,
        toDoc: bovedaToDoc,
        fromDoc: bovedaFromDoc,
        saveAll: (list) async {
          for (final b in list) {
            await repo.save(b);
          }
        },
        delete: repo.delete,
      ),
    if (movies case final repo?)
      _movies: _Kept<Movie>(
        all: () => repo.watchAll().first,
        idOf: (m) => m.id,
        toDoc: movieToDoc,
        fromDoc: movieFromDoc,
        saveAll: repo.saveAll,
        delete: repo.delete,
      ),
  };

  static bool _deleted(Map<String, Object?> doc) => doc['deleted'] == true;

  static int _at(Map<String, Object?> doc) =>
      (doc['updatedAt'] as num? ?? 0).toInt();

  static bool _same(Object? a, Object? b) {
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.entries.every(
            (e) => b.containsKey(e.key) && _same(e.value, b[e.key]),
          );
    }
    if (a is List && b is List) {
      return a.length == b.length &&
          a.indexed.every((x) => _same(x.$2, b[x.$1]));
    }
    return a == b;
  }

  /// What a document is to be, everywhere: this phone's ([mine]) and the
  /// cloud's ([theirs]), from what the cloud had when this phone last took it
  /// in ([base]). Gives back [theirs] itself when it stays as it is.
  Map<String, Object?> _settle(
    String collection,
    String id,
    Map<String, Object?> mine,
    Map<String, Object?>? base,
    Map<String, Object?>? theirs,
  ) {
    if (theirs == null) return mine;
    if (_newer[collection] case final newer?) {
      theirs = _unforgotten(newer, theirs, base ?? mine);
    }
    if (_kept[collection] case final kept?) {
      final cloud = kept.plain(id, theirs);
      if (cloud == null) return _at(mine) > _at(theirs) ? mine : theirs;
      final out = _join(mine, kept.plain(id, base), cloud);
      return identical(out, cloud) ? theirs : out;
    }
    switch (collection) {
      case _events:
        if (_same(base, theirs)) return mine;
        if (_deleted(theirs)) return theirs;
        if (_deleted(mine)) return mine;
        final a = mine['editedAt'] as num?, b = theirs['editedAt'] as num?;
        return b != null && (a == null || a < b) ? theirs : mine;
      case _seron:
        final here = seronFromDoc(mine), there = seronFromDoc(theirs);
        final both = SeronRules.weave(here, there);
        if (both.isEmpty || SeronRules.sameGrowth(both, there)) return theirs;
        return SeronRules.sameGrowth(both, here)
            ? mine
            : seronToDoc(SeronTotal(both));
      case _prefs:
        final a = mine['value'], b = theirs['value'];
        if (a == b) return theirs;
        if (a is! String || b is! String) return mine;
        final both = _joined(id, a, base?['value'], b);
        if (both == null || both == a) return mine;
        if (both == b) return theirs;
        return {'value': both, 'updatedAt': now().millisecondsSinceEpoch};
      case _travesias:
        final a = travesiaFromDoc(id, mine), b = travesiaFromDoc(id, theirs);
        return a == null || b == null
            ? mine
            : travesiaToDoc(Travesia.join(a, b));
    }
    return mine;
  }

  /// Two versions of a world (a movie, a Bóveda) made one. Unknown what they
  /// both came from ([base]), the most recently updated. Known, what each
  /// side changed stays; the same thing changed on both is the later one's.
  static Map<String, Object?> _join(
    Map<String, Object?> mine,
    Map<String, Object?>? base,
    Map<String, Object?> theirs,
  ) {
    // Nobody else touched it: whatever happened here goes, a deleted world
    // put back included, and whatever this phone's clock says.
    if (base != null && _same(base, theirs)) return mine;
    final later = _at(mine) > _at(theirs);
    if (_deleted(mine) || _deleted(theirs)) return later ? mine : theirs;
    if (base == null || _deleted(base)) return later ? mine : theirs;

    final out = <String, Object?>{};
    // How a world stands goes together: finished, its day and its 100 %.
    const standing = {'finishedAt', 'progress'};
    final mineStands = _same(mine['status'], theirs['status'])
        ? null
        : _same(theirs['status'], base['status']) ||
              (later && !_same(mine['status'], base['status']));
    for (final f in {...theirs.keys, ...mine.keys}) {
      final a = mine[f], b = theirs[f], was = base[f];
      out[f] = switch (f) {
        'updatedAt' => null,
        _ when _same(a, b) => b,
        _ when mineStands != null && standing.contains(f) => mineStands ? a : b,
        _ when _same(a, was) => b,
        _ when _same(b, was) => a,
        // Seen on two days, kept in two rooms: both.
        'viewings' => _joinLists(a, was, b),
        // Said of one viewing here and of another there: both.
        'viewingNotes' => _joinMaps(a, was, b, later: later),
        // In whichever order the Controller put them.
        'gameIds' when _moved(a, was) && !_moved(b, was) => _joinLists(
          b,
          was,
          a,
        ),
        'gameIds' => _joinLists(a, was, b),
        // Grown on both: the furthest, never less than either.
        'hours' || 'episodesSeen'
            when a is num && b is num && was is num && a > was && b > was =>
          a > b ? a : b,
        _ => later ? a : b,
      };
    }
    // The day the episodes were seen goes with whose count stayed; the same
    // count on both, the first of them.
    if (out.containsKey('episodesAt')) {
      final a = mine['episodesAt'] as num?, b = theirs['episodesAt'] as num?;
      final seen = out['episodesSeen'];
      final asMine = _same(seen, mine['episodesSeen']);
      final asTheirs = _same(seen, theirs['episodesSeen']);
      out['episodesAt'] = asMine && asTheirs
          ? (a == null || b == null ? a ?? b : (a < b ? a : b))
          : (asMine ? a : b);
    }
    bool as(Map<String, Object?> side) =>
        _same(out, {...side, 'updatedAt': null});
    if (as(theirs)) return theirs;
    if (later && as(mine)) return mine;
    // Newer than both, by the second the phones keep: each takes it.
    final last = later ? _at(mine) : _at(theirs);
    return {...out, 'updatedAt': last + 1000};
  }

  /// Whether what [side] still has of [was] is in another order.
  static bool _moved(Object? side, Object? was) {
    final a = side as List? ?? const [], o = was as List? ?? const [];
    final kept = a.toSet().intersection(o.toSet());
    return !_same(
      [
        for (final x in a)
          if (kept.contains(x)) x,
      ],
      [
        for (final x in o)
          if (kept.contains(x)) x,
      ],
    );
  }

  /// [theirs], with what was added to [mine] since [was] and without what
  /// was taken out of it.
  static List<Object?> _joinLists(Object? mine, Object? was, Object? theirs) {
    final a = mine as List? ?? const [], o = was as List? ?? const [];
    final b = theirs as List? ?? const [];
    return [
      for (final x in b)
        if (a.contains(x) || !o.contains(x)) x,
      for (final x in a)
        if (!b.contains(x) && !o.contains(x)) x,
    ];
  }

  /// [_joinLists] for what's kept by a key; the same key changed on both is
  /// the later one's ([later]: mine).
  static Map<String, Object?> _joinMaps(
    Object? mine,
    Object? was,
    Object? theirs, {
    required bool later,
  }) {
    final a = mine as Map? ?? const {}, o = was as Map? ?? const {};
    final b = theirs as Map? ?? const {};
    final out = <String, Object?>{};
    for (final k in {...b.keys, ...a.keys}) {
      final v = _same(a[k], o[k])
          ? b[k]
          : _same(b[k], o[k]) || later
          ? a[k]
          : b[k];
      if (v != null) out['$k'] = v;
    }
    return out;
  }

  /// Whether [doc], alive in the cloud and missing here, was deleted here
  /// with nobody watching: this phone had it, and it's still as it was.
  bool _goneHere(Map<String, Object?>? was, Map<String, Object?> doc) =>
      was != null && !_deleted(was) && _same(was, doc);

  Map<String, Object?> _tomb() => {
    'deleted': true,
    'updatedAt': now().millisecondsSinceEpoch,
  };

  /// Worlds, movies and Bóvedas: what the cloud has comes in, settled with
  /// what's here; gives back what the cloud lacks. [look]: whether what's
  /// missing here counts as deleted.
  Future<Docs> _mergeKept(
    String collection,
    Docs remote,
    Map<String, Docs> bases, {
    required bool look,
  }) async {
    final kept = _kept[collection]!;
    final base = bases[collection]!;
    final local = await kept.docs();
    final incoming = <String, Map<String, Object?>>{};
    final push = <String, Map<String, Object?>>{};
    for (final id in {...remote.keys, ...local.keys}) {
      final mine = local[id], theirs = remote[id];
      final cloud = kept.plain(id, theirs);
      if (mine == null) {
        // Deleted here a moment ago: its tombstone is on its way.
        if (cloud == null || _deleted(cloud) || _goneSince(collection, id)) {
          continue;
        }
        if (look && _goneHere(kept.plain(id, base[id]), cloud)) {
          push[id] = _tomb();
        } else {
          incoming[id] = cloud;
        }
        continue;
      }
      final out = kept.plain(
        id,
        _settle(collection, id, mine, base[id], theirs),
      );
      if (out == null) continue;
      if (_deleted(out)) {
        _takeAway(collection, id);
        await kept.delete(id);
        continue;
      }
      if (!_same(out, cloud)) push[id] = out;
      if (!_same(out, mine)) incoming[id] = out;
    }
    if (incoming.isNotEmpty) await kept.save(incoming);
    return push;
  }

  // ── Public Bóvedas ──

  /// The public copies this phone last wrote: id → encoded doc.
  final _published = <String, String>{};

  Future<Map<String, Map<String, Object?>>> _publicDocs(
    String uid,
    List<Boveda> list,
    List<Game> library,
    List<Movie> cinema,
  ) async {
    final avatar = await prefs.watch('avatar').first;
    final byId = {for (final g in library) g.id: g};
    final titles = {for (final m in cinema) m.id: m};
    return {
      for (final b in list)
        if (b.isPublic)
          publicDocId(uid, b.id): publicDoc(
            uid,
            b,
            byId,
            movies: titles,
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
    if (write.isEmpty && remove.isEmpty) return;
    if (write.isNotEmpty) {
      // Noted as up before it goes, what it says still unknown: the cloud may
      // get it and the answer be lost, and one this phone knows nothing of
      // would stay open to anyone once its Bóveda is deleted.
      _published.addAll({for (final id in write.keys) id: ''});
      await _keepPublished();
      await store.writePublic(write);
    }
    if (remove.isNotEmpty) await store.deletePublic(remove);
    _published
      ..removeWhere((id, _) => remove.contains(id))
      ..addAll({for (final id in write.keys) id: encoded[id]!});
    await _keepPublished();
  }

  Future<void> _keepPublished() async => mirror?.write(
    {
      _public: {
        for (final MapEntry(key: id, value: doc) in _published.entries)
          id: {'doc': doc},
      },
    },
    replace: {_public},
  );

  /// Where the mirror keeps the public copies last written.
  static const _public = '_publicas';

  /// The doc without its timestamp, to tell real changes apart.
  static Map<String, Object?> _stable(Map<String, Object?> d) =>
      Map.of(d)..remove('updatedAt');

  /// [whole]: written again whatever is known of them, and the copies of the
  /// Bóvedas [gone] (deleted, on any phone) taken out whether or not this
  /// phone knows of them.
  Future<void> _publishAll(
    String uid, {
    required bool whole,
    required Iterable<String> gone,
  }) async {
    final repo = bovedas;
    if (repo == null) return;
    final list = await repo.watchAll().first;
    final known = await mirror?.read(_public) ?? const <String, Never>{};
    _published
      ..clear()
      ..addAll({
        // Never forgotten, or one of a Bóveda deleted here since would stay
        // up, open to anyone. Another account's aren't this one's to touch.
        for (final MapEntry(key: id, value: v) in known.entries)
          if (v['doc'] case final String doc
              when id.startsWith(publicDocId(uid, '')))
            id: whole ? '' : doc,
      });
    await _publish(
      uid,
      await _publicDocs(
        uid,
        list,
        await games.watchAll().first,
        await movies?.watchAll().first ?? const [],
      ),
      alsoRemove: [
        if (whole) ...[
          for (final b in list)
            if (!b.isPublic) publicDocId(uid, b.id),
          for (final id in gone) publicDocId(uid, id),
        ],
      ],
    );
  }

  Future<Docs> _mergeEvents(
    Docs remote,
    Docs base, {
    required bool look,
  }) async {
    final local = {
      for (final e in await games.watchAllEvents().first) eventKey(e): e,
    };
    final incoming = <GameEvent>[];
    final push = <String, Map<String, Object?>>{};
    for (final MapEntry(key: key, value: doc) in remote.entries) {
      final mine = local[key];
      if (doc['deleted'] == true) {
        if (mine != null && _same(base[key], doc)) {
          // Known to be deleted, and here again: put back since.
          push[key] = eventToDoc(mine);
        } else if (mine?.id != null) {
          _takeAway(_events, key);
          await games.deleteEvent(mine!.id!);
          local.remove(key);
        }
      } else if (mine == null && !_goneSince(_events, key)) {
        final e = eventFromDoc(doc);
        if (e == null) continue;
        if (look && eventKey(e) == key && _goneHere(base[key], doc)) {
          push[key] = _tomb();
        } else {
          incoming.add(e);
        }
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
      ...push,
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

  Future<Docs> _mergePrefs(Docs remote, Docs base) async {
    final push = <String, Map<String, Object?>>{};
    for (final key in syncedPrefs) {
      final mine = await prefs.watch(key).first;
      final theirs = remote[key]?['value'];
      final both = theirs is String && mine != null && !_preferCloudPrefs
          ? _joined(key, mine, base[key]?['value'], theirs)
          : null;
      if (both != null) {
        if (both != mine) await prefs.set(key, both);
        if (both != theirs) {
          push[key] = {
            'value': both,
            'updatedAt': now().millisecondsSinceEpoch,
          };
        }
      } else if (theirs is String &&
          (mine == null ||
              _preferCloudPrefs ||
              // Chosen on another phone since; here, nothing was.
              (mine != theirs && mine == base[key]?['value']))) {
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
    Docs docs,
    Map<String, int> waiting,
    Docs base,
  ) {
    final tombs = <String, Map<String, Object?>>{};
    for (final MapEntry(key: id, value: at) in waiting.entries) {
      final doc = docs[id];
      final theirs = _date(doc?['updatedAt']);
      if (doc?['deleted'] == true) continue;
      if (theirs != null &&
          theirs.millisecondsSinceEpoch > at &&
          !_same(doc, base[id])) {
        continue;
      }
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
      _watch<Movie>(
        _movies,
        repo.watchAll(),
        (m) => m.id,
        movieToDoc,
        equalMeansSame: true,
      );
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
    List<Movie>? cinema = movies == null ? const [] : null;
    Timer? timer;
    void changed() {
      if (list == null || library == null || cinema == null) return;
      timer?.cancel();
      timer = Timer(debounce, () async {
        if (_uid != uid) return;
        try {
          await _publish(uid, await _publicDocs(uid, list!, library!, cinema!));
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
    if (movies?.watchAll() case final all?) {
      _subs.add(
        all.listen((x) {
          cinema = x;
          changed();
        }),
      );
    }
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
    final era = _era;
    try {
      await _inLine(collection, () async {
        await _update(
          uid,
          collection,
          docs,
          await mirror?.read(collection, docs.keys) ?? const {},
          era,
        );
      });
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
    _era++;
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
    // Written even with none ([_unforgotten]).
    'capsule': g.capsule?.toMap(),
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
      capsule: Capsule.of(d['capsule']),
    );
  }

  static Map<String, Object?> movieToDoc(Movie m) => {
    'tmdbId': m.tmdbId,
    'isSeries': m.isSeries,
    'seasons': m.seasons,
    'episodes': m.episodes,
    'episodesSeen': m.episodesSeen,
    'episodesAt': m.episodesAt?.millisecondsSinceEpoch,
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
    // Written even with none, as a Bóveda's ([_unforgotten]).
    'viewingNotes': {
      for (final e in m.viewingNotes.entries) '${e.key}': e.value,
    },
    'again': m.again,
    'capsule': m.capsule?.toMap(),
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
    final viewings = [
      for (final v in (d['viewings'] as List? ?? const [])) ?_date(v),
    ]..sort();
    final notes = d['viewingNotes'] is Map
        ? d['viewingNotes'] as Map
        : const <String, Object?>{};
    return Movie(
      id: id,
      tmdbId: (d['tmdbId'] as num?)?.toInt(),
      isSeries: d['isSeries'] == true,
      seasons: (d['seasons'] as num?)?.toInt(),
      episodes: (d['episodes'] as num?)?.toInt(),
      episodesSeen: (d['episodesSeen'] as num?)?.toInt() ?? 0,
      episodesAt: _date(d['episodesAt']),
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
      viewings: viewings,
      // Of the viewings it has: one taken away takes its note.
      viewingNotes: {
        for (final v in viewings)
          if (notes['${v.millisecondsSinceEpoch}'] case final String said)
            v.millisecondsSinceEpoch: said,
      },
      again: d['again'] == true && status.isSeen,
      capsule: Capsule.of(d['capsule']),
      addedAt: added,
      updatedAt: updated,
    );
  }

  static Map<String, Object?> bovedaToDoc(Boveda b) => {
    'name': b.name,
    'gameIds': b.gameIds,
    'public': b.isPublic,
    // Written even with none: missing, it was written by a version from
    // before they were ([_unforgotten]).
    'note': b.note,
    'cover': b.coverId,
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
      note: d['note'] is String ? d['note'] as String : null,
      coverId: d['cover'] is String ? d['cover'] as String : null,
      createdAt: created,
      updatedAt: updated,
    );
  }

  /// What a document has gained since the first versions.
  static const _newer = {
    _bovedas: ['note', 'cover'],
    _games: ['capsule'],
    _movies: ['viewingNotes', 'again', 'capsule'],
  };

  /// A document as the cloud has it, with what an older version of the app,
  /// which doesn't know of [newer], left out when it wrote it: as it was
  /// [before]. Itself if there's nothing to give back.
  static Map<String, Object?> _unforgotten(
    List<String> newer,
    Map<String, Object?> theirs,
    Map<String, Object?> before,
  ) {
    if (_deleted(theirs)) return theirs;
    final lost = {
      for (final f in newer)
        if (!theirs.containsKey(f) && _says(before[f])) f: before[f],
    };
    return lost.isEmpty ? theirs : {...theirs, ...lost};
  }

  /// Whether [value] is more than what a new one starts with.
  static bool _says(Object? value) =>
      value != null && value != false && !(value is Map && value.isEmpty);

  static String publicDocId(String uid, String bovedaId) => '${uid}_$bovedaId';

  /// At most this many worlds go in a public copy.
  static const publicLimit = 60;

  /// A public Bóveda: enough to see it without the owner's library.
  static Map<String, Object?> publicDoc(
    String uid,
    Boveda b,
    Map<String, Game> library, {
    Map<String, Movie> movies = const {},
    String? ownerName,
    String? ownerAvatar,
  }) {
    final ids = [
      for (final id in b.gameIds.reversed)
        if (b.isSunny ? movies.containsKey(id) : library.containsKey(id)) id,
    ];
    final cover = b.coverId == null ? -1 : ids.indexOf(b.coverId!);
    final worlds = [
      if (b.isSunny)
        for (final id in ids)
          if (movies[id] case final m?)
            {
              'title': m.title,
              'coverUrl': m.posterUrl,
              'tmdbId': m.tmdbId,
              'series': m.isSeries,
            },
      if (!b.isSunny)
        for (final id in ids)
          if (library[id] case final g?)
            {'title': g.title, 'coverUrl': g.coverUrl, 'igdbId': g.igdbId},
    ];
    return {
      'ownerUid': uid,
      'ownerName': ownerName,
      'ownerAvatar': ownerAvatar,
      'name': b.name,
      'count': worlds.length,
      'note': ?b.note,
      if (cover >= 0 && cover < publicLimit) 'cover': cover,
      // Only Sunny's say so: Tsuki's stay as they've always been written.
      if (b.isSunny) 'ambiente': b.ambiente.name,
      'games': worlds.take(publicLimit).toList(),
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

/// What the cloud had, as a sync begins: its documents, from when to ask for
/// more (null: all of it), and how far each collection was read.
class _Known {
  const _Known({required this.docs, required this.since, required this.states});

  final Map<String, Docs> docs;
  final Map<String, int?> since;
  final Docs states;
}

/// A repository seen as the cloud's documents.
class _Kept<T extends Object> {
  _Kept({
    required this.all,
    required this.idOf,
    required this.toDoc,
    required this.fromDoc,
    required this.saveAll,
    required this.delete,
  });

  final Future<List<T>> Function() all;
  final String Function(T) idOf;
  final Map<String, Object?> Function(T) toDoc;
  final T? Function(String id, Map<String, Object?> doc) fromDoc;
  final Future<void> Function(List<T>) saveAll;
  final Future<void> Function(String id) delete;

  Future<Docs> docs() async => {for (final x in await all()) idOf(x): toDoc(x)};

  /// [doc] as this version of the app writes it, to compare with another; a
  /// tombstone as it is. Null if there's none, or it can't be read.
  Map<String, Object?>? plain(String id, Map<String, Object?>? doc) {
    if (doc == null || doc['deleted'] == true) return doc;
    final x = fromDoc(id, doc);
    return x == null ? null : toDoc(x);
  }

  Future<void> save(Docs docs) => saveAll([
    for (final MapEntry(key: id, value: doc) in docs.entries) ?fromDoc(id, doc),
  ]);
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
