import 'package:constelar/data/remote/adaptation_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_detail_screen.dart';
import 'package:constelar/presentation/state/adaptation_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/memory_store.dart';

final _at = DateTime(2026, 12, 1);

class _Bridge implements AdaptationService {
  _Bridge({this.movies = const [], this.games = const []});
  final List<MovieResult> movies;
  final List<GameResult> games;
  final asked = <List<String>>[];
  final askedGames = <(List<String>, int?)>[];

  @override
  Future<List<MovieResult>> adaptationsOf(List<String> names) async {
    asked.add(names);
    return movies;
  }

  @override
  Future<List<GameResult>> originalsOf(List<String> names, {int? year}) async {
    askedGames.add((names, year));
    return games;
  }
}

const _re = MovieResult(
  id: 1576,
  title: 'Resident Evil',
  year: 2002,
  basedOnGame: true,
);
const _raccoon = MovieResult(
  id: 460458,
  title: 'Resident Evil: Bienvenidos a Raccoon City',
  year: 2021,
  basedOnGame: true,
);

Game _world(GameStatus status) => Game(
  id: 'w',
  title: 'Resident Evil 4',
  status: status,
  igdbId: 132181,
  addedAt: _at,
  updatedAt: _at,
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<String?> pumpRoute(
    WidgetTester tester, {
    required String start,
    required List<Object> overrides,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? opened;
    final router = GoRouter(
      initialLocation: start,
      routes: [
        GoRoute(
          path: '/juego/igdb/:igdb',
          builder: (_, s) {
            opened = s.uri.toString();
            return const Text('pagina de mundo');
          },
        ),
        GoRoute(
          path: '/juego/:id',
          builder: (_, s) => start == '/juego/w'
              ? const GameDetailScreen(id: 'w')
              : Builder(
                  builder: (_) {
                    opened = s.uri.toString();
                    return const Text('mundo propio');
                  },
                ),
        ),
        GoRoute(
          path: '/pelicula/:id',
          builder: (_, s) {
            final id = Uri.decodeComponent(s.pathParameters['id']!);
            if (id == 'm') return const MovieDetailScreen(id: 'm');
            opened = s.uri.toString();
            return const Text('ficha de peli');
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...overrides.cast()],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return opened;
  }

  List<Object> worldOverrides(Game game, _Bridge bridge) {
    final store = MemoryStore(games: MemoryGameRepository([game]));
    return [
      ...store.overrides,
      clockProvider.overrideWithValue(() => _at),
      gameDetailsProvider.overrideWith(
        (ref, id) async => GameResult(
          id: id,
          name: 'Resident Evil 4',
          year: 2023,
          franchises: const ['Resident Evil'],
        ),
      ),
      similarGamesProvider.overrideWith((ref, id) async => const []),
      adaptationServiceProvider.overrideWithValue(bridge),
    ];
  }

  testWidgets(
    'a finished world shows its movies right under its progress, and opens them',
    (tester) async {
      final bridge = _Bridge(movies: const [_re, _raccoon]);
      await pumpRoute(
        tester,
        start: '/juego/w',
        overrides: worldOverrides(_world(GameStatus.terminado), bridge),
      );
      // Asked with its name and its franchise.
      expect(bridge.asked.single, ['Resident Evil 4', 'Resident Evil']);
      expect(find.text('EN SUNNY'), findsOneWidget);
      expect(
        find.text('Terminaste este mundo. Su historia sigue en Sunny.'),
        findsOneWidget,
      );
      expect(find.text('Resident Evil'), findsOneWidget);
      expect(find.text('2002'), findsOneWidget);
      // Above its notes: in sight as soon as it's finished.
      expect(
        tester.getTopLeft(find.text('EN SUNNY')).dy,
        lessThan(tester.getTopLeft(find.text('APUNTES')).dy),
      );

      await tester.tap(find.bySemanticsLabel('Resident Evil, 2002'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('ficha de peli'), findsOneWidget);
    },
  );

  testWidgets('a world still going has them further down, without the note', (
    tester,
  ) async {
    final bridge = _Bridge(movies: const [_re]);
    await pumpRoute(
      tester,
      start: '/juego/w',
      overrides: worldOverrides(_world(GameStatus.jugando), bridge),
    );
    expect(find.text('EN SUNNY'), findsOneWidget);
    expect(
      find.text('Terminaste este mundo. Su historia sigue en Sunny.'),
      findsNothing,
    );
    expect(
      tester.getTopLeft(find.text('EN SUNNY')).dy,
      greaterThan(tester.getTopLeft(find.text('APUNTES')).dy),
    );
  });

  testWidgets('a world with none shows nothing at all', (tester) async {
    final with_ = _Bridge(movies: const [_re]);
    await pumpRoute(
      tester,
      start: '/juego/w',
      overrides: worldOverrides(_world(GameStatus.terminado), with_),
    );
    final genresWith = tester.getTopLeft(find.byType(Scrollable).first);
    expect(genresWith, isNotNull);

    final none = _Bridge();
    await tester.pumpWidget(const SizedBox());
    await pumpRoute(
      tester,
      start: '/juego/w',
      overrides: worldOverrides(_world(GameStatus.terminado), none),
    );
    expect(none.asked, isNotEmpty);
    expect(find.text('EN SUNNY'), findsNothing);
    expect(
      find.text('Terminaste este mundo. Su historia sigue en Sunny.'),
      findsNothing,
    );
  });

  List<Object> movieOverrides(
    Movie movie,
    MovieResult details,
    _Bridge bridge, {
    List<Game> games = const [],
  }) {
    final store = MemoryStore(
      movies: MemoryMovieRepository([movie]),
      games: MemoryGameRepository(games),
    );
    return [
      ...store.overrides,
      clockProvider.overrideWithValue(() => _at),
      movieDetailsProvider.overrideWith((ref, t) async => details),
      movieSimilarProvider.overrideWith((ref, t) async => const []),
      adaptationServiceProvider.overrideWithValue(bridge),
    ];
  }

  Movie seenMovie({MovieStatus status = MovieStatus.vista}) => Movie(
    id: 'm',
    title: 'Resident Evil',
    status: status,
    tmdbId: 1576,
    year: 2002,
    addedAt: _at,
    updatedAt: _at,
  );

  testWidgets(
    "a seen movie made from a game shows where it was born, in Tsuki",
    (tester) async {
      final bridge = _Bridge(
        games: const [
          GameResult(id: 2, name: 'Resident Evil', year: 1996),
          GameResult(id: 132181, name: 'Resident Evil 4', year: 2005),
        ],
      );
      await pumpRoute(
        tester,
        start: '/pelicula/m',
        overrides: movieOverrides(
          seenMovie(),
          const MovieResult(
            id: 1576,
            title: 'Resident Evil',
            originalTitle: 'Resident Evil (2002)',
            year: 2002,
            basedOnGame: true,
          ),
          bridge,
          games: [_world(GameStatus.terminado)],
        ),
      );
      expect(bridge.askedGames.single.$1, [
        'Resident Evil',
        'Resident Evil (2002)',
      ]);
      expect(bridge.askedGames.single.$2, 2002);
      expect(find.text('VIENE DE TSUKI'), findsOneWidget);
      expect(
        find.text('Ya la viste. El mundo donde nació te espera en Tsuki.'),
        findsOneWidget,
      );
      // One not in the library opens its page; the one there opens yours.
      await tester.tap(find.bySemanticsLabel('Resident Evil, 1996'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('pagina de mundo'), findsOneWidget);
    },
  );

  testWidgets('one of your worlds opens as yours', (tester) async {
    final bridge = _Bridge(
      games: const [
        GameResult(id: 132181, name: 'Resident Evil 4', year: 2005),
      ],
    );
    await pumpRoute(
      tester,
      start: '/pelicula/m',
      overrides: movieOverrides(
        seenMovie(status: MovieStatus.porVer),
        _re,
        bridge,
        games: [_world(GameStatus.terminado)],
      ),
    );
    expect(find.text('VIENE DE TSUKI'), findsOneWidget);
    expect(
      find.text('Ya la viste. El mundo donde nació te espera en Tsuki.'),
      findsNothing,
    );
    await tester.tap(find.bySemanticsLabel('Resident Evil 4, 2005'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('mundo propio'), findsOneWidget);
  });

  testWidgets('a movie not made from a game never asks', (tester) async {
    final bridge = _Bridge(
      games: const [GameResult(id: 1, name: 'Dune', year: 1992)],
    );
    await pumpRoute(
      tester,
      start: '/pelicula/m',
      overrides: movieOverrides(
        seenMovie(),
        const MovieResult(id: 438631, title: 'Dune', year: 2021),
        bridge,
      ),
    );
    expect(bridge.askedGames, isEmpty);
    expect(find.text('VIENE DE TSUKI'), findsNothing);
  });

  group('HttpAdaptations', () {
    test(
      'asks each proxy once, with clean names, and reads the answer',
      () async {
        final urls = <Uri>[];
        final client = MockClient((req) async {
          urls.add(req.url);
          if (req.url.path.endsWith('/adaptations')) {
            return http.Response(
              '{"results":[{"id":1576,"title":"Resident Evil","kind":"movie","year":2002}]}',
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            '{"results":[{"id":2,"name":"Resident Evil","year":1996}]}',
            200,
          );
        });
        final s = HttpAdaptations(
          tmdbUrl: 'https://x/tmdb',
          igdbUrl: 'https://x/igdb',
          lang: 'es',
          client: client,
        );
        final movies = await s.adaptationsOf([
          'Resident Evil 4',
          ' resident evil 4 ',
          'Resident | Evil',
        ]);
        await s.adaptationsOf(['Resident Evil 4', 'Resident | Evil']);
        expect(movies.single.title, 'Resident Evil');
        expect(urls.single.queryParameters, {
          'names': 'Resident Evil 4|Resident Evil',
          'lang': 'es',
        });
        final games = await s.originalsOf(['Resident Evil'], year: 2002);
        expect(games.single.year, 1996);
        expect(urls.last.path, '/igdb/originals');
        expect(urls.last.queryParameters, {
          'names': 'Resident Evil',
          'year': '2002',
        });
      },
    );

    test(
      "without a proxy there's nothing to ask; a failure isn't kept",
      () async {
        var calls = 0;
        var fail = true;
        final client = MockClient((req) async {
          calls++;
          return fail
              ? http.Response('{}', 502)
              : http.Response('{"results":[]}', 200);
        });
        final none = HttpAdaptations(tmdbUrl: '', igdbUrl: '', client: client);
        expect(await none.adaptationsOf(['Halo']), isEmpty);
        expect(await none.originalsOf(['Halo']), isEmpty);
        expect(calls, 0);

        final s = HttpAdaptations(
          tmdbUrl: 'https://x',
          igdbUrl: '',
          client: client,
        );
        await expectLater(s.adaptationsOf(['Halo']), throwsA(anything));
        fail = false;
        expect(await s.adaptationsOf(['Halo']), isEmpty);
        expect(calls, 2);
      },
    );
  });
}
