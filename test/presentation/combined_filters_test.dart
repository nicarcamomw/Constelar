import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/worlds_providers.dart';
import 'package:constelar/presentation/widgets/search/refine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _choice(String label) =>
    find.descendant(of: find.byType(RefineSheet), matching: find.text(label));

Future<void> _pick(WidgetTester tester, String label) async {
  await tester.ensureVisible(_choice(label));
  await tester.pump();
  await tester.tap(_choice(label));
  await _settle(tester, 4);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  Future<void> open(WidgetTester tester, MemoryStore store) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          libraryTimesProvider.overrideWith(
            (ref) async => const {
              1: TimeToBeat(main: 8, count: 3),
              2: TimeToBeat(main: 60, count: 3),
              3: TimeToBeat(main: 8, count: 3),
            },
          ),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    appRouter.go('/biblioteca');
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Filtros'));
    await _settle(tester);
  }

  testWidgets('Tsuki: time left, console and genre together, with how many '
      'are left said on each tap', (tester) async {
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'tsuki');
    final at = DateTime(2026);
    for (final (i, (genre, platform)) in const [
      ('Terror', 'PlayStation 5'),
      ('Terror', 'PlayStation 5'),
      ('RPG', 'Switch'),
    ].indexed) {
      await store.games.save(
        Game(
          id: 'g$i',
          title: 'Mundo $i',
          status: GameStatus.pendiente,
          genres: [genre],
          platform: platform,
          igdbId: i + 1,
          addedAt: at,
          updatedAt: at,
        ),
      );
    }
    await open(tester, store);
    expect(_choice('3 mundos'), findsOneWidget);
    await _pick(tester, 'Hasta 10\u00a0h');
    expect(_choice('2 mundos'), findsOneWidget);
    await _pick(tester, 'Terror');
    expect(_choice('1 mundo'), findsOneWidget);
    await _pick(tester, 'Switch');
    expect(_choice('Ningún mundo'), findsOneWidget);
    // Nothing in the library of these: not offered.
    expect(_choice('Xbox'), findsNothing);

    await tester.tap(_choice('Limpiar filtros'));
    await _settle(tester, 4);
    expect(_choice('3 mundos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sunny: length and years, taken off from their pills', (
    tester,
  ) async {
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    final at = DateTime(2026);
    for (final (id, minutes, year) in const [
      ('a', 88, 1996),
      ('b', 170, 1996),
      ('c', 88, 2018),
    ]) {
      await store.movies.save(
        Movie(
          id: id,
          title: 'Película $id',
          status: MovieStatus.porVer,
          runtime: minutes,
          year: year,
          addedAt: at,
          updatedAt: at,
        ),
      );
    }
    await open(tester, store);
    expect(_choice('3 títulos'), findsOneWidget);
    await _pick(tester, 'Hasta 1h 30m');
    expect(_choice('2 títulos'), findsOneWidget);
    await _pick(tester, 'Años 90');
    expect(_choice('1 título'), findsOneWidget);

    await tester.tapAt(const Offset(20, 20));
    await _settle(tester);
    expect(find.bySemanticsLabel('Filtros, 2 activos'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Quitar Hasta 1h 30m'));
    await _settle(tester);
    expect(find.bySemanticsLabel('Filtros, 1 activos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
