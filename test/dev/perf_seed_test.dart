import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/data/repositories/boveda_repositories.dart';
import 'package:constelar/dev/perf_seed.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const uid = 'u1';
  final t0 = DateTime(2026, 11, 20, 10);

  Game game(String id, String title) => Game(
    id: id,
    title: title,
    status: GameStatus.jugando,
    addedAt: t0,
    updatedAt: t0,
  );
  Movie movie(String id, String title) => Movie(
    id: id,
    title: title,
    status: MovieStatus.vista,
    addedAt: t0,
    updatedAt: t0,
  );
  SeronEntry line(String key, String title) => SeronEntry(
    key: key,
    source: SeronSource.mundo,
    amount: 10,
    title: title,
    at: t0,
  );

  late MemoryGameRepository games;
  late MemoryMovieRepository movies;
  late MemorySeronRepository seron;

  setUp(() async {
    games = MemoryGameRepository();
    movies = MemoryMovieRepository();
    seron = MemorySeronRepository();
    await games.save(game('perf-3', 'Mundo de prueba 3'));
    await games.save(game('h', 'Hades'));
    // An id like the seed's but a real title: stays.
    await games.save(game('perf-9', 'Perfect Dark'));
    await movies.save(movie('tmdb:9003', 'Película de prueba 3'));
    await movies.save(movie('tmdb:129', 'El viaje de Chihiro'));
    await seron.weave([
      line('mundo:igdb:1003', 'Mundo de prueba 3'),
      line('mundo:tmdb:9003', 'Película de prueba 3'),
      line('mundo:igdb:113112', 'Hades'),
    ]);
  });

  test('purgePerfSeed takes out only what the seed put in', () async {
    final c = ProviderContainer(
      overrides: [
        gameRepositoryProvider.overrideWithValue(games),
        movieRepositoryProvider.overrideWithValue(movies),
        seronRepositoryProvider.overrideWithValue(seron),
      ],
    );
    addTearDown(c.dispose);
    await purgePerfSeed(c);
    expect((await games.watchAll().first).map((g) => g.id).toSet(), {
      'h',
      'perf-9',
    });
    expect((await movies.watchAll().first).map((m) => m.id), ['tmdb:129']);
    expect((await seron.watchEntries().first).map((e) => e.key), [
      'mundo:igdb:113112',
    ]);
  });

  test('a sync buries the seed in the cloud, and keeps the rest', () async {
    final cloud = MemoryCloudStore();
    final sync = CloudSync(
      games: games,
      seron: seron,
      trophies: MemoryTrophyRepository(),
      prefs: MemoryPrefsRepository(),
      store: cloud,
      now: () => t0,
      bovedas: MemoryBovedaRepository(),
      movies: movies,
    );
    // Another phone sent the seed up before.
    await sync.syncAll(uid);
    final fresh = MemoryGameRepository();
    final again = CloudSync(
      games: fresh,
      seron: MemorySeronRepository(),
      trophies: MemoryTrophyRepository(),
      prefs: MemoryPrefsRepository(),
      store: cloud,
      now: () => t0,
      bovedas: MemoryBovedaRepository(),
      movies: MemoryMovieRepository(),
    );
    await again.syncAll(uid);
    final g = cloud.data['$uid/games']!;
    expect(g['perf-3']!['deleted'], isTrue);
    expect(g['h']!['title'], 'Hades');
    expect(g['perf-9']!['title'], 'Perfect Dark');
    expect(cloud.data['$uid/movies']!['tmdb:9003']!['deleted'], isTrue);
    final ledger = cloud.data['$uid/seron']!.values
        .expand((d) => sync.seronFromDoc(d))
        .map((e) => e.key)
        .toList();
    expect(ledger, ['mundo:igdb:113112']);
    expect((await fresh.watchAll().first).map((g) => g.id).toSet(), {
      'h',
      'perf-9',
    });
    sync.stop();
    again.stop();
  });
}
