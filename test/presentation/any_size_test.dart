import 'dart:convert';

import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/entities/boveda.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/tonight_sheet.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/racha/racha_chip.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/memory_store.dart';

/// A server that sends the longest there is: names that don't end, whole
/// dates, every console, a service with a long name.
http.Client _longServer() => MockClient((q) async {
  const long = 'Un título larguísimo de verdad que no se acaba nunca';
  Map<String, Object?> title(int i) => {
    'id': 100 + i,
    'title': '$long $i',
    'name': '$long $i',
    'kind': i.isEven ? 'tv' : 'movie',
    'year': 2027,
    'releaseDate': '2027-09-11',
    'rating': 88,
    'summary': '$long. ' * 6,
    'genres': ['drama'],
    'platforms': ['PC', 'Switch', 'PlayStation 5', 'Xbox Series X|S'],
    'watch': {
      'region': 'CL',
      'stream': [
        {'name': long},
      ],
    },
  };
  final list = [for (var i = 0; i < 9; i++) title(i)];
  return http.Response.bytes(
    utf8.encode(
      jsonEncode({
        'results': list,
        'movie': {...title(50), 'kind': q.url.pathSegments.last},
        'game': title(50),
      }),
    ),
    200,
  );
});

/// The largest letters a phone offers, and a phone on its side: every
/// screen of both ambientes, with a library in it, lays out whole.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final now = DateTime.now();
  final games = [
    for (var i = 0; i < 12; i++)
      Game(
        id: 'g$i',
        title: i.isEven ? 'Un mundo con un nombre bastante largo $i' : 'M $i',
        status: GameStatus.values[i % GameStatus.values.length],
        hours: i * 11.5,
        genres: const ['RPG', 'Indie'],
        platform: 'PlayStation 5',
        rating: 4.5,
        addedAt: now.subtract(Duration(days: 30 + i)),
        updatedAt: now.subtract(Duration(hours: i)),
        finishedAt: GameStatus.values[i % GameStatus.values.length].isStar
            ? now
            : null,
      ),
  ];
  final movies = [
    for (var i = 0; i < 12; i++)
      Movie(
        id: 'm$i',
        isSeries: i % 3 == 1,
        episodes: i % 3 == 1 ? 24 : null,
        episodesSeen: i % 3 == 1 ? 5 : 0,
        title: 'Una película con un título larguísimo que no acaba $i',
        year: 1990 + i,
        genres: const ['drama'],
        runtime: 130,
        directors: const ['Hayao Miyazaki'],
        status: i % 3 == 1 ? MovieStatus.viendo : MovieStatus.forMovies[i % 2],
        rating: 4,
        viewings: [if (i % 3 != 1 && i.isOdd) now],
        addedAt: now,
        updatedAt: now,
      ),
  ];

  Future<void> wait(WidgetTester tester, [int times = 10]) async {
    for (var i = 0; i < times; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  const both = [
    '/juego/g0', '/juego/g1', '/pelicula/m0', '/pelicula/m1', '/estudio/1', //
    '/cronica',
    '/pared',
    '/pared/0',
    '/pared/29',
    '/lazo/el-tejado',
    '/lazos',
    '/lazos?ver=duelos', //
    '/lazos?ver=hermandades', '/duelo/el-mismo-fuego', '/hermandad/la-puerta',
    '/bovedas', '/boveda/b1', '/trascender',
    '/usurpadores', '/usurpador/astraeus', '/cielo', '/cielo-sunny',
    '/tu-ano', '/cine', '/estadisticas', '/travesias', '/madriguera',
    '/trofeo/astraeus', '/acerca', '/pelicula/tmdb%3A150',
    '/pelicula/tv%3A150', '/juego/igdb/150', '/calendario',
  ];
  const tabs = [
    '/inicio', '/biblioteca', '/buscar', '/explorar', '/inicio/perfil', //
    '/inicio/perfil/ajustes', '/biblioteca/mundos/terminado',
  ];

  for (final (name, size, letters, lang, ambiente) in [
    ('large letters, Tsuki', const Size(360, 640), 2.0, 'ja', 'tsuki'),
    ('large letters, Sunny', const Size(360, 740), 2.0, 'en', 'sunny'),
    ('on its side', const Size(892, 412), 1.0, 'es', 'tsuki'),
    ('a tablet, large letters', const Size(820, 1180), 2.0, 'es', 'sunny'),
  ]) {
    testWidgets('every screen fits: $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = letters;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store = MemoryStore(
        games: MemoryGameRepository(games),
        movies: MemoryMovieRepository(movies),
        seron: MemorySeronRepository([
          for (var d = 0; d < 12; d++)
            SeronEntry(
              key: 'horas:g$d',
              source: SeronSource.horas,
              amount: d == 0 ? SeronStanding.levelStart(60) : 200,
              title: 'M $d',
              at: now.subtract(Duration(days: d)),
            ),
        ]),
      );
      await store.bovedas.save(
        Boveda(
          id: 'b1',
          name: 'Una bóveda',
          gameIds: const ['g0', 'g1', 'g2'],
          createdAt: now,
          updatedAt: now,
        ),
      );
      // Something to wait for: tomorrow, next month and some day.
      await store.prefs.set(
        'estrenos',
        ReleaseCache(
          checkedAt: now,
          items: {
            for (final g in games)
              ReleaseCache.gameKey(g): ReleaseInfo(
                date: DateTime(now.year + 1, 12, 31),
              ),
            for (final (i, m) in movies.indexed)
              m.id: ReleaseInfo(
                date: now.add(Duration(days: i * 9)),
                next: now.add(Duration(days: 1 + i * 9)),
              ),
          },
        ).encode(),
      );
      await store.prefs.set('language', lang);
      await store.prefs.set('ambiente', ambiente);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...store.overrides,
            gameSearchServiceProvider.overrideWithValue(
              HttpGameSearch('https://x', client: _longServer()),
            ),
            movieSearchServiceProvider.overrideWithValue(
              HttpMovieSearch('https://x', lang: 'es', client: _longServer()),
            ),
          ],
          child: const ConstelarApp(),
        ),
      );
      await wait(tester, 25);

      final errors = <String>{};
      var where = '';
      final previous = FlutterError.onError;
      FlutterError.onError = (d) {
        final at = RegExp(r'\S+/lib/\S+').firstMatch(d.toString())?[0];
        errors.add('$where: ${d.exceptionAsString().split('\n').first} @ $at');
      };
      try {
        for (final r in tabs) {
          where = r;
          appRouter.go(r);
          await wait(tester);
        }
        appRouter.go('/inicio');
        for (final r in both) {
          where = r;
          appRouter.push(r);
          await wait(tester, 12);
          appRouter.pop();
          await wait(tester, 6);
        }
        // The year's pages, one by one.
        where = '/tu-ano';
        appRouter.push('/tu-ano');
        await wait(tester, 12);
        for (var i = 0; i < 10; i++) {
          await tester.tapAt(Offset(size.width * 0.9, size.height * 0.6));
          await wait(tester, 14);
        }
        appRouter.pop();
        await wait(tester, 6);

        // And what floats over them.
        final nav = tester.element(find.byType(Scaffold).last);
        for (final (sheet, open) in <(String, VoidCallback)>[
          ('tonight', () => showTonightSheet(nav, movies)),
          (
            'racha',
            () => showGlassSheet<void>(nav, builder: (_) => const RachaSheet()),
          ),
        ]) {
          where = sheet;
          open();
          await wait(tester);
          Navigator.of(nav, rootNavigator: true).pop();
          await wait(tester, 6);
        }
      } finally {
        FlutterError.onError = previous;
      }
      expect(errors, isEmpty);

      appRouter.go('/inicio');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
