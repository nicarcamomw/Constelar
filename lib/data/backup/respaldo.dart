import 'dart:async';
import 'dart:convert';

import '../../domain/repositories/boveda_repository.dart';
import '../../domain/repositories/game_repository.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../domain/repositories/prefs_repository.dart';
import '../../domain/repositories/seron_repository.dart';
import '../../domain/repositories/travesia_repository.dart';
import '../cloud/cloud_store.dart';
import '../cloud/cloud_sync.dart';

/// The whole library in one file, kept wherever the Controller wants it
/// (Drive, a computer, a message) and brought back on any phone, with or
/// without an account.
///
/// Made as the cloud is: the file is a copy of the cloud's collections
/// (worlds, the journal, Seron, the Usurpadores, the Bóvedas, the cinema,
/// the Travesías, a few choices), written and read by [CloudSync] itself. Bringing it
/// back merges by the cloud's rules, never deletes: what the phone has
/// that's newer stays, the rest comes from the file.
class Respaldo {
  Respaldo({
    required this.games,
    required this.seron,
    required this.trophies,
    required this.prefs,
    required this.bovedas,
    required this.movies,
    required this.travesias,
    required this.now,
  });

  final GameRepository games;
  final SeronRepository seron;
  final TrophyRepository trophies;
  final PrefsRepository prefs;
  final BovedaRepository bovedas;
  final MovieRepository movies;
  final TravesiaRepository travesias;
  final DateTime Function() now;

  /// What the file says it is.
  static const kind = 'constelar-respaldo';
  static const version = 1;

  /// Whose the copy is inside the file: nobody's.
  static const _uid = 'respaldo';

  CloudSync _sync(CloudStore store) => _syncWith(
    store,
    // What the real cloud has yet to know (deletions, what came back) is
    // none of the file's business: kept out of its sight, it waits for the
    // real one.
    _OwnNotes(prefs),
  );

  CloudSync _syncWith(CloudStore store, PrefsRepository prefs) => CloudSync(
    games: games,
    seron: seron,
    trophies: trophies,
    prefs: prefs,
    store: store,
    now: now,
    bovedas: bovedas,
    movies: movies,
    travesias: travesias,
  );

  /// The library as a file's text.
  Future<String> write() async {
    final store = MemoryCloudStore();
    await _sync(store).syncAll(_uid);
    return jsonEncode({
      'kind': kind,
      'version': version,
      'at': now().toUtc().toIso8601String(),
      'collections': {
        for (final c in CloudSync.collections) c: await store.readAll(_uid, c),
      },
    });
  }

  /// Brings [text] (a file [write] made) into the library. Throws a
  /// [FormatException] when it isn't one.
  Future<RespaldoRead> read(String text) async {
    final Map<String, Object?> json;
    try {
      json = jsonDecode(text) as Map<String, Object?>;
    } on Object {
      throw const FormatException('not a respaldo');
    }
    if (json['kind'] != kind || json['collections'] is! Map) {
      throw const FormatException('not a respaldo');
    }
    if ((json['version'] as num? ?? 0) > version) {
      throw const FormatException('newer respaldo');
    }
    final store = MemoryCloudStore();
    final collections = json['collections']! as Map;
    for (final c in CloudSync.collections) {
      final docs = collections[c];
      if (docs is! Map) continue;
      await store.writeAll(_uid, c, {
        for (final MapEntry(:key, :value) in docs.entries)
          if (key is String && value is Map) key: value.cast<String, Object?>(),
      });
    }
    int alive(String c) => (store.data['$_uid/$c'] ?? const {}).values
        .where((d) => d['deleted'] != true)
        .length;
    final read = RespaldoRead(
      at: DateTime.tryParse(json['at'] as String? ?? '')?.toLocal(),
      worlds: alive('games'),
      titles: alive('movies'),
    );
    // For the real cloud, the next time: brought back on purpose, so what
    // was deleted before doesn't take it away again.
    await _syncWith(store, prefs).noteReturned({
      for (final c in CloudSync.collections)
        c: [
          for (final MapEntry(:key, :value)
              in (store.data['$_uid/$c'] ?? const {}).entries)
            if (value['deleted'] != true) key,
        ],
    });
    await _sync(store).syncAll(_uid);
    return read;
  }
}

/// What a file held.
class RespaldoRead {
  const RespaldoRead({this.at, required this.worlds, required this.titles});

  /// When it was made.
  final DateTime? at;
  final int worlds;
  final int titles;
}

/// [prefs] with its own (empty) notes of what the cloud has yet to know.
class _OwnNotes implements PrefsRepository {
  _OwnNotes(this._prefs);
  final PrefsRepository _prefs;

  static const _own = {CloudSync.unsentKey, CloudSync.returnedKey};
  final _notes = <String, String>{};

  @override
  Stream<String?> watch(String key) =>
      _own.contains(key) ? Stream.value(_notes[key]) : _prefs.watch(key);

  @override
  Future<void> set(String key, String value) async {
    if (_own.contains(key)) {
      _notes[key] = value;
    } else {
      await _prefs.set(key, value);
    }
  }

  @override
  Future<void> remove(String key) async {
    if (_own.contains(key)) {
      _notes.remove(key);
    } else {
      await _prefs.remove(key);
    }
  }
}
