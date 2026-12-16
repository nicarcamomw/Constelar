import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/game.dart';
import '../domain/sunny/movie.dart';
import '../presentation/state/library_providers.dart';
import '../presentation/state/movie_providers.dart';
import '../presentation/state/seron_providers.dart';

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
        genres: const ['RPG', 'Indie'],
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
          'drama',
          const ['accion', 'comedia', 'animacion'][i % 3],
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
  for (final g in await games.watchAll().first) {
    if (PerfSeed.game(g.id, g.title)) await games.delete(g.id);
  }
  for (final m in await movies.watchAll().first) {
    if (PerfSeed.movie(m.id, m.title)) await movies.delete(m.id);
  }
  await seron.forget({
    for (final e in await seron.watchEntries().first)
      if (PerfSeed.line(e.key, e.title)) e.key,
  });
}
