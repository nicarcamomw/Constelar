import 'package:constelar/main.dart';
import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/domain/stats/metas.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  Movie film(String id, DateTime at, {bool seen = false}) => Movie(
    id: id,
    title: id,
    runtime: 100,
    status: seen ? MovieStatus.vista : MovieStatus.porVer,
    viewings: [if (seen) at],
    addedAt: at,
    updatedAt: at,
  );

  Future<void> frames(WidgetTester tester, [int n = 12]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<MemoryStore> open(
    WidgetTester tester, {
    required DateTime now,
    required List<Movie> movies,
    Metas? metas,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await meetTheFirstOfSunny(store);
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    if (metas != null) {
      await store.prefs.set(CloudSync.metasKey, metas.encode());
    }
    await store.movies.saveAll(movies);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: const ConstelarApp(),
      ),
    );
    await frames(tester, 25);
    return store;
  }

  Future<Metas> saved(MemoryStore store) async =>
      Metas.parse(await store.prefs.watch(CloudSync.metasKey).first);

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('at the turn of the year Inicio asks; a goal is set, changed '
      'and taken off', (tester) async {
    final now = DateTime(2026, 12, 25, 18);
    final store = await open(
      tester,
      now: now,
      movies: [film('Elf', now, seen: true)],
    );
    await tester.tap(find.text('¿Qué quieres lograr en 2027?'));
    await frames(tester);
    expect(find.text('Metas'), findsOneWidget);
    await tester.tap(find.text('Películas vistas'));
    await frames(tester);
    // What the year before had, to aim by.
    expect(find.text('En 2026: 1'), findsOneWidget);
    await tester.tap(find.text('52'));
    await frames(tester, 3);
    await tester.tap(find.byTooltip('Más'));
    await frames(tester, 3);
    expect(find.text('5 al mes'), findsOneWidget);
    await tester.tap(find.text('Poner meta').last);
    await frames(tester);
    expect((await saved(store)).all, [
      const Meta(2027, MetaKind.peliculas, 53),
    ]);
    expect(find.text('0 de 53'), findsOneWidget);
    expect(find.text('Empieza el 1 de enero'), findsOneWidget);

    // Back on Inicio, the goal is there and it asks no more.
    appRouter.pop();
    await frames(tester);
    expect(find.text('¿Qué quieres lograr en 2027?'), findsNothing);
    expect(find.text('METAS DE 2027'), findsOneWidget);

    await tester.tap(find.text('0 de 53'));
    await frames(tester);
    await tester.tap(find.text('Películas vistas'));
    await frames(tester);
    await tester.tap(find.text('Quitar meta'));
    await frames(tester);
    expect((await saved(store)).isEmpty, isTrue);
    await close(tester);
  });

  testWidgets('the invitation swiped away stays away', (tester) async {
    final now = DateTime(2027, 1, 3, 18);
    final store = await open(
      tester,
      now: now,
      movies: [film('Elf', now, seen: true)],
    );
    final ask = find.text('¿Qué quieres lograr en 2027?');
    await tester.drag(ask, const Offset(500, 0));
    await frames(tester);
    expect(ask, findsNothing);
    expect(await store.prefs.watch('metas_invitacion').first, '2027');
    await close(tester);
  });

  testWidgets('a goal reached is told once', (tester) async {
    final now = DateTime(2027, 6, 1, 18);
    final wait = film('Dune', now);
    final store = await open(
      tester,
      now: now,
      movies: [film('Elf', now, seen: true), wait],
      metas: const Metas().withMeta(const Meta(2027, MetaKind.peliculas, 2)),
    );
    expect(find.text('1 de 2'), findsOneWidget);
    expect(find.textContaining('Meta cumplida'), findsNothing);
    await store.movies.save(wait.withStatus(MovieStatus.vista, now));
    var times = 0, there = false;
    for (var i = 0; i < 140; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final now = find
          .text('Meta cumplida · Películas vistas: 2')
          .evaluate()
          .isNotEmpty;
      if (now && !there) times++;
      there = now;
    }
    expect(times, 1);
    expect((await saved(store)).all.single.told, isTrue);
    expect(find.text('2 de 2'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a goal set anew after it was told is told anew', (tester) async {
    final now = DateTime(2027, 6, 1, 18);
    const goal = Meta(2027, MetaKind.peliculas, 2);
    final wait = film('Dune', now);
    final seen = wait.withStatus(MovieStatus.vista, now);
    final store = await open(
      tester,
      now: now,
      movies: [film('Elf', now, seen: true), wait],
      metas: const Metas().withMeta(goal),
    );
    await store.movies.save(seen);
    await frames(tester);
    expect((await saved(store)).all.single.told, isTrue);
    // Unseen again, the goal taken away and set once more.
    await store.movies.save(wait);
    await store.prefs.set(CloudSync.metasKey, const Metas().encode());
    await frames(tester);
    await store.prefs.set(
      CloudSync.metasKey,
      const Metas().withMeta(goal).encode(),
    );
    await frames(tester);
    await store.movies.save(seen);
    await frames(tester);
    expect((await saved(store)).all.single.told, isTrue);
    await tester.pump(const Duration(seconds: 15));
    await close(tester);
  });
}
