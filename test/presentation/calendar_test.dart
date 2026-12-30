import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/calendar/calendar_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/game/game_visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _hero = find.byWidgetPredicate((w) => w is Hero, skipOffstage: false);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final now = DateTime(2026, 12, 7, 9);
  final at = DateTime(2026, 10);

  Future<void> open(WidgetTester tester, MemoryStore store) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: const ConstelarApp(),
      ),
    );
  }

  testWidgets('from Biblioteca to what is to come, by date', (tester) async {
    final store = MemoryStore();
    for (final id in ['a', 'b']) {
      await store.games.save(
        Game(
          id: id,
          title: 'Mundo $id',
          status: GameStatus.pendiente,
          addedAt: at,
          updatedAt: at,
        ),
      );
    }
    await store.movies.save(
      Movie(
        id: 'tmdb:3',
        tmdbId: 3,
        title: 'Dune: Mesías',
        status: MovieStatus.porVer,
        addedAt: at,
        updatedAt: at,
      ),
    );
    await store.prefs.set(
      'estrenos',
      ReleaseCache(
        checkedAt: now,
        items: {
          'g:a': ReleaseInfo(date: DateTime(2026, 12, 8)),
          'g:b': ReleaseInfo(date: DateTime(2027, 12, 31)),
          'tmdb:3': ReleaseInfo(date: DateTime(2026, 12, 18)),
        },
      ).encode(),
    );
    appRouter.go('/biblioteca');
    await open(tester, store);
    await _settle(tester);
    await tester.tap(find.text('Mundo a · Mañana'));
    await _settle(tester);

    final order = [
      'Mañana',
      'Mundo a',
      'DICIEMBRE',
      'Película · En 11 días',
      'DURANTE 2027',
      'Mundo b',
    ];
    final tops = [for (final t in order) tester.getTopLeft(find.text(t)).dy];
    expect(tops, [...tops]..sort());
    expect(tester.takeException(), isNull);
    appRouter.go('/inicio');
    await _settle(tester);
  });

  testWidgets('a long month is made as it comes near, and the cover touched '
      'flies to its ficha', (tester) async {
    final store = MemoryStore();
    for (var i = 0; i < 60; i++) {
      await store.games.save(
        Game(
          id: 'g$i',
          title: 'Mundo $i',
          status: GameStatus.pendiente,
          addedAt: at,
          updatedAt: at,
        ),
      );
    }
    await store.prefs.set(
      'estrenos',
      ReleaseCache(
        checkedAt: now,
        items: {
          for (var i = 0; i < 60; i++)
            'g:g$i': ReleaseInfo(date: DateTime(2027, 1, 1 + i ~/ 2)),
        },
      ).encode(),
    );
    appRouter.go('/inicio');
    await open(tester, store);
    await _settle(tester);
    appRouter.push('/calendario').ignore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final here = find.byType(CalendarScreen, skipOffstage: false);
    Finder covers() => find.descendant(
      of: here,
      matching: find.byType(GameCover, skipOffstage: false),
      skipOffstage: false,
    );
    expect(covers().evaluate().length, lessThan(16));
    // The rest, ahead: but never all of it.
    await _settle(tester);
    await _settle(tester);
    expect(covers().evaluate().length, inInclusiveRange(16, 40));

    bool flies(Finder cover) => tester
        .widgetList<HeroMode>(
          find.ancestor(
            of: cover,
            matching: find.byType(HeroMode, skipOffstage: false),
          ),
        )
        .every((mode) => mode.enabled);
    final first = find.descendant(of: covers().first, matching: _hero).first;
    // Even with the same cover on a tab behind: the one touched.
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Mundo 0')),
    );
    await finger.up();
    await tester.pump();
    expect(flies(first), isTrue);
    await tester.pump(const Duration(milliseconds: 80));
    expect(appRouter.state.uri.path, '/juego/g0');
    await _settle(tester);
    appRouter.pop();
    await _settle(tester);
    // It leaves with the page: no cover of it goes off on its own.
    appRouter.pop();
    await tester.pump();
    expect(flies(first), isFalse);
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('what comes the same day shares its card, the soonest apart', (
    tester,
  ) async {
    final store = MemoryStore();
    for (final id in ['a', 'b', 'c', 'd']) {
      await store.games.save(
        Game(
          id: id,
          title: 'Mundo $id',
          status: GameStatus.pendiente,
          addedAt: at,
          updatedAt: at,
        ),
      );
    }
    await store.prefs.set(
      'estrenos',
      ReleaseCache(
        checkedAt: now,
        items: {
          'g:a': ReleaseInfo(date: DateTime(2026, 12, 9)),
          'g:b': ReleaseInfo(date: DateTime(2026, 12, 9)),
          'g:c': ReleaseInfo(date: DateTime(2026, 12, 9)),
          'g:d': ReleaseInfo(date: DateTime(2026, 12, 10)),
        },
      ).encode(),
    );
    appRouter.go('/inicio');
    await open(tester, store);
    await _settle(tester);
    appRouter.push('/calendario').ignore();
    await _settle(tester);
    expect(find.text('En 2 días'), findsOneWidget);
    expect(find.text('9'), findsOneWidget, reason: 'b and c, one day');
    expect(find.text('10'), findsOneWidget);
    expect(find.text('Mundo · En 2 días'), findsNWidgets(2));
    await tester.tap(find.text('Mundo c'));
    await _settle(tester);
    expect(appRouter.state.uri.path, '/juego/c');
    appRouter.pop();
    await _settle(tester);
    appRouter.pop();
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with nothing dated it says what would be here', (tester) async {
    appRouter.go('/inicio');
    await open(tester, MemoryStore());
    await _settle(tester);
    appRouter.push('/calendario').ignore();
    await _settle(tester);
    expect(find.text('Nada con fecha por ahora'), findsOneWidget);
    appRouter.pop();
    await _settle(tester);
  });
}
