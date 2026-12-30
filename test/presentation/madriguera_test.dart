import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/presentation/screens/madriguera/madriguera_screen.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

import 'package:constelar/l10n/l10n.dart';

/// IGDB in miniature: who is similar to whom, and what was asked.
class FakeSimilar implements GameSearchService {
  FakeSimilar(this.graph, {this.connected = true});
  final Map<int, List<int>> graph;
  final bool connected;
  final asked = <int>[];
  final prefetched = <int>[];

  static GameResult r(int id) => GameResult(
    id: id,
    name: 'Juego $id',
    genres: const ['Acción'],
    rating: 80,
  );

  @override
  Future<List<GameResult>> similar(int igdbId) async {
    if (!connected) throw const SearchNotConfigured();
    asked.add(igdbId);
    return [for (final id in graph[igdbId] ?? const <int>[]) r(id)];
  }

  @override
  Future<void> prefetchSimilar(Iterable<int> ids) async =>
      prefetched.addAll(ids);

  @override
  Future<GameResult?> game(int igdbId) async => null;

  @override
  Future<List<GameResult>> search(String query) async => [
    if (query == 'Hollow Knight') r(1),
  ];

  @override
  Future<List<GameResult>> trending() async => const [];
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> frames(WidgetTester tester, [int n = 40]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<FakeSimilar> pump(
    WidgetTester tester,
    Widget screen,
    FakeSimilar api, {
    List<Game> games = const [],
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore(games: MemoryGameRepository(games));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(api),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: screen,
        ),
      ),
    );
    await frames(tester);
    return api;
  }

  /// Taps a node: its circle sits just above its name.
  Future<void> tapNode(WidgetTester tester, String name) async {
    await tester.tapAt(
      tester.getCenter(find.text(name).first) - const Offset(0, 30),
    );
    await frames(tester);
  }

  final graph = <int, List<int>>{
    1: [2, 3, 4],
    2: [5, 1],
    5: [],
  };

  testWidgets(
    'the seed opens its similar games, and asks ahead for the next level',
    (tester) async {
      final api = await pump(
        tester,
        MadrigueraScreen.fromResult(FakeSimilar.r(1)),
        FakeSimilar(graph),
      );
      expect(find.text('Juego 2'), findsWidgets);
      expect(find.text('Juego 4'), findsWidgets);
      expect(find.text('4 mundos'), findsOneWidget);
      expect(find.text('3 similares'), findsOneWidget);
      await frames(tester, 30); // the prefetch waits for the pop-in
      expect(api.prefetched, [2, 3, 4]);
    },
  );

  testWidgets('a big family comes out a couple per frame, all counted at '
      'once, and one still coming is not brought twice', (tester) async {
    await pump(
      tester,
      MadrigueraScreen.fromResult(FakeSimilar.r(1)),
      FakeSimilar({
        1: [2],
        2: [for (var i = 10; i < 28; i++) i],
      }),
    );
    await tester.tapAt(
      tester.getCenter(find.text('Juego 2').first) - const Offset(0, 30),
    );
    // Until the first ones show.
    var shown = 0;
    int out() => [
      for (var i = 10; i < 28; i++)
        if (find.text('Juego $i').evaluate().isNotEmpty) i,
    ].length;
    for (var i = 0; i < 80 && shown == 0; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      shown = out();
    }
    expect(shown, inInclusiveRange(1, 4), reason: 'not all on one frame');
    expect(find.textContaining('20 mundos'), findsOneWidget);
    await frames(tester);
    expect(out(), 18);
    expect(find.textContaining('20 mundos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a whole family fits the screen as it comes out; the one '
      'touched is brought to the middle, its name large enough', (
    tester,
  ) async {
    await pump(
      tester,
      MadrigueraScreen.fromResult(FakeSimilar.r(1)),
      FakeSimilar({
        1: [for (var i = 10; i < 26; i++) i],
        10: [for (var i = 30; i < 36; i++) i],
      }),
    );
    await frames(tester, 60);
    for (var i = 10; i < 26; i++) {
      final at = tester.getRect(find.text('Juego $i').first);
      expect(at.left, greaterThan(-20), reason: 'Juego $i');
      expect(at.right, lessThan(432), reason: 'Juego $i');
      expect(at.top, greaterThan(60), reason: 'Juego $i');
      expect(at.bottom, lessThan(760), reason: 'Juego $i');
    }
    final small = tester.getRect(find.text('Juego 10').first).height;

    await tapNode(tester, 'Juego 10');
    await frames(tester, 80);
    final name = tester.getRect(find.text('Juego 10').first);
    expect(name.height, greaterThanOrEqualTo(small));
    expect(name.center.dx, closeTo(206, 30));
    expect(name.center.dy, inInclusiveRange(330, 560));
    // As close to it as before: touching didn't zoom past it.
    expect(name.height, lessThan(24));
  });

  testWidgets('a world held as the phone takes the finger away is let go', (
    tester,
  ) async {
    await pump(
      tester,
      MadrigueraScreen.fromResult(FakeSimilar.r(1)),
      FakeSimilar(graph),
    );
    Offset at() => tester.getCenter(find.text('Juego 3').first);
    final rested = at();
    final finger = await tester.startGesture(rested - const Offset(0, 30));
    await tester.pump(const Duration(milliseconds: 700));
    await finger.moveBy(const Offset(40, -260));
    await frames(tester, 10);
    final held = at();
    expect((held - rested).distance, greaterThan(100));
    // A call comes in: the touch ends without being lifted.
    await finger.cancel();
    await frames(tester, 80);
    // How far depends on where chance put the others: 58 at the least seen,
    // 167 at the most. Still held, it wouldn't move at all.
    expect(
      (at() - held).distance,
      greaterThan(30),
      reason: 'its threads pull it back',
    );
  });

  testWidgets(
    'tapping a world goes one step deeper; "Empezar aquí" starts over from it',
    (tester) async {
      final api = await pump(
        tester,
        MadrigueraScreen.fromResult(FakeSimilar.r(1)),
        FakeSimilar(graph),
      );
      await tapNode(tester, 'Juego 2');
      expect(api.asked, [1, 2]);
      expect(
        find.text('5 mundos · Profundidad 1'),
        findsOneWidget,
        reason: 'Juego 5 is new; Juego 1 was already there',
      );

      await tester.tap(find.byTooltip('Empezar aquí'));
      await frames(tester);
      expect(
        find.text('3 mundos'),
        findsOneWidget,
        reason: 'Juego 2, with Juego 5 and Juego 1 around it',
      );
    },
  );

  testWidgets('a world with no similar games is a dead end', (tester) async {
    await pump(
      tester,
      MadrigueraScreen.fromResult(FakeSimilar.r(1)),
      FakeSimilar(graph),
    );
    await tapNode(tester, 'Juego 2');
    await tapNode(tester, 'Juego 5');
    expect(find.text('Sin similares'), findsOneWidget);
  });

  testWidgets(
    'a library world without an IGDB id is found by its title, and marked as yours',
    (tester) async {
      final t = DateTime(2026);
      final hk = Game(
        id: 'hk',
        title: 'Hollow Knight',
        status: GameStatus.jugando,
        addedAt: t,
        updatedAt: t,
      );
      final api = await pump(
        tester,
        MadrigueraScreen.fromGame(hk),
        FakeSimilar(graph),
        games: [hk],
      );
      expect(api.asked.first, 1);
      expect(find.text('Ir a tu mundo'), findsOneWidget);
      expect(find.textContaining('En curso'), findsOneWidget);
    },
  );

  testWidgets('without the backend it says the search is not connected', (
    tester,
  ) async {
    await pump(
      tester,
      MadrigueraScreen.fromResult(FakeSimilar.r(1)),
      FakeSimilar(graph, connected: false),
    );
    expect(find.text('La búsqueda todavía no está conectada'), findsOneWidget);
  });
}
