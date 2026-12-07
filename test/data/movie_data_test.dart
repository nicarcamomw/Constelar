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
      final r = await search.search('chihiro');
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
      );
      await expectLater(search.movie(1), throwsA(isA<SearchFailed>()));
      fail = false;
      expect((await search.movie(1))!.runtime, 90);
      await search.movie(1);
      expect(calls, 2);
    });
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
      expect((await demo.search('chihiro')).single.id, 129);
      expect((await demo.search('기생충')).single.id, 496243);
      expect((await demo.search('nolan')).single.id, 157336);
      expect(await demo.similar(438631), isNotEmpty);
    },
  );
}
