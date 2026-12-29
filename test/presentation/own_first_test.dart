import 'dart:async';

import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_search_screen.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/explore/explore_parts.dart';
import 'package:constelar/presentation/widgets/search/found_row.dart';
import 'package:constelar/presentation/widgets/search/own_found.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// How the network goes: answers, never does, or fails.
enum _Net { on, silent, off }

Future<T> _go<T>(_Net net, T answer) => switch (net) {
  _Net.on => Future.value(answer),
  _Net.silent => Completer<T>().future,
  _Net.off => Future.error(const _NoSignal()),
};

class _NoSignal implements Exception {
  const _NoSignal();
}

/// First the title asked for, then others; for "nolan", none named so.
List<String> _titles(String query) => [
  if (query != 'nolan') query[0].toUpperCase() + query.substring(1),
  for (var i = 0; i < 12; i++) 'Otra cosa $i',
];

class _Films extends DemoMovieSearch {
  const _Films(this.net);
  final _Net net;

  @override
  Future<ResultPage<MovieResult>> trending({bool? series, int page = 1}) =>
      Future.value(
        const ResultPage([MovieResult(id: 900, title: 'De la semana')]),
      );

  @override
  Future<ResultPage<MovieResult>> search(
    String query, {
    bool? series,
    int page = 1,
  }) => _go(
    net,
    ResultPage([
      for (final (i, t) in _titles(query).indexed)
        MovieResult(id: 500 + i, title: t, year: 2001),
    ]),
  );

  @override
  Future<ResultPage<MovieResult>> browse(
    String query, {
    String? genre,
    bool? series,
    required MovieFilters filters,
    int page = 1,
  }) => search(query);
}

class _Games extends DemoGameSearch {
  _Games(this.net);
  final _Net net;

  @override
  Future<List<GameResult>> trending() async => const [
    GameResult(id: 900, name: 'Del año'),
  ];

  @override
  Future<GamePage> browse(
    String query,
    GameFilters filters, {
    int offset = 0,
  }) => _go(
    net,
    GamePage([
      for (final (i, t) in _titles(query).indexed)
        GameResult(id: 500 + i, name: t, year: 2001),
    ]),
  );
}

Future<void> _settle(WidgetTester t, [int n = 14]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<ProviderContainer> _open(
  WidgetTester t,
  String world, {
  _Net net = _Net.on,
  Size size = const Size(412, 900),
  double letters = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = const FakeViewPadding(top: 32);
  t.platformDispatcher.textScaleFactorTestValue = letters;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final store = MemoryStore();
  await store.prefs.set('language', 'es');
  await store.prefs.set('ambiente', world);
  await meetTheFirstOfSunny(store);
  final at = DateTime(2026, 11, 20);
  for (final (i, title) in [
    'Las crónicas de Duna',
    'Duna',
    'Arrakis',
  ].indexed) {
    await store.games.save(
      Game(
        id: 'g$i',
        title: title,
        status: GameStatus.terminado,
        igdbId: 10 + i,
        addedAt: at,
        updatedAt: at,
      ),
    );
    await store.movies.save(
      Movie(
        id: 'tmdb:${10 + i}',
        tmdbId: 10 + i,
        title: title,
        isSeries: i == 0,
        status: MovieStatus.vista,
        directors: const ['Christopher Nolan'],
        addedAt: at,
        updatedAt: at,
      ),
    );
  }
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        ...store.overrides,
        movieSearchServiceProvider.overrideWithValue(_Films(net)),
        gameSearchServiceProvider.overrideWithValue(_Games(net)),
      ],
      child: const ConstelarApp(),
    ),
  );
  await _settle(t, 30);
  appRouter.go('/buscar');
  await _settle(t, 20);
  return ProviderScope.containerOf(t.element(find.byType(ConstelarApp)));
}

List<String>? _remembered(ProviderContainer c, String w) => c
    .read(
      w == 'sunny' ? movieRecentSearchesProvider : gameRecentSearchesProvider,
    )
    .value;

Future<void> _close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

Finder _in(String world, Finder f) => find.descendant(
  of: find.byType(world == 'sunny' ? MovieSearchScreen : SearchScreen),
  matching: f,
);

/// The names over the results, in order.
List<String> _own(WidgetTester t, String w) => [
  for (final chip in t.widgetList<FoundChip>(
    _in(
      w,
      find.descendant(
        of: find.byType(OwnFound),
        matching: find.byType(FoundChip),
      ),
    ),
  ))
    chip.name,
];

/// The names on wide cards.
List<String> _wide(WidgetTester t, String w) => [
  for (final c in t.widgetList<ExploreHeroCard>(
    _in(w, find.byType(ExploreHeroCard)),
  ))
    c.title,
];

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  for (final w in ['sunny', 'tsuki']) {
    group(w, () {
      Future<void> type(WidgetTester t, String words, [int n = 20]) async {
        await t.enterText(_in(w, find.byType(TextField)), words);
        await _settle(t, n);
      }

      testWidgets('theirs at each letter, with no answer yet; none once '
          'cleared', (t) async {
        await _open(t, w, net: _Net.silent);
        await type(t, 'd', 2);
        expect(_own(t, w), isEmpty);
        // Before the typing pause.
        await type(t, 'dun', 2);
        expect(_own(t, w), ['Duna', 'Las crónicas de Duna']);
        await type(t, 'arrak', 2);
        expect(_own(t, w), ['Arrakis']);
        await type(t, '');
        expect(_own(t, w), isEmpty);
        expect(t.takeException(), isNull);
        await _close(t);
      });

      testWidgets('theirs with no signal; opened from there, and '
          'remembered', (t) async {
        final c = await _open(t, w, net: _Net.off);
        await type(t, 'duna');
        expect(_own(t, w), ['Duna', 'Las crónicas de Duna']);
        await t.tap(_in(w, find.widgetWithText(FoundChip, 'Duna')).first);
        await _settle(t, 20);
        expect(
          appRouter.routerDelegate.currentConfiguration.last.matchedLocation,
          w == 'sunny' ? startsWith('/pelicula/') : '/juego/g1',
        );
        expect(_remembered(c, w), contains('duna'));
        expect(t.takeException(), isNull);
        await _close(t);
      });

      testWidgets('the one asked for on a wide card, once; other words with '
          'no such title, none', (t) async {
        await _open(t, w);
        expect(_wide(t, w), isEmpty);
        await type(t, 'matrix');
        expect(_wide(t, w), ['Matrix']);
        expect(
          _in(
            w,
            find.byWidgetPredicate((x) => x is Text && x.data == 'Matrix'),
          ),
          findsOneWidget,
        );
        await type(t, 'nolan');
        expect(_wide(t, w), isEmpty);
        await type(t, 'solaris');
        expect(_wide(t, w), ['Solaris']);
        await type(t, '');
        expect(
          _in(w, find.byType(ExploreHeroCard)).hitTestable(),
          findsNothing,
        );
        expect(t.takeException(), isNull);
        await _close(t);
      });

      testWidgets('the wide card opened: remembered', (t) async {
        final c = await _open(t, w);
        await type(t, 'matrix');
        await t.tap(_in(w, find.byType(ExploreHeroCard)));
        await _settle(t, 20);
        expect(_remembered(c, w), contains('matrix'));
        expect(t.takeException(), isNull);
        await _close(t);
      });

      testWidgets('a narrow phone with the largest letters', (t) async {
        await _open(t, w, size: const Size(320, 640), letters: 2);
        await type(t, 'duna');
        expect(_own(t, w), isNotEmpty);
        await type(t, 'una historia interminable de verdad');
        expect(_wide(t, w), hasLength(1));
        expect(t.takeException(), isNull);
        await _close(t);
      });
    });
  }

  testWidgets('Sunny: of the kind picked, and by who made them', (t) async {
    final c = await _open(t, 'sunny');
    Future<void> type(String words) async {
      await t.enterText(_in('sunny', find.byType(TextField)), words);
      await _settle(t, 20);
    }

    await type('nolan');
    expect(_own(t, 'sunny'), hasLength(3));
    await type('duna');
    final kind = c.read(movieSearchKindProvider.notifier);
    kind.set(SearchKind.series);
    await _settle(t);
    expect(_own(t, 'sunny'), ['Las crónicas de Duna']);
    kind.set(SearchKind.movies);
    await _settle(t);
    expect(_own(t, 'sunny'), ['Duna']);
    kind.set(SearchKind.people);
    await _settle(t);
    expect(_own(t, 'sunny'), isEmpty);
    expect(t.takeException(), isNull);
    await _close(t);
  });
}
