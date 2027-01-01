import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/camino.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_guide.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/camino_screen.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/screens/game/logros_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

final _guide = GameGuide.of({
  'ways': [
    {
      'id': 'leon',
      'name': 'Leon',
      'stops': ['Gas Station', 'Police Station', 'Sewers', 'NEST'],
      'tr': ['Gasolinera', 'Comisaría', 'Alcantarillas', 'NEST'],
    },
    {
      'id': 'claire',
      'name': 'Claire',
      'stops': ['Gas Station', 'Orphanage', 'NEST'],
    },
  ],
  'feats': [
    {'id': 'llega', 'n': 'Welcome', 'd': 'Llega.', 't': 'b', 's': 1, 'at': 1},
    {'id': 'sal', 'n': 'Rain', 'd': 'Sal de ahí.', 't': 'b', 's': 1, 'at': 3},
    {'id': 'gorro', 'n': 'Hats Off', 'd': 'Quítale el gorro.', 't': 'b'},
  ],
});

/// A game with a list on PlayStation and another on Steam.
final _both = GameGuide.of({
  'feats': [
    {'id': 'todo', 'n': 'Todos los trofeos', 'd': 'Todos.', 't': 'p'},
    {'id': 'gorro', 'n': 'Hats Off', 'd': 'Quítale el gorro.', 't': 'b'},
  ],
  'steam': [
    {'id': 'gorro', 'n': 'Fuera gorros', 'd': 'El gorro.', 'r': 4.2},
    {'id': 'pc', 'n': 'Solo en PC', 'd': 'Aprieta F1.', 'r': 61},
  ],
});

class _Guided extends DemoGameSearch implements GuideSource {
  _Guided(this.has);
  final GameGuide? has;
  @override
  Future<GameGuide?> guide(int igdbId) async => has;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final now = DateTime(2027, 1, 1, 21);
  late MemoryStore store;

  Future<void> wait(WidgetTester tester, [int n = 15]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    Camino? camino,
    Map<String, DateTime> logros = const {},
    double hours = 0,
    GameGuide? guide,
    String? platform,
    String at = '/juego/r',
    double letters = 1,
    Size size = const Size(412, 2200),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'r',
          igdbId: 19686,
          title: 'Resident Evil 2',
          status: GameStatus.jugando,
          platform: platform,
          hours: hours,
          addedAt: now,
          updatedAt: now,
          camino: camino,
          logros: logros,
        ),
      ]),
    );
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(
          path: '/juego/:id',
          builder: (_, s) => GameDetailScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/juego/:id/camino',
          builder: (_, s) => CaminoScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/juego/:id/logros',
          builder: (_, s) => LogrosScreen(id: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(_Guided(guide)),
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: letters,
            maxScaleFactor: letters,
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

  testWidgets(
    'a game with its own way: one is chosen, and each stop is a tap',
    (tester) async {
      await open(tester, guide: _guide);
      await tester.tap(find.text('Este mundo trae su camino'));
      await wait(tester);
      expect(find.text('4 paradas, parte en Gasolinera'), findsOneWidget);
      await tester.tap(find.text('Claire'));
      await wait(tester, 4);
      await tester.tap(find.text('Leon'));
      await wait(tester, 4);
      await tester.tap(find.text('Partir con este'));
      await wait(tester);
      var c = (await kept()).camino!;
      expect((c.way, c.total, c.here.name), ('leon', 4, 'Gas Station'));
      expect(find.text('Gas Station'), findsOneWidget);
      expect(find.text('Gasolinera'), findsOneWidget);

      await tester.tap(find.text('Llegué a la siguiente'));
      await wait(tester, 25);
      c = (await kept()).camino!;
      expect((c.at, c.here.name), (2, 'Police Station'));
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Llegaste a Police Station'), findsOneWidget);
      await tester.tap(find.text('Deshacer'));
      await wait(tester);
      expect((await kept()).camino!.at, 1);
      await close(tester);
    },
  );

  testWidgets('one may still write their own', (tester) async {
    await open(tester, guide: _guide);
    await tester.tap(find.text('Este mundo trae su camino'));
    await wait(tester);
    await tester.tap(find.text('Prefiero escribir el mío'));
    await wait(tester);
    expect(find.text('¿Por dónde vas?'), findsOneWidget);
    await close(tester);
  });

  testWidgets('begun before: its page shows the names ahead only if asked, '
      'and goes on to any', (tester) async {
    await open(tester, guide: _guide, hours: 6);
    await tester.tap(find.text('Este mundo trae su camino'));
    await wait(tester);
    await tester.tap(find.text('Partir con este'));
    await wait(tester, 20);
    expect(find.byType(CaminoScreen), findsOneWidget);
    expect(find.text('Sewers'), findsNothing);
    await tester.tap(find.text('Ver los nombres que vienen'));
    await wait(tester, 4);
    expect(find.text('Alcantarillas'), findsOneWidget);
    await tester.tap(find.text('Sewers'));
    await wait(tester, 20);
    final c = (await kept()).camino!;
    expect(c.stops.map((s) => s.name), [
      'Gas Station', 'Police Station', 'Sewers', //
    ]);
    await close(tester);
  });

  testWidgets('a way by hand goes on as the game\'s', (tester) async {
    await open(
      tester,
      guide: _guide,
      at: '/juego/r/camino',
      camino: Camino.start(
        now: now,
        hours: 1,
        name: 'La bencinera',
      ).arrive(now: now, hours: 2),
    );
    await tester.tap(find.text('Este mundo trae su camino'));
    await wait(tester);
    expect(find.text('Prefiero escribir el mío'), findsNothing);
    await tester.tap(find.text('Partir con este'));
    await wait(tester);
    final c = (await kept()).camino!;
    expect(c.stops.map((s) => s.name), ['La bencinera', 'Police Station']);
    expect((c.total, c.way), (4, 'leon'));
    await close(tester);
  });

  testWidgets('its achievements on the ficha: marked there, the story ones '
      'ahead not told', (tester) async {
    await open(tester, guide: _guide);
    expect(find.text('LOGROS'), findsOneWidget);
    expect(find.text('0 de 3'), findsOneWidget);
    expect(find.text('Hats Off'), findsOneWidget);
    expect(find.text('Welcome'), findsNothing);
    await tester.tap(find.text('Hats Off'));
    await wait(tester);
    expect((await kept()).logros, {'gorro': now});
    expect(find.text('1 de 3'), findsOneWidget);
    await tester.tap(find.text('Ver los 3'));
    await wait(tester, 20);
    expect(find.byType(LogrosScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('all of them: a veil is lifted first, then marked; what\'s left '
      'keeps its place; all got, its 100 %', (tester) async {
    await open(tester, guide: _guide, at: '/juego/r/logros');
    expect(find.text('Secreto por ahora'), findsNWidgets(2));
    await tester.tap(find.text('Secreto por ahora').first);
    await wait(tester, 3);
    expect(find.text('Welcome'), findsOneWidget);
    expect((await kept()).logros, isEmpty);

    await tester.tap(find.text('Me faltan'));
    await wait(tester, 3);
    await tester.tap(find.text('Welcome'));
    await wait(tester);
    expect((await kept()).logros.keys, ['llega']);
    expect(find.text('Welcome'), findsOneWidget);
    // A slip: taken back where it was.
    await tester.tap(find.text('Welcome'));
    await wait(tester);
    expect((await kept()).logros, isEmpty);

    await tester.tap(find.text('Welcome'));
    await wait(tester, 3);
    await tester.tap(find.text('Secreto por ahora'));
    await wait(tester, 3);
    await tester.tap(find.text('Rain'));
    await wait(tester, 3);
    await tester.tap(find.text('Hats Off'));
    await wait(tester);
    expect(find.text('3 de 3 logros'), findsOneWidget);
    await tester.tap(find.text('Ponerlo en 100 %'));
    await wait(tester);
    final g = await kept();
    expect((g.status, g.logros.length), (GameStatus.completo, 3));
    expect(find.text('Ponerlo en 100 %'), findsNothing);
    await close(tester);
  });

  testWidgets('each platform has its own list, and one without says so', (
    tester,
  ) async {
    await open(
      tester,
      guide: _both,
      platform: 'PlayStation 5',
      at: '/juego/r/logros',
    );
    expect(find.text('0 de 2 trofeos'), findsOneWidget);
    expect(find.text('Todos los trofeos'), findsOneWidget);

    Future<void> playOn(String from, String to) async {
      await tester.tap(find.text(from));
      await wait(tester);
      await tester.tap(find.text(to).last);
      await wait(tester);
      if (find.text('Listo').evaluate().isNotEmpty) {
        await tester.tap(find.text('Listo'));
        await wait(tester);
      }
    }

    await playOn('PlayStation 5', 'PC');
    expect((await kept()).platform, 'PC');
    expect(find.text('0 de 2 logros'), findsOneWidget);
    expect(find.text('Fuera gorros'), findsOneWidget);
    expect(find.textContaining('Raro: lo tiene el 4'), findsOneWidget);
    expect(find.text('Todos los trofeos'), findsNothing);

    await playOn('PC', 'Xbox One');
    expect(find.text('0 de 1 logros'), findsOneWidget);
    expect(
      find.text(
        'Es la lista de PlayStation: en Xbox One puede cambiar alguno.',
      ),
      findsOneWidget,
    );

    await playOn('Xbox One', 'Switch');
    expect(find.text('En Switch no hay logros.'), findsOneWidget);
    expect(find.text('Hats Off'), findsNothing);
    await close(tester);

    await open(tester, platform: 'Switch 2');
    expect(find.text('En Switch 2 no hay logros.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a game nobody has a guide of is as it was', (tester) async {
    await open(tester);
    expect(find.text('LOGROS'), findsNothing);
    await tester.tap(find.text('Tu camino'));
    await wait(tester);
    expect(find.text('¿Por dónde vas?'), findsOneWidget);
    await close(tester);
  });

  testWidgets('with big letters on a narrow phone, it all fits', (
    tester,
  ) async {
    for (final at in ['/juego/r', '/juego/r/logros', '/juego/r/camino']) {
      await open(
        tester,
        guide: _guide,
        at: at,
        letters: 1.6,
        size: const Size(320, 2600),
        logros: {'llega': now},
        camino: Camino.start(now: now, hours: 0, total: 4, way: 'leon'),
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    }
  });
}
