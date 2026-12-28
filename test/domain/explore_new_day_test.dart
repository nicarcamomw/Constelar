import 'dart:convert';

import 'package:constelar/data/local/page_store.dart';
import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/presentation/state/explore_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/memory_store.dart';

void main() {
  test('the app awake for days: Explorar\'s rows are asked for again each '
      'day, and once in it', () async {
    var now = DateTime(2026, 12, 7, 9);
    final asked = <String>[];
    var online = true;
    final client = MockClient((q) async {
      if (!online) throw http.ClientException('Failed host lookup');
      asked.add(q.url.path);
      final n = now.day;
      return http.Response(
        jsonEncode({
          'results': [
            for (var i = 0; i < 9; i++)
              {'id': n * 100 + i, 'name': 'M$n', 'title': 'T$n'},
          ],
          'page': 1,
          'totalPages': 1,
        }),
        200,
      );
    });
    DateTime clock() => now;
    // As on the phone: what came is kept there too.
    final pages = MemoryPageStore()..now = clock;
    final c = ProviderContainer(
      overrides: [
        ...MemoryStore().overrides,
        clockProvider.overrideWithValue(clock),
        gameSearchServiceProvider.overrideWithValue(
          HttpGameSearch('https://x', client: client, now: clock, store: pages),
        ),
        movieSearchServiceProvider.overrideWithValue(
          HttpMovieSearch(
            'https://y',
            lang: 'es',
            client: client,
            now: clock,
            store: pages,
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    const week = (
      trending: true,
      series: null,
      filters: MovieFilters(),
      genre: null,
      like: null,
    );
    const best = GameFilters(sort: GameSort.rating);
    c.listen(gamesProvider, (_, _) {});
    c.listen(moviesProvider, (_, _) {});
    // What Sunny's Buscar shows before typing.
    final feed = movieFeedPagesProvider((
      query: '',
      genre: null,
      series: null,
      filters: const MovieFilters(),
    ));
    c.listen(feed, (_, _) {});
    int searching() => c.read(feed).items.first.id;
    for (final p in [
      sunnyShelfProvider(week),
      tsukiShelfProvider(null),
      tsukiShelfProvider(best),
    ]) {
      c.listen(p, (_, _) {});
    }
    Future<List<int>> first() async => [
      (await c.read(sunnyShelfProvider(week).future)).first.id,
      (await c.read(tsukiShelfProvider(null).future)).first.id,
      (await c.read(tsukiShelfProvider(best).future)).first.id,
    ];
    await c.read(gamesProvider.future);
    await c.read(moviesProvider.future);
    expect(await first(), [700, 700, 700]);
    expect(searching(), 700);
    final before = asked.length;
    now = now.add(const Duration(hours: 1));
    c.invalidate(todayProvider);
    expect(await first(), [700, 700, 700]);
    expect(asked, hasLength(before), reason: 'the same day: nothing asked');

    now = now.add(const Duration(days: 1));
    c.invalidate(todayProvider);
    await c.pump();
    expect(await first(), [800, 800, 800]);

    await pumpEventQueue();
    expect(searching(), 800);

    // Another day, with no internet: the last known, not an error.
    online = false;
    now = now.add(const Duration(days: 1));
    c.invalidate(todayProvider);
    await c.pump();
    expect(await first(), [800, 800, 800]);
    await pumpEventQueue();
    expect(searching(), 800);
    expect(c.read(feed).error, isNull);
  });

  test('the rows that did not come are asked for again once the tab is left, '
      'not tomorrow', () async {
    var online = false;
    final asked = <String>[];
    final client = MockClient((q) async {
      asked.add(q.url.path);
      if (!online) throw http.ClientException('Failed host lookup');
      return http.Response(
        jsonEncode({
          'results': [
            for (var i = 0; i < 9; i++) {'id': 700 + i, 'name': 'M'},
          ],
        }),
        200,
      );
    });
    final c = ProviderContainer(
      overrides: [
        ...MemoryStore().overrides,
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 9)),
        gameSearchServiceProvider.overrideWithValue(
          HttpGameSearch('https://x', client: client),
        ),
      ],
    );
    addTearDown(c.dispose);
    const best = GameFilters(sort: GameSort.rating);
    final rows = [
      tsukiShelfProvider(null),
      tsukiShelfProvider(best),
      tsukiSimilarShelfProvider(7),
    ];
    for (final p in rows) {
      c.listen(p, (_, _) {}, onError: (_, _) {});
    }
    Future<void> rest() async {
      for (var i = 0; i < 20; i++) {
        await pumpEventQueue();
      }
    }

    await rest();
    for (final p in rows) {
      expect(c.read(p).hasError, isTrue);
    }
    online = true;
    c.read(exploreMissedProvider).askAgain();
    await rest();
    for (final p in rows) {
      expect(c.read(p).value, isNotEmpty);
    }
    // All there: nothing more to ask.
    final before = asked.length;
    c.read(exploreMissedProvider).askAgain();
    await rest();
    expect(asked, hasLength(before));
  });
}
