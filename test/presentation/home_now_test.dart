import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/rango.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/home/home_screen.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/session_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _day = DateTime(2026, 10, 1);

Future<ProviderContainer> _open(WidgetTester tester, MemoryStore store) async {
  tester.view.physicalSize = const Size(412, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  appRouter.go('/inicio');
  await store.prefs.set('language', 'es');
  await tester.pumpWidget(
    ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
  );
  await _settle(tester);
  return ProviderScope.containerOf(tester.element(find.byType(HomeScreen)));
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a world lit and a series half seen fit on a small phone with '
      'the letters twice as big', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = MemoryStore();
    await store.games.save(
      Game(
        id: 'g0',
        title: 'Hollow Knight',
        status: GameStatus.jugando,
        progress: 40,
        addedAt: _day,
        updatedAt: _day,
      ),
    );
    await store.movies.save(
      Movie(
        id: 'tv:1',
        title: 'Severance',
        status: MovieStatus.viendo,
        isSeries: true,
        episodes: 120,
        episodesSeen: 104,
        addedAt: _day,
        updatedAt: _day,
      ),
    );
    final c = await _open(tester, store);
    tester.view.physicalSize = const Size(320, 568);
    await c.read(sessionActionsProvider).start('g0');
    await _settle(tester);
    expect(find.textContaining('Encendido'), findsWidgets);
    expect(tester.takeException(), isNull);

    await c.read(ambienteActionsProvider).switchTo(Ambiente.sunny);
    await _settle(tester, 30);
    expect(find.text('Severance'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a game with no end says its rank, and no percent', (
    tester,
  ) async {
    final store = MemoryStore();
    await store.games.save(
      Game(
        id: 'g0',
        title: 'Street Fighter 6',
        status: GameStatus.jugando,
        genres: const ['Lucha'],
        addedAt: _day,
        updatedAt: _day,
        rango: Rango.start(RangoKind.rango, Marca(at: _day, tier: 4, level: 2)),
      ),
    );
    await _open(tester, store);
    expect(find.text('Vas en Diamante 2'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^~?0.%$')), findsNothing);
  });

  testWidgets('what you play is on the first screen, and lit from there', (
    tester,
  ) async {
    final store = MemoryStore();
    for (final (i, title) in ['Hollow Knight', 'Celeste'].indexed) {
      await store.games.save(
        Game(
          id: 'g$i',
          title: title,
          status: GameStatus.jugando,
          addedAt: _day,
          updatedAt: _day.subtract(Duration(days: i)),
        ),
      );
    }
    final c = await _open(tester, store);

    final light = find.bySemanticsLabel('Encender este mundo');
    // In sight as Inicio opens, above the tabs' bar.
    expect(find.text('RECORRIENDO').hitTestable(), findsOneWidget);
    expect(light.hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(light.first).dy, lessThan(720));
    // The other one peeks in beside it, a swipe away.
    final celeste = find.text('Celeste');
    expect(tester.getTopLeft(celeste).dx, greaterThan(400));
    expect(
      tester.getTopLeft(celeste).dy,
      closeTo(tester.getTopLeft(find.text('Hollow Knight')).dy, 30),
    );

    await tester.tap(light.first);
    await _settle(tester, 4);
    expect(c.read(worldSessionProvider)?.gameId, 'g0');
    final off = find.bySemanticsLabel('Apagar');
    expect(off, findsOneWidget);
    await tester.tap(off);
    await _settle(tester, 4);
    expect(c.read(worldSessionProvider), isNull);
    expect(tester.takeException(), isNull);
    await _settle(tester, 60);
  });

  testWidgets('swiped card by card; the one lit stays in sight as it goes '
      'first', (tester) async {
    final store = MemoryStore();
    for (final (i, title) in ['Hades', 'Celeste', 'Gris'].indexed) {
      await store.games.save(
        Game(
          id: 'g$i',
          title: title,
          status: GameStatus.jugando,
          addedAt: _day,
          updatedAt: _day.subtract(Duration(days: i)),
        ),
      );
    }
    final c = await _open(tester, store);
    double left(String title) => tester.getTopLeft(find.text(title)).dx;
    final first = left('Hades');

    // A swipe, however quick, is one card.
    await tester.fling(find.text('Hades'), const Offset(-120, 0), 1800);
    await _settle(tester, 12);
    expect(left('Celeste'), closeTo(first, 1));
    await tester.fling(find.text('Celeste'), const Offset(-120, 0), 600);
    await _settle(tester, 12);
    // The last one, at the page's edge.
    expect(left('Gris'), closeTo(first + 24, 1));
    expect(find.text('Gris').hitTestable(), findsOneWidget);

    await tester.tap(
      find.bySemanticsLabel('Encender este mundo').hitTestable().last,
    );
    await _settle(tester, 6);
    expect(c.read(worldSessionProvider)?.gameId, 'g2');
    // First now, and still the one in sight.
    expect(left('Gris'), closeTo(first, 1));
    expect(left('Hades'), greaterThan(300));

    // Another lit from its own page: that one is in sight here.
    await c.read(sessionActionsProvider).start('g1');
    await _settle(tester, 6);
    expect(left('Celeste'), closeTo(first, 1));
    expect(tester.takeException(), isNull);
    await _settle(tester, 60);
  });

  testWidgets('with nothing under way, the world to wake and what to watch '
      'come first', (tester) async {
    final store = MemoryStore();
    await meetTheFirstOfSunny(store);
    await store.games.save(
      Game(
        id: 'g',
        title: 'Hades',
        status: GameStatus.pendiente,
        addedAt: _day,
        updatedAt: _day,
      ),
    );
    await store.movies.save(
      Movie(
        id: 'm1',
        title: 'Arrival',
        status: MovieStatus.porVer,
        addedAt: _day,
        updatedAt: _day,
      ),
    );
    final c = await _open(tester, store);
    expect(find.text('Despierta Hades').hitTestable(), findsOneWidget);
    expect(find.text('SERON SIN COSECHAR'), findsNothing);

    await c.read(ambienteActionsProvider).switchTo(Ambiente.sunny);
    await _settle(tester, 20);
    expect(find.text('Te espera una por ver'), findsOneWidget);
    await tester.tap(find.text('¿Qué veo hoy?'));
    await _settle(tester, 8);
    expect(find.text('Arrival'), findsWidgets);
    expect(tester.takeException(), isNull);
    await _settle(tester, 60);
  });

  testWidgets('one more episode from Inicio, and back', (tester) async {
    final store = MemoryStore();
    await meetTheFirstOfSunny(store);
    Future<Movie> kept() => store.movies.watch('tv:1').first.then((m) => m!);
    await store.movies.save(
      Movie(
        id: 'tv:1',
        tmdbId: 1,
        title: 'Severance',
        isSeries: true,
        status: MovieStatus.viendo,
        episodes: 9,
        episodesSeen: 8,
        addedAt: _day,
        updatedAt: _day,
      ),
    );
    final c = await _open(tester, store);
    await c.read(ambienteActionsProvider).switchTo(Ambiente.sunny);
    await _settle(tester, 20);

    final one = find.bySemanticsLabel('+1 episodio');
    expect(one.hitTestable(), findsOneWidget);
    await tester.tap(one);
    await _settle(tester, 6);
    // The last one: it's seen whole, and leaves the top.
    expect((await kept()).status, MovieStatus.vista);
    expect(find.text('Severance · 9 de 9 episodios'), findsOneWidget);
    // It completed a Travesía too: told after, not over the way back.
    expect(find.textContaining('Travesía cumplida'), findsNothing);
    expect(one, findsNothing);
    // A slip: all of it as it was, its viewing too.
    await tester.tap(find.text('Deshacer'));
    await _settle(tester, 6);
    final m = await kept();
    expect((m.status, m.episodesSeen), (MovieStatus.viendo, 8));
    expect(m.viewings, isEmpty);
    expect(one, findsOneWidget);
    await _settle(tester, 30);
    expect(find.textContaining('Travesía cumplida'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _settle(tester, 60);
  });

  testWidgets('two quick touches, and back: only the last one goes', (
    tester,
  ) async {
    final store = MemoryStore();
    await meetTheFirstOfSunny(store);
    await store.movies.save(
      Movie(
        id: 'tv:1',
        tmdbId: 1,
        title: 'Severance',
        isSeries: true,
        status: MovieStatus.viendo,
        episodes: 9,
        episodesSeen: 3,
        addedAt: _day,
        updatedAt: _day,
      ),
    );
    Future<int> seen() =>
        store.movies.watch('tv:1').first.then((m) => m!.episodesSeen);
    final c = await _open(tester, store);
    await c.read(ambienteActionsProvider).switchTo(Ambiente.sunny);
    await _settle(tester, 20);

    // The second before the card has heard of the first.
    final one = find.bySemanticsLabel('+1 episodio');
    await tester.tap(one);
    await tester.tap(one);
    await _settle(tester, 6);
    expect(await seen(), 5);
    await tester.tap(find.text('Deshacer').last);
    await _settle(tester, 6);
    expect(await seen(), 4);
    expect(tester.takeException(), isNull);
    await _settle(tester, 90);
  });

  testWidgets('a movie under way is seen from Inicio, and back', (
    tester,
  ) async {
    final store = MemoryStore();
    await meetTheFirstOfSunny(store);
    Future<Movie> kept() => store.movies.watch('m1').first.then((m) => m!);
    await store.movies.save(
      Movie(
        id: 'm1',
        title: 'Arrival',
        status: MovieStatus.viendo,
        addedAt: _day,
        updatedAt: _day,
      ),
    );
    final c = await _open(tester, store);
    await c.read(ambienteActionsProvider).switchTo(Ambiente.sunny);
    await _settle(tester, 20);

    final seen = find.bySemanticsLabel('La vi');
    expect(seen.hitTestable(), findsOneWidget);
    await tester.tap(seen);
    await _settle(tester, 6);
    expect((await kept()).status, MovieStatus.vista);
    expect((await kept()).viewings, hasLength(1));
    expect(find.text('Arrival · Vista'), findsOneWidget);
    expect(seen, findsNothing);
    await tester.tap(find.text('Deshacer'));
    await _settle(tester, 6);
    expect((await kept()).status, MovieStatus.viendo);
    expect((await kept()).viewings, isEmpty);
    expect(seen, findsOneWidget);
    expect(tester.takeException(), isNull);
    await _settle(tester, 60);
  });

  test('the world to wake is one that is already out', () async {
    final store = MemoryStore();
    Game waiting(String id, int day) => Game(
      id: id,
      title: id,
      status: GameStatus.pendiente,
      addedAt: DateTime(2026, 10, day),
      updatedAt: DateTime(2026, 10, day),
    );
    await store.games.saveAll([waiting('coming', 1), waiting('here', 2)]);
    await store.prefs.set(
      'estrenos',
      ReleaseCache(
        items: {'g:coming': ReleaseInfo(date: DateTime(2026, 11, 20))},
      ).encode(),
    );
    var now = DateTime(2026, 11, 19, 22);
    final c = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    c.listen(sleepingWorldProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c.read(sleepingWorldProvider)?.id, 'here');
    // Its day: it's the one that has waited longest.
    now = DateTime(2026, 11, 20, 0, 1);
    c.invalidate(todayProvider);
    expect(c.read(sleepingWorldProvider)?.id, 'coming');
  });
}
