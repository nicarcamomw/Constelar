import 'package:constelar/domain/entities/boveda.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/boveda/bovedas_screen.dart';
import 'package:constelar/presentation/state/boveda_providers.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

class _SignedOut extends SyncController {
  @override
  SyncState build() => const SyncState(SyncPhase.signedOut);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    int bovedas = 0,
    Size size = const Size(412, 900),
    double letters = 1,
    bool public = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = letters;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final at = DateTime(2026, 11);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    for (var i = 0; i < 3; i++) {
      await store.games.save(
        Game(
          id: 'g$i',
          title: 'Mundo $i',
          status: GameStatus.jugando,
          addedAt: at,
          updatedAt: at,
        ),
      );
    }
    for (var i = 0; i < bovedas; i++) {
      await store.bovedas.save(
        Boveda(
          id: 'b$i',
          name: 'Los que me marcaron de verdad $i',
          isPublic: i == 0,
          // One empty, one with one, one with two, and the rest full.
          gameIds: [for (var k = 0; k < 3 && k < i; k++) 'g$k'],
          createdAt: at.subtract(Duration(days: i)),
          updatedAt: at.subtract(Duration(days: i)),
        ),
      );
    }
    appRouter.go('/inicio');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          syncControllerProvider.overrideWith(_SignedOut.new),
          publicBovedasOpenProvider.overrideWithValue(public),
        ],
        child: const ConstelarApp(),
      ),
    );
    await settle(tester);
    appRouter.push('/bovedas').ignore();
    await settle(tester);
  }

  Future<void> leave(WidgetTester tester) async {
    appRouter.go('/inicio');
    await settle(tester);
  }

  testWidgets(
    'side by side, a tap opens one, and a new one is always at hand',
    (tester) async {
      await open(tester, bovedas: 40, public: true);
      final tiles = find.byType(BovedaTile);
      expect(
        tester.getTopLeft(tiles.at(0)).dy,
        tester.getTopLeft(tiles.at(1)).dy,
      );
      expect(tester.getSize(tiles.at(0)), tester.getSize(tiles.at(1)));
      expect(
        tiles.evaluate().length,
        lessThan(14),
        reason: 'made as they near',
      );
      // It says why nobody can see the public one yet.
      expect(find.textContaining('entra con Google'), findsOneWidget);

      await tester.tap(tiles.at(1));
      await settle(tester);
      expect(appRouter.state.uri.path, startsWith('/boveda/b'));
      appRouter.pop();
      await settle(tester);

      await tester.drag(
        find.byType(CustomScrollView).last,
        const Offset(0, -900),
      );
      await settle(tester);
      await tester.tap(find.byTooltip('Nueva bóveda'));
      await settle(tester);
      expect(find.text('Nombre de la bóveda'), findsOneWidget);
      Navigator.of(tester.element(find.text('Nombre de la bóveda'))).pop();
      await settle(tester);
      expect(tester.takeException(), isNull);
      await leave(tester);
    },
  );

  testWidgets('while the public ones are closed nothing speaks of them', (
    tester,
  ) async {
    await open(tester, bovedas: 3);
    expect(find.byType(BovedaTile), findsNWidgets(3));
    void nothingPublic() {
      expect(find.byIcon(Icons.public_rounded), findsNothing);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
      expect(find.textContaining('ública'), findsNothing);
    }

    nothingPublic();
    // The first was made public before.
    await tester.tap(find.text('Los que me marcaron de verdad 0'));
    await settle(tester);
    expect(appRouter.state.uri.path, '/boveda/b0');
    nothingPublic();
    await tester.tap(find.byTooltip('Más opciones'));
    await settle(tester);
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
    nothingPublic();
    Navigator.of(tester.element(find.byIcon(Icons.delete_outline_rounded)))
        .pop();
    await settle(tester);

    appRouter.go('/bovedas/publicas/u1_b1');
    await settle(tester);
    expect(appRouter.state.uri.path, '/bovedas');
    expect(tester.takeException(), isNull);
    await leave(tester);
    // Inicio is made anew here: until it has come in.
    await settle(tester);
  });

  testWidgets('with none, what one is and the way to the first', (
    tester,
  ) async {
    await open(tester);
    expect(find.textContaining('el tiempo se detiene'), findsOneWidget);
    await tester.tap(find.text('Nueva bóveda'));
    await settle(tester);
    expect(find.text('Nombre de la bóveda'), findsOneWidget);
    Navigator.of(tester.element(find.text('Nombre de la bóveda'))).pop();
    await settle(tester);
    await leave(tester);
  });

  for (final (size, letters) in const [
    (Size(320, 640), 1.0),
    (Size(320, 640), 2.0),
    (Size(412, 900), 1.5),
    (Size(1100, 800), 1.0),
  ]) {
    testWidgets('it fits: $size, letters at $letters', (tester) async {
      await open(tester, bovedas: 5, size: size, letters: letters);
      expect(find.byType(BovedaTile), findsWidgets);
      expect(tester.takeException(), isNull);
      await leave(tester);
    });
  }
}
