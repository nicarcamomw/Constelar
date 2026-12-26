import 'dart:convert';

import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('a movie survives SQLite whole, viewings and all', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = DriftMovieRepository(db);
    final at = DateTime(2026, 12, 1, 21, 30);
    final m = Movie(
      id: 'tmdb:129',
      tmdbId: 129,
      title: 'El viaje de Chihiro',
      originalTitle: '千と千尋の神隠し',
      year: 2001,
      poster: '/c.jpg',
      genres: const ['animacion', 'fantasia'],
      runtime: 125,
      directors: const ['Hayao Miyazaki'],
      imdbId: 'tt0245429',
      status: MovieStatus.vista,
      rating: 5,
      review: 'Sin cara.',
      viewings: [at, at.add(const Duration(days: 300))],
      addedAt: at,
      updatedAt: at,
    );
    await repo.save(m);
    final back = (await repo.watch('tmdb:129').first)!;
    expect(back.title, m.title);
    expect(back.originalTitle, m.originalTitle);
    expect(back.genres, m.genres);
    expect(back.directors, m.directors);
    expect(back.viewings, m.viewings);
    expect(back.status, MovieStatus.vista);
    expect(back.rating, 5);
    expect(back.review, 'Sin cara.');
    expect((await repo.watchAll().first).length, 1);
    await repo.delete('tmdb:129');
    expect(await repo.watch('tmdb:129').first, isNull);
  });

  group('HttpMovieSearch', () {
    test('asks in the app language and parses the answer', () async {
      final asked = <Uri>[];
      final search = HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'ja',
        client: MockClient((req) async {
          asked.add(req.url);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'results': [
                  {'id': 129, 'title': '千と千尋の神隠し', 'genres': <String>[]},
                ],
              }),
            ),
            200,
          );
        }),
      );
      final r = (await search.search('chihiro')).items;
      expect(r.single.title, '千と千尋の神隠し');
      expect(asked.single.path, '/tmdb/search');
      expect(asked.single.queryParameters['lang'], 'ja');
      expect(asked.single.queryParameters['q'], 'chihiro');
    });

    test('a kind is asked of the server; each search is asked once', () async {
      final asked = <Uri>[];
      final search = HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        client: MockClient((req) async {
          asked.add(req.url);
          return http.Response(jsonEncode({'results': <Object>[]}), 200);
        }),
      );
      await search.search('Dune', series: true);
      await search.search('  dune ', series: true); // the same search
      await search.search('dune');
      await search.trending(series: false);
      expect(asked, hasLength(3));
      expect(asked[0].queryParameters['type'], 'tv');
      expect(asked[0].queryParameters['q'], 'dune');
      expect(asked[1].queryParameters.containsKey('type'), isFalse);
      expect(asked[2].path, '/tmdb/trending');
      expect(asked[2].queryParameters['type'], 'movie');
    });

    test('pages, people, someone\'s titles', () async {
      final asked = <Uri>[];
      final search = HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        client: MockClient((req) async {
          asked.add(req.url);
          final body = switch (req.url.path) {
            '/tmdb/people' => {
              'people': [
                {
                  'id': 505710,
                  'name': 'Zendaya',
                  'photo': '/z.jpg',
                  'department': 'acting',
                  'knownFor': ['Dune'],
                },
              ],
              'page': 1,
              'totalPages': 1,
            },
            '/tmdb/person' => {
              'person': {'id': 505710, 'name': 'Zendaya'},
              'results': [
                {'id': 438631, 'title': 'Dune', 'role': 'Chani'},
              ],
            },
            _ => {
              'results': [
                {'id': 1, 'title': 'Uno'},
              ],
              'page': 2,
              'totalPages': 9,
            },
          };
          return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
        }),
      );
      final p = await search.discover('terror', series: false, page: 2);
      expect(p.items.single.title, 'Uno');
      expect(p.hasMore, isTrue);
      expect(asked.last.path, '/tmdb/discover');
      expect(asked.last.queryParameters['genre'], 'terror');
      expect(asked.last.queryParameters['page'], '2');
      expect(asked.last.queryParameters['type'], 'movie');

      final people = await search.people('  Zendaya ');
      expect(people.items.single.department, 'acting');
      expect(asked.last.queryParameters['q'], 'zendaya');
      final works = (await search.person(505710))!;
      expect(works.person.name, 'Zendaya');
      expect(works.works.single.role, 'Chani');
      await search.person(505710);
      expect(asked.where((u) => u.path == '/tmdb/person'), hasLength(1));
    });

    test('streaming logos: titles shown together go in one request', () async {
      final asked = <Uri>[];
      final search = HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        region: 'MX',
        client: MockClient((req) async {
          asked.add(req.url);
          return http.Response(
            jsonEncode({
              'providers': {
                'movie:1': [
                  {'name': 'Netflix', 'logo': '/nf.jpg'},
                ],
                'tv:2': <Object>[],
              },
            }),
            200,
          );
        }),
      );
      final a = search.streaming((id: 1, series: false));
      final b = search.streaming((id: 2, series: true));
      final c = search.streaming((id: 3, series: false));
      // Not answered is not "nowhere": told apart, and asked again later.
      final unanswered = expectLater(c, throwsA(isA<SearchFailed>()));
      expect((await a).single.name, 'Netflix');
      expect(await b, isEmpty);
      await unanswered;
      expect(asked, hasLength(1));
      expect(asked.single.queryParameters['items'], 'movie:1,tv:2,movie:3');
      expect(asked.single.queryParameters['region'], 'MX');
      await search.streaming((id: 1, series: false));
      expect(asked, hasLength(1));
      await expectLater(
        search.streaming((id: 3, series: false)),
        throwsA(isA<SearchFailed>()),
      );
      expect(asked, hasLength(2));
    });

    test('details are asked once; a failure can be retried', () async {
      var calls = 0;
      var fail = true;
      final search = HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        client: MockClient((req) async {
          calls++;
          if (fail) return http.Response('', 502);
          return http.Response(
            jsonEncode({
              'movie': {'id': 1, 'title': 'Uno', 'runtime': 90},
            }),
            200,
          );
        }),
      )..retryPause = Duration.zero;
      // Asked once more by itself before it fails.
      await expectLater(search.movie(1), throwsA(isA<SearchFailed>()));
      expect(calls, 2);
      fail = false;
      expect((await search.movie(1))!.runtime, 90);
      await search.movie(1);
      expect(calls, 3);
    });
  });

  test('a movie says its saga, asked once for all of its movies', () async {
    final asked = <Uri>[];
    final search = HttpMovieSearch(
      'https://x.test/tmdb',
      lang: 'es',
      client: MockClient((req) async {
        asked.add(req.url);
        return http.Response(
          jsonEncode(
            req.url.path.endsWith('/saga')
                ? {
                    'results': [
                      for (final id in [557, 558, 559])
                        {'id': id, 'kind': 'movie', 'title': 'S $id'},
                    ],
                  }
                : {
                    'movie': {
                      'id': 558,
                      'title': 'S 558',
                      'sagas': [
                        {'id': '556', 'name': 'Spider-Man de Tobey Maguire'},
                        {'id': 3},
                      ],
                    },
                  },
          ),
          200,
        );
      }),
    );
    final saga = (await search.movie(558))!.sagas.single;
    expect((saga.id, saga.name), ('556', 'Spider-Man de Tobey Maguire'));
    expect((await search.saga(saga.id)).map((m) => m.id), [557, 558, 559]);
    await search.saga(saga.id);
    expect(asked, hasLength(2));
    expect(asked.last.queryParameters, {'id': '556', 'lang': 'es'});
  });

  test('a series is asked at /tv; a movie with its id stays apart', () async {
    final asked = <String>[];
    final search = HttpMovieSearch(
      'https://x.test/tmdb',
      lang: 'es',
      client: MockClient((req) async {
        asked.add('${req.url.path}?${req.url.query}');
        final tv = req.url.path.endsWith('/tv');
        return http.Response(
          jsonEncode({
            'movie': {
              'id': 1,
              'kind': tv ? 'tv' : 'movie',
              'title': tv ? 'Serie' : 'Pelicula',
              'seasons': tv ? 2 : null,
              'episodes': tv ? 16 : null,
            },
          }),
          200,
        );
      }),
    );
    final s = (await search.movie(1, series: true))!;
    final m = (await search.movie(1))!;
    expect(s.isSeries, isTrue);
    expect(s.episodes, 16);
    expect(m.isSeries, isFalse);
    expect(asked.first, startsWith('/tmdb/tv?'));
    expect(asked.last, startsWith('/tmdb/movie?'));
  });

  test(
    'the demo catalog finds by title, original title and director',
    () async {
      const demo = DemoMovieSearch();
      expect((await demo.search('chihiro')).items.single.id, 129);
      expect((await demo.search('기생충')).items.single.id, 496243);
      expect((await demo.search('nolan')).items.single.id, 157336);
      expect(await demo.similar(438631), isNotEmpty);
    },
  );
}
