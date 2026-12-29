import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/catalog/platform_family.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/explore/sunny_explore_screen.dart';
import 'package:constelar/presentation/screens/explore/tsuki_explore_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_grid.dart'
    show MovieTile;
import 'package:constelar/presentation/state/explore_providers.dart'
    show exploreSeenProvider;
import 'package:constelar/presentation/state/library_providers.dart'
    show clockProvider;
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/catalog.dart';
import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<ProviderContainer> _open(
  WidgetTester tester,
  String ambiente, {
  MovieSearchService? movies,
  // Taller, for the rows further down to be built.
  double tall = 900,
}) async {
  tester.view.physicalSize = Size(412, tall);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = MemoryStore();
  await store.prefs.set('language', 'es');
  await store.prefs.set('ambiente', ambiente);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...store.overrides,
        // A day with nothing to celebrate: no row before the first.
        clockProvider.overrideWithValue(() => DateTime(2026, 5, 20, 21)),
        if (movies != null)
          movieSearchServiceProvider.overrideWithValue(movies),
      ],
      child: const ConstelarApp(),
    ),
  );
  await _settle(tester, 30);
  return ProviderScope.containerOf(tester.element(find.byType(ConstelarApp)));
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('Explorar takes the place of Perfil; a row\'s "Ver todo" opens '
      'Buscar with its kind on', (tester) async {
    final c = await _open(tester, 'sunny', movies: RichMovies(), tall: 1600);
    await tester.tap(find.text('Explorar'));
    await _settle(tester, 20);
    expect(find.byType(SunnyExploreScreen), findsOneWidget);
    final row = find.byKey(const ValueKey('movies'));
    await tester.ensureVisible(row);
    await _settle(tester);
    expect(
      find.descendant(of: row, matching: find.text('Películas del momento')),
      findsOneWidget,
    );

    await tester.tap(find.descendant(of: row, matching: find.text('Ver todo')));
    await _settle(tester);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/buscar');
    expect(c.read(movieSearchKindProvider), SearchKind.movies);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('left alone on Inicio, Explorar asks for its rows out of sight, '
      'and waits while the screen is touched', (tester) async {
    final c = await _open(tester, 'sunny');
    expect(c.read(exploreSeenProvider), isFalse, reason: 'not as it opens');
    // A finger on the screen all along: not under it.
    final finger = await tester.startGesture(const Offset(200, 700));
    await _settle(tester, 120);
    expect(c.read(exploreSeenProvider), isFalse);
    await finger.up();
    await _settle(tester, 60);
    expect(c.read(exploreSeenProvider), isTrue);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/inicio');
    // Its rows are there on the very frame it's gone to.
    expect(
      find.text('Películas del momento', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(MovieTile, skipOffstage: false), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Tsuki\'s Explorar: "Ver todo" of this year\'s clears the '
      'filters in Buscar', (tester) async {
    final c = await _open(tester, 'tsuki');
    c.read(gameFiltersProvider.notifier).toggleFamily(PlatformFamily.pc);
    expect(c.read(gameFiltersProvider).isEmpty, isFalse);
    await tester.tap(find.text('Explorar'));
    await _settle(tester, 20);
    expect(find.byType(TsukiExploreScreen), findsOneWidget);

    await tester.tap(find.text('Ver todo').hitTestable().first);
    await _settle(tester);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/buscar');
    expect(c.read(gameFiltersProvider).isEmpty, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the animated films have a row, and the whole of it is in Buscar '
      'with a filter that can be taken off', (tester) async {
    final c = await _open(tester, 'sunny', movies: RichMovies());
    await tester.tap(find.text('Explorar'));
    await _settle(tester, 20);
    final row = find.byKey(const ValueKey('cartoons'));
    await tester.scrollUntilVisible(
      row,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SunnyExploreScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _settle(tester);
    expect(
      find.descendant(
        of: row,
        matching: find.text('Animadas: Disney, Pixar y más'),
      ),
      findsOneWidget,
    );
    for (final t in tester.widgetList<MovieTile>(
      find.descendant(of: row, matching: find.byType(MovieTile)),
    )) {
      expect(t.result.genres, contains('animacion'));
      expect(t.result.isSeries, isFalse);
    }

    await tester.ensureVisible(row);
    await _settle(tester);
    await tester.tap(
      find.descendant(of: row, matching: find.text('Ver todo')).first,
    );
    await _settle(tester);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/buscar');
    expect(c.read(movieFiltersProvider).cartoons, isTrue);
    expect(c.read(movieFiltersProvider).toQuery(), {'studios': 'animation'});
    expect(find.text('Disney, Pixar y más'), findsOneWidget);
    c.read(movieFiltersProvider.notifier).set(const MovieFilters());
    c.read(movieExploreGenreProvider.notifier).set(null);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('what is in the library is left out; what is kept from a row '
      'stays until the tab is left', (tester) async {
    final movies = RichMovies();
    final c = await _open(tester, 'sunny', movies: movies, tall: 1600);
    Finder tile(String title) => find.descendant(
      of: find.byType(SunnyExploreScreen),
      matching: find.byWidgetPredicate(
        (w) => w is MovieTile && w.result.title == title,
      ),
    );
    final repo = c.read(movieRepositoryProvider);
    Movie kept(MovieResult r) => Movie.fromResult(
      r,
      status: MovieStatus.porVer,
      now: DateTime(2026, 5, 1),
    );
    // Past the ones in the large cards.
    final week = await movies.trending(series: false);
    final [had, now, ...] = week.items.skip(4).toList();
    await repo.save(kept(had));
    await _settle(tester);

    await tester.tap(find.text('Explorar'));
    await _settle(tester, 20);
    expect(tile(had.title), findsNothing);
    expect(tile(now.title), findsWidgets);

    await repo.save(kept(now));
    await _settle(tester);
    expect(tile(now.title), findsWidgets, reason: 'not from under the finger');

    await tester.tap(find.text('Inicio'));
    await _settle(tester, 20);
    await tester.tap(find.text('Explorar'));
    await _settle(tester, 20);
    expect(tile(now.title), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
