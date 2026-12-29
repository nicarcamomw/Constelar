import 'dart:async';
import 'dart:math' as math;

import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/release_day.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart'
    show ResultTile;
import 'package:constelar/presentation/screens/sunny/movies/movie_grid.dart'
    show MovieTile;
import 'package:constelar/presentation/state/explore_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart'
    show clockProvider, gamesProvider;
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_visuals.dart';
import 'package:constelar/presentation/widgets/explore/explore_parts.dart';
import 'package:constelar/presentation/widgets/explore/explore_shapes.dart';
import 'package:constelar/presentation/widgets/explore/surprise.dart';
import 'package:constelar/presentation/widgets/game/game_visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/catalog.dart';
import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _movies = [
  for (var i = 0; i < 4; i++)
    Movie(
      id: 'm$i',
      tmdbId: 900 + i,
      title: 'Mía $i',
      status: MovieStatus.vista,
      rating: 5,
      genres: const ['terror'],
      addedAt: DateTime(2026, 1, 1 + i),
      updatedAt: DateTime(2026, 1, 1 + i),
    ),
];
final _games = [
  for (var i = 0; i < 4; i++)
    Game(
      id: 'g$i',
      igdbId: 900 + i,
      title: 'Mío $i',
      status: GameStatus.terminado,
      rating: 5,
      genres: const ['RPG'],
      platform: 'Switch',
      addedAt: DateTime(2026, 1, 1 + i),
      updatedAt: DateTime(2026, 1, 1 + i),
    ),
];

Future<ProviderContainer> _open(
  WidgetTester tester,
  String ambiente, {
  RichMovies? movies,
  Size size = const Size(412, 900),
  double letters = 1,
  List<Override> more = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = letters;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final store = MemoryStore(
    games: MemoryGameRepository(_games),
    movies: MemoryMovieRepository(_movies),
  );
  await store.prefs.set('language', 'es');
  await store.prefs.set('ambiente', ambiente);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => catalogDay),
        movieSearchServiceProvider.overrideWithValue(movies ?? RichMovies()),
        gameSearchServiceProvider.overrideWithValue(RichGames()),
        surpriseLuckProvider.overrideWithValue(math.Random(4)),
        ...more,
      ],
      child: const ConstelarApp(),
    ),
  );
  await _settle(tester, 30);
  appRouter.go('/explorar');
  await _settle(tester, 25);
  return ProviderScope.containerOf(tester.element(find.byType(ConstelarApp)));
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Every title on the page, as its rows and cards have them.
List<String> _titles(WidgetTester tester) => [
  for (final w in tester.widgetList<MovieTile>(find.byType(MovieTile)))
    w.result.title,
  for (final w in tester.widgetList<ResultTile>(find.byType(ResultTile)))
    w.result.name,
  for (final w in tester.widgetList<ComingCard>(find.byType(ComingCard)))
    w.title,
  for (final w in tester.widgetList<ExploreHeroCard>(
    find.byType(ExploreHeroCard),
  ))
    w.title,
];

Finder _row(String id) => find.byKey(ValueKey(id));
Finder _in(String id, Finder what) =>
    find.descendant(of: _row(id), matching: what);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  for (final world in ['sunny', 'tsuki']) {
    testWidgets('$world: no title twice, the ranking whole and numbered, what '
        'comes with its days left', (tester) async {
      await _open(tester, world, size: const Size(3000, 5200));
      final titles = _titles(tester);
      expect(titles.length, greaterThan(60));
      final twice = [...titles];
      titles.toSet().forEach(twice.remove);
      expect(twice, isEmpty);

      final ranks = tester
          .widgetList<RankedTile>(find.byType(RankedTile))
          .toList();
      expect([for (final r in ranks) r.rank], [for (var i = 1; i < 11; i++) i]);
      expect(find.bySemanticsLabel(RegExp('^Número 10')), findsOneWidget);

      final coming = tester
          .widgetList<ComingCard>(find.byType(ComingCard))
          .toList();
      expect(coming.first.countdown, world == 'sunny' ? 'En 22 días' : 'Hoy');
      // Already out: not one of them.
      if (world == 'sunny') expect(titles, isNot(contains('soon 0')));

      // Three of theirs, and only the consoles they have.
      if (world == 'sunny') {
        expect(_row('streamer:2'), findsOneWidget);
        expect(find.text('Mía 0'), findsNothing);
      } else {
        expect(_row('family:nintendo'), findsOneWidget);
        expect(_row('family:xbox'), findsNothing);
      }
      expect(find.byType(LikedBanner), findsOneWidget);
      await _close(tester);
    });

    testWidgets(
      '$world: a large card is held to keep it, like the small ones',
      (tester) async {
        final c = await _open(tester, world);
        final card = find.byType(ExploreHeroCard).first;
        final name = tester.widget<ExploreHeroCard>(card).title;
        await tester.longPress(card);
        await _settle(tester, 6);
        // Let go beside them, the arc waits to be touched.
        await tester.tap(
          find
              .byIcon(
                world == 'sunny'
                    ? MovieStatus.porVer.icon
                    : GameStatus.pendiente.icon,
              )
              .last,
        );
        await _settle(tester);
        final kept = world == 'sunny'
            ? (c.read(moviesProvider).value ?? []).any((m) => m.title == name)
            : c.read(libraryByIgdbProvider).values.any((g) => g.title == name);
        expect(kept, isTrue);
        expect(
          tester.widget<ExploreHeroCard>(card).title,
          name,
          reason: 'not from under the finger',
        );
        expect(tester.widget<ExploreHeroCard>(card).mark, isNotNull);
        await _close(tester);
      },
    );

    testWidgets('$world: "Porque te gustó" opens what it starts from', (
      tester,
    ) async {
      await _open(tester, world, size: const Size(412, 3000));
      await tester.tap(find.byType(LikedBanner));
      await _settle(tester);
      final path =
          appRouter.routerDelegate.currentConfiguration.last.matchedLocation;
      expect(path, startsWith(world == 'sunny' ? '/pelicula/m' : '/juego/g'));
      await _close(tester);
    });

    testWidgets('$world: with the largest letters and on its side, all of it '
        'fits', (tester) async {
      await _open(tester, world, size: const Size(320, 4000), letters: 2);
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(320, 640);
      await _settle(tester);
      await tester.tap(find.byType(SurpriseDoor));
      await _settle(tester, 40);
      expect(find.text('Ver ficha'), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(892, 412);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await _close(tester);
    });

    testWidgets('$world: "Sorpréndeme" brings one they like, keeps it, and '
        'another', (tester) async {
      final c = await _open(tester, world);
      await tester.tap(find.byType(SurpriseDoor));
      await _settle(tester, 6);
      expect(find.text('Ver ficha'), findsNothing, reason: 'still falling');
      await _settle(tester, 30);
      expect(find.textContaining('De lo tuyo'), findsOneWidget);

      int had() => world == 'sunny'
          ? c.read(moviesProvider).value!.length
          : c.read(gamesProvider).value!.length;
      final before = had();
      final keep = world == 'sunny' ? 'Por ver' : 'Pendiente';
      await tester.tap(find.text(keep).last);
      await _settle(tester);
      expect(had(), before + 1);
      expect(
        find.descendant(
          of: find.byType(SurpriseScreen),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );

      final again = find.text(world == 'sunny' ? 'Otra' : 'Otro');
      await tester.tap(again);
      await _settle(tester, 8);
      expect(again, findsNothing);
      await _settle(tester, 30);
      expect(again, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SurpriseScreen),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsNothing,
        reason: 'another one, not kept yet',
      );

      await tester.tap(find.text('Ver ficha'));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }

  testWidgets('no signal: "Sorpréndeme" says so and tries again', (
    tester,
  ) async {
    final movies = RichMovies();
    await _open(tester, 'sunny', movies: movies);
    movies.broken = true;
    await tester.tap(find.byType(SurpriseDoor));
    await _settle(tester, 35);
    expect(find.text('Ver ficha'), findsNothing);
    movies.broken = false;
    await tester.tap(find.text('Reintentar').last);
    await _settle(tester, 35);
    expect(find.text('Ver ficha'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await _settle(tester);
    expect(find.byType(SurpriseScreen), findsNothing);
    await _close(tester);
  });

  testWidgets('pulled down, other titles come and the ranking stays; with no '
      'signal, what there was', (tester) async {
    final movies = RichMovies();
    final c = await _open(tester, 'sunny', movies: movies);
    String featured() => tester
        .widget<ExploreHeroCard>(find.byType(ExploreHeroCard).first)
        .title;
    Future<void> pull() async {
      await tester.timedDrag(
        find.byType(SurpriseDoor),
        const Offset(0, 220),
        const Duration(milliseconds: 300),
      );
      await _settle(tester, 30);
    }

    final was = featured();
    await tester.timedDrag(
      find.byType(SurpriseDoor),
      const Offset(0, 220),
      const Duration(milliseconds: 300),
    );
    // All along the change, one or the other is there to be seen.
    var crossed = false;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 32));
      final seen = [
        for (final f in tester.widgetList<FadeTransition>(
          find.descendant(
            of: find.byType(Renewed).first,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is FadeTransition &&
                  '${w.child.runtimeType}' == '_HeroPages',
            ),
          ),
        ))
          f.opacity.value,
      ];
      crossed |= seen.length == 2;
      expect(seen.any((o) => o > 0.6), isTrue, reason: 'a hole at $i: $seen');
    }
    expect(crossed, isTrue);
    expect(c.read(exploreRoundProvider), 1);
    expect(featured(), isNot(was));
    expect(movies.asked, contains('film p2'));
    expect(movies.asked, isNot(contains('week p2')));

    movies.broken = true;
    final now = featured();
    await pull();
    expect(featured(), now);
    expect(find.byType(SurpriseDoor), findsOneWidget);
    expect(
      find.text('No pude traer cosas nuevas. Revisa tu conexión.'),
      findsOneWidget,
    );
    await _settle(tester, 40);
    await _close(tester);
  });

  testWidgets('the services come late: nothing under them moves', (
    tester,
  ) async {
    final known = Completer<List<Streamer>>();
    await _open(
      tester,
      'sunny',
      size: const Size(412, 6000),
      more: [exploreStreamersProvider.overrideWith((_) => known.future)],
    );
    final before = tester.getTopLeft(_row('decade'));
    expect(_in('streamer:0', find.byType(MovieTile)), findsNothing);
    known.complete(const [
      Streamer(id: 1, name: 'Uno'),
      Streamer(id: 2, name: 'Dos'),
      Streamer(id: 3, name: 'Tres'),
    ]);
    await _settle(tester, 20);
    expect(_in('streamer:0', find.byType(MovieTile)), findsWidgets);
    expect(tester.getTopLeft(_row('decade')), before);
    await _close(tester);
  });

  test('a day to come: how long until it, or only what is known', () {
    final es = lookupAppLocalizations(const Locale('es'));
    Coming on(DateTime? d, {int? year, DatePrecision p = DatePrecision.day}) =>
        Coming(d, year: year, precision: p, now: catalogDay);
    expect(on(DateTime(2026, 5, 20)).countdown(es), 'Hoy');
    expect(on(DateTime(2026, 5, 21)).countdown(es), 'Mañana');
    expect(on(DateTime(2026, 5, 19)).gone, isTrue);
    // The last day of a quarter is "sometime in it".
    final quarter = on(DateTime(2026, 9, 30));
    expect(quarter.countdown(es), isNull);
    expect(quarter.line(es, catalogDay), isNot(contains('30')));
    expect(on(null, year: 2027).line(es, catalogDay), '2027');
    final sorted = [on(null), quarter, on(DateTime(2026, 6, 2))]
      ..sort((a, b) => a.compareTo(b));
    expect(sorted.map((c) => c.day?.month), [6, 9, null]);
  });
}
