import 'package:constelar/presentation/widgets/search/refine.dart';

import 'dart:convert';

import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_search_screen.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/memory_store.dart';

/// The demo catalog, remembering what Buscar asked with filters.
class _Recorder extends DemoMovieSearch {
  _Recorder();
  final asked = <MovieFilters>[];

  @override
  Future<ResultPage<MovieResult>> browse(
    String query, {
    String? genre,
    bool? series,
    required MovieFilters filters,
    int page = 1,
  }) {
    asked.add(filters);
    return super.browse(
      query,
      genre: genre,
      series: series,
      filters: filters,
      page: page,
    );
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pump(WidgetTester tester, MovieSearchService service) async {
    await tester.binding.setSurfaceSize(const Size(412, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...MemoryStore().overrides,
          movieSearchServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: MovieSearchScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens the filters, picks [option] and goes back to the results.
  Future<void> choose(WidgetTester tester, String option) async {
    await tester.tap(find.byType(FilterSquare));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(option).last);
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver resultados'));
    await tester.tap(find.text('Ver resultados'));
    await tester.pumpAndSettle();
  }

  testWidgets('era, rating and a service narrow it; clearing goes back to '
      'this week', (tester) async {
    final service = _Recorder();
    await pump(tester, service);
    expect(find.text('ESTA SEMANA'), findsOneWidget);
    expect(find.text('Dune'), findsOneWidget);

    await choose(tester, 'Años 2010');
    expect(find.text('EXPLORANDO'), findsOneWidget);
    expect(find.text('Interestelar'), findsOneWidget);
    expect(find.text('Mad Max: Furia en el camino'), findsOneWidget);
    expect(find.text('Dune'), findsNothing);
    expect(service.asked.last.era, GameEra.y2010s);

    await choose(tester, '8 o más');
    expect(find.text('Interestelar'), findsOneWidget);
    expect(find.text('Mad Max: Furia en el camino'), findsNothing);

    await choose(tester, 'Netflix');
    expect(find.text('Netflix'), findsOneWidget, reason: 'its pill says it');
    expect(service.asked.last.streamers.single.id, 8);
    expect(service.asked.last.minRating, 8);
    // Two at once: what streams on either.
    await choose(tester, 'Prime Video');
    expect(service.asked.last.streamers.map((s) => s.id).toSet(), {8, 119});
    expect(service.asked.last.toQuery()['provider'], '8|119');
    expect(find.text('Netflix +1'), findsOneWidget, reason: 'its pill says it');

    await tester.tap(find.text('Limpiar filtros').last);
    await tester.pumpAndSettle();
    expect(find.text('ESTA SEMANA'), findsOneWidget);
    expect(find.text('Dune'), findsOneWidget);
  });

  testWidgets('nothing fits: it says so and offers to clear', (tester) async {
    await pump(tester, _Recorder());
    await choose(tester, 'Clásicos (antes de 1990)');
    expect(find.text('Nada con estos filtros'), findsOneWidget);
    await tester.tap(find.text('Limpiar filtros').last);
    await tester.pumpAndSettle();
    expect(find.text('Dune'), findsOneWidget);
  });

  testWidgets('the order offers relevance only with words', (tester) async {
    await pump(tester, _Recorder());
    await tester.tap(find.byType(FilterSquare));
    await tester.pumpAndSettle();
    expect(find.text('Más populares'), findsOneWidget);
    expect(find.text('Relevancia'), findsNothing);
    await tester.ensureVisible(find.text('Mejor valoradas'));
    await tester.tap(find.text('Mejor valoradas'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver resultados'));
    await tester.tap(find.text('Ver resultados'));
    await tester.pumpAndSettle();
    expect(find.text('Mejor valoradas'), findsOneWidget, reason: 'its pill');
    expect(find.bySemanticsLabel('Filtros, 1 activos'), findsOneWidget);
  });

  test('HttpMovieSearch sends the filters and the country', () async {
    final asked = <Uri>[];
    final search = HttpMovieSearch(
      'https://x.test/tmdb',
      lang: 'es',
      region: 'MX',
      client: MockClient((req) async {
        asked.add(req.url);
        final body = req.url.path.endsWith('/streamers')
            ? {
                'providers': [
                  {'id': 8, 'name': 'Netflix', 'logo': '/n.jpg'},
                ],
              }
            : {'results': <Object>[], 'page': 1, 'totalPages': 1};
        return http.Response(jsonEncode(body), 200);
      }),
    );
    final streamers = await search.streamers();
    expect(streamers.single.name, 'Netflix');
    await search.streamers();
    expect(asked, hasLength(1), reason: 'asked once');

    await search.browse(
      'Dune',
      genre: 'ciencia-ficcion',
      series: false,
      filters: MovieFilters(
        era: GameEra.y2020s,
        sort: GameSort.rating,
        minRating: 7,
        streamers: {streamers.single},
      ),
    );
    final q = asked.last.queryParameters;
    expect(asked.last.path, '/tmdb/browse');
    expect(q, containsPair('q', 'dune'));
    expect(q, containsPair('type', 'movie'));
    expect(q, containsPair('genre', 'ciencia-ficcion'));
    expect(q, containsPair('era', '2020s'));
    expect(q, containsPair('sort', 'rating'));
    expect(q, containsPair('min', '7'));
    expect(q, containsPair('provider', '8'));
    expect(q, containsPair('region', 'MX'));
  });
}
