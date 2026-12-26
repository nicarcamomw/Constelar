import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/movie_search_service.dart';
import '../../domain/sunny/imdb.dart';
import '../../domain/sunny/imported_title.dart';
import '../../domain/sunny/letterboxd.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_result.dart';
import 'library_providers.dart' show clockProvider;
import 'movie_providers.dart';

enum ImportPhase {
  idle,
  matching,
  done,

  /// The file held no films.
  failed,

  /// TMDB couldn't be reached, film after film: stopped (what came stays).
  offline,
}

/// A film found, waiting to be saved: [movie] as it stood then; [kept], it
/// was in the library before the import.
typedef _Found = ({
  ImportedTitle film,
  MovieResult? result,
  Movie movie,
  bool kept,
  DateTime at,
});

List<ImportedTitle> _read(Map<String, String> csvs) => [
  ...LetterboxdExport.parse(csvs),
  ...ImdbExport.parse(csvs.values),
];

/// Where an import from another app is.
class ImportProgress {
  const ImportProgress({
    this.phase = ImportPhase.idle,
    this.total = 0,
    this.looked = 0,
    this.added = 0,
    this.updated = 0,
    this.missing = const [],
  });

  final ImportPhase phase;

  /// Films in the export, and how many have been looked for so far.
  final int total, looked;

  /// New in the library, and already there but given more (days seen,
  /// stars, a review).
  final int added, updated;

  /// What TMDB didn't know (or not surely): "Name (year)".
  final List<String> missing;

  bool get running => phase == ImportPhase.matching;
  double get fraction => total == 0 ? 0 : looked / total;

  ImportProgress copyWith({
    ImportPhase? phase,
    int? total,
    int? looked,
    int? added,
    int? updated,
    List<String>? missing,
  }) => ImportProgress(
    phase: phase ?? this.phase,
    total: total ?? this.total,
    looked: looked ?? this.looked,
    added: added ?? this.added,
    updated: updated ?? this.updated,
    missing: missing ?? this.missing,
  );
}

/// Brings a Letterboxd or IMDb export into Sunny's library: each title
/// looked up on TMDB (by IMDb's id, or by name and year), saved seen on its
/// real days, with its stars and review, or waiting if it was only in the
/// watchlist. What's already in the library only gains what it lacked;
/// running it twice adds nothing.
///
/// It asks TMDB at an even pace, under what the backend allows a phone,
/// and waits and asks again when told to slow down. Saved in small
/// batches as it goes: stopped halfway, what came stays, and the next run
/// goes on from there. It lives with the app, not with a screen: leaving
/// the card doesn't stop it.
class TitlesImport extends Notifier<ImportProgress> {
  /// Saved together, so the library (and the cloud) take a few changes,
  /// not hundreds.
  static const batch = 30;

  /// Asked this many times before a film counts as missing.
  static const tries = 4;

  var _run = 0;

  /// Whether the backend finds a title by IMDb's id.
  var _byImdb = true;

  @override
  ImportProgress build() => const ImportProgress();

  /// Stops after the film being looked for (what came stays).
  void cancel() {
    _run++;
    if (state.running) state = state.copyWith(phase: ImportPhase.done);
  }

  /// Back to the start, to import another file.
  void reset() {
    if (!state.running) state = const ImportProgress();
  }

  /// Imports the films of [csvs] (file name → its text).
  Future<void> start(Map<String, String> csvs) async {
    if (state.running) return;
    final run = ++_run;
    _byImdb = true;
    state = const ImportProgress(phase: ImportPhase.matching);
    final List<ImportedTitle> films;
    try {
      // Years of films are read apart, so the screen doesn't stop for it.
      final long = csvs.values.fold(0, (n, csv) => n + csv.length) > 200000;
      films = long ? await compute(_read, csvs) : _read(csvs);
    } on Object {
      if (run == _run) state = const ImportProgress(phase: ImportPhase.failed);
      return;
    }
    if (run != _run) return;
    films.sort((a, b) {
      // The seen first, then the watchlist: what matters most comes
      // first if it stops halfway.
      if (a.seen != b.seen) return a.seen ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    if (films.isEmpty) {
      state = const ImportProgress(phase: ImportPhase.failed);
      return;
    }
    state = ImportProgress(phase: ImportPhase.matching, total: films.length);

    final repo = ref.read(movieRepositoryProvider);
    final search = ref.read(movieSearchServiceProvider);
    final pace = ref.read(importPaceProvider);
    final library = await repo.watchAll().first;
    final byId = <String, Movie>{};
    final byName = <String, Movie>{};
    final byImdb = <String, Movie>{};
    void know(Movie m) {
      byId[m.id] = m;
      if (m.imdbId case final id?) byImdb[id] = m;
      for (final t in [m.title, ?m.originalTitle]) {
        byName[ImportedTitle.keyOf(t, m.year, isSeries: m.isSeries)] = m;
      }
    }

    library.forEach(know);
    final before = {...byId.keys};

    final pending = <_Found>[];
    // On the library as it is when they're saved, not as it was when the
    // import began: what the Controller changes meanwhile (a rating, a
    // title let go) stays as they left it.
    Future<void> flush() async {
      if (pending.isEmpty) return;
      final found = [...pending];
      pending.clear();
      final now = {for (final m in await repo.watchAll().first) m.id: m};
      final out = <String, Movie>{};
      for (final f in found) {
        final id = f.movie.id;
        final current = out[id] ?? now[id];
        if (current == null && f.kept) continue;
        final movie = current == null
            ? f.movie
            : f.film.toMovie(f.result, owned: current, now: f.at);
        if (movie != null) out[id] = movie;
      }
      if (out.isNotEmpty) await repo.saveAll(out.values.toList());
    }

    var added = 0, updated = 0, lostInRow = 0;
    final missing = <String>[];
    var shown = const <String>[];
    var asked = DateTime.fromMillisecondsSinceEpoch(0);
    try {
      for (final film in films) {
        if (run != _run) break;
        final now = ref.read(clockProvider)();
        var owned =
            byImdb[film.imdbId] ??
            film.keys
                .map((k) => byName[k])
                .nonNulls
                // Two of one name and year: each its own, if IMDb says so.
                .where(
                  (m) =>
                      m.imdbId == null ||
                      film.imdbId == null ||
                      m.imdbId == film.imdbId,
                )
                .firstOrNull;
        MovieResult? r;
        if (owned == null) {
          final wait = asked.add(pace).difference(DateTime.now());
          if (wait > Duration.zero) await Future<void>.delayed(wait);
          if (run != _run) break;
          asked = DateTime.now();
          final (found, reached) = await _find(film, search, run);
          if (run != _run) break;
          if (!reached) {
            // Not missing: unasked. Three in a row, and it's the network.
            if (++lostInRow >= 3) {
              await flush();
              state = state.copyWith(phase: ImportPhase.offline);
              return;
            }
            state = state.copyWith(looked: state.looked + 1);
            continue;
          }
          lostInRow = 0;
          r = found;
          if (r != null) owned = byId[Movie.idFor(r.id, series: r.isSeries)];
        }
        if (owned == null && r == null) {
          missing.add(film.label);
          shown = List.unmodifiable(missing);
        } else {
          final movie = film.toMovie(r, owned: owned, now: now);
          if (movie != null) {
            pending.add((
              film: film,
              result: r,
              movie: movie,
              kept: before.contains(movie.id),
              at: now,
            ));
            know(movie);
            for (final k in film.keys) {
              byName[k] = movie;
            }
            if (owned == null) {
              added++;
            } else {
              updated++;
            }
          }
        }
        if (pending.length >= batch) await flush();
        state = state.copyWith(
          looked: state.looked + 1,
          added: added,
          updated: updated,
          missing: shown,
        );
      }
      await flush();
      if (run == _run) state = state.copyWith(phase: ImportPhase.done);
    } on Object {
      await flush().catchError((Object _) {});
      if (run == _run) state = state.copyWith(phase: ImportPhase.failed);
    }
  }

  /// [film] on TMDB, asking again after a refusal (too fast, or the
  /// network), waiting longer each time. Null when it isn't there, or not
  /// surely.
  /// [reached] false when TMDB never answered.
  Future<(MovieResult?, bool reached)> _find(
    ImportedTitle film,
    MovieSearchService search,
    int run,
  ) async {
    for (var i = 0; i < tries; i++) {
      if (run != _run) return (null, true);
      try {
        if (film.imdbId case final id? when _byImdb) {
          try {
            final found = await search.byImdb(id);
            if (found != null) return (found, true);
          } on SearchFailed catch (e) {
            if (e.reason != 'http 404') rethrow;
            // A backend from before it could be asked: by name, then.
            _byImdb = false;
          }
        }
        final page = await search.search(film.name, series: film.isSeries);
        return (film.pick(page.items), true);
      } on Object {
        if (i < tries - 1) {
          await Future<void>.delayed(ref.read(importBackoffProvider)(i));
        }
      }
    }
    return (null, false);
  }
}

final titlesImportProvider = NotifierProvider<TitlesImport, ImportProgress>(
  TitlesImport.new,
);

/// Between two questions to TMDB: about 90 a minute, under what the
/// backend allows one phone.
final importPaceProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 650),
);

/// How long to wait before asking TMDB again after the [n]th failure.
final importBackoffProvider = Provider<Duration Function(int n)>(
  (ref) =>
      (n) => Duration(seconds: math.min(30, 2 * (1 << math.min(n, 4)))),
);
