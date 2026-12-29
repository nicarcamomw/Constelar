import 'dart:convert';

import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/logic/fuzzy.dart';
import 'package:constelar/domain/logic/library_query.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_query.dart';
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

final _at = DateTime(2026, 12, 1);

Game _game(String title) => Game(
  id: title,
  title: title,
  status: GameStatus.pendiente,
  addedAt: _at,
  updatedAt: _at,
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('likeness, as the backend measures it', () {
    test('forgives typos, sounds, words being typed and spaces', () {
      expect(fuzzyLikeness('holow nite', 'Hollow Knight'), greaterThan(0.9));
      expect(
        fuzzyLikeness('zelda breth', 'The Legend of Zelda: Breath of the Wild'),
        greaterThan(0.8),
      );
      expect(fuzzyLikeness('hollow kni', 'Hollow Knight'), 1);
      expect(fuzzyLikeness('spiderman', 'Spider-Man'), 1);
      expect(fuzzyLikeness('final fantasy 7', 'Final Fantasy VII'), 1);
      expect(fuzzySound('knight'), fuzzySound('nite'));
      expect(fuzzyDistance('breath', 'braeth'), 1);
    });

    test('never trades one number for another, nor matches by little', () {
      expect(fuzzyLikeness('resident evil 3', 'Resident Evil 4'), 0.5);
      expect(fuzzyMatches('ha', 'Hades'), isFalse);
      expect(fuzzyMatches('halo', 'Hades'), isFalse);
      expect(fuzzyMatches('hollow mask', 'Hollow Man'), isFalse);
    });

    test('corrects to the closest title, not to what was typed', () {
      const titles = ['Hollow Knight', 'Hades', 'Celeste'];
      expect(fuzzyCorrect('holow nite', titles), 'Hollow Knight');
      expect(fuzzyCorrect('celeste', titles), isNull);
      expect(fuzzyCorrect('asdfgh', titles), isNull);
    });
  });

  test('the library forgives a typo, and still finds by part', () {
    final games = [
      _game('Hollow Knight'),
      _game('Hades'),
      _game('The Legend of Zelda: Breath of the Wild'),
      _game('Resident Evil 4'),
    ];
    List<String> find(String q) => [
      for (final g in LibraryQuery(search: q).apply(games)) g.title,
    ];
    expect(find('holow nite'), ['Hollow Knight']);
    expect(find('zelda breth'), ['The Legend of Zelda: Breath of the Wild']);
    expect(find('had'), ['Hades']);
    expect(find('resident evil 3'), isEmpty);
  });

  test('the library puts what fits the words best first', () {
    final games = [
      _game('A Tale of Hades'),
      _game('Hades II'),
      _game('Hades'),
      _game('Guardianes de la Galaxia'),
    ];
    List<String> find(String q) => [
      for (final g in LibraryQuery(search: q).apply(games)) g.title,
    ];
    expect(find('hades'), ['Hades', 'Hades II', 'A Tale of Hades']);
    expect(find('los guardianes de'), ['Guardianes de la Galaxia']);
    expect(find('gardia'), ['Guardianes de la Galaxia']);
    expect(
      LibraryQuery(search: 'mad ma furia')
          .apply([_game('Mad Max: Furia en el camino'), _game('Hades')])
          .single
          .title,
      'Mad Max: Furia en el camino',
    );
    final rings = [_game('El señor de los anillos'), _game('Hades')];
    expect(
      LibraryQuery(search: 'señor d los aniyos').apply(rings).single.title,
      'El señor de los anillos',
    );
  });

  test('so does the cinema, in either of a title\'s names', () {
    final movies = [
      Movie(
        id: 'i',
        title: 'Interestelar',
        originalTitle: 'Interstellar',
        status: MovieStatus.vista,
        addedAt: _at,
        updatedAt: _at,
      ),
      Movie(
        id: 'b',
        title: 'Breaking Bad',
        isSeries: true,
        status: MovieStatus.viendo,
        addedAt: _at,
        updatedAt: _at,
      ),
    ];
    List<String> find(String q) => [
      for (final m in MovieQuery(search: q).apply(movies)) m.id,
    ];
    expect(find('intersteler'), ['i']);
    expect(find('interestelr'), ['i']);
    expect(find('breking bad'), ['b']);
  });

  test('the app reads what the backend corrected to', () async {
    final games = HttpGameSearch(
      'https://example.test/igdb',
      client: MockClient(
        (req) async => http.Response(
          jsonEncode({
            'results': [
              {'id': 14593, 'name': 'Hollow Knight'},
            ],
            'next': null,
            'corrected': 'Hollow Knight',
          }),
          200,
        ),
      ),
    );
    final page = await games.browse('holow nite', const GameFilters());
    expect(page.corrected, 'Hollow Knight');

    final movies = HttpMovieSearch(
      'https://example.test/tmdb',
      lang: 'es',
      client: MockClient(
        (req) async => http.Response(
          jsonEncode({
            'results': [
              {'id': 157336, 'title': 'Interestelar', 'kind': 'movie'},
            ],
            'page': 1,
            'totalPages': 1,
            'corrected': 'Interstellar',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    final found = await movies.search('intersteler');
    expect(found.corrected, 'Interstellar');
  });

  test('an answer given while the backend wakes up isn\'t kept', () async {
    var asked = 0;
    final client = MockClient((req) async {
      asked++;
      return http.Response(
        jsonEncode({
          'results': <Object>[],
          'page': 1,
          'totalPages': 1,
          if (asked.isOdd) 'soon': true,
        }),
        200,
      );
    });
    final movies = HttpMovieSearch(
      'https://example.test/tmdb',
      lang: 'es',
      client: client,
    );
    await movies.search('los guardianes de');
    await movies.search('los guardianes de');
    expect(asked, 2, reason: 'the first knew less than it could');
    await movies.search('los guardianes de');
    expect(asked, 2, reason: 'the second is kept');

    asked = 0;
    final games = HttpGameSearch('https://example.test/igdb', client: client);
    for (var i = 0; i < 3; i++) {
      await games.browse('the last of', const GameFilters());
    }
    expect(asked, 2);
  });

  testWidgets('Buscar says what it searched instead; a tap puts it in the '
      'field', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameRepositoryProvider.overrideWithValue(MemoryGameRepository()),
          gameSearchServiceProvider.overrideWithValue(DemoGameSearch()),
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
    await tester.enterText(find.byType(TextField), 'holow nite');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(titled('Hollow Knight'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Resultados para «Hollow Knight». Toca para buscarlo así',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.auto_fix_high_rounded));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Hollow Knight');
    // Spelled right now: nothing to say anymore.
    expect(find.byIcon(Icons.auto_fix_high_rounded), findsNothing);
    expect(titled('Hollow Knight'), findsWidgets);
  });
}
