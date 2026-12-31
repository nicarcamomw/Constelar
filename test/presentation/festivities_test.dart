import 'dart:convert';

import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/catalog/platform_family.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/logic/festivity.dart';
import 'package:constelar/domain/logic/greeting_moment.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_search_screen.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/state/season_providers.dart';
import 'package:constelar/presentation/widgets/search/intent_line.dart';
import 'package:constelar/presentation/widgets/season/season_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/memory_store.dart';
import '../helpers/titled.dart';

final _christmas = DateTime(2026, 12, 25, 21);
final _may = DateTime(2026, 5, 20, 21);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  Finder says(String text) => find.textContaining(text, findRichText: true);

  group('Buscar', () {
    Future<ProviderContainer> pump(
      WidgetTester tester,
      Widget screen, {
      DateTime? now,
    }) async {
      await tester.binding.setSurfaceSize(const Size(412, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...MemoryStore().overrides,
            gameSearchServiceProvider.overrideWithValue(DemoGameSearch()),
            movieSearchServiceProvider.overrideWithValue(
              const DemoMovieSearch(),
            ),
            clockProvider.overrideWithValue(() => now ?? _may),
          ],
          child: MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: screen),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
    }

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    testWidgets('a phrase that describes shows what it describes, a tap from '
        'being searched as a title', (tester) async {
      final c = await pump(tester, const SearchScreen());
      await type(tester, 'juegos de terror para PC');
      expect(titled('Dead Space'), findsOneWidget);
      expect(titled('Hollow Knight'), findsNothing);
      expect(says('Te muestro Terror · PC'), findsOneWidget);
      // Not filters someone picked: nothing to take off, nothing to clear.
      expect(c.read(gameFiltersProvider).isEmpty, isTrue);
      expect(find.text('Limpiar filtros'), findsNothing);

      await tester.tap(find.byType(IntentLine));
      await tester.pumpAndSettle();
      expect(c.read(gameFeedProvider).query, 'juegos de terror para PC');
      // Other words are read again.
      await type(tester, 'juegos de carreras');
      expect(c.read(gameFeedProvider).filters.genre, 'Carreras');
    });

    testWidgets(
      'a word that may be a title is searched, and the rest offered',
      (tester) async {
        final c = await pump(tester, const MovieSearchScreen());
        await type(tester, 'halloween');
        expect(c.read(movieFeedProvider).query, 'halloween');
        expect(titled('Halloween'), findsWidgets);
        expect(says('¿Buscas Halloween?'), findsOneWidget);

        await tester.tap(find.byType(IntentLine));
        await tester.pumpAndSettle();
        final feed = c.read(movieFeedProvider);
        expect(feed.query, '');
        expect(feed.filters.festivity, Festivity.halloween);
        expect(titled('Abracadabra'), findsOneWidget);
      },
    );

    testWidgets('in Sunny the words say the kind, the genre and the service', (
      tester,
    ) async {
      final c = await pump(tester, const MovieSearchScreen());
      await type(tester, 'series de comedia en netflix');
      final feed = c.read(movieFeedProvider);
      expect((feed.series, feed.genre), (true, 'comedia'));
      expect(feed.filters.streamers.single.id, 8);
      expect(says('Series · Comedia · Netflix'), findsOneWidget);
      // The kind picked stays as it was.
      expect(c.read(movieSearchKindProvider), SearchKind.all);

      // Searched and not found: it's the name that wasn't, not a filter.
      await type(tester, 'western');
      expect(says('¿Buscas Western?'), findsOneWidget);
      expect(find.text('Nada con estos filtros'), findsNothing);

      // TMDB has no horror in series: the words are searched.
      await type(tester, 'series de terror');
      expect(c.read(movieFeedProvider).query, 'series de terror');
    });

    testWidgets('what the other world has is offered there', (tester) async {
      final c = await pump(tester, const SearchScreen());
      await type(tester, 'películas de navidad');
      expect(
        says('¿Buscas Películas · Navidad? Está en Sunny'),
        findsOneWidget,
      );
      await tester.tap(find.byType(IntentLine));
      await tester.pumpAndSettle();
      expect(c.read(ambienteProvider), Ambiente.sunny);
      expect(c.read(searchTextProvider), '');
      final feed = c.read(movieFeedProvider);
      expect(feed.series, isFalse);
      expect(feed.filters.festivity, Festivity.christmas);
      await tester.pumpWidget(const SizedBox());

      await pump(tester, const MovieSearchScreen());
      await type(tester, 'juegos de terror');
      expect(says('Está en Tsuki'), findsOneWidget);
    });

    testWidgets(
      'while a festivity lasts there is a way to it, and none in May',
      (tester) async {
        final c = await pump(tester, const SearchScreen(), now: _christmas);
        await tester.tap(find.text('Para jugar en Navidad'));
        await tester.pumpAndSettle();
        expect(c.read(gameFiltersProvider).festivity, Festivity.christmas);
        expect(titled('Christmas NiGHTS into Dreams'), findsOneWidget);
        expect(find.text('Navidad'), findsOneWidget); // to take off
        await tester.pumpWidget(const SizedBox());

        await pump(tester, const SearchScreen());
        expect(find.byType(FestivityLine), findsNothing);
      },
    );
  });

  group('the app', () {
    Future<void> settle(WidgetTester tester, [int frames = 30]) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<ProviderContainer> open(
      WidgetTester tester,
      DateTime now, {
      bool season = true,
      bool still = false,
    }) async {
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      if (still) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      final store = MemoryStore();
      await store.prefs.set('language', 'es');
      if (!season) await store.prefs.set('season_touches', 'off');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...store.overrides,
            clockProvider.overrideWithValue(() => now),
          ],
          child: const ConstelarApp(),
        ),
      );
      await settle(tester);
      return ProviderScope.containerOf(
        tester.element(find.byType(ConstelarApp)),
      );
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('at Christmas it snows, it is wished, and Explorar opens with '
        'its row', (tester) async {
      final c = await open(tester, _christmas);
      expect(says('Feliz Navidad, Controlador'), findsOneWidget);
      expect(find.byType(SeasonWeather), findsOneWidget);
      await tester.tap(find.text('Explorar'));
      await settle(tester, 20);
      expect(find.text('Para jugar en Navidad'), findsWidgets);
      await tester.tap(find.text('Ver todo').hitTestable().first);
      await settle(tester, 14);
      expect(c.read(gameFiltersProvider).festivity, Festivity.christmas);
      await close(tester);
    });

    testWidgets('in May, nothing of it', (tester) async {
      await open(tester, _may);
      expect(says('Buenas noches, Controlador'), findsOneWidget);
      expect(find.byType(SeasonWeather), findsNothing);
      await tester.tap(find.text('Explorar'));
      await settle(tester, 20);
      expect(says('Para jugar en'), findsNothing);
      await close(tester);
    });

    testWidgets('turned off, the sky and the greeting are as ever; Explorar '
        'keeps its row', (tester) async {
      final c = await open(tester, _christmas, season: false);
      expect(says('Feliz Navidad'), findsNothing);
      expect(find.byType(SeasonWeather), findsNothing);
      expect(c.read(festivityProvider), Festivity.christmas);
      await close(tester);
    });

    testWidgets('once over, the fireworks are gone, not still running', (
      tester,
    ) async {
      final c = await open(tester, DateTime(2026, 12, 31, 21));
      expect(find.byType(SeasonWeather), findsOneWidget);
      c.read(skyShowOverProvider.notifier).today();
      await tester.pump();
      await tester.pump();
      expect(find.byType(SeasonWeather), findsNothing);
      await close(tester);
    });

    testWidgets('with less motion asked for, nothing falls', (tester) async {
      await open(tester, _christmas, still: true);
      expect(find.byType(SeasonWeather), findsNothing);
      await close(tester);
    });
  });

  testWidgets('the fireworks are a few and that is it; the snow goes on', (
    tester,
  ) async {
    for (final (f, over) in [
      (Festivity.newYear, 1),
      (Festivity.christmas, 0),
    ]) {
      var told = 0;
      await tester.pumpWidget(
        SeasonWeather(key: UniqueKey(), festivity: f, onOver: () => told++),
      );
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(told, 0, reason: '$f, fifteen seconds in');
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(told, over, reason: '$f');
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('every weather draws, at any size and moment', (tester) async {
    addTearDown(tester.view.reset);
    for (final f in Festivity.values) {
      for (final size in const [Size(320, 560), Size(1280, 800)]) {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        await tester.pumpWidget(SeasonWeather(key: UniqueKey(), festivity: f));
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(tester.takeException(), isNull, reason: '$f at $size');
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('what waits its turn takes nothing else with it: the first '
      'fireworks and the embers are there from the start', (tester) async {
    addTearDown(tester.view.reset);
    tester.view
      ..physicalSize = const Size(320, 560)
      ..devicePixelRatio = 1;
    for (final f in [Festivity.newYear, Festivity.halloween]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: SeasonWeather(key: UniqueKey(), festivity: f),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final lit = await tester.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final data = (await image.toByteData())!.buffer.asUint8List();
        image.dispose();
        return data.where((v) => v > 40).length;
      });
      expect(lit, greaterThan(100), reason: '$f');
    }
    await tester.pumpWidget(const SizedBox());
  });

  test('the greeting wishes the day, after an anniversary', () {
    expect(GreetingMoment.at(_christmas).festivity, Festivity.christmas);
    expect(
      GreetingMoment.at(_christmas, firstDay: DateTime(2025, 12, 25)).kind,
      GreetingKind.anniversary,
    );
    expect(
      GreetingMoment.at(_christmas, festive: false).kind,
      isNot(GreetingKind.festivity),
    );
    expect(
      GreetingMoment.at(DateTime(2026, 12, 26, 13)).kind,
      GreetingKind.afternoon,
    );
  });

  group('a backend that', () {
    http.Client answers(Map<String, Object?> body, List<Uri> asked) =>
        MockClient((r) async {
          asked.add(r.url);
          return http.Response(
            jsonEncode(body),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });
    const games = {
      'results': [
        {'id': 1, 'name': 'Any Game'},
      ],
      'next': null,
    };
    const films = {
      'results': [
        {'id': 1, 'kind': 'movie', 'title': 'Any Film'},
      ],
      'page': 1,
      'totalPages': 9,
    };

    test('knows festivities is asked for one, and believed', () async {
      final asked = <Uri>[];
      final page = await HttpGameSearch(
        'https://x.test/igdb',
        client: answers({...games, 'occasion': 'christmas'}, asked),
      ).browse('', const GameFilters(festivity: Festivity.christmas));
      expect(page.results, hasLength(1));
      expect(asked.single.queryParameters['occasion'], 'christmas');
      final movies = await HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        client: answers({...films, 'occasion': 'halloween'}, asked),
      ).browse('', filters: const MovieFilters(festivity: Festivity.halloween));
      expect(movies.items, hasLength(1));
      expect(asked.last.queryParameters['occasion'], 'halloween');
    });

    test('the same for what fits in an evening', () async {
      for (final knows in [true, false]) {
        final said = {if (knows) 'length': 'short'};
        final asked = <Uri>[];
        final page = await HttpGameSearch(
          'https://x.test/igdb',
          client: answers({...games, ...said}, asked),
        ).browse('', const GameFilters(short: true));
        final movies = await HttpMovieSearch(
          'https://x.test/tmdb',
          lang: 'es',
          client: answers({...films, ...said}, asked),
        ).browse('', filters: const MovieFilters(short: true));
        expect(page.results, hasLength(knows ? 1 : 0));
        expect(movies.items, hasLength(knows ? 1 : 0));
        for (final q in asked) {
          expect(q.queryParameters['length'], 'short');
        }
      }
    });

    test('does not know them gives nothing, never anything at all', () async {
      final page = await HttpGameSearch(
        'https://x.test/igdb',
        client: answers(games, []),
      ).browse('', const GameFilters(festivity: Festivity.christmas));
      expect(page.results, isEmpty);
      final movies = await HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        client: answers(films, []),
      ).browse('', filters: const MovieFilters(festivity: Festivity.christmas));
      expect(movies.items, isEmpty);
      expect(movies.hasMore, isFalse);
      // Without a festivity, as always.
      final plain = await HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        client: answers(films, []),
      ).browse('', filters: const MovieFilters(minRating: 7));
      expect(plain.items, hasLength(1));
    });
  });

  test('a festivity is a filter like the others', () {
    const f = GameFilters(
      festivity: Festivity.halloween,
      families: {PlatformFamily.pc},
    );
    expect(f.count, 2);
    expect(f, isNot(const GameFilters(families: {PlatformFamily.pc})));
    expect(
      f.copyWith(clearFestivity: true),
      const GameFilters(families: {PlatformFamily.pc}),
    );
    const m = MovieFilters(festivity: Festivity.christmas);
    expect(m.isEmpty, isFalse);
    expect(m.copyWith(clearFestivity: true), const MovieFilters());
  });
}
