import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/camino.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/camino_screen.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/game/camino_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  // The ficha has its own, for the notes.
  final inSheet = find.descendant(
    of: find.byType(BottomSheet),
    matching: find.byType(TextField),
  );
  late DateTime now;
  late MemoryStore store;
  setUp(() => now = DateTime(2026, 12, 27, 21));

  Future<void> wait(WidgetTester tester, [int n = 12]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<GoRouter> open(
    WidgetTester tester, {
    Camino? camino,
    String at = '/juego/r',
    double letters = 1,
    Size size = const Size(412, 1700),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'r',
          title: 'Resident Evil 2',
          status: GameStatus.jugando,
          hours: 3,
          addedAt: now,
          updatedAt: now,
          camino: camino,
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
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(DemoGameSearch()),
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
    await wait(tester, 15);
    return router;
  }

  Future<Game> kept() async => (await store.games.watch('r').first)!;

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  testWidgets('written down for the first time, on to the next, and undone', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Tu camino'));
    await wait(tester);
    await tester.enterText(inSheet.at(0), 'La comisaría');
    await tester.enterText(inSheet.at(1), '2');
    await tester.enterText(inSheet.at(2), '8');
    await tester.enterText(inSheet.at(3), 'Falta la llave');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    var g = await kept();
    expect((g.camino!.at, g.camino!.total, g.progress), (2, 8, 13));
    expect((g.camino!.here.hours, g.camino!.here.at), (3, now));
    expect(find.text('La comisaría'), findsOneWidget);
    expect(find.text('2 de 8'), findsOneWidget);
    expect(find.text('Falta la llave'), findsOneWidget);

    await tester.tap(find.text('Llegué a la siguiente'));
    await wait(tester);
    await tester.enterText(inSheet.first, 'Las alcantarillas');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    g = await kept();
    expect((g.camino!.here.name, g.progress), ('Las alcantarillas', 25));
    expect(find.text('3 de 8'), findsOneWidget);
    expect(find.text('Llegaste a Las alcantarillas'), findsOneWidget);
    await tester.tap(find.text('Deshacer'));
    await wait(tester, 20);
    g = await kept();
    expect((g.camino!.here.name, g.progress), ('La comisaría', 13));
    await close(tester);
  });

  testWidgets('the light goes on to the next star, and the new name is told '
      'as it lands; at rest it is no layer of its own', (tester) async {
    final felt = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final way = Camino.start(now: now, hours: 1, total: 8, name: 'Uno');
    await open(tester, camino: way);
    final layer = find.descendant(
      of: find.byType(CaminoSky),
      matching: find.byType(RepaintBoundary),
    );
    expect(layer, findsNothing);
    final game = await kept();
    await store.games.save(
      game.copyWith(
        camino: way.arrive(now: now, hours: 3, name: 'Dos'),
      ),
    );
    await wait(tester, 9);
    expect(layer, findsOneWidget);
    expect((find.text('Uno').evaluate().length, felt.length), (1, 0));
    expect(find.text('Dos'), findsNothing);
    expect(find.text('1 de 8'), findsOneWidget);
    await wait(tester, 11);
    expect((find.text('Uno').evaluate().length, felt.length), (0, 1));
    expect(find.text('Dos'), findsOneWidget);
    expect(find.text('2 de 8'), findsOneWidget);
    await wait(tester, 10);
    expect(layer, findsNothing);

    // Taken back: said at once, and nothing bursts.
    await store.games.save(game);
    await wait(tester, 8);
    expect((find.text('Uno').evaluate().length, felt.length), (1, 1));
    expect(layer, findsNothing);
    await close(tester);
  });

  testWidgets('put out, it asks how far it got', (tester) async {
    final way = Camino.start(now: now, hours: 1, total: 8, name: 'Uno');
    await open(tester, camino: way);
    Future<void> play() async {
      await tester.tap(find.text('Encender este mundo'));
      await wait(tester);
      now = now.add(const Duration(hours: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Apagar'));
      await wait(tester);
      expect(find.text('¿Hasta dónde llegaste?'), findsOneWidget);
    }

    // The same place, with a word about it.
    await play();
    expect(find.text('Sigo en Uno'), findsOneWidget);
    await tester.enterText(inSheet.last, 'Falta la llave');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    var g = await kept();
    expect((g.hours, g.camino!.at), (4, 1));
    expect(
      (g.camino!.here.name, g.camino!.here.note),
      ('Uno', 'Falta la llave'),
    );
    expect(find.text('+1\u00a0h a Resident Evil 2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 8));
    await wait(tester);

    // The next one.
    await play();
    await tester.tap(find.text('Llegué a la siguiente parada'));
    await wait(tester);
    await tester.enterText(inSheet.first, 'Dos');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    g = await kept();
    expect((g.hours, g.camino!.at, g.camino!.here.name), (5, 2, 'Dos'));
    expect(g.camino!.here.hours, 5);
    await tester.pump(const Duration(seconds: 8));
    await wait(tester);

    // Left without an answer: its hours, and nothing else.
    await play();
    await tester.tapAt(const Offset(200, 20));
    await wait(tester, 20);
    final after = await kept();
    expect((after.hours, after.camino), (6, g.camino));
    await close(tester);
  });

  testWidgets('at the last one, it can be finished: every star lit', (
    tester,
  ) async {
    await open(
      tester,
      camino: Camino.start(now: now, hours: 1, at: 3, total: 3),
    );
    expect(find.text('Llegué a la siguiente'), findsNothing);
    await tester.tap(find.text('Lo terminé'));
    await wait(tester, 20);
    expect((await kept()).status, GameStatus.terminado);
    expect(find.text('Camino completo'), findsOneWidget);
    expect(find.text('3 paradas'), findsOneWidget);
    expect(find.text('Lo terminé'), findsNothing);
    await close(tester);
  });

  testWidgets('the whole way: further on, rewritten, taken out and deleted', (
    tester,
  ) async {
    await open(
      tester,
      at: '/juego/r/camino',
      camino: Camino.start(
        now: now,
        hours: 1,
        total: 12,
        name: 'Uno',
      ).arrive(now: now, hours: 2.5, name: 'Dos'),
    );
    expect(find.text('27 dic · 1,5\u00a0h'), findsOneWidget);
    expect(find.text('VAS AQUÍ'), findsOneWidget);
    expect(find.text('El final'), findsOneWidget);
    // Those far ahead, when they're asked for.
    expect(find.text('Parada 9'), findsNothing);
    await tester.tap(find.text('6 paradas más'));
    await wait(tester);
    await tester.tap(find.text('Parada 9'));
    await wait(tester);
    await tester.enterText(inSheet.first, 'Nueve');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    expect((await kept()).camino!.at, 9);

    await tester.tap(find.text('Uno'));
    await wait(tester);
    await tester.enterText(inSheet.first, 'La gasolinera');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    expect((await kept()).camino!.stops.first.name, 'La gasolinera');

    await tester.tap(find.text('Dos'));
    await wait(tester);
    await tester.tap(find.text('Quitar parada'));
    await wait(tester, 20);
    expect((await kept()).camino!.at, 8);
    await tester.tap(find.text('Deshacer'));
    await wait(tester, 20);
    final way = (await kept()).camino!;
    expect(way.stops[1].name, 'Dos');

    await tester.tap(find.text('Borrar el camino'));
    await wait(tester, 20);
    expect((await kept()).camino, isNull);
    await tester.tap(find.text('Deshacer'));
    await wait(tester, 20);
    expect((await kept()).camino, way);
    await close(tester);
  });

  testWidgets('how many there are, set and left unknown', (tester) async {
    await open(
      tester,
      at: '/juego/r/camino',
      camino: Camino.start(now: now, hours: 1, name: 'Uno'),
    );
    expect(find.text('El final'), findsNothing);
    await tester.tap(find.text('Paradas en total'));
    await wait(tester);
    await tester.enterText(inSheet, '4');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    expect((await kept()).camino!.total, 4);
    expect(find.text('El final'), findsOneWidget);
    await tester.tap(find.text('Paradas en total'));
    await wait(tester);
    await tester.enterText(inSheet, '');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    expect((await kept()).camino!.total, isNull);
    await close(tester);
  });

  testWidgets('on a narrow phone with large letters nothing is cut', (
    tester,
  ) async {
    final way = Camino.start(
      now: now,
      hours: 1,
      total: 30,
      name: 'Un lugar con un nombre bastante largo, hasta el final',
    ).arrive(now: now, hours: 2, at: 17, note: 'Una nota');
    for (final at in ['/juego/r', '/juego/r/camino']) {
      await open(
        tester,
        camino: way,
        at: at,
        letters: 2,
        size: const Size(320, 2600),
      );
      expect(tester.takeException(), isNull);
      await close(tester);
    }
  });

  test(
    'a constellation: always the same, inside, and never two on one spot',
    () {
      const size = Size(300, 120);
      for (final id in ['a', 'b', 'mfx3k2', 'igdb-19686']) {
        final seed = caminoSeed(id);
        for (final stars in [2, 3, 8, 30, Camino.maxStops]) {
          Offset? last;
          for (var i = 0; i < stars; i++) {
            final p = caminoStar(seed, i, stars.toDouble(), size);
            expect(p, caminoStar(seed, i, stars.toDouble(), size));
            expect(p.dx, inInclusiveRange(16, 284));
            expect(p.dy, inInclusiveRange(10, 110));
            if (last != null) expect(p.dx, greaterThan(last.dx));
            last = p;
          }
        }
      }
      expect(caminoStar(1, 0, 1, size), const Offset(150, 60));
    },
  );
}
