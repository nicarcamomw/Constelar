import 'dart:math' as math;

import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart'
    show ResultTile;
import 'package:constelar/presentation/screens/sunny/movies/movie_grid.dart'
    show MovieTile;
import 'package:constelar/presentation/state/explore_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart'
    show clockProvider;
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/explore/explore_parts.dart';
import 'package:constelar/presentation/widgets/explore/explore_shapes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'catalog.dart';
import 'memory_store.dart';

Future<void> settle(WidgetTester tester, [int frames = 14]) async {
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

Future<ProviderContainer> openExplore(
  WidgetTester tester,
  String ambiente, {
  RichMovies? movies,
  RichGames? games,
  Size size = const Size(412, 900),
  double letters = 1,
  List<Override> more = const [],
  DateTime? now,
  Map<String, String> prefs = const {},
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
  for (final MapEntry(:key, :value) in prefs.entries) {
    await store.prefs.set(key, value);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now ?? catalogDay),
        movieSearchServiceProvider.overrideWithValue(movies ?? RichMovies()),
        gameSearchServiceProvider.overrideWithValue(games ?? RichGames()),
        surpriseLuckProvider.overrideWithValue(math.Random(4)),
        ...more,
      ],
      child: const ConstelarApp(),
    ),
  );
  await settle(tester, 30);
  appRouter.go('/explorar');
  await settle(tester, 25);
  return ProviderScope.containerOf(tester.element(find.byType(ConstelarApp)));
}

Future<void> closeExplore(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Every title on the page, as its rows and cards have them.
List<String> titlesShown(WidgetTester tester) => [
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

Finder rowOf(String id) => find.byKey(ValueKey(id));
Finder inRow(String id, Finder what) =>
    find.descendant(of: rowOf(id), matching: what);
