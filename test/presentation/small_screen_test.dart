import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// A small phone with large text: every main screen must lay out without
/// overflowing (an overflow fails the test).
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('every main screen fits a 360×640 phone at 130\u00a0% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final at = DateTime(2026, 11, 1);
    Game g(
      String id,
      String title,
      GameStatus s,
      double h,
      List<String> genres,
    ) => Game(
      id: id,
      title: title,
      status: s,
      hours: h,
      genres: genres,
      platform: 'PC',
      progress: s == GameStatus.completo ? 100 : 40,
      addedAt: at,
      updatedAt: at,
      finishedAt: s.isStar ? at : null,
    );
    final store = MemoryStore(
      games: MemoryGameRepository([
        g(
          'a',
          'Un mundo con un nombre bastante largo para probar',
          GameStatus.completo,
          120,
          ['RPG', 'Mundo abierto'],
        ),
        g('b', 'Hollow', GameStatus.jugando, 31, ['Metroidvania']),
        g('c', 'Pendiente', GameStatus.pendiente, 0, ['Terror']),
        g('d', 'Dejado', GameStatus.abandonado, 4, ['Shooter']),
      ]),
      seron: MemorySeronRepository([
        SeronEntry(
          key: 'x',
          source: SeronSource.mundo,
          amount: SeronStanding.levelStart(100),
          title: 'x',
          at: at,
        ),
      ]),
      trophies: MemoryTrophyRepository([
        for (final u in UsurpadorCatalog.all)
          EarnedTrophy(id: u.id, earnedAt: at, seenAt: at),
      ]),
    );
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    const routes = [
      '/inicio',
      '/biblioteca',
      '/buscar',
      '/inicio/perfil',
      '/inicio/perfil/ajustes',
      '/explorar',
      '/juego/a',
      '/cronica',
      '/cronica/0',
      '/cronica/59',
      '/pared',
      '/pared/0',
      '/pared/29',
      '/lazo/el-tejado',
      '/lazos',
      '/lazos?ver=duelos',
      '/lazos?ver=hermandades',
      '/duelo/el-mismo-fuego',
      '/hermandad/la-puerta',
      '/trascender',
      '/usurpadores',
      '/usurpador/astraeus',
      '/usurpador/ignis_umbra',
      '/estadisticas',
      '/travesias',
      '/cielo',
      '/acerca',
    ];
    // Collect layout errors with where they come from, instead of the first one alone.
    final errors = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (d) {
      final where = RegExp(r'\w+ \w+:file:///\S+lib/\S+')
          .firstMatch(d.toString())?[0];
      errors.add('${d.exceptionAsString().split('\n').first} @ $where');
    };
    try {
      for (final r in routes) {
        appRouter.go(r);
        for (var i = 0; i < 15; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(errors.toSet(), isEmpty, reason: r);
      }
    } finally {
      FlutterError.onError = previous;
    }
    appRouter.go('/inicio');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
