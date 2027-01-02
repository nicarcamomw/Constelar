import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/camino.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/domain/entities/game_guide.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/screens/game/hallazgos_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/game/camino_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

final _guide = GameGuide.of({
  'items': [
    {'id': 'springs', 'n': 'Hot Springs', 'tr': 'Aguas termales', 'c': 3},
    {'id': 'map', 'n': 'Old Map', 'c': 1},
  ],
  'bosses': [
    for (var i = 1; i <= 8; i++) {'id': 'b$i', 'n': 'Boss $i'},
  ],
  'ends': [
    {'id': 'good', 'n': 'Good'},
    {'id': 'bad', 'n': 'Bad', 'tr': 'Malo'},
    {'n': 'sin id'},
  ],
  'again': 1,
});

class _Guided extends DemoGameSearch implements GuideSource {
  @override
  Future<GameGuide?> guide(int igdbId) async => _guide;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final now = DateTime(2027, 1, 2, 21);
  final old = DateTime(2026, 12, 21, 22);
  late MemoryStore store;

  Future<void> wait(WidgetTester tester, [int n = 15]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    String at = '/juego/r',
    GameStatus status = GameStatus.jugando,
    Camino? camino,
    Map<String, int> hallados = const {},
    List<GameEvent> events = const [],
    double letters = 1,
    Size size = const Size(412, 2200),
    Locale locale = const Locale('es'),
    bool still = false,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'r',
          igdbId: 19686,
          title: 'Resident Evil 2',
          status: status,
          hours: 12,
          addedAt: old,
          updatedAt: old,
          camino: camino,
          hallados: hallados,
        ),
      ]),
    );
    for (final e in events) {
      await store.games.addEvent(e);
    }
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(
          path: '/juego/:id',
          builder: (_, s) => GameDetailScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/juego/:id/hallazgos',
          builder: (_, s) => HallazgosScreen(id: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(_Guided()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: still,
              textScaler: TextScaler.linear(letters),
            ),
            child: child!,
          ),
        ),
      ),
    );
    await wait(tester);
  }

  Future<Game> kept() async => (await store.games.watch('r').first)!;

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  testWidgets('the ficha counts them, and leads to all', (tester) async {
    await open(tester, hallados: const {'c:springs': 2, 'j:b1': 1, 'j:x': 1});
    expect(find.text('2 de 4'), findsOneWidget);
    expect(find.text('1 de 8'), findsOneWidget);
    expect(find.text('0 de 2'), findsOneWidget);
    await tester.tap(find.text('Finales'));
    await wait(tester);
    expect(find.byType(HallazgosScreen), findsOneWidget);
    expect(find.text('Nueva partida+'), findsOneWidget);
    await close(tester);
  });

  testWidgets('collectibles are counted; bosses and endings wait under a '
      'veil', (tester) async {
    await open(tester, at: '/juego/r/hallazgos');
    expect(find.text('Aguas termales'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Uno más'), warnIfMissed: false);
      await wait(tester, 3);
    }
    // Two fast taps, and no further than there are.
    expect((await kept()).hallados, {'c:springs': 3});
    await tester.tap(find.byTooltip('Uno menos'));
    await tester.tap(find.byTooltip('Uno menos'));
    await wait(tester, 3);
    expect((await kept()).hallados, {'c:springs': 1});
    await tester.tap(find.text('Old Map'));
    await wait(tester, 3);
    expect((await kept()).hallados, {'c:springs': 1, 'c:map': 1});

    expect(find.textContaining('Boss '), findsNothing);
    expect(find.text('Jefe por descubrir'), findsNWidgets(3));
    await tester.tap(find.text('5 más por descubrir'));
    await wait(tester, 3);
    expect(find.text('Jefe por descubrir'), findsNWidgets(8));
    // The first tap only lifts its veil.
    await tester.tap(find.text('Jefe por descubrir').first);
    await wait(tester, 3);
    expect((await kept()).hallados.containsKey('j:b1'), isFalse);
    await tester.tap(find.text('Boss 1'));
    await wait(tester, 3);
    expect((await kept()).hallados['j:b1'], 1);
    await tester.tap(find.text('Boss 1'));
    await wait(tester, 3);
    expect((await kept()).hallados.containsKey('j:b1'), isFalse);
    await close(tester);
  });

  testWidgets('finished, its bosses are told; its other endings are not', (
    tester,
  ) async {
    await open(
      tester,
      at: '/juego/r/hallazgos',
      status: GameStatus.terminado,
      hallados: const {'f:bad': 1},
    );
    expect(find.text('Boss 8'), findsOneWidget);
    expect(find.text('Bad'), findsOneWidget);
    expect(find.text('Malo'), findsOneWidget);
    expect(find.text('Good'), findsNothing);
    await close(tester);
  });

  testWidgets('back after some days: when, what they did and their note', (
    tester,
  ) async {
    await open(
      tester,
      events: [
        GameEvent(
          gameId: 'r',
          kind: GameEventKind.session,
          at: old,
          text: GameEvent.sessionText(2.5, 'Volver al herrero'),
        ),
      ],
    );
    expect(find.text('Hace 12 días'), findsOneWidget);
    expect(find.text('Jugaste ${formatHours(2.5)}'), findsOneWidget);
    expect(find.text('Volver al herrero'), findsWidgets);
    await close(tester);
  });

  Camino walked() => Camino.start(
    now: old,
    hours: 0,
    total: 3,
    name: 'Uno',
  ).arrive(now: old, hours: 5, name: 'Dos').arrive(now: old, hours: 9);

  testWidgets('finished: the light runs the whole way, and then it is told', (
    tester,
  ) async {
    await open(tester, camino: walked());
    await tester.tap(find.text('Lo terminé'));
    await wait(tester, 10);
    expect(find.text('Camino completo'), findsNothing);
    final ms = CaminoFinale.crowns(3).inMilliseconds + CaminoFinale.settles;
    for (var i = 0; i < ms ~/ 50 + 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Camino completo'), findsOneWidget);
    expect(find.text('Lo terminé'), findsNothing);
    expect(find.textContaining('· ${formatHours(12)}'), findsOneWidget);
    // Not finished after all: back to where they were.
    await store.games.save((await kept()).withStatus(GameStatus.jugando, now));
    await wait(tester);
    expect(find.text('Camino completo'), findsNothing);
    expect(find.text('Lo terminé'), findsOneWidget);
    await close(tester);
  });

  testWidgets('with reduced motion, at once', (tester) async {
    await open(tester, camino: walked(), still: true);
    await tester.tap(find.text('Lo terminé'));
    await wait(tester, 4);
    expect(find.text('Camino completo'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a small phone with big letters, in every language', (
    tester,
  ) async {
    for (final locale in AppLocalizations.supportedLocales) {
      for (final at in ['/juego/r', '/juego/r/hallazgos']) {
        await open(
          tester,
          at: at,
          camino: walked(),
          hallados: const {'c:springs': 2},
          letters: 2,
          size: const Size(320, 4200),
          locale: locale,
          events: [
            GameEvent(
              gameId: 'r',
              kind: GameEventKind.session,
              at: old,
              text: GameEvent.sessionText(2.5, 'x' * 200),
            ),
          ],
        );
        expect(tester.takeException(), isNull, reason: '$locale $at');
        await close(tester);
      }
    }
  });
}
