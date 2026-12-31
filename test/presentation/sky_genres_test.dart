import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sky/sky_map.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/sun_map.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sky/sky_screen.dart';
import 'package:constelar/presentation/screens/sunny/sun_sky_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:constelar/presentation/widgets/sky/asobi_sky.dart';
import 'package:constelar/presentation/widgets/sky/sky_genres.dart';
import 'package:constelar/presentation/widgets/sky/sun_orbits.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  final t = DateTime(2026, 11);

  Movie movie(int k, String genre, {double? rating}) => Movie(
    id: 'm$k',
    title: 'Título $k',
    status: MovieStatus.vista,
    genres: [genre],
    runtime: 120,
    rating: rating,
    viewings: [t],
    addedAt: t.add(Duration(days: k)),
    updatedAt: t,
  );

  Game game(String id, String genre) => Game(
    id: id,
    title: id,
    status: GameStatus.terminado,
    genres: [genre],
    hours: 10,
    addedAt: t,
    updatedAt: t,
  );

  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<ProviderContainer> pump(
    WidgetTester tester,
    MemoryStore store,
    Widget screen,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => screen),
        GoRoute(path: '/biblioteca', builder: (_, _) => const Text('biblio')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await frames(tester);
    return ProviderScope.containerOf(tester.element(find.byWidget(screen)));
  }

  Matrix4 viewOf(WidgetTester tester) => tester
      .widget<InteractiveViewer>(find.byType(InteractiveViewer))
      .transformationController!
      .value;

  testWidgets("a genre of Sunny's sky: its card, and all of it in Biblioteca", (
    tester,
  ) async {
    final store = MemoryStore();
    final movies = [
      movie(1, 'drama', rating: 4),
      movie(2, 'drama', rating: 5),
      movie(3, 'drama'),
      movie(4, 'terror'),
    ];
    for (final m in movies) {
      await store.movies.save(m);
    }
    final c = await pump(tester, store, const SunSkyScreen());
    c.read(movieQueryProvider.notifier)
      ..setStatus(MovieStatus.abandonada)
      ..setSeries(true);
    final whole = viewOf(tester);
    await tester.tap(find.widgetWithText(GlassChip, 'Drama'));
    await frames(tester);
    expect(find.byType(SkyGenreCard), findsOneWidget);
    expect(find.text('3 brasas'), findsOneWidget);
    expect(find.text('6\u00a0h'), findsOneWidget);
    expect(find.text('4,5'), findsOneWidget);
    expect(viewOf(tester), isNot(whole), reason: 'it flies closer');

    await tester.tap(find.byTooltip('Cerrar'));
    await frames(tester);
    expect(find.byType(SkyGenreCard), findsNothing);
    expect(viewOf(tester), whole);

    // The ring itself, up in the sky, where it has no title.
    final orbit = SunMap.of(movies).orbits.last;
    await tester.tapAt(
      MatrixUtils.transformPoint(
        whole,
        SunMap.center + Offset.fromDirection(orbit.labelAngle, orbit.radius),
      ),
    );
    await frames(tester);
    expect(find.text('1 brasa'), findsOneWidget);
    await tester.tap(find.text('Ver en Biblioteca'));
    await frames(tester);
    expect(find.text('biblio'), findsOneWidget);
    final query = c.read(movieQueryProvider);
    expect(query.genres, {'terror'});
    expect((query.status, query.series), (null, null));
  });

  testWidgets("a constellation of Tsuki's sky, the same", (tester) async {
    final games = [
      game('Ori', 'Metroidvania'),
      game('Hollow Knight', 'Metroidvania'),
      game('Celeste', 'Plataformas'),
    ];
    final c = await pump(
      tester,
      MemoryStore(games: MemoryGameRepository(games)),
      const SkyScreen(),
    );
    await tester.tap(find.widgetWithText(GlassChip, 'Metroidvania'));
    await frames(tester);
    expect(find.text('2 estrellas'), findsOneWidget);
    expect(find.text('20\u00a0h'), findsOneWidget);
    // Far from any constellation: the whole sky again.
    expect(SkyMap.of(games).constellationAt(const Offset(20, 20)), isNull);
    await tester.tap(find.text('Ver en Biblioteca'));
    await frames(tester);
    expect(c.read(libraryQueryProvider).search, 'Metroidvania');
  });

  test("a constellation's name is not written over another's stars", () {
    final l = lookupAppLocalizations(const Locale('es'));
    var k = 0;
    final map = SkyMap.of([
      for (final (genre, count) in [
        ('Terror', 14),
        ('Acción', 13),
        ('Aventura', 13),
        ('RPG', 13),
        ('Indie', 10),
        ('Estrategia', 9),
        ('Plataformas', 8),
      ])
        for (var i = 0; i < count; i++) game('g${k++}', genre),
    ]);
    // As small as a phone shows all of it, and nearer.
    const whole = 0.27;
    for (final scale in [whole, 0.5, 1.0]) {
      for (final c in map.constellations) {
        for (final s in c.stars) {
          final named = NamesPainter.namedAt(
            map,
            l,
            s.position,
            scale: scale,
            whole: whole,
            slop: 0,
          );
          expect(
            named == null || named == c,
            isTrue,
            reason: '${named?.genre} over a star of ${c.genre} at $scale',
          );
        }
      }
    }
  });

  testWidgets('the skies on Perfil take the whole of their card', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 300,
            // As the cards on Perfil lay them: free to choose their width.
            child: Column(
              children: [
                SizedBox(
                  height: 170,
                  child: ClipRRect(
                    child: SkyThumbnail(map: SkyMap.of([game('a', 'RPG')])),
                  ),
                ),
                SizedBox(
                  height: 170,
                  child: ClipRRect(
                    child: SunSkyThumbnail(map: SunMap.of([movie(1, 'drama')])),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(SkyThumbnail)), const Size(300, 170));
    expect(tester.getSize(find.byType(SunSkyThumbnail)), const Size(300, 170));
  });
}
