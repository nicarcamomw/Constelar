import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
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
    expect(find.text('RECORRIENDO AHORA').hitTestable(), findsOneWidget);
    expect(light.hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(light).dy, lessThan(720));
    // The other one, further down, under its own name.
    expect(find.text('TAMBIÉN RECORRIENDO'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Celeste')).dy,
      greaterThan(tester.getTopLeft(find.text('TAMBIÉN RECORRIENDO')).dy),
    );

    await tester.tap(light);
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
