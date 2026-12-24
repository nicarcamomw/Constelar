import 'dart:convert';

import 'package:constelar/data/remote/game_search_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('parses results and asks the right endpoint', () async {
    late Uri asked;
    final client = MockClient((req) async {
      asked = req.url;
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'results': [
              {
                'id': 14593,
                'name': 'Hollow Knight',
                'year': 2017,
                'coverId': 'co93cr',
                'genres': ['Metroidvania', 'Indie'],
                'platforms': ['PC', 'Switch'],
                'rating': 90,
                'summary': 'Hallownest',
              },
              {'id': 1, 'name': 'Sin datos'},
            ],
          }),
        ),
        200,
      );
    });
    final service = HttpGameSearch('https://example.test/igdb', client: client);
    final results = await service.search('hollow knight');
    expect(asked.path, '/igdb/search');
    expect(asked.queryParameters['q'], 'hollow knight');
    expect(results, hasLength(2));
    expect(results.first.genres, ['Metroidvania', 'Indie']);
    expect(
      results.first.coverUrl(),
      'https://images.igdb.com/igdb/image/upload/t_cover_big/co93cr.jpg',
    );
    expect(results.last.coverUrl(), isNull);
    expect(results.last.platforms, isEmpty);
  });

  test('a game\'s details: launch day per platform, asked once', () async {
    var calls = 0;
    final client = MockClient((req) async {
      calls++;
      expect(req.url.path, '/igdb/game');
      expect(req.url.queryParameters['id'], '119133');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'game': {
              'id': 119133,
              'name': 'Elden Ring',
              'year': 2022,
              'releaseDate': '2022-02-25',
              'platformNames': ['PC (Windows)', 'PlayStation 5'],
              'releases': [
                {
                  'platform': 'PC (Windows)',
                  'date': '2022-02-25',
                  'label': null,
                },
                {'platform': 'Nintendo Switch 2', 'date': null, 'label': 'TBD'},
              ],
            },
          }),
        ),
        200,
      );
    });
    final service = HttpGameSearch('https://example.test/igdb', client: client);
    final g = (await service.game(119133))!;
    expect(g.releaseDate, DateTime(2022, 2, 25));
    expect(g.platformNames, ['PC (Windows)', 'PlayStation 5']);
    expect(g.releases.first.date, DateTime(2022, 2, 25));
    expect(g.releases.last.date, isNull);
    expect(g.releases.last.label, 'TBD');
    await service.game(119133);
    expect(calls, 1, reason: 'remembered while the app runs');
  });

  test('an older backend (no launch days) still reads', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'game': {
            'id': 1,
            'name': 'Viejo',
            'year': 2017,
            'platforms': ['PC'],
          },
        }),
        200,
      ),
    );
    final g = (await HttpGameSearch('https://x.test', client: client).game(1))!;
    expect(g.releaseDate, isNull);
    expect(g.releases, isEmpty);
    expect(g.year, 2017);
  });

  test('HTTP errors become SearchFailed', () async {
    final service = HttpGameSearch(
      'https://example.test/igdb',
      client: MockClient((_) async => http.Response('', 502)),
    );
    expect(service.trending(), throwsA(isA<SearchFailed>()));
  });

  test('the unconfigured service says so', () {
    expect(
      const UnconfiguredGameSearch().search('x'),
      throwsA(isA<SearchNotConfigured>()),
    );
  });

  test('a search is asked once; going back to it costs nothing', () async {
    final asked = <String>[];
    var fail = true;
    final client = MockClient((req) async {
      asked.add(req.url.queryParameters['q'] ?? req.url.path);
      if (req.url.queryParameters['q'] == 'broken' && fail) {
        return http.Response('no', 500);
      }
      return http.Response(jsonEncode({'results': <Object>[]}), 200);
    });
    final service = HttpGameSearch('https://example.test/igdb', client: client)
      ..retryPause = Duration.zero;
    await service.search('hollow');
    await service.search('hollow k');
    await service.search(' Hollow ');
    expect(asked, ['hollow', 'hollow k'], reason: 'same words, same answer');

    await service.trending();
    await service.trending();
    expect(asked.where((a) => a.endsWith('/trending')), hasLength(1));

    // A failure is asked once more by itself, then said; it isn't
    // remembered: the retry really asks again.
    await expectLater(service.search('broken'), throwsA(isA<SearchFailed>()));
    expect(asked.where((a) => a == 'broken'), hasLength(2));
    fail = false;
    await service.search('broken');
    expect(asked.where((a) => a == 'broken'), hasLength(3));
  });

  test("a saga or a studio that didn't come is asked for again", () async {
    var fail = true;
    final client = MockClient((req) async {
      if (fail) return http.Response('no', 500);
      return http.Response(
        jsonEncode({
          'name': 'Hollow Knight',
          'studio': {'id': 7, 'name': 'Team Cherry'},
          'results': [
            {'id': 1, 'name': 'Hollow Knight'},
            {'id': 2, 'name': 'Silksong'},
          ],
        }),
        200,
      );
    });
    final service = HttpGameSearch('https://example.test/igdb', client: client)
      ..retryPause = Duration.zero;
    await expectLater(service.saga(1), throwsA(isA<SearchFailed>()));
    await expectLater(service.studio(7), throwsA(isA<SearchFailed>()));
    fail = false;
    expect((await service.saga(1))?.games, hasLength(2));
    expect((await service.studio(7))?.name, 'Team Cherry');
  });

  test('a hiccup is asked again before the screen hears of it', () async {
    var calls = 0;
    final client = MockClient((req) async {
      calls++;
      if (calls == 1) return http.Response('busy', 502);
      return http.Response(jsonEncode({'results': <Object>[]}), 200);
    });
    final service = HttpGameSearch('https://example.test/igdb', client: client)
      ..retryPause = Duration.zero;
    expect(await service.search('god of'), isEmpty);
    expect(calls, 2);
  });
}
