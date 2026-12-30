import 'package:constelar/presentation/widgets/search/refine.dart';
import 'package:constelar/presentation/screens/search/result_sheet.dart';

import 'dart:convert';

import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/catalog/platform_family.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/state/sky_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/titled.dart';

import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Pages of 24 numbered games, five pages in all.
class _Pages implements GameSearchService, GameBrowser {
  final asked = <(String, GameFilters, int)>[];

  @override
  Future<GamePage> browse(
    String query,
    GameFilters filters, {
    int offset = 0,
  }) async {
    asked.add((query, filters, offset));
    return GamePage([
      for (var i = 0; i < 24; i++)
        GameResult(id: offset + i + 1, name: 'Mundo ${offset + i + 1}'),
    ], next: offset < 96 ? offset + 24 : null);
  }

  @override
  Future<List<GameResult>> search(String query) async => const [];
  @override
  Future<List<GameResult>> trending() async => const [
    GameResult(id: 500, name: 'Brillante'),
  ];
  @override
  Future<List<GameResult>> similar(int igdbId) async => const [];
  @override
  Future<void> prefetchSimilar(Iterable<int> ids) async {}
  @override
  Future<GameResult?> game(int igdbId) async => null;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('filters speak the backend\'s words and judge on the phone too', () {
    const f = GameFilters(
      families: {PlatformFamily.pc, PlatformFamily.playstation},
      genre: 'RPG',
      era: GameEra.y2010s,
      sort: GameSort.rating,
    );
    expect(f.toQuery(), {
      'platforms': 'playstation,pc',
      'genre': 'RPG',
      'era': '2010s',
      'sort': 'rating',
    });
    expect(f.count, 4);
    expect(const GameFilters().isEmpty, isTrue);
    expect(
      f,
      const GameFilters(
        families: {PlatformFamily.playstation, PlatformFamily.pc},
        genre: 'RPG',
        era: GameEra.y2010s,
        sort: GameSort.rating,
      ),
    );
    const witcher = GameResult(
      id: 1,
      name: 'The Witcher 3',
      year: 2015,
      genres: ['RPG'],
      platforms: ['PlayStation 4'],
    );
    expect(f.admits(witcher, nowYear: 2026), isTrue);
    expect(
      f.admits(
        const GameResult(id: 2, name: 'X', year: 2015, genres: ['RPG']),
        nowYear: 2026,
      ),
      isFalse,
    );
    expect(GameEra.upcoming.holds(2027, 2026), isTrue);
    expect(GameEra.classic.holds(1989, 2026), isTrue);
  });

  test('the app asks /browse with the filters and reads where the next '
      'page starts', () async {
    late Uri asked;
    final service = HttpGameSearch(
      'https://example.test/igdb',
      client: MockClient((req) async {
        asked = req.url;
        return http.Response(
          jsonEncode({
            'results': [
              {'id': 1, 'name': 'Hades'},
            ],
            'next': 32,
          }),
          200,
        );
      }),
    );
    final page = await service.browse(
      'hades',
      const GameFilters(
        families: {PlatformFamily.nintendo},
        genre: 'Roguelike',
      ),
    );
    expect(asked.path, '/igdb/browse');
    expect(asked.queryParameters, {
      'q': 'hades',
      'platforms': 'nintendo',
      'genre': 'Roguelike',
      'offset': '0',
      'limit': '24',
    });
    expect(page.results.single.name, 'Hades');
    expect(page.next, 32);
  });

  Future<MemoryGameRepository> pump(
    WidgetTester tester,
    GameSearchService service, {
    double high = 900,
    List<Game> games = const [],
  }) async {
    await tester.binding.setSurfaceSize(Size(412, high));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = MemoryGameRepository(games);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameRepositoryProvider.overrideWithValue(repo),
          gameSearchServiceProvider.overrideWithValue(service),
          prefsRepositoryProvider.overrideWithValue(MemoryPrefsRepository()),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SearchScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('a genre explores without words; clearing goes back to what '
      'shines', (tester) async {
    await pump(tester, DemoGameSearch(), high: 2200);
    expect(titled('BRILLANDO ESTE AÑO'), findsOneWidget);

    await tester.tap(find.byType(FilterSquare));
    await tester.pumpAndSettle();
    await tester.ensureVisible(titled('Metroidvania').last);
    await tester.tap(titled('Metroidvania').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(showButton);
    await tester.tap(showButton);
    await tester.pumpAndSettle();

    expect(titled('EXPLORANDO'), findsOneWidget);
    expect(titled('Hollow Knight'), findsOneWidget);
    expect(titled('Celeste'), findsNothing);

    // Words narrow it further: Metroidvania and "ori".
    await tester.enterText(find.byType(TextField), 'ori');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(titled('Ori and the Will of the Wisps'), findsOneWidget);
    expect(titled('Hollow Knight'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(titled('Limpiar filtros'));
    await tester.pumpAndSettle();
    expect(titled('BRILLANDO ESTE AÑO'), findsOneWidget);
  });

  testWidgets('consoles: several at once', (tester) async {
    await pump(tester, DemoGameSearch(), high: 2200);
    await tester.tap(find.byType(FilterSquare));
    await tester.pumpAndSettle();
    // (Behind, its door.)
    await tester.tap(titled('PlayStation').last);
    await tester.tap(titled('Xbox').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(showButton);
    await tester.tap(showButton);
    await tester.pumpAndSettle();
    // Their pills say it, and the bar that there are several.
    expect(titled('PlayStation'), findsOneWidget);
    expect(titled('Xbox'), findsOneWidget);
    expect(titled('Varias'), findsOneWidget);
    expect(titled('Resident Evil 4'), findsOneWidget);
    expect(titled('Celeste'), findsNothing);
  });

  testWidgets('the grid asks for the next page as its end nears', (
    tester,
  ) async {
    final service = _Pages();
    await pump(tester, service);
    await tester.tap(find.byType(FilterSquare));
    await tester.pumpAndSettle();
    // The spinner at the list's end never settles: pump a while instead.
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.ensureVisible(titled('Mejor valorados'));
    await tester.tap(titled('Mejor valorados'));
    await wait();
    await tester.ensureVisible(showButton);
    await tester.tap(showButton);
    await wait();
    expect(service.asked.single.$3, 0);
    expect(service.asked.single.$2.sort, GameSort.rating);

    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -6000),
      3000,
    );
    await wait();
    expect(service.asked.map((a) => a.$3), contains(24));
  });

  testWidgets('a search that led somewhere comes back as a chip', (
    tester,
  ) async {
    await pump(tester, DemoGameSearch());
    await tester.enterText(find.byType(TextField), 'celeste');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(titled('Celeste'));
    await tester.pumpAndSettle();
    // Back from the result's page.
    Navigator.of(tester.element(find.byType(GameResultPage))).pop();
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    // The history, beside the filters: the title opened and the search.
    await tester.tap(find.byTooltip('Historial'));
    // (Its posters shimmer while they load: no settling, just time.)
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(titled('LO QUE ABRISTE'), findsOneWidget);
    expect(titled('BÚSQUEDAS'), findsOneWidget);
    await tester.tap(titled('celeste'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(titled('RESULTADOS'), findsOneWidget);
    expect(titled('Celeste'), findsOneWidget);
  });

  testWidgets('"Ocultar los míos" leaves out what\'s already yours', (
    tester,
  ) async {
    final at = DateTime(2026, 11, 20);
    await pump(
      tester,
      DemoGameSearch(),
      games: [
        Game(
          id: 'c',
          title: 'Celeste',
          status: GameStatus.terminado,
          igdbId: 26226,
          addedAt: at,
          updatedAt: at,
        ),
      ],
    );
    await tester.enterText(find.byType(TextField), 'celeste');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    // Over the results, as theirs, and among them.
    expect(titled('Celeste'), findsNWidgets(2));
    await tester.tap(find.byType(FilterSquare));
    await tester.pumpAndSettle();
    await tester.ensureVisible(titled('Ocultar los míos'));
    await tester.tap(titled('Ocultar los míos'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(showButton);
    await tester.tap(showButton);
    await tester.pumpAndSettle();
    expect(titled('Celeste'), findsNothing);
    expect(titled('1 oculto porque ya lo tienes'), findsOneWidget);
  });
}
