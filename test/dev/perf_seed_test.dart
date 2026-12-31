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
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/state/sky_providers.dart';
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

  test('found in what the app has read, only what the seed put in is taken '
      'out', () async {
    final c = ProviderContainer(
      overrides: [
        gameRepositoryProvider.overrideWithValue(games),
        movieRepositoryProvider.overrideWithValue(movies),
        seronRepositoryProvider.overrideWithValue(seron),
        trophyRepositoryProvider.overrideWithValue(MemoryTrophyRepository()),
        prefsRepositoryProvider.overrideWithValue(MemoryPrefsRepository()),
      ],
    );
    addTearDown(c.dispose);
    await purgePerfSeedIfAny(c);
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

  group('Usurpadores won with the made-up library', () {
    // Real: one star and 600 Seron (kael: 500 + a star). Made up: 5000
    // more Seron and its hours (vulkan: 2000 + 50 h).
    Future<
      (
        MemoryGameRepository,
        MemorySeronRepository,
        MemoryTrophyRepository,
        MemoryPrefsRepository,
      )
    >
    phone({bool seed = true}) async {
      final games = MemoryGameRepository();
      final seron = MemorySeronRepository();
      await games.save(
        game('h', 'Hades').copyWith(status: GameStatus.terminado),
      );
      await seron.weave([
        SeronEntry(
          key: 'mundo:igdb:113112',
          source: SeronSource.mundo,
          amount: 600,
          title: 'Hades',
          at: t0,
        ),
      ]);
      if (seed) {
        await games.save(
          game('perf-1', 'Mundo de prueba 1').copyWith(hours: 300),
        );
        await seron.weave([
          SeronEntry(
            key: 'horas:igdb:1001',
            source: SeronSource.horas,
            amount: 5000,
            title: 'Mundo de prueba 1',
            at: t0,
          ),
        ]);
      }
      final trophies = MemoryTrophyRepository([
        EarnedTrophy(id: 'kael', earnedAt: t0),
        EarnedTrophy(id: 'vulkan', earnedAt: t0),
      ]);
      return (games, seron, trophies, MemoryPrefsRepository());
    }

    test('go with it; the ones the real library reaches stay', () async {
      final (games, seron, trophies, prefs) = await phone();
      final c = ProviderContainer(
        overrides: [
          gameRepositoryProvider.overrideWithValue(games),
          movieRepositoryProvider.overrideWithValue(MemoryMovieRepository()),
          seronRepositoryProvider.overrideWithValue(seron),
          trophyRepositoryProvider.overrideWithValue(trophies),
          prefsRepositoryProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(
            () => t0.add(const Duration(days: 1)),
          ),
        ],
      );
      addTearDown(c.dispose);
      await purgePerfSeed(c);
      expect((await trophies.watchAll().first).map((t) => t.id), ['kael']);
      expect((await readRevoked(prefs)).keys, ['vulkan']);
    });

    test('nothing is taken back without the made-up library', () async {
      final (games, seron, trophies, prefs) = await phone(seed: false);
      final c = ProviderContainer(
        overrides: [
          gameRepositoryProvider.overrideWithValue(games),
          movieRepositoryProvider.overrideWithValue(MemoryMovieRepository()),
          seronRepositoryProvider.overrideWithValue(seron),
          trophyRepositoryProvider.overrideWithValue(trophies),
          prefsRepositoryProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(c.dispose);
      await purgePerfSeed(c);
      expect((await trophies.watchAll().first).length, 2);
    });

    test('the cloud and the other phones let them go too', () async {
      final cloud = MemoryCloudStore();
      CloudSync syncOf(
        (
          MemoryGameRepository,
          MemorySeronRepository,
          MemoryTrophyRepository,
          MemoryPrefsRepository,
        )
        p,
      ) => CloudSync(
        games: p.$1,
        seron: p.$2,
        trophies: p.$3,
        prefs: p.$4,
        store: cloud,
        now: () => t0.add(const Duration(days: 1)),
        bovedas: MemoryBovedaRepository(),
        movies: MemoryMovieRepository(),
      );
      final a = await phone();
      final b = await phone(seed: false);
      final syncA = syncOf(a);
      final syncB = syncOf(b);
      // Both hold the trophies, and so does the cloud, made-up library too.
      await syncA.syncAll(uid);
      await syncB.syncAll(uid);
      // A sync now finds the made-up library in the cloud: out, and what
      // it won.
      await syncA.syncAll(uid);
      expect((await a.$3.watchAll().first).map((t) => t.id), ['kael']);
      expect(cloud.data['$uid/trophies']!['vulkan'], {
        'revokedAt': t0.add(const Duration(days: 1)).millisecondsSinceEpoch,
      });
      await syncB.syncAll(uid);
      expect((await b.$3.watchAll().first).map((t) => t.id), ['kael']);
      // And neither brings it back.
      await syncA.syncAll(uid);
      expect((await a.$3.watchAll().first).map((t) => t.id), ['kael']);
      expect(cloud.data['$uid/trophies']!['vulkan']!['earnedAt'], isNull);
      syncA.stop();
      syncB.stop();
    });
  });
}
