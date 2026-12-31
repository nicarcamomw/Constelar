import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/game.dart';
import '../domain/logic/seron.dart';
import '../domain/repositories/game_repository.dart';
import '../domain/repositories/prefs_repository.dart';
import '../domain/repositories/seron_repository.dart';
import '../domain/usurpadores/requirement.dart';
import '../domain/usurpadores/usurpador_catalog.dart';
import '../domain/repositories/movie_repository.dart';
import '../domain/sunny/movie.dart';
import '../domain/sunny/solen.dart';
import '../presentation/state/library_providers.dart';
import '../presentation/state/movie_providers.dart';
import '../presentation/state/read_awake.dart';
import '../presentation/state/seron_providers.dart';
import '../presentation/state/sky_providers.dart';

/// Only in builds made to measure the app (--dart-define=PERF_LOG=true): a
/// library the size of a real one, so the screens are measured full.
Future<void> seedForPerf(ProviderContainer container) async {
  final now = DateTime.now();
  // Held, so the libraries filled here are the ones the screens read.
  container
    ..listen(gameRepositoryProvider, (_, _) {})
    ..listen(movieRepositoryProvider, (_, _) {});
  final games = container.read(gameRepositoryProvider);
  const statuses = GameStatus.values;
  for (var i = 0; i < 40; i++) {
    final at = now.subtract(Duration(hours: i * 7));
    final status = statuses[i % statuses.length];
    await games.save(
      Game(
        id: 'perf-$i',
        title: 'Mundo de prueba $i',
        status: status,
        addedAt: at,
        updatedAt: at,
        genres: [
          const ['RPG', 'Aventura', 'Metroidvania', 'Plataformas'][i % 7 % 4],
          'Indie',
        ],
        platform: 'PC',
        hours: i * 3.5,
        progress: (i * 7) % 100,
        rating: i % 6 == 0 ? null : i % 5 + 1,
        coverUrl:
            'https://images.igdb.com/igdb/image/upload/t_cover_big/perf$i.jpg',
        igdbId: 1000 + i,
        finishedAt: status.isStar ? at : null,
      ),
    );
  }
  final movies = container.read(movieRepositoryProvider);
  for (var i = 0; i < 40; i++) {
    final at = now.subtract(Duration(hours: i * 5));
    final series = i % 3 == 0;
    await movies.save(
      Movie(
        id: series ? 'tv:${9000 + i}' : 'tmdb:${9000 + i}',
        tmdbId: 9000 + i,
        isSeries: series,
        episodes: series ? 20 : null,
        episodesSeen: series ? i % 20 : 0,
        title: 'Película de prueba $i',
        year: 1990 + i,
        poster: '/perf$i.jpg',
        backdrop: '/perfwide$i.jpg',
        genres: [
          // Unevenly: the skies draw one orbit for each.
          const ['drama', 'terror', 'comedia', 'animacion'][i % 7 % 4],
          const ['accion', 'crimen', 'fantasia'][i % 3],
        ],
        runtime: 100 + i,
        status: MovieStatus.values[i % 3],
        rating: i % 4 == 0 ? null : i % 5 + 1,
        addedAt: at,
        updatedAt: at,
      ),
    );
  }
}

/// What only a measuring build puts in ([seedForPerf]): its worlds, its
/// movies and the ledger lines they earned. Known by their ids and their
/// names together, so nothing real is ever taken for one of them.
abstract final class PerfSeed {
  static final _game = RegExp(r'^perf-\d+$');
  static final _movie = RegExp(r'^(tmdb|tv):90[0-3]\d$');
  static final _worldKey = RegExp(r':igdb:10[0-3]\d$');
  static final _workKey = RegExp(r':(tmdb|tv):90[0-3]\d$');

  static bool game(String id, String? title) =>
      _game.hasMatch(id) && (title ?? '').startsWith('Mundo de prueba ');

  static bool movie(String id, String? title) =>
      _movie.hasMatch(id) && (title ?? '').startsWith('Película de prueba ');

  static bool line(String key, String title) =>
      (_worldKey.hasMatch(key) && title.startsWith('Mundo de prueba ')) ||
      (_workKey.hasMatch(key) && title.startsWith('Película de prueba '));
}

/// Takes out of this phone what a measuring build filled in by mistake:
/// its worlds, movies and ledger lines (the cloud's copy goes on the next
/// sync). Nothing else is touched; with nothing of it here, it only reads.
Future<void> purgePerfSeed(ProviderContainer container) async {
  final games = container.read(gameRepositoryProvider);
  final movies = container.read(movieRepositoryProvider);
  final seron = container.read(seronRepositoryProvider);
  var found = false;
  for (final g in await games.watchAll().first) {
    if (PerfSeed.game(g.id, g.title)) {
      await games.delete(g.id);
      found = true;
    }
  }
  for (final m in await movies.watchAll().first) {
    if (PerfSeed.movie(m.id, m.title)) {
      await movies.delete(m.id);
      found = true;
    }
  }
  final lines = {
    for (final e in await seron.watchEntries().first)
      if (PerfSeed.line(e.key, e.title)) e.key,
  };
  await seron.forget(lines);
  if (!found && lines.isEmpty) return;
  await revokeUnearned(
    games: games,
    movies: movies,
    seron: seron,
    trophies: container.read(trophyRepositoryProvider),
    prefs: container.read(prefsRepositoryProvider),
    at: container.read(clockProvider)(),
  );
}

/// [purgePerfSeed], only if what the app has read already shows there's
/// something of it: nothing is read again to find out there isn't, which is
/// almost always.
Future<void> purgePerfSeedIfAny(ProviderContainer c) async {
  final games = await c.readAwake(gamesProvider.future);
  final movies = await c.readAwake(moviesProvider.future);
  final lines = await c.readAwake(seronLedgerProvider.future);
  if (games.any((g) => PerfSeed.game(g.id, g.title)) ||
      movies.any((m) => PerfSeed.movie(m.id, m.title)) ||
      lines.any((e) => PerfSeed.line(e.key, e.title))) {
    await purgePerfSeed(c);
  }
}

/// The Usurpadores taken back by [revokeUnearned]: id, and when (ms). Kept
/// on this phone, so the cloud's copy isn't brought back (CloudSync).
const revokedTrophiesKey = 'trofeos_revocados';

Future<Map<String, int>> readRevoked(PrefsRepository prefs) async {
  try {
    final raw = await prefs.watch(revokedTrophiesKey).first;
    if (raw == null) return {};
    return {
      for (final MapEntry(:key, :value) in (jsonDecode(raw) as Map).entries)
        if (value is int) key as String: value,
    };
  } on FormatException {
    return {};
  }
}

/// Adds [more] to [revokedTrophiesKey], the latest date of each.
Future<void> markRevoked(PrefsRepository prefs, Map<String, int> more) async {
  if (more.isEmpty) return;
  final all = await readRevoked(prefs);
  for (final MapEntry(:key, :value) in more.entries) {
    all[key] = math.max(all[key] ?? 0, value);
  }
  await prefs.set(revokedTrophiesKey, jsonEncode(all));
}

/// Once the made-up library is gone: takes back the Usurpadores the real
/// one doesn't reach (they were won with it), and notes them. Those still
/// reached stay as they were; one reached again later is won again.
Future<Set<String>> revokeUnearned({
  required GameRepository games,
  required MovieRepository? movies,
  required SeronRepository seron,
  required TrophyRepository trophies,
  required PrefsRepository prefs,
  required DateTime at,
}) async {
  final library = await games.watchAll().first;
  final watched = await movies?.watchAll().first ?? const <Movie>[];
  final entries = await seron.watchEntries().first;
  int gathered({required bool solen}) => [
    for (final e in entries)
      if (e.source.isSolen == solen) e.amount,
  ].fold(0, (sum, n) => sum + n);
  final progress = ControllerProgress(
    seron: math.max(gathered(solen: false), SeronRules.of(library)),
    games: library,
    solen: math.max(gathered(solen: true), SolenRules.of(watched)),
    movies: watched,
  );
  final gone = {
    for (final t in await trophies.watchAll().first)
      if (UsurpadorCatalog.byId(t.id) case final u?
          when !u.isEarnable(progress))
        t.id,
  };
  if (gone.isEmpty) return gone;
  await trophies.forget(gone);
  await markRevoked(prefs, {
    for (final id in gone) id: at.millisecondsSinceEpoch,
  });
  return gone;
}
