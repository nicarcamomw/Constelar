import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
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

  testWidgets('a world: mark it as bought, then keep it in a new Bóveda', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final games = MemoryGameRepository([
      Game(
        id: 'h',
        title: 'Hades',
        status: GameStatus.pendiente,
        addedAt: at,
        updatedAt: at,
      ),
    ]);
    final store = MemoryStore(games: games);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => at),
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

    // "Comprado" sits in the status list, under the statuses.
    await tester.tap(find.text('Pendiente').first);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Ya es tuyo, en físico o digital'), findsOneWidget);
    await tester.tap(find.text('Comprado'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // The sheet closed; the status button now says it, beside Pendiente.
    expect(find.text('Ya es tuyo, en físico o digital'), findsNothing);
    expect(find.text('Comprado'), findsOneWidget);
    expect((await games.watch('h').first)!.owned, isTrue);

    await tester.tap(find.text('Guardar en bóveda'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.enterText(find.byType(TextField).last, 'Para el finde');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final kept = await store.bovedas.watchAll().first;
    expect(kept.single.name, 'Para el finde');
    expect(kept.single.holds('h'), isTrue);
    await tester.tapAt(const Offset(200, 40));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('En 1 bóveda'), findsOneWidget);
  });
}
