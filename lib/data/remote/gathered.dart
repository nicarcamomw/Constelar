import 'dart:async';
import 'dart:convert';

import '../local/page_store.dart';
import 'game_search_service.dart' show SearchFailed, SearchTrouble;

/// Small facts about many titles (how long each is, where it streams),
/// asked for one by one by whatever shows them: those asked for in the same
/// moment go to the server together, and what it says of each is kept on
/// the phone. Known from another day, a fact is there at once, and asked
/// again behind it once it's older than [freshFor].
class Gathered<T extends Object> {
  Gathered({
    required this.ask,
    required this.parse,
    required this.store,
    required this.name,
    required this.freshFor,
    required this.now,
  });

  /// What the server says of [keys] (at most [batch]): those it answers.
  final Future<Map<String, dynamic>> Function(List<String> keys) ask;

  /// Null for what can't be read.
  final T? Function(Object raw) parse;
  final PageStore? store;

  /// Where it's kept in the [store].
  final String name;
  final Duration freshFor;
  final DateTime Function() now;

  static const batch = 24;

  /// How many are kept: the newest.
  static const most = 1500;

  final _known = <String, Completer<T>>{};
  final _waiting = <String>[];
  Timer? _flush;

  /// What's on the phone: when each was heard, and what.
  final _kept = <String, (int, Object)>{};
  Future<void>? _read;

  /// Fails when nobody can say; asked again the next time then.
  Future<T> call(String key) {
    final known = _known[key];
    if (known != null) return known.future;
    final c = _known[key] = Completer<T>();
    if (store == null) {
      _queue(key);
    } else {
      unawaited(_fromPhone(key, c));
    }
    return c.future;
  }

  T? _parsed(Object raw) {
    try {
      return parse(raw);
    } on Object {
      return null;
    }
  }

  Future<void> _fromPhone(String key, Completer<T> c) async {
    await (_read ??= _load());
    if (_kept[key] case (final at, final raw)) {
      if (_parsed(raw) case final value?) {
        c.complete(value);
        final age = now().millisecondsSinceEpoch - at;
        if (age >= 0 && age < freshFor.inMilliseconds) return;
      }
    }
    _queue(key);
  }

  void _queue(String key) {
    _waiting.add(key);
    _flush ??= Timer(const Duration(milliseconds: 60), _ask);
  }

  Future<void> _ask() async {
    _flush = null;
    final keys = List.of(_waiting);
    _waiting.clear();
    await Future.wait([
      for (var i = 0; i < keys.length; i += batch)
        _askSome(keys.sublist(i, (i + batch).clamp(0, keys.length))),
    ]);
  }

  Future<void> _askSome(List<String> keys) async {
    var found = const <String, dynamic>{};
    Object error = const SearchFailed('no answer', SearchTrouble.server);
    try {
      found = await ask(keys);
    } on Object catch (e) {
      error = e;
    }
    final at = now().millisecondsSinceEpoch;
    var some = false;
    for (final k in keys) {
      final raw = found[k] as Object?;
      final value = raw == null ? null : _parsed(raw);
      final c = _known[k]!;
      if (value == null) {
        // Not answered this time: asked again next time it shows. What was
        // known of it already stays.
        if (c.isCompleted) continue;
        _known.remove(k);
        c.completeError(error);
        continue;
      }
      if (c.isCompleted) {
        _known[k] = Completer<T>()..complete(value);
      } else {
        c.complete(value);
      }
      some = true;
      _kept
        ..remove(k)
        ..[k] = (at, raw!);
    }
    if (some) await _save();
  }

  Future<void> _load() async {
    try {
      final text = (await store!.read(name))?.text;
      if (text == null) return;
      for (final MapEntry(:key, :value)
          in (jsonDecode(text) as Map<String, dynamic>).entries) {
        if (value case [final int at, final Object raw]) {
          _kept[key] = (at, raw);
        }
      }
    } on Object {
      // Only a cache: asked for again.
    }
  }

  /// One at a time: what comes while one is being written goes in the next.
  Future<void>? _saving;
  var _again = false;

  Future<void> _save() async {
    if (store == null) return;
    if (_saving != null) {
      _again = true;
      return;
    }
    do {
      _again = false;
      await (_saving = _write(store!));
    } while (_again);
    _saving = null;
  }

  Future<void> _write(PageStore store) async {
    // In the order they were heard: the oldest go.
    while (_kept.length > most) {
      _kept.remove(_kept.keys.first);
    }
    await store.write(
      name,
      jsonEncode({
        for (final MapEntry(:key, value: (at, raw)) in _kept.entries)
          key: [at, raw],
      }),
    );
  }
}
