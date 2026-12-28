import 'dart:convert';

import 'package:constelar/data/local/page_store.dart';
import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/logic/release_day.dart';
import 'package:constelar/presentation/state/estrenos_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/memory_store.dart';

void main() {
  late DateTime now;
  late bool online;
  late String day, precision;
  late HttpGameSearch search;
  late MemoryStore store;
  late ProviderContainer c;

  Future<ReleaseCache> kept() async =>
      ReleaseCache.parse(await store.prefs.watch('estrenos').first);

  setUp(() {
    now = DateTime(2026, 12, 7, 9);
    online = true;
    day = '2026-12-31';
    precision = 'year';
    search = HttpGameSearch(
      'https://x',
      store: MemoryPageStore()..now = (() => now),
      now: () => now,
      client: MockClient((q) async {
        if (!online) throw http.ClientException('Failed host lookup');
        return http.Response(
          jsonEncode({
            'game': {
              'id': 42,
              'name': 'Estrella Lejana',
              'releaseDate': day,
              'releasePrecision': precision,
            },
          }),
          200,
        );
      }),
    );
    final at = DateTime(2026, 10);
    store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'g',
          title: 'Estrella Lejana',
          status: GameStatus.pendiente,
          igdbId: 42,
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    c = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now),
        gameSearchServiceProvider.overrideWithValue(search),
        movieSearchServiceProvider.overrideWithValue(const DemoMovieSearch()),
      ],
    );
    addTearDown(c.dispose);
  });

  test('a launch day is asked for right now: not the copy its page left on '
      'the phone', () async {
    await search.game(42); // Its page was opened: kept.
    day = '2026-12-20';
    precision = 'day';
    await c.read(estrenosRefresherProvider).refreshIfStale();
    var info = (await kept()).items['g:g']!;
    expect(info.date, DateTime(2026, 12, 20));
    expect(info.said, DatePrecision.day);
    // And its page has it too.
    expect((await search.game(42))!.releaseDate, DateTime(2026, 12, 20));

    // The app awake for days: asked again all the same.
    now = now.add(const Duration(days: 1));
    day = '2027-02-01';
    await c.read(estrenosRefresherProvider).refreshIfStale();
    info = (await kept()).items['g:g']!;
    expect(info.date, DateTime(2027, 2));
  });

  test('with no internet the copy kept is no answer: asked again on the '
      'next start', () async {
    await search.game(42);
    online = false;
    await c.read(estrenosRefresherProvider).refreshIfStale();
    expect((await kept()).isStale(now), isTrue);
    online = true;
    await c.read(estrenosRefresherProvider).refreshIfStale();
    expect((await kept()).isStale(now), isFalse);
    expect((await kept()).items['g:g']!.said, DatePrecision.year);
  });
}
