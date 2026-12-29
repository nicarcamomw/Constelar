import 'package:constelar/main.dart';
import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/domain/sunny/people_search.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_search_screen.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/search/people_found.dart';
import 'package:constelar/presentation/widgets/search/recent_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

const _nolan = PersonResult(
  id: 525,
  name: 'Christopher Nolan',
  department: 'directing',
  photo: '/n.jpg',
);

/// Plenty of titles for any words but "zz…", whose people are Nolan and
/// others no one asked for.
class _Films extends DemoMovieSearch {
  const _Films();

  static ResultPage<MovieResult> _page(
    String of,
    int page, {
    List<PersonResult> people = const [],
  }) => ResultPage(
    [
      for (var i = 0; i < 20; i++)
        MovieResult(
          id: of.hashCode % 9999 * 1000 + page * 20 + i,
          title: '$of ${page * 20 + i}',
        ),
    ],
    page: page,
    totalPages: 9,
    people: people,
  );

  @override
  Future<ResultPage<MovieResult>> trending({
    bool? series,
    int page = 1,
  }) async => _page('Semana', page);

  @override
  Future<ResultPage<MovieResult>> search(
    String query, {
    bool? series,
    int page = 1,
  }) async => query.startsWith('zz')
      ? const ResultPage([])
      : _page(
          query,
          page,
          people: series != null || page > 1
              ? const []
              : const [
                  _nolan,
                  PersonResult(id: 2, name: 'Nolan Nadie'),
                  PersonResult(id: 3, name: 'Otra Gente', photo: '/o.jpg'),
                ],
        );

  @override
  Future<ResultPage<MovieResult>> browse(
    String query, {
    String? genre,
    bool? series,
    required MovieFilters filters,
    int page = 1,
  }) async =>
      query.startsWith('zz') ? const ResultPage([]) : _page('Filtro', page);

  @override
  Future<ResultPage<PersonResult>> people(String query, {int page = 1}) async =>
      ResultPage([if (query.contains('nolan')) _nolan]);
}

class _Games extends DemoGameSearch {
  @override
  Future<List<GameResult>> trending() async => [
    for (var i = 0; i < 24; i++) GameResult(id: i + 1, name: 'Año $i'),
  ];

  @override
  Future<GamePage> browse(
    String query,
    GameFilters filters, {
    int offset = 0,
  }) async => query.startsWith('zz')
      ? const GamePage([])
      : GamePage([
          for (var i = 0; i < 24; i++)
            GameResult(
              id: query.hashCode % 9999 * 1000 + offset + i,
              name: '$query ${offset + i}',
            ),
        ], next: offset + 24);
}

Future<void> _settle(WidgetTester t, [int n = 14]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<ProviderContainer> _open(
  WidgetTester t,
  String world, {
  bool history = true,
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
  if (history) {
    await store.prefs.set(
      world == 'sunny' ? 'movie_recent' : 'game_recent',
      'dune\nkioto',
    );
    await store.prefs.set(
      'search_seen_$world',
      '[{"id":"${world == 'sunny' ? 'tmdb:129' : '7'}","t":"Chihiro"}]',
    );
  }
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        ...store.overrides,
        movieSearchServiceProvider.overrideWithValue(const _Films()),
        gameSearchServiceProvider.overrideWithValue(_Games()),
      ],
      child: const ConstelarApp(),
    ),
  );
  await _settle(t, 30);
  appRouter.go('/buscar');
  await _settle(t, 20);
  return ProviderScope.containerOf(t.element(find.byType(ConstelarApp)));
}

Future<void> _close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

/// The screen of [world]: the other's stays built, out of sight.
Finder _screen(String world) =>
    find.byType(world == 'sunny' ? MovieSearchScreen : SearchScreen);
Finder _in(String world, Finder f) =>
    find.descendant(of: _screen(world), matching: f);
Finder _field(String world) => _in(world, find.byType(TextField));
ScrollPosition _position(WidgetTester t, String world) => t
    .state<ScrollableState>(_in(world, find.byType(Scrollable)).first)
    .position;

Future<void> _type(WidgetTester t, String world, String words) async {
  await t.enterText(_field(world), words);
  await _settle(t, 20);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  for (final w in ['sunny', 'tsuki']) {
    group(w, () {
      testWidgets('the field stays over the results; other words, and it '
          'goes back to the first ones', (t) async {
        await _open(t, w);
        await _type(t, w, 'dune');
        final top = t.getTopLeft(_field(w)).dy;
        expect(top, greaterThan(100));
        await t.drag(_screen(w), const Offset(0, -1200));
        await _settle(t);
        expect(t.getTopLeft(_field(w)).dy, 40);
        // Touched there, the page stays where it is.
        final at = _position(t, w).pixels;
        expect(at, greaterThan(700));
        await t.tap(_field(w));
        await _settle(t);
        expect(_position(t, w).pixels, at);
        // And so do the filters beside it.
        expect(
          _in(w, find.byIcon(Icons.tune_rounded)).hitTestable(),
          findsOneWidget,
        );

        await _type(t, w, 'kioto');
        expect(_position(t, w).pixels, closeTo(top - 40, 1));
        expect(t.getTopLeft(_field(w)).dy, 40);
        // Back at the top it's in its place.
        _position(t, w).jumpTo(0);
        await _settle(t, 3);
        expect(t.getTopLeft(_field(w)).dy, top);
        expect(t.takeException(), isNull);
        await _close(t);
      });

      testWidgets('touched with nothing in it: the last searches and what '
          'was opened; typing folds them', (t) async {
        final c = await _open(t, w);
        final panel = _in(w, find.byType(RecentPanel));
        Finder inside(Finder f) => find.descendant(of: panel, matching: f);
        expect(t.getSize(panel).height, 0);
        await t.tap(_field(w));
        await _settle(t);
        expect(inside(find.text('dune')), findsOneWidget);
        expect(inside(find.bySemanticsLabel('Chihiro')), findsOneWidget);

        await _type(t, w, 'ki');
        expect(t.getSize(panel).height, 0);
        // Cleared with its X: ready to type again, and there they are.
        await t.tap(_in(w, find.byIcon(Icons.close_rounded)).first);
        await _settle(t);
        expect(t.testTextInput.isVisible, isTrue);
        expect(inside(find.text('kioto')), findsOneWidget);

        await t.tap(inside(find.text('kioto')));
        await _settle(t, 20);
        expect(t.getSize(panel).height, 0);
        expect(
          c.read(w == 'sunny' ? movieSearchQueryProvider : searchQueryProvider),
          'kioto',
        );
        expect(t.testTextInput.isVisible, isFalse);
        await _close(t);
      });

      testWidgets('the whole history opens with the field let go', (t) async {
        await _open(t, w);
        await t.tap(_field(w));
        await _settle(t);
        await t.tap(_in(w, find.byTooltip('Historial')));
        await _settle(t);
        expect(t.testTextInput.isVisible, isFalse);
        expect(t.getSize(_in(w, find.byType(RecentPanel))).height, 0);
        expect(find.text('LO QUE ABRISTE'), findsOneWidget);
        await _close(t);
      });

      testWidgets('with no history, nothing opens', (t) async {
        await _open(t, w, history: false);
        await t.tap(_field(w));
        await _settle(t);
        expect(t.getSize(_in(w, find.byType(RecentPanel))).height, 0);
        await _close(t);
      });

      testWidgets('let go by scrolling, it stays under the finger', (t) async {
        await _open(t, w);
        await t.tap(_field(w));
        await _settle(t);
        final panel = _in(w, find.byType(RecentPanel));
        final tall = t.getSize(panel).height;
        await t.drag(_screen(w), const Offset(0, -120));
        await _settle(t);
        expect(t.testTextInput.isVisible, isFalse);
        expect(t.getSize(panel).height, tall);
        await _close(t);
      });

      testWidgets('Enter keeps the search, opened or not', (t) async {
        final c = await _open(t, w, history: false);
        await t.enterText(_field(w), 'aurora');
        await t.testTextInput.receiveAction(TextInputAction.search);
        await _settle(t);
        final kept = w == 'sunny'
            ? c.read(movieRecentSearchesProvider)
            : c.read(gameRecentSearchesProvider);
        expect(kept.value, ['aurora']);
        await _close(t);
      });

      testWidgets('nothing found: on to the other world with the same words', (
        t,
      ) async {
        final other = w == 'sunny' ? 'tsuki' : 'sunny';
        final c = await _open(t, w);
        await _type(t, w, 'zzxy');
        await t.tap(
          _in(
            w,
            find.text(w == 'sunny' ? 'Buscarlo en Tsuki' : 'Buscarlo en Sunny'),
          ),
        );
        await _settle(t, 40);
        expect(c.read(ambienteProvider).name, other);
        expect(
          c.read(w == 'sunny' ? searchQueryProvider : movieSearchQueryProvider),
          'zzxy',
        );
        await _close(t);
      });

      testWidgets('fits a narrow phone with the largest letters', (t) async {
        await _open(t, w, size: const Size(320, 700), letters: 2);
        await t.tap(_field(w));
        await _settle(t);
        await _type(t, w, 'nolan');
        await _type(t, w, 'zzxy');
        await t.drag(_screen(w), const Offset(0, -300));
        await _settle(t);
        expect(t.takeException(), isNull);
        await _close(t);
      });
    });
  }

  testWidgets('filters that leave nothing can be taken off there', (t) async {
    final c = await _open(t, 'tsuki');
    c.read(gameFiltersProvider.notifier).set(const GameFilters(genre: 'RPG'));
    await _type(t, 'tsuki', 'zzxy');
    await t.tap(_in('tsuki', find.byIcon(Icons.filter_alt_off_rounded)).last);
    await _settle(t);
    expect(c.read(gameFiltersProvider).isEmpty, isTrue);
    await _close(t);
  });

  group('people', () {
    testWidgets('in Todo, whoever goes by the words comes over the titles', (
      t,
    ) async {
      final c = await _open(t, 'sunny');
      await _type(t, 'sunny', 'nolan');
      final row = find.byType(PeopleFound);
      Finder inside(Finder f) => find.descendant(of: row, matching: f);
      expect(inside(find.text('Christopher Nolan')), findsOneWidget);
      expect(inside(find.text('Nolan Nadie')), findsNothing);
      expect(inside(find.text('Otra Gente')), findsNothing);

      // Only films: only titles.
      c.read(movieSearchKindProvider.notifier).set(SearchKind.movies);
      await _settle(t, 20);
      expect(t.getSize(row).height, 0);
      c.read(movieSearchKindProvider.notifier).set(SearchKind.all);
      await _settle(t, 20);

      await t.tap(inside(find.text('Ver todo')));
      await _settle(t);
      expect(c.read(movieSearchKindProvider), SearchKind.people);
      expect(c.read(movieSearchQueryProvider), 'nolan');
      c.read(movieSearchKindProvider.notifier).set(SearchKind.all);
      await _settle(t, 20);

      await t.tap(inside(find.text('Christopher Nolan')));
      await _settle(t);
      expect(
        appRouter.routerDelegate.currentConfiguration.last.matchedLocation,
        '/persona/525',
      );
      expect(c.read(movieRecentSearchesProvider).value!.first, 'nolan');
      await _close(t);
    });

    testWidgets('no title: looked for among people, and back', (t) async {
      final c = await _open(t, 'sunny');
      await _type(t, 'sunny', 'zzxy');
      await t.tap(find.text('Buscar entre personas'));
      await _settle(t);
      expect(c.read(movieSearchKindProvider), SearchKind.people);
      await t.tap(find.text('Buscar entre películas y series'));
      await _settle(t);
      expect(c.read(movieSearchKindProvider), SearchKind.all);
      c.read(movieSearchKindProvider.notifier).set(SearchKind.series);
      await _settle(t);
      await t.tap(find.text('Buscar en todo'));
      await _settle(t);
      expect(c.read(movieSearchKindProvider), SearchKind.all);
      await _close(t);
    });

    test('half a name is enough; a stranger to the words is not', () {
      const hanks = PersonResult(id: 1, name: 'Tom Hanks', photo: '/h');
      expect(peopleNamed('tom han', const [hanks, _nolan]), [hanks]);
      expect(peopleNamed('nolan', const [hanks, _nolan]), [_nolan]);
      expect(peopleNamed('dune', const [hanks, _nolan]), isEmpty);
    });
  });
}
