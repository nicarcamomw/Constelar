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
}
