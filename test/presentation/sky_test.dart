import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sky/sky_map.dart';
import 'package:constelar/presentation/screens/sky/connections_screen.dart';
import 'package:constelar/presentation/screens/sky/sky_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final t = DateTime(2026, 11, 1);
  Game world(String id, List<String> genres, GameStatus status) =>
      Game(id: id, title: id, status: status, genres: genres, addedAt: t, updatedAt: t, finishedAt: status.isStar ? t : null);

  final library = [
    world('Hollow Knight', ['Metroidvania', 'Indie'], GameStatus.completo),
    world('Ori', ['Metroidvania'], GameStatus.terminado),
    world('Celeste', ['Plataformas', 'Indie'], GameStatus.terminado),
    world('Hades', ['Roguelike', 'Indie'], GameStatus.jugando),
  ];

  Future<MemoryStore> pump(WidgetTester tester, Widget screen, {List<Game>? games, int seron = 0}) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore(
      games: MemoryGameRepository(games ?? library),
      seron: MemorySeronRepository([
        if (seron > 0) SeronEntry(key: 'x', source: SeronSource.horas, amount: seron, title: 'x', at: t),
      ]),
    );
    await tester.pumpWidget(ProviderScope(overrides: store.overrides, child: MaterialApp(home: screen)));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return store;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('the sky counts its stars and constellations, and a tapped star opens its world', (tester) async {
    await pump(tester, const SkyScreen());
    expect(find.text('3 estrellas · 2 constelaciones'), findsOneWidget);

    final viewer = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
    final ori = SkyMap.of(library).stars.firstWhere((s) => s.game.id == 'Ori').position;
    await tester.tapAt(MatrixUtils.transformPoint(viewer.transformationController!.value, ori));
    await settle(tester);
    expect(find.text('CONSTELACIÓN DE METROIDVANIA'), findsOneWidget);
    expect(find.text('Visitar este mundo'), findsOneWidget);
    expect(find.text('Ver mundos conectados'), findsOneWidget);
  });

  testWidgets('a dark sky says how to light it', (tester) async {
    await pump(tester, const SkyScreen(), games: [library.last]);
    expect(find.textContaining('Tu cielo está a oscuras'), findsOneWidget);
  });

  testWidgets('sky themes: the earned one can be worn, the rest stay locked', (tester) async {
    final store = await pump(tester, const SkyScreen(), seron: 6000);
    await tester.tap(find.byTooltip('Temas del cielo'));
    await settle(tester);
    expect(find.text('15.000\nSeron'), findsOneWidget, reason: 'Aurora is locked');
    await tester.tap(find.text('Aurora'));
    await settle(tester);
    expect(await store.prefs.watch('sky_theme').first, isNull);
    await tester.tap(find.text('Nebulosa violeta'));
    await settle(tester);
    expect(await store.prefs.watch('sky_theme').first, 'nebulosa');
  });

  testWidgets('connections: a world in the middle, its links around, explore one step deeper and back', (tester) async {
    await pump(tester, const ConnectionsScreen(id: 'Hollow Knight'));
    expect(find.text('4 MUNDOS'), findsOneWidget, reason: 'Ori by Metroidvania, Celeste and Hades by Indie');
    expect(find.text('PROFUNDIDAD 0'), findsOneWidget);
    expect(find.text('3 CONEXIONES · UNA ESTRELLA QUE BRILLA ENTERA'), findsOneWidget);

    await tester.tap(find.text('Celeste'));
    await settle(tester);
    expect(find.text('COMPARTEN INDIE'), findsOneWidget);

    await tester.tap(find.text('EXPLORAR'));
    await settle(tester);
    expect(find.text('PROFUNDIDAD 1'), findsOneWidget);
    expect(find.text('3 MUNDOS'), findsOneWidget, reason: 'Celeste links to Hollow Knight and Hades');

    await tester.tap(find.text('ATRÁS'));
    await settle(tester);
    expect(find.text('PROFUNDIDAD 0'), findsOneWidget);
  });
}
