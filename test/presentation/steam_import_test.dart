import 'dart:async';
import 'dart:convert';

import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/entities/steam_game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/state/steam_providers.dart';
import 'package:constelar/presentation/widgets/import/steam_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/memory_store.dart';

final now = DateTime(2026, 12, 26, 12);

/// A backend whose Steam library is [answer].
class _Steam extends DemoGameSearch {
  Future<SteamShelf> Function(String user) answer = (_) async =>
      const SteamShelf([]);
  var ready = true;
  final asked = <String>[];

  @override
  Future<bool> steamReady() async => ready;

  @override
  Future<SteamShelf> steam(String user) {
    asked.add(user);
    return answer(user);
  }
}

SteamGame world(int id, String name, int minutes, [int? daysAgo]) => SteamGame(
  name: name,
  minutes: minutes,
  lastPlayed: daysAgo == null ? null : now.subtract(Duration(days: daysAgo)),
  result: GameResult(
    id: id,
    name: name,
    genres: const ['RPG'],
    coverId: 'c$id',
  ),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late _Steam steam;
  late MemoryStore store;

  ProviderContainer make([List<Game> library = const []]) {
    steam = _Steam();
    store = MemoryStore(games: MemoryGameRepository(library));
    final c = ProviderContainer(
      overrides: [
        ...store.overrides,
        gameSearchServiceProvider.overrideWithValue(steam),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<Map<String, Game>> library() async => {
    for (final g in await store.games.watchAll().first) g.title: g,
  };

  final shelf = SteamShelf([
    world(1, 'Hades', 6000, 3),
    world(2, 'Celeste', 90, 400),
    world(3, 'Never', 0),
    world(4, 'Mine', 600, 10),
    world(5, 'Better', 30, 500),
    const SteamGame(name: 'Unmapped', minutes: 50),
    const SteamGame(name: 'A tool', minutes: 0),
  ]);

  Game mine(int? id, String title, {double hours = 0, bool owned = false}) =>
      Game(
        id: 'g$title',
        title: title,
        status: GameStatus.terminado,
        igdbId: id,
        hours: hours,
        owned: owned,
        rating: 4,
        addedAt: DateTime(2025),
        updatedAt: DateTime(2025),
      );

  test(
    'the played come with their hours; those already here only gain',
    () async {
      final c = make([
        // Known by its name alone, and by IGDB's id.
        mine(null, 'Mine', hours: 2),
        mine(5, 'Better', hours: 40, owned: true),
      ]);
      steam.answer = (_) async => shelf;
      await c.read(steamImportProvider.notifier).read('  gabe ');
      var s = c.read(steamImportProvider);
      expect(s.phase, SteamPhase.found);
      expect((s.fresh, s.played, s.better), (3, 2, 1));
      expect(s.missing, ['Unmapped']);
      expect(await library(), hasLength(2));

      await c.read(steamImportProvider.notifier).bring(all: false);
      s = c.read(steamImportProvider);
      expect((s.phase, s.added, s.updated), (SteamPhase.done, 2, 1));
      var games = await library();
      expect(
        games.keys,
        unorderedEquals(['Mine', 'Better', 'Hades', 'Celeste']),
      );
      final hades = games['Hades']!;
      expect(hades.hours, 100);
      expect(hades.status, GameStatus.jugando);
      expect((hades.owned, hades.platform, hades.igdbId), (true, 'PC', 1));
      expect(games['Celeste']!.status, GameStatus.pendiente);
      expect(games['Celeste']!.hours, 1.5);
      // What was the Controller's stays: status, rating, more hours than Steam.
      final kept = games['Mine']!;
      expect((kept.status, kept.rating), (GameStatus.terminado, 4));
      expect((kept.hours, kept.owned), (10, true));
      expect(games['Better']!.hours, 40);
      // Each arrival in its journal.
      expect(await store.games.watchEvents(hades.id).first, hasLength(1));

      // Again: nothing twice; the rest, if asked.
      await c.read(steamImportProvider.notifier).read('gabe');
      s = c.read(steamImportProvider);
      expect((s.fresh, s.played, s.better), (1, 0, 0));
      await c.read(steamImportProvider.notifier).bring(all: true);
      games = await library();
      expect(games, hasLength(5));
      expect(games['Never']!.hours, 0);
    },
  );

  test('two of Steam that are one world come once, their time together', () {
    Map<String, Object?> g(int app, int id, int minutes, int? last) => {
      'appId': app,
      'name': 'S$app',
      'minutes': minutes,
      'lastPlayed': last,
      'game': {
        'id': id,
        'name': 'World',
        'genres': <String>[],
        'platforms': <String>[],
      },
    };
    final s = SteamShelf.fromJson({
      'games': [
        g(1, 7, 60, 1700000000),
        g(2, 7, 30, 1750000000),
        {
          'appId': 3,
          'name': 'X',
          'minutes': 5,
          'lastPlayed': null,
          'game': null,
        },
      ],
    });
    expect(s.games.map((g) => g.name), ['S1', 'X']);
    expect(s.games.first.minutes, 90);
    expect(
      s.games.first.lastPlayed,
      DateTime.fromMillisecondsSinceEpoch(1750000000000),
    );
    expect(
      SteamShelf.fromJson({'games': <Object>[], 'trouble': 'private'}).trouble,
      SteamTrouble.private,
    );
    // A little is not nothing.
    expect(const SteamGame(name: 'a', minutes: 1).hours, 0.1);
  });

  test('a reset while Steam answers leaves the card as it was', () async {
    final c = make();
    final late = Completer<SteamShelf>();
    steam.answer = (_) => late.future;
    final reading = c.read(steamImportProvider.notifier).read('gabe');
    c.read(steamImportProvider.notifier).reset();
    late.complete(shelf);
    await reading;
    expect(c.read(steamImportProvider).phase, SteamPhase.idle);
  });

  test('the service asks once, and an old backend is not ready', () async {
    final urls = <Uri>[];
    HttpGameSearch service(int status, Object body) => HttpGameSearch(
      'https://x/igdb',
      client: MockClient((r) async {
        urls.add(r.url);
        return http.Response(jsonEncode(body), status);
      }),
    )..retryPause = Duration.zero;
    expect(await service(200, {'ready': true}).steamReady(), isTrue);
    expect(await service(200, {'ready': false}).steamReady(), isFalse);
    await expectLater(
      service(404, {'error': 'path'}).steamReady(),
      throwsA(isA<SearchFailed>()),
    );
    urls.clear();
    await expectLater(
      service(502, const {}).steam('https://steamcommunity.com/id/a&b'),
      throwsA(isA<SearchFailed>()),
    );
    expect(urls, hasLength(1));
    expect(
      urls.single.queryParameters['user'],
      'https://steamcommunity.com/id/a&b',
    );
  });

  Future<void> show(WidgetTester tester, ProviderContainer c) async {
    await tester.binding.setSurfaceSize(const Size(360, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: SteamCard())),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('not offered while Steam cannot be asked', (tester) async {
    final c = make();
    steam.ready = false;
    await show(tester, c);
    expect(find.text('Desde Steam'), findsNothing);
  });

  testWidgets('from the profile to the library, trouble said on the way', (
    tester,
  ) async {
    final c = make();
    await show(tester, c);
    Future<void> find_() async {
      await tester.tap(find.text('Buscar mis juegos'));
      await tester.pumpAndSettle();
    }

    // Nothing written: nothing asked.
    await find_();
    expect(steam.asked, isEmpty);

    await tester.enterText(find.byType(TextField), 'gabe');
    steam.answer = (_) async =>
        const SteamShelf([], trouble: SteamTrouble.private);
    await find_();
    expect(find.textContaining('no muestra sus juegos'), findsOneWidget);
    steam.answer = (_) async => throw const SearchFailed('timeout');
    await find_();
    expect(find.textContaining('No pudimos preguntarle'), findsOneWidget);

    // What was written stays, to try again.
    steam.answer = (_) async => shelf;
    await find_();
    expect(steam.asked, ['gabe', 'gabe', 'gabe']);
    expect(find.text('7 juegos en Steam'), findsOneWidget);
    expect(find.text('5 nuevos, 4 jugados'), findsOneWidget);
    expect(find.text('Traer los 5 nuevos'), findsOneWidget);
    await tester.tap(find.text('Traer los 4 que jugué'));
    await tester.pumpAndSettle();
    expect(find.text('Llegaron 4 juegos'), findsOneWidget);
    expect(find.text('Unmapped'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Back: the profile is still there.
    await tester.tap(find.text('Volver a mirar Steam'));
    await tester.pumpAndSettle();
    expect(find.text('gabe'), findsOneWidget);
  });
}
