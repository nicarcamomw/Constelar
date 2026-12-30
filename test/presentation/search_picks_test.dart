import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/l10n/app_localizations_es.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/app_shell.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/search/search_filters.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/search/pick_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// Always another page, and a backend that knows how many there are.
class _Counted extends DemoGameSearch implements GameCounter {
  final counted = <GameFilters>[];

  @override
  Future<GamePage> browse(
    String query,
    GameFilters filters, {
    int offset = 0,
  }) async => GamePage([
    for (var i = 0; i < 24; i++)
      GameResult(id: offset + i + 1, name: 'Mundo ${offset + i + 1}'),
  ], next: offset + 24);

  @override
  Future<int?> count(GameFilters filters) async {
    counted.add(filters);
    return 1284;
  }
}

/// The genres as the filters offer them.
List<Pick> _genres(WidgetTester tester) => _section(tester, 'Género').picks;

PickGrid _section(WidgetTester tester, String title) => tester
    .widgetList<PickGrid>(find.byType(PickGrid))
    .singleWhere((g) => g.title == title);

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  Future<ProviderContainer> open(
    WidgetTester tester,
    String world, {
    GameSearchService? games,
    Size size = const Size(412, 900),
    double letters = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = letters;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final store = MemoryStore();
    await meetTheFirstOfSunny(store);
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', world);
    final now = DateTime(2026, 11, 20);
    for (var i = 0; i < 3; i++) {
      await store.games.save(
        Game(
          id: 'g$i',
          title: 'Mío $i',
          status: GameStatus.pendiente,
          platform: 'Switch',
          genres: const ['Puzzle'],
          addedAt: now,
          updatedAt: now,
        ),
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          if (games != null) gameSearchServiceProvider.overrideWithValue(games),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    appRouter.go('/buscar');
    await _settle(tester);
    return ProviderScope.containerOf(tester.element(find.byType(AppShell)));
  }

  Future<void> filters(WidgetTester tester) async {
    await tester.tap(find.byTooltip(RegExp('^Filtros')).hitTestable().first);
    await _settle(tester);
  }

  testWidgets('Tsuki: the genres are cards among the filters, the most kept '
      'first; one at a time, and back takes it off', (tester) async {
    final c = await open(tester, 'tsuki');
    expect(find.byType(PickGrid), findsNothing);
    await filters(tester);
    expect(_genres(tester).first.label, 'Puzzle');
    expect(_genres(tester).where((p) => p.selected), isEmpty);

    await tester.tap(find.text('Puzzle').hitTestable());
    await _settle(tester);
    expect(c.read(gameFiltersProvider).genre, 'Puzzle');
    expect(_genres(tester).singleWhere((p) => p.selected).label, 'Puzzle');
    await tester.tap(find.text('Puzzle').hitTestable().first);
    await _settle(tester);
    expect(c.read(gameFiltersProvider).genre, isNull);
    await tester.tap(find.text('Puzzle').hitTestable());
    await _settle(tester);

    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.byType(PickGrid), findsNothing);
    expect(c.read(gameFiltersProvider).genre, 'Puzzle');
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(c.read(gameFiltersProvider).isEmpty, isTrue);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/inicio');
  });

  testWidgets('one picked among the rest is in sight as the filters open', (
    tester,
  ) async {
    final c = await open(tester, 'tsuki');
    await filters(tester);
    final last = _genres(tester).last;
    expect(find.text(last.label), findsNothing);
    last.onTap();
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(c.read(gameFiltersProvider).genre, isNotNull);
    await filters(tester);
    expect(
      find.descendant(
        of: find.byType(PickGrid).at(1),
        matching: find.text(last.label),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Tsuki: the bar has their consoles, one more while it\'s on', (
    tester,
  ) async {
    final c = await open(tester, 'tsuki');
    await tester.tap(find.bySemanticsLabel('Switch').first);
    await _settle(tester);
    expect(c.read(gameFiltersProvider).families.single.label, 'Switch');
    // The bar says it: no pill, nothing counted on the square.
    expect(find.bySemanticsLabel('Filtros'), findsOneWidget);
    expect(find.text('EXPLORANDO'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Todo').first);
    await _settle(tester);
    expect(c.read(gameFiltersProvider).isEmpty, isTrue);
  });

  testWidgets('Sunny: a kind keeps to its genres, and a genre to the kind', (
    tester,
  ) async {
    final c = await open(tester, 'sunny');
    List<String> labels() => [for (final d in _genres(tester)) d.label];
    await filters(tester);
    expect(labels(), contains('Terror'));
    await tester.binding.handlePopRoute();
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Series').first);
    await _settle(tester);
    await filters(tester);
    expect(labels(), isNot(contains('Terror')));
    await tester.tap(find.text('Comedia').hitTestable());
    await _settle(tester);
    expect(c.read(movieExploreGenreProvider), 'comedia');
    expect(c.read(movieSearchKindProvider), SearchKind.series);
  });

  testWidgets('with nothing asked Buscar is its list; the eras, the consoles '
      'and where to watch are among the filters', (tester) async {
    final c = await open(tester, 'sunny');
    for (final what in ['Años 90', 'Comedia', 'Netflix']) {
      expect(find.text(what).hitTestable(), findsNothing);
    }
    await filters(tester);
    final era = _section(tester, 'Época');
    era.picks.singleWhere((p) => p.label == 'Años 90').onTap();
    await _settle(tester);
    expect(c.read(movieFiltersProvider).era, GameEra.y1990s);
    // Several services at once, and each taken off on its own.
    for (final s in _section(tester, 'Dónde verla').picks.skip(1).take(2)) {
      s.onTap();
    }
    await _settle(tester);
    expect(c.read(movieFiltersProvider).streamers, hasLength(2));
    _section(tester, 'Dónde verla').picks[1].onTap();
    await _settle(tester);
    expect(c.read(movieFiltersProvider).streamers, hasLength(1));
  });

  testWidgets('the button out of the filters says about how many there are', (
    tester,
  ) async {
    final games = _Counted();
    await open(tester, 'tsuki', games: games);
    await tester.tap(find.byTooltip('Filtros').first);
    await _settle(tester);
    expect(find.text('Listo'), findsOneWidget);
    await tester.tap(find.text('Puzzle').hitTestable());
    await _settle(tester);
    expect(find.text('Ver unos 1.200 resultados'), findsOneWidget);
    expect(games.counted.single.genre, 'Puzzle');
  });

  test('how many: exact when all came, else said roundly', () {
    final l = AppLocalizationsEs();
    expect(showLabel<int>(l, null), 'Listo');
    const some = Paged<int>(items: [1, 2], page: 1);
    expect(showLabel(l, some), 'Ver 2 resultados');
    expect(showLabel<int>(l, some, visible: (i) => i == 1), 'Ver 1 resultado');
    expect(showLabel(l, const Paged<int>(page: 1)), 'Sin resultados');
    const more = Paged<int>(items: [1, 2], page: 1, totalPages: 9);
    expect(showLabel(l, more), 'Ver resultados');
    expect(showLabel(l, more, total: 87), 'Ver unos 87 resultados');
    expect([87, 128, 1284, 45678].map(roughly), [87, 120, 1200, 45000]);
  });

  for (final world in ['tsuki', 'sunny']) {
    testWidgets('$world: the cards fit a small phone with letters twice as '
        'big', (tester) async {
      await open(tester, world, size: const Size(320, 640), letters: 2);
      expect(tester.takeException(), isNull);
      await filters(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Ver todo').last);
      await _settle(tester, 3);
      await tester.tap(find.text('Ver todo').hitTestable().first);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Ver menos'), findsOneWidget);
    });
  }
}
