import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a tablet on its side has Inicio and Perfil in two columns; '
      'upright, in one', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1180, 820);
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    double left(String text) => tester.getTopLeft(find.text(text)).dx;

    final at = DateTime(2026, 10);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.games.save(
      Game(
        id: 'g',
        title: 'Hades',
        status: GameStatus.jugando,
        addedAt: at,
        updatedAt: at,
      ),
    );
    appRouter.go('/inicio');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await settle();
    expect(left('RECORRIENDO AHORA'), lessThan(590));
    expect(left('ESTA SEMANA'), greaterThan(590));

    // Turned with the app open: the same pieces, one under the other.
    tester.view.physicalSize = const Size(820, 1180);
    await settle();
    expect(left('ESTA SEMANA'), lessThan(410));

    tester.view.physicalSize = const Size(1180, 820);
    appRouter.go('/inicio/perfil');
    await settle();
    expect(left('CRÓNICA DE CONSTELAR'), lessThan(590));
    expect(left('ESTADÍSTICAS'), greaterThan(590));
    expect(tester.takeException(), isNull);
    appRouter.go('/inicio');
    await settle();
  });
}
