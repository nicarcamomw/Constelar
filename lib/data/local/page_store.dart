import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Answers kept on the phone between launches (trending lists, a genre's
/// first page), so opening Buscar shows something at once, even offline.
abstract interface class PageStore {
  /// The text kept under [key] and when it was kept, or null.
  Future<({DateTime at, String text})?> read(String key);

  Future<void> write(String key, String text);
}

/// One file per answer in the app's cache folder: the system may clear it
/// when space runs out, and that only costs a request.
class FilePageStore implements PageStore {
  FilePageStore(this._folder);

  /// The cache folder, found once (path_provider).
  final Future<Directory> _folder;

  Future<File> _file(String key) async {
    final dir = await _folder;
    // Any key (accents, spaces) as a safe, distinct file name.
    final bytes = utf8.encode(key);
    var name = base64Url.encode(bytes).replaceAll('=', '');
    // A file's name holds 255 characters at most: a long key (the ids of a
    // whole library) goes by its start, its length and its hash.
    if (name.length > _longest) {
      name =
          '${name.substring(0, 80)}~${bytes.length}'
          '~${_hash(bytes, 0x811c9dc5)}${_hash(bytes, 0x1000193)}';
    }
    return File('${dir.path}/pages/$name.json');
  }

  static const _longest = 200;

  /// FNV-1a, 32 bits, from [seed].
  static String _hash(List<int> bytes, int seed) {
    var h = seed;
    for (final b in bytes) {
      h = ((h ^ b) * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(16).padLeft(8, '0');
  }

  @override
  Future<({DateTime at, String text})?> read(String key) async {
    try {
      final f = await _file(key);
      if (!await f.exists()) return null;
      final at = await f.lastModified();
      return (at: at, text: await f.readAsString());
    } on Object {
      return null;
    }
  }

  /// The last writing asked for under each key, while it goes on.
  final _writing = <String, Future<void>>{};

  /// One at a time under a key, in the order they were asked for: two at
  /// once shared the file set aside, and what was kept was a mix of both.
  @override
  Future<void> write(String key, String text) {
    late final Future<void> mine;
    mine = (_writing[key] ?? Future.value())
        .then((_) => _write(key, text))
        .whenComplete(() {
          if (identical(_writing[key], mine)) _writing.remove(key);
        });
    return _writing[key] = mine;
  }

  Future<void> _write(String key, String text) async {
    try {
      final f = await _file(key);
      await f.parent.create(recursive: true);
      // Written aside first: a half-written file is never read.
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(text, flush: true);
      await tmp.rename(f.path);
      // Every so often, only the newest [keep] stay.
      if (++_writes % 50 == 1) unawaited(_prune(f.parent));
    } on Object {
      // Only a cache: losing it costs a request.
    }
  }

  /// How many answers stay (games and titles opened, lists): a few MB.
  static const keep = 400;
  int _writes = 0;

  Future<void> _prune(Directory dir) async {
    try {
      final files = [
        for (final e in await dir.list().toList())
          if (e is File) (e, (await e.stat()).modified),
      ];
      if (files.length <= keep) return;
      files.sort((a, b) => b.$2.compareTo(a.$2));
      for (final (f, _) in files.skip(keep)) {
        await f.delete();
      }
    } on Object {
      // Next time.
    }
  }
}

/// In memory: tests.
class MemoryPageStore implements PageStore {
  final entries = <String, ({DateTime at, String text})>{};
  DateTime Function() now = DateTime.now;

  @override
  Future<({DateTime at, String text})?> read(String key) async => entries[key];

  @override
  Future<void> write(String key, String text) async =>
      entries[key] = (at: now(), text: text);
}

/// [fetch]'s answer, but shown at once from [store] when a copy younger
/// than [keepFor] is there: the request still goes out, refreshes the copy
/// and reaches [onFresh] for the next time. Without a copy it waits for the
/// request; if that fails, any copy (however old) is better than nothing.
/// A copy [parse] can't read is ignored, and an answer it can't read is
/// never kept. One that isn't [whole] (kept before the answer had all it has
/// now) shows only when the request fails. One younger than [freshFor] is
/// the answer: nothing is asked, unless it isn't [settled] (it may have more
/// any day now); it shows at once all the same.
Future<T> keptAnswer<T>({
  required PageStore? store,
  required String key,
  required Future<String> Function() fetch,
  required T Function(String text) parse,
  void Function(T fresh)? onFresh,
  bool Function(String text)? whole,
  Duration keepFor = const Duration(days: 3),
  Duration? freshFor,
  bool Function(String text)? settled,
  DateTime Function() now = DateTime.now,
}) async {
  if (store == null) return parse(await fetch());
  T? read(String text) {
    try {
      return parse(text);
    } on Object {
      return null;
    }
  }

  if (freshFor != null) {
    final kept = await store.read(key);
    if (kept != null &&
        (whole == null || whole(kept.text)) &&
        (settled == null || settled(kept.text))) {
      final age = now().difference(kept.at);
      // One from the future (the phone's clock was changed) isn't young.
      if (!age.isNegative && age < freshFor) {
        final value = read(kept.text);
        if (value != null) return value;
      }
    }
  }
  // Asked before reading the copy: both at once.
  final fresh = fetch().then((text) {
    final value = parse(text);
    unawaited(store.write(key, text));
    return value;
  });
  // A failure before it's awaited below isn't an uncaught error.
  fresh.then<void>((_) {}, onError: (Object _) {});
  final saved = await store.read(key);
  final old = saved == null ? null : read(saved.text);
  if (old != null &&
      now().difference(saved!.at) < keepFor &&
      (whole == null || whole(saved.text))) {
    fresh.then((v) => onFresh?.call(v), onError: (Object _) {});
    return old;
  }
  try {
    return await fresh;
  } on Object {
    if (old != null) return old;
    rethrow;
  }
}
