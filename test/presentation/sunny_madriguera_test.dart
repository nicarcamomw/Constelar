import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/madriguera/madriguera_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_detail_screen.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// TMDB in miniature: a movie and a series share the number 1.
class FakeTmdb extends DemoMovieSearch {
  FakeTmdb();
  final asked = <TitleRef>[];

  static MovieResult r(int id, {bool series = false}) => MovieResult(
    id: id,
    title: series ? 'Serie $id' : 'Peli $id',
    isSeries: series,
    year: 2000 + id,
    genres: const ['drama'],
    rating: 80,
  );

  @override
  Future<List<MovieResult>> similar(int tmdbId, {bool series = false}) async {
    asked.add((id: tmdbId, series: series));
    return switch ((tmdbId, series)) {
      (1, false) => [r(1, series: true), r(2)],
      (1, true) => [r(3, series: true), r(1)],
      _ => const [],
    };
  }

  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) async =>
      r(tmdbId, series: series);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> frames(WidgetTester tester, [int n = 40]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Movie kept(int? tmdbId) => Movie(
    id: tmdbId == null ? 'a-mano' : Movie.idFor(tmdbId),
    tmdbId: tmdbId,
    title: 'Peli 1',
    year: 2001,
    status: MovieStatus.vista,
    addedAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  Future<FakeTmdb> pump(
    WidgetTester tester, {
    required String at,
    Movie? movie,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = FakeTmdb();
    final store = MemoryStore();
    if (movie != null) await store.movies.save(movie);
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(
          path: '/madriguera',
          builder: (_, s) => switch (s.extra) {
            final Movie m => MadrigueraScreen.fromMovie(m),
            final MovieResult r => MadrigueraScreen.fromMovieResult(r),
            _ =>
              movie == null
                  ? MadrigueraScreen.fromMovieResult(FakeTmdb.r(1))
                  : MadrigueraScreen.fromMovie(movie),
          },
        ),
        GoRoute(
          path: '/pelicula/:id',
          builder: (_, s) => MovieDetailScreen(
            id: Uri.decodeComponent(s.pathParameters['id']!),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          movieSearchServiceProvider.overrideWithValue(api),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await frames(tester);
    return api;
  }

  testWidgets('a movie opens its similar ones, series among them: the same '
      'number of each is not the same title', (tester) async {
    final api = await pump(tester, at: '/madriguera');
    expect(find.text('Serie 1'), findsWidgets);
    expect(find.text('Peli 2'), findsWidgets);
    expect(find.text('3 TÍTULOS'), findsOneWidget);
    expect(find.text('AÑADIR'), findsOneWidget);

    await tester.tapAt(
      tester.getCenter(find.text('Serie 1').first) - const Offset(0, 30),
    );
    await frames(tester);
    expect(api.asked, contains((id: 1, series: true)));
    expect(
      find.text('4 TÍTULOS'),
      findsOneWidget,
      reason: 'Serie 3 is new; Peli 1 was already there',
    );
    expect(find.text('PROFUNDIDAD 1'), findsOneWidget);
  });

  testWidgets('one of the library wears its status and opens its ficha', (
    tester,
  ) async {
    await pump(tester, at: '/madriguera', movie: kept(1));
    expect(find.textContaining('VISTA'), findsOneWidget);
    await tester.tap(find.text('TU TÍTULO'));
    await frames(tester);
    expect(find.byType(MovieDetailScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('one added by hand and not in TMDB says so', (tester) async {
    await pump(tester, at: '/madriguera', movie: kept(null));
    expect(find.text('No encontramos este título en TMDB'), findsOneWidget);
  });

  testWidgets('from its ficha, "Explorar" by the recommended ones', (
    tester,
  ) async {
    await pump(tester, at: '/pelicula/tmdb%3A1', movie: kept(1));
    final explore = find.text('Explorar');
    await tester.scrollUntilVisible(
      explore,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(explore);
    await frames(tester, 6);
    await tester.tap(explore);
    await frames(tester);
    expect(find.byType(MadrigueraScreen), findsOneWidget);
    expect(find.text('3 TÍTULOS'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
