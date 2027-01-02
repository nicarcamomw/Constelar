import 'dart:convert';
import 'dart:io';

import 'package:constelar/data/local/page_store.dart';
import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/domain/entities/game_guide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _titles(String title) => http.Response.bytes(
  utf8.encode(
    jsonEncode({
      'results': [
        {'id': 1, 'title': title, 'genres': <String>[]},
      ],
      'page': 1,
      'totalPages': 3,
    }),
  ),
  200,
);

void main() {
  group('keptAnswer', () {
    test('without a copy it waits for the answer, then keeps it', () async {
      final store = MemoryPageStore();
      final v = await keptAnswer(
        store: store,
        key: 'k',
        fetch: () async => '"fresh"',
        parse: (t) => jsonDecode(t) as String,
      );
      expect(v, 'fresh');
      await Future<void>.delayed(Duration.zero);
      expect(store.entries['k']!.text, '"fresh"');
    });

    test('a copy from before the answer had it all waits for it, and shows '
        'only without a connection', () async {
      final store = MemoryPageStore()
        ..entries['k'] = (at: DateTime(2026, 12, 7, 10), text: '"old"');
      Future<String> ask(Future<String> Function() fetch) => keptAnswer(
        store: store,
        key: 'k',
        fetch: fetch,
        parse: (t) => jsonDecode(t) as String,
        whole: (t) => t.contains('new'),
        now: () => DateTime(2026, 12, 7, 12),
      );
      expect(await ask(() async => throw 'offline'), 'old');
      expect(await ask(() async => '"new"'), 'new');
      expect(await ask(() async => '"newer"'), 'new', reason: 'whole by now');
    });

    test(
      'a young copy shows at once; the answer comes for next time',
      () async {
        final store = MemoryPageStore()
          ..entries['k'] = (at: DateTime(2026, 12, 7, 10), text: '"old"');
        String? next;
        final v = await keptAnswer(
          store: store,
          key: 'k',
          fetch: () async => '"fresh"',
          parse: (t) => jsonDecode(t) as String,
          onFresh: (f) => next = f,
          now: () => DateTime(2026, 12, 7, 12),
        );
        expect(v, 'old');
        await Future<void>.delayed(Duration.zero);
        expect(next, 'fresh');
        expect(store.entries['k']!.text, '"fresh"');
      },
    );

    test('one younger than freshFor is the answer, and nothing is asked; '
        'older, or from the future, it asks', () async {
      final store = MemoryPageStore()
        ..entries['k'] = (at: DateTime(2026, 12, 7, 10), text: '"old"');
      var asked = 0;
      Future<String> at(DateTime now) => keptAnswer(
        store: store,
        key: 'k',
        fetch: () async {
          asked++;
          throw 'offline';
        },
        parse: (t) => jsonDecode(t) as String,
        freshFor: const Duration(hours: 3),
        now: () => now,
      );
      expect(await at(DateTime(2026, 12, 7, 12)), 'old');
      expect(asked, 0);
      expect(await at(DateTime(2026, 12, 7, 14)), 'old');
      expect(asked, 1);
      expect(await at(DateTime(2026, 12, 7, 9)), 'old');
      expect(asked, 2);
      store.entries['k'] = (at: DateTime(2026, 12, 7, 10), text: '{broken');
      await expectLater(at(DateTime(2026, 12, 7, 11)), throwsA('offline'));
      expect(asked, 3, reason: 'a broken copy is no answer');
    });

    test('one not settled shows at once, and is asked again however young; '
        'settled, no more', () async {
      final store = MemoryPageStore()
        ..entries['k'] = (at: DateTime(2026, 12, 7, 10), text: '"none"')
        ..now = () => DateTime(2026, 12, 7, 11);
      var asked = 0;
      final fresh = <String>[];
      Future<String> read() => keptAnswer(
        store: store,
        key: 'k',
        fetch: () async {
          asked++;
          return '"its way"';
        },
        parse: (t) => jsonDecode(t) as String,
        onFresh: fresh.add,
        freshFor: const Duration(days: 7),
        settled: (t) => t.contains('way'),
        now: () => DateTime(2026, 12, 7, 11),
      );
      expect(await read(), 'none');
      await pumpEventQueue();
      expect(asked, 1);
      expect(fresh, ['its way']);
      expect(await read(), 'its way');
      expect(asked, 1);
    });

    test(
      'an old copy waits for the answer, but saves the day offline',
      () async {
        final store = MemoryPageStore()
          ..entries['k'] = (at: DateTime(2026, 11, 1), text: '"old"');
        final now = DateTime(2026, 12, 7);
        expect(
          await keptAnswer(
            store: store,
            key: 'k',
            fetch: () async => '"fresh"',
            parse: (t) => jsonDecode(t) as String,
            now: () => now,
          ),
          'fresh',
        );
        store.entries['k'] = (at: DateTime(2026, 11, 1), text: '"old"');
        expect(
          await keptAnswer(
            store: store,
            key: 'k',
            fetch: () async => throw const SearchFailed('offline'),
            parse: (t) => jsonDecode(t) as String,
            now: () => now,
          ),
          'old',
        );
      },
    );

    test('a broken copy is ignored and a broken answer never kept', () async {
      final store = MemoryPageStore()
        ..entries['k'] = (at: DateTime.now(), text: '{nope');
      await expectLater(
        keptAnswer(
          store: store,
          key: 'k',
          fetch: () async => '<html>',
          parse: (t) => jsonDecode(t) as Object,
        ),
        throwsFormatException,
      );
      expect(store.entries['k']!.text, '{nope');
    });
  });

  test('the same answer kept twice at once is one of the two, whole', () async {
    final dir = Directory.systemTemp.createTempSync('constelar-pages');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = FilePageStore(Future.value(dir));
    for (var i = 0; i < 40; i++) {
      final long = 'a' * 400000, short = 'b' * (1000 + i);
      await Future.wait([store.write('k', long), store.write('k', short)]);
      // The last one asked for.
      expect((await store.read('k'))?.text == short, isTrue, reason: '$i');
    }
  });

  test('FilePageStore keeps any key in its folder', () async {
    final dir = await Directory.systemTemp.createTemp('pages');
    addTearDown(() => dir.delete(recursive: true));
    final store = FilePageStore(Future.value(dir));
    expect(await store.read('tmdb:es:CL:d:all:ciencia ficción:1'), isNull);
    await store.write('tmdb:es:CL:d:all:ciencia ficción:1', '{"a":1}');
    final got = await store.read('tmdb:es:CL:d:all:ciencia ficción:1');
    expect(got!.text, '{"a":1}');
    expect(await store.read('tmdb:es:CL:d:all:terror:1'), isNull);

    // A key longer than a file's name can be, and another that only
    // differs at its end.
    final long = 'igdb:ttb:${List.generate(80, (i) => 100000 + i).join(',')}';
    await store.write(long, '{"b":2}');
    expect((await store.read(long))?.text, '{"b":2}');
    expect(await store.read('${long}1'), isNull);
    expect(await store.read('${long.substring(0, long.length - 1)}x'), isNull);
  });

  test('FilePageStore keeps only the newest answers', () async {
    final dir = await Directory.systemTemp.createTemp('pages');
    addTearDown(() => dir.delete(recursive: true));
    final pages = Directory('${dir.path}/pages')..createSync();
    final old = DateTime(2026, 1, 1);
    for (var i = 0; i < FilePageStore.keep + 5; i++) {
      File('${pages.path}/old$i.json')
        ..writeAsStringSync('{}')
        ..setLastModifiedSync(old);
    }
    final store = FilePageStore(Future.value(dir));
    await store.write('new', '{"a":1}');
    // The pruning runs on its own after the write.
    for (
      var i = 0;
      i < 50 && pages.listSync().length > FilePageStore.keep;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(pages.listSync(), hasLength(FilePageStore.keep));
    expect((await store.read('new'))!.text, '{"a":1}');
  });

  test(
    'Sunny opens trending from the last launch, then refreshes it',
    () async {
      final store = MemoryPageStore();
      var title = 'Dune';
      var calls = 0;
      HttpMovieSearch launch() => HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        store: store,
        client: MockClient((req) async {
          calls++;
          return _titles(title);
        }),
      );

      // First launch: nothing kept, the answer is waited for and kept.
      expect((await launch().trending()).items.single.title, 'Dune');
      await Future<void>.delayed(Duration.zero);

      // Next launch: last time's list at once, while the new one comes.
      title = 'Wicked';
      final second = launch();
      final page = await second.trending();
      expect(page.items.single.title, 'Dune');
      expect(page.totalPages, 3);
      await Future<void>.delayed(Duration.zero);
      expect(calls, 2);
      // Back to it in the same launch: the fresh one, with no request.
      expect((await second.trending()).items.single.title, 'Wicked');
      expect(calls, 2);
      // Only the first page is kept; a search isn't.
      await second.trending(page: 2);
      await second.search('dune');
      expect(store.entries.keys, ['tmdb:es:CL:t:all:1']);
    },
  );

  test('Tsuki keeps its trending list between launches too', () async {
    final store = MemoryPageStore();
    var name = 'Hades';
    HttpGameSearch launch() => HttpGameSearch(
      'https://x.test/igdb',
      store: store,
      client: MockClient(
        (req) async => http.Response(
          jsonEncode({
            'results': [
              {'id': 7, 'name': name},
            ],
          }),
          200,
        ),
      ),
    );
    expect((await launch().trending()).single.name, 'Hades');
    await Future<void>.delayed(Duration.zero);
    name = 'Hades II';
    final second = launch();
    expect((await second.trending()).single.name, 'Hades');
    await Future<void>.delayed(Duration.zero);
    expect((await second.trending()).single.name, 'Hades II');
  });

  test('a game opens with its details from the last launch', () async {
    final store = MemoryPageStore();
    var name = 'Hades';
    var calls = 0;
    HttpGameSearch launch() => HttpGameSearch(
      'https://x.test/igdb',
      store: store,
      client: MockClient((req) async {
        calls++;
        return http.Response(
          jsonEncode({
            'game': {'id': 7, 'name': name},
          }),
          200,
        );
      }),
    );
    expect((await launch().game(7))!.name, 'Hades');
    await Future<void>.delayed(Duration.zero);
    name = 'Hades (fresh)';
    final second = launch();
    expect((await second.game(7))!.name, 'Hades', reason: 'at once');
    await Future<void>.delayed(Duration.zero);
    expect((await second.game(7))!.name, 'Hades (fresh)');
    expect(calls, 2);
  });

  group("Explorar's rows", () {
    final now = DateTime(2026, 12, 7, 12);

    test('the films come from the phone the next time the app opens; words '
        'typed do not', () async {
      final store = MemoryPageStore()..now = () => now;
      final asked = <String>[];
      HttpMovieSearch app({String answer = 'Dune'}) => HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        store: store,
        now: () => now,
        client: MockClient((r) async {
          asked.add(r.url.path);
          return answer.isEmpty
              ? http.Response('{"results":[],"page":1,"totalPages":1}', 200)
              : _titles(answer);
        }),
      );
      const filters = MovieFilters();
      expect(
        (await app().browse('', filters: filters)).items.single.title,
        'Dune',
      );
      await app().similar(7);
      await Future<void>.delayed(Duration.zero);
      expect(asked, hasLength(2));
      // Opened again: nothing asked.
      final again = app(answer: 'Other');
      expect(
        (await again.browse('', filters: filters)).items.single.title,
        'Dune',
      );
      expect((await again.similar(7)).single.title, 'Dune');
      expect(asked, hasLength(2));
      await app().browse('dune', filters: filters);
      await app().browse('dune', filters: filters);
      expect(asked, hasLength(4));
    });

    test('one that came empty is asked for again', () async {
      final store = MemoryPageStore()..now = () => now;
      var empty = true;
      HttpMovieSearch app() => HttpMovieSearch(
        'https://x.test/tmdb',
        lang: 'es',
        store: store,
        now: () => now,
        client: MockClient(
          (_) async => empty
              ? http.Response('{"results":[],"page":1,"totalPages":1}', 200)
              : _titles('Dune'),
        ),
      );
      const filters = MovieFilters();
      expect((await app().browse('', filters: filters)).items, isEmpty);
      await Future<void>.delayed(Duration.zero);
      empty = false;
      expect((await app().browse('', filters: filters)).items, hasLength(1));
    });

    test('the games too', () async {
      final store = MemoryPageStore()..now = () => now;
      var asked = 0;
      HttpGameSearch app() => HttpGameSearch(
        'https://x.test/igdb',
        store: store,
        now: () => now,
        client: MockClient((_) async {
          asked++;
          return http.Response(
            '{"results":[{"id":1,"name":"Hades","genres":[]}]}',
            200,
          );
        }),
      );
      const filters = GameFilters();
      final first = await app().browse('', filters);
      await Future<void>.delayed(Duration.zero);
      expect(asked, 1);
      final next = await app().browse('', filters);
      expect(asked, 1);
      expect(next.results.length, first.results.length);
    });
  });

  test('a game with only its achievements is asked for its way each time the '
      'app opens; once it has one, a week without asking', () async {
    final store = MemoryPageStore();
    var asked = 0;
    var ways = <Object>[];
    Future<GameGuide?> open() => HttpGameSearch(
      'https://x.test/igdb',
      store: store,
      client: MockClient((q) async {
        asked++;
        return http.Response(
          jsonEncode({
            'guide': {
              'steam': [
                {'id': 'a', 'n': 'A', 'd': 'B', 's': 1},
              ],
              if (ways.isNotEmpty) 'ways': ways,
            },
          }),
          200,
        );
      }),
    ).guide(7498);
    await open();
    await pumpEventQueue();
    ways = [
      {
        'id': 'historia',
        'stops': ['Uno', 'Dos'],
      },
    ];
    expect((await open())!.ways, isEmpty);
    await pumpEventQueue();
    expect((await open())!.ways, hasLength(1));
    expect(asked, 2);
  });
}
