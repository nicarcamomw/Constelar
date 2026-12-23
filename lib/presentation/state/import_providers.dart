import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/movie_search_service.dart';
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
  LetterboxdFilm film,
  MovieResult? result,
  Movie movie,
  bool kept,
  DateTime at,
});

/// Where an import from Letterboxd is.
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

  /// Films TMDB didn't know (or not surely): "Name (year)".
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

/// Brings a Letterboxd export into Sunny's library: each film looked up on
/// TMDB (by name and year), saved seen on its real days, with its stars and
/// review, or waiting if it was only in the watchlist. Films already in the
/// library only gain what they lacked; running it twice adds nothing.
///
/// It asks TMDB at an even pace, under what the backend allows a phone,
/// and waits and asks again when told to slow down. Saved in small
/// batches as it goes: stopped halfway, what came stays, and the next run
/// goes on from there. It lives with the app, not with a screen: leaving
/// the card doesn't stop it.
class LetterboxdImport extends Notifier<ImportProgress> {
  /// Saved together, so the library (and the cloud) take a few changes,
  /// not hundreds.
  static const batch = 30;

  /// Asked this many times before a film counts as missing.
  static const tries = 4;

  var _run = 0;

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
    final films = LetterboxdExport.parse(csvs)
      ..sort((a, b) {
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
    final byId = {for (final m in library) m.id: m};
    final byName = <String, Movie>{};
    for (final m in library) {
      if (m.isSeries) continue;
      for (final t in [m.title, ?m.originalTitle]) {
        byName[LetterboxdFilm.keyOf(t, m.year)] = m;
      }
    }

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
            : LetterboxdExport.toMovie(
                f.film,
                f.result,
                owned: current,
                now: f.at,
              );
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
        var owned = byName[LetterboxdFilm.keyOf(film.name, film.year)];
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
          if (r != null) owned = byId[Movie.idFor(r.id)];
        }
        if (owned == null && r == null) {
          missing.add(
            film.year == null ? film.name : '${film.name} (${film.year})',
          );
          shown = List.unmodifiable(missing);
        } else {
          final movie = LetterboxdExport.toMovie(
            film,
            r,
            owned: owned,
            now: now,
          );
          if (movie != null) {
            pending.add((
              film: film,
              result: r,
              movie: movie,
              kept: library.any((m) => m.id == movie.id),
              at: now,
            ));
            byId[movie.id] = movie;
            byName[film.key] = movie;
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
    LetterboxdFilm film,
    MovieSearchService search,
    int run,
  ) async {
    for (var i = 0; i < tries; i++) {
      if (run != _run) return (null, true);
      try {
        final page = await search.search(film.name, series: false);
        return (LetterboxdExport.pick(film, page.items), true);
      } on Object {
        if (i < tries - 1) {
          await Future<void>.delayed(ref.read(importBackoffProvider)(i));
        }
      }
    }
    return (null, false);
  }
}

final letterboxdImportProvider =
    NotifierProvider<LetterboxdImport, ImportProgress>(LetterboxdImport.new);

/// Between two questions to TMDB: about 90 a minute, under what the
/// backend allows one phone.
final importPaceProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 650),
);

/// How long to wait before asking TMDB again after the [n]th failure.
final importBackoffProvider = Provider<Duration Function(int n)>(
  (ref) => LetterboxdExport.backoff,
);
