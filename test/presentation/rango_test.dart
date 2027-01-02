import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_guide.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/entities/rango.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/screens/game/rango_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/game/rango_sky.dart';
import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:constelar/presentation/widgets/progress_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

class _Games extends DemoGameSearch implements GuideSource {
  _Games({this.modes = const [], this.ways = false});
  final List<String> modes;
  final bool ways;

  @override
  Future<GameResult?> game(int id) async =>
      GameResult(id: id, name: 'Mundo', modes: modes);

  @override
  Future<GameGuide?> guide(int id) async => !ways
      ? null
      : GameGuide.of(const {
          'ways': [
            {
              'id': 'historia',
              'stops': ['Uno', 'Dos'],
            },
          ],
        });
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  var now = DateTime(2026, 12, 27, 21);
  setUp(() => now = DateTime(2026, 12, 27, 21));
  late MemoryStore store;

  Future<void> wait(WidgetTester tester, [int n = 15]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    List<String> genres = const ['Lucha'],
    Rango? rango,
    int? igdbId = 191692,
    _Games? games,
    String at = '/juego/r',
    double letters = 1,
    Size size = const Size(412, 2000),
    Locale locale = const Locale('es'),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'r',
          igdbId: igdbId,
          title: 'Mundo sin fin',
          status: GameStatus.jugando,
          genres: genres,
          hours: 84.5,
          addedAt: now,
          updatedAt: now,
          rango: rango,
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
          path: '/juego/:id/rango',
          builder: (_, s) => RangoScreen(id: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(games ?? _Games()),
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(
          locale: locale,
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

  final inSheet = find.descendant(
    of: find.byType(BottomSheet),
    matching: find.byType(TextField),
  );
  Marca rank(int tier, int? level, int day, {int season = 4, String? note}) =>
      Marca(
        at: DateTime(2026, 12, day),
        tier: tier,
        level: level,
        season: season,
        note: note,
      );
  final diamond = Rango.start(
    RangoKind.rango,
    rank(5, 5, 1),
    scale: Escala.known[191692]!,
  ).told(rank(6, 2, 14)).told(rank(6, 1, 20, note: 'Practicar'));

  testWidgets('a fighting game is told by its rank: written down, changed, '
      'and undone', (tester) async {
    await open(tester);
    expect(find.text('Tu camino'), findsNothing);
    // With no end, nothing to be far along of.
    expect(find.byType(ProgressRing), findsNothing);
    await tester.tap(find.text('Tu rango'));
    await wait(tester);
    SeronButton save() => tester.widget(find.byType(SeronButton).last);
    expect(save().onPressed, isNull);
    await tester.tap(find.text('Diamante'));
    await wait(tester, 5);
    await tester.tap(find.text('3'));
    await tester.enterText(inSheet.at(0), '4');
    await tester.enterText(inSheet.at(1), 'Antiaéreos');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 30);
    var r = (await kept()).rango!;
    expect((r.here.tier, r.here.level, r.here.season), (6, 3, 4));
    expect((r.here.note, r.here.at), ('Antiaéreos', now));
    expect(find.text('Diamante 3'), findsOneWidget);
    expect(find.text('Temporada 4'), findsOneWidget);

    await tester.tap(find.text('Cambió mi rango'));
    await wait(tester);
    await tester.tap(find.text('Maestro'));
    await wait(tester, 5);
    // The highest has no levels.
    expect(find.text('Nivel').hitTestable(), findsNothing);
    await tester.tap(find.text('Empezó otra temporada'));
    await wait(tester, 3);
    expect(find.text('Mundo sin fin · Temporada 5'), findsOneWidget);
    await tester.tap(find.text('Guardar'));
    await wait(tester, 30);
    r = (await kept()).rango!;
    expect((r.marks.length, r.here.tier, r.here.season), (2, 7, 5));
    expect(find.text('Anotado: Maestro'), findsOneWidget);
    expect(find.text('Es tu mejor hasta ahora'), findsOneWidget);
    await tester.tap(find.text('Deshacer'));
    await wait(tester, 20);
    expect((await kept()).rango!.marks.length, 1);
    await close(tester);
  });

  testWidgets('the best, when it was, and the note by itself', (tester) async {
    await open(tester, rango: diamond);
    expect(find.text('Diamante 1'), findsOneWidget);
    expect(
      find.text('Tu mejor: Diamante 2, el 14 de diciembre'),
      findsOneWidget,
    );
    await tester.tap(find.text('Nota'));
    await wait(tester);
    await tester.enterText(inSheet.first, '');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    final r = (await kept()).rango!;
    expect(
      (r.here.note, r.here.at, r.marks.length),
      (null, diamond.here.at, 3),
    );
    await close(tester);
  });

  testWidgets('put out, it asks if the rank is still the same; touched, it is '
      'told', (tester) async {
    await open(tester, rango: diamond);
    await tester.tap(find.text('Encender este mundo'));
    await wait(tester);
    now = now.add(const Duration(minutes: 90));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Apagar'));
    await wait(tester);
    expect(find.textContaining('a Mundo sin fin'), findsOneWidget);
    expect(find.text('¿Sigues en Diamante 1?'), findsOneWidget);
    // Nothing asked that has to be answered.
    expect(find.byType(BottomSheet), findsNothing);
    await tester.tap(find.text('Cambió'));
    await wait(tester);
    expect(find.text('¿En qué rango vas?'), findsOneWidget);
    await tester.tap(find.text('Maestro'));
    await wait(tester, 5);
    await tester.tap(find.text('Guardar'));
    await wait(tester, 30);
    final g = await kept();
    expect(find.text('Anotado: Maestro'), findsOneWidget);
    expect((g.hours, g.rango!.marks.length), (86, 4));
    expect((g.rango!.here.tier, g.rango!.here.at), (7, now));
    await close(tester);
  });

  testWidgets('a sports game is told by seasons', (tester) async {
    await open(tester, genres: const ['Deportes'], igdbId: null);
    await tester.tap(find.text('Tu temporada'));
    await wait(tester);
    await tester.enterText(inSheet.at(0), '2');
    await tester.enterText(inSheet.at(2), '18');
    await tester.enterText(inSheet.at(3), '6');
    await tester.enterText(inSheet.at(4), '4');
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await wait(tester, 30);
    expect(find.text('2.º lugar'), findsOneWidget);
    expect(find.text('18 ganados, 6 empates, 4 perdidos'), findsOneWidget);
    expect(find.text('1 temporada'), findsOneWidget);

    await tester.tap(find.text('Anotar cómo voy'));
    await wait(tester);
    await tester.tap(find.text('Empezó otra temporada'));
    await wait(tester, 3);
    await tester.enterText(inSheet.at(0), '11');
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await wait(tester, 30);
    final r = (await kept()).rango!;
    expect((r.marks.length, r.here.place, r.here.won), (2, 11, null));
    expect(find.text('2 temporadas'), findsOneWidget);
    await close(tester);
  });

  testWidgets('ranks of its own, and rather by stops', (tester) async {
    await open(tester, igdbId: null);
    await tester.tap(find.text('Tu rango'));
    await wait(tester);
    await tester.tap(find.text('Son otros rangos'));
    await wait(tester, 3);
    await tester.enterText(inSheet.first, 'Kyu, Dan, Rey');
    await tester.pump();
    await tester.tap(find.text('Ninguno'));
    await tester.pump();
    await tester.tap(find.text('Listo'));
    await wait(tester, 5);
    await tester.tap(find.text('Dan'));
    await wait(tester, 3);
    await tester.tap(find.text('Guardar'));
    await wait(tester, 30);
    final r = (await kept()).rango!;
    expect(r.scale.names, ['Kyu', 'Dan', 'Rey']);
    expect((r.here.tier, r.here.level), (1, null));
    await close(tester);

    await open(tester, igdbId: null);
    await tester.tap(find.text('Tu rango'));
    await wait(tester);
    await tester.tap(find.text('Prefiero anotar capítulos'));
    await wait(tester, 20);
    await tester.enterText(inSheet.at(0), 'Arcade');
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    expect((await kept()).camino!.here.name, 'Arcade');
    expect(find.text('Tu rango'), findsNothing);
    await close(tester);
  });

  testWidgets('only online: by its rank; with a story, by its stops; a '
      'fighting game with one, either', (tester) async {
    await open(
      tester,
      genres: const ['Shooter'],
      igdbId: 7,
      games: _Games(modes: ['multi', 'coop']),
    );
    expect(find.text('Tu rango'), findsOneWidget);
    expect(find.text('Tu camino'), findsNothing);
    await close(tester);
    await open(
      tester,
      genres: const ['Shooter'],
      igdbId: 7,
      games: _Games(modes: ['single', 'multi']),
    );
    expect(find.text('Tu rango'), findsNothing);
    expect(find.text('Tu camino'), findsOneWidget);
    await close(tester);
    await open(tester, igdbId: 7498, games: _Games(ways: true));
    expect(find.text('Tu rango'), findsOneWidget);
    expect(find.text('Tu camino'), findsOneWidget);
    expect(find.byType(ProgressRing), findsOneWidget);
    await close(tester);
  });

  testWidgets('all of them: one written again, one taken out, and cleared', (
    tester,
  ) async {
    await open(tester, rango: diamond, at: '/juego/r/rango');
    expect(find.text('TEMPORADA 4'), findsOneWidget);
    await tester.tap(find.text('Platino 5'));
    await wait(tester);
    await tester.tap(find.text('Oro'));
    await wait(tester, 5);
    await tester.tap(find.text('Guardar'));
    await wait(tester, 20);
    expect((await kept()).rango!.marks.first.tier, 4);
    expect((await kept()).rango!.marks.first.at, DateTime(2026, 12));
    await tester.tap(find.text('Oro 1'));
    await wait(tester);
    await tester.tap(find.text('Quitar'));
    await wait(tester, 20);
    expect((await kept()).rango!.marks.length, 2);
    await tester.tap(find.text('Deshacer'));
    await wait(tester, 20);
    expect((await kept()).rango!.marks.length, 3);
    await tester.tap(find.text('Borrar todo'));
    await wait(tester, 20);
    expect((await kept()).rango, isNull);
    await close(tester);
  });

  for (final locale in const [Locale('es'), Locale('en'), Locale('ja')]) {
    testWidgets('fits a small phone with big letters ($locale)', (
      tester,
    ) async {
      for (final at in ['/juego/r', '/juego/r/rango']) {
        await open(
          tester,
          rango: diamond,
          at: at,
          letters: 2,
          size: const Size(320, 3200),
          locale: locale,
        );
        expect(find.byType(RangoSky), findsOneWidget);
        expect(tester.takeException(), isNull);
        await close(tester);
      }
      for (final genres in const [
        ['Lucha'],
        ['Deportes'],
        ['Carreras'],
      ]) {
        await open(
          tester,
          genres: genres,
          igdbId: null,
          letters: 2,
          size: const Size(320, 3200),
          locale: locale,
        );
        await tester.tap(
          find.byIcon(
            genres.first == 'Lucha'
                ? Icons.military_tech_rounded
                : Icons.emoji_events_rounded,
          ),
        );
        await wait(tester);
        expect(tester.takeException(), isNull);
        await close(tester);
      }
    });
  }
}
