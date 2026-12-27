import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/cloud_sync.dart' show CloudSync;
import '../../domain/repositories/prefs_repository.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

/// Words written in a sheet that was closed without saving them, by whose
/// they are (see `WordsController`). On the phone too: Android closing the
/// app halfway through a review doesn't take it. They go when the account
/// leaves the phone.
class WordsLeft {
  WordsLeft(this._prefs) {
    _turn = _read();
  }

  /// This many at most: past them, the oldest goes.
  static const most = 20;

  final PrefsRepository _prefs;

  /// The oldest first.
  final _words = <String, String>{};

  /// One write at a time, the first once what was kept has been read.
  late Future<void> _turn;

  /// Emptied before it was read: what the phone had is no longer theirs.
  var _emptied = false;

  /// Everything asked so far is on the phone.
  Future<void> get settled => _turn;

  Future<void> _read() async {
    try {
      final raw = await _prefs.watch(CloudSync.wordsKey).first;
      if (raw == null || raw.isEmpty || _emptied) return;
      final kept = {
        for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map).entries)
          if (value is String) '$key': value,
      };
      final since = {..._words};
      _words
        ..clear()
        ..addAll(kept)
        ..addAll(since);
    } catch (_) {
      // Not readable: as if nothing was left.
    }
  }

  void _write() {
    _turn = _turn.then((_) async {
      try {
        await (_words.isEmpty
            ? _prefs.remove(CloudSync.wordsKey)
            : _prefs.set(CloudSync.wordsKey, jsonEncode(_words)));
      } catch (_) {
        // Still here while the app is open.
      }
    });
  }

  String? operator [](String of) => _words[of];

  void keep(String of, String text) {
    if (_words[of] == text) return;
    _words
      ..remove(of)
      ..[of] = text;
    if (_words.length > most) _words.remove(_words.keys.first);
    _write();
  }

  void forget(String of) {
    if (_words.remove(of) != null) _write();
  }

  void clear() {
    _emptied = true;
    _words.clear();
    _write();
  }
}

final wordsLeftProvider = Provider<WordsLeft>(
  (ref) => WordsLeft(ref.watch(prefsRepositoryProvider)),
);
