import 'dart:convert';

import 'package:constelar/data/local/page_store.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// How long titles are, kept on the phone between launches.
void main() {
  late MemoryPageStore store;
  late DateTime now;
  late List<String> asked;
  late bool offline;
  late int minutes;

  setUp(() {
    now = DateTime(2026, 12, 27, 12);
    store = MemoryPageStore()..now = () => now;
    asked = [];
    offline = false;
    minutes = 100;
  });

  // Each one, the app opened anew.
  HttpMovieSearch open() => HttpMovieSearch(
    'https://x.test/tmdb',
    lang: 'es',
    store: store,
    now: () => now,
    client: MockClient((req) async {
      if (offline) throw http.ClientException('offline');
      final items = req.url.queryParameters['items']!;
      asked.add(items);
      return http.Response(
        jsonEncode({
          'facts': {
            for (final k in items.split(',')) k: {'runtime': minutes},
          },
        }),
        200,
      );
    }),
  );

  Future<int?> runtime(HttpMovieSearch s, int id) async =>
      (await s.facts((id: id, series: false))).runtime;

  test('known from another day: there at once, and nothing asked', () async {
    expect(await runtime(open(), 1), 100);
    // Kept once it's written.
    await pumpEventQueue();
    now = now.add(const Duration(days: 1));
    offline = true;
    expect(await runtime(open(), 1), 100);
    expect(asked, ['movie:1']);
  });

  test('an old one shows at once and is asked again behind it', () async {
    await runtime(open(), 1);
    await pumpEventQueue();
    now = now.add(const Duration(days: 10));
    minutes = 120;
    final app = open();
    expect(await runtime(app, 1), 100);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(asked, hasLength(2));
    expect(await runtime(app, 1), 120);
    expect(await runtime(open(), 1), 120, reason: 'the new one is kept');
  });

  test('offline: unknown for now, asked again the next time', () async {
    offline = true;
    final app = open();
    expect(await runtime(app, 1), isNull);
    offline = false;
    expect(await runtime(app, 1), 100);
  });

  test('what is kept but broken is asked for again', () async {
    await store.write('tmdb:facts', '{"movie:1":[1,"nonsense"],"movie:2":7');
    expect(await runtime(open(), 1), 100);
    await store.write(
      'tmdb:facts',
      jsonEncode({
        'movie:1': [now.millisecondsSinceEpoch, 'nonsense'],
      }),
    );
    expect(await runtime(open(), 1), 100);
  });

  test('sixty at once go in three requests, and all are kept', () async {
    final app = open();
    await Future.wait([for (var i = 0; i < 60; i++) runtime(app, i)]);
    await pumpEventQueue();
    expect(asked, hasLength(3));
    offline = true;
    final next = open();
    expect(
      await Future.wait([for (var i = 0; i < 60; i++) runtime(next, i)]),
      everyElement(100),
    );
  });
}
