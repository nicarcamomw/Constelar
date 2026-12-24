import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('inside a world: its history, and a review written there', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final games = MemoryGameRepository([
      Game(
        id: 'h',
        title: 'Hades',
        status: GameStatus.jugando,
        addedAt: at,
        updatedAt: at,
      ),
    ]);
    await games.addEvent(
      GameEvent(
        gameId: 'h',
        kind: GameEventKind.added,
        status: GameStatus.pendiente,
        at: at,
      ),
    );
    await games.addEvent(
      GameEvent(
        gameId: 'h',
        kind: GameEventKind.status,
        status: GameStatus.jugando,
        at: at.add(const Duration(days: 3)),
      ),
    );
    final store = MemoryStore(games: games);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 30)),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GameDetailScreen(id: 'h'),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('HISTORIAL'),
      300,
      scrollable: list,
    );
    expect(find.text('Pasó a En curso'), findsOneWidget);
    expect(find.text('Entró a tu biblioteca · Pendiente'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Escribir reseña'),
      -300,
      scrollable: list,
    );
    expect(
      find.text('Todavía no escribiste ninguna reseña de este mundo.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Escribir reseña'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.enterText(
      find.byType(TextField).last,
      'Cada muerte enseña algo',
    );
    await tester.tap(find.text('Guardar'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Cada muerte enseña algo'), findsOneWidget);
    expect(find.text('30 nov 2026 · En curso'), findsOneWidget);

    // Tap it to edit; delete it, and undo.
    await tester.tap(find.text('Cada muerte enseña algo'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Editar reseña'), findsOneWidget);
    await tester.tap(find.text('Borrar reseña'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Cada muerte enseña algo'), findsNothing);
    await tester.tap(find.text('Deshacer'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Cada muerte enseña algo'), findsOneWidget);

    // Emptied and saved: gone as well, with the same way back.
    await tester.tap(find.text('Cada muerte enseña algo'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.enterText(find.byType(TextField).last, '');
    await tester.tap(find.text('Guardar'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Cada muerte enseña algo'), findsNothing);
    await tester.tap(find.text('Deshacer'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Cada muerte enseña algo'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Escribiste una reseña'),
      300,
      scrollable: list,
    );
    expect(find.text('Escribiste una reseña'), findsOneWidget);
  });
}
