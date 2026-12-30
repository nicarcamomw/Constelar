import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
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

Future<void> _open(WidgetTester tester, Ambiente world) async {
  tester.view.physicalSize = const Size(412, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final now = DateTime.now();
  final store = MemoryStore(
    seron: MemorySeronRepository([
      for (var i = 0; i < 8; i++)
        SeronEntry(
          key: 'horas:g$i',
          source: SeronSource.horas,
          amount: 100 + i,
          title: 'Mundo $i',
          at: now.subtract(Duration(minutes: i)),
        ),
    ]),
  );
  await store.games.save(
    Game(
      id: 'g0',
      title: 'Mundo 0',
      status: GameStatus.terminado,
      hours: 10,
      addedAt: now,
      updatedAt: now,
      finishedAt: now,
    ),
  );
  await store.prefs.set('language', 'es');
  await store.prefs.set('ambiente', world.name);
  await meetTheFirstOfSunny(store);
  appRouter.go('/inicio/perfil');
  await tester.pumpWidget(
    ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
  );
  await _settle(tester, 40);
  // What the first world finished brings, past.
  for (var i = 0; i < 6; i++) {
    final later = find.text('Después');
    if (later.evaluate().isEmpty) break;
    await tester.tap(later.last, warnIfMissed: false);
    await _settle(tester);
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() => appRouter.go('/inicio'));

  Finder here(Pattern text) => find.descendant(
    of: find.byType(ProfileScreen),
    matching: find.textContaining(text),
  );

  for (final world in Ambiente.values) {
    testWidgets('${world.name}: its own first, in the levels, the Crónica '
        'and the numbers', (tester) async {
      await _open(tester, world);
      final sunny = world == Ambiente.sunny;
      void before(Finder tsuki, Finder other, {bool aside = false}) {
        final a = tester.getTopLeft(tsuki), b = tester.getTopLeft(other);
        final (x, y) = aside ? (a.dx, b.dx) : (a.dy, b.dy);
        expect(x, sunny ? greaterThan(y) : lessThan(y));
      }

      before(here('Tsuki · Nv.'), here('Sunny · Nv.'));
      before(here('TSUKI'), here('LA PARED BLANCA'));
      before(
        here('Tus mundos en números'),
        here('Tu cine en números'),
        aside: true,
      );
    });
  }

  testWidgets('where the light came from: a few lines, and more if asked', (
    tester,
  ) async {
    await _open(tester, Ambiente.tsuki);
    final lines = here(RegExp(r'^\+\d'));
    expect(lines, findsNWidgets(3));
    await tester.tap(here('Ver más'));
    await _settle(tester);
    expect(lines.evaluate().length, greaterThan(6));
    expect(here('Ver más'), findsNothing);
  });

  testWidgets('each line of the Crónica opens its own', (tester) async {
    await _open(tester, Ambiente.tsuki);
    await tester.tap(here('LA PARED BLANCA'));
    await _settle(tester);
    expect(appRouter.state.uri.path, '/pared');
    appRouter.pop();
    await _settle(tester);
    await tester.tap(here('Trascendencia'));
    await _settle(tester);
    expect(appRouter.state.uri.path, '/trascender');
    appRouter.pop();
    await _settle(tester);
    // What the pages left for later goes with them.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
