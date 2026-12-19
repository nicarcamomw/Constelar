import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/home/home_screen.dart';
import 'package:constelar/presentation/widgets/ambiente/ambiente_switch.dart';
import 'package:constelar/presentation/widgets/ambiente/celestial_swap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('Inicio keeps its top built while scrolled down, so coming '
      'back up makes nothing again', (tester) async {
    tester.view.physicalSize = const Size(412, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    appRouter.go('/inicio');
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    final statuses = [
      GameStatus.jugando,
      GameStatus.pendiente,
      GameStatus.terminado,
      GameStatus.pendiente,
    ];
    for (final (i, status) in statuses.indexed) {
      await store.games.save(
        Game(
          id: 'g$i',
          title: 'Juego $i',
          status: status,
          addedAt: DateTime(2026, 10, 1),
          updatedAt: DateTime(2026, 10, 1),
        ),
      );
    }
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final list = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byType(Scrollable),
    );
    final scroll = tester.state<ScrollableState>(list.first).position;
    expect(scroll.maxScrollExtent, greaterThan(400));
    final swap = tester.element(find.byType(CelestialSwap));
    final toggle = tester.element(find.byType(AmbienteSwitch));

    scroll.jumpTo(scroll.maxScrollExtent);
    await tester.pump();
    scroll.jumpTo(0);
    await tester.pump();

    // The very same pieces, not new ones.
    expect(tester.element(find.byType(CelestialSwap)), same(swap));
    expect(tester.element(find.byType(AmbienteSwitch)), same(toggle));
  });
}
