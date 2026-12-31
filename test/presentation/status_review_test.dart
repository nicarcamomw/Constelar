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

  Future<MemoryGameRepository> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final games = MemoryGameRepository([
      Game(
        id: 'c',
        title: 'Celeste',
        status: GameStatus.jugando,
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
          home: const GameDetailScreen(id: 'c'),
        ),
      ),
    );
    await settle(tester);
    return games;
  }

  Future<void> reviewIn(
    WidgetTester tester, {
    required int stars,
    String? words,
  }) async {
    final semantics = tester.ensureSemantics();
    await tester.tap(find.text('En curso').first);
    await settle(tester);
    // In the sheet (the bar behind has one too).
    await tester.tap(find.text('Terminado').last);
    await settle(tester);
    await tester.ensureVisible(find.text('Añadir reseña'));
    await tester.tap(find.text('Añadir reseña'));
    await settle(tester);
    final star = find.bySemanticsLabel('$stars de 5 lunas').last;
    await tester.ensureVisible(star);
    await tester.tap(star);
    if (words != null) {
      await tester.enterText(find.byType(TextField).last, words);
    }
    await settle(tester);
    await tester.ensureVisible(find.text('Listo'));
    await tester.tap(find.text('Listo'));
    await settle(tester);
    semantics.dispose();
  }

  testWidgets('words in the status sheet become a review', (tester) async {
    final games = await open(tester);
    await reviewIn(tester, stars: 4, words: 'Dura, pero justa.');

    expect(find.text('Dura, pero justa.'), findsOneWidget);
    final events = await games.watchEvents('c').first;
    final review = events.lastWhere((e) => e.text != null);
    expect(review.status, GameStatus.terminado);
    expect(review.rating, 4);
    expect((await games.watch('c').first)!.rating, 4);
  });

  testWidgets('hours typed are kept, and the field goes with its sheet', (
    tester,
  ) async {
    final games = await open(tester);
    await tester.tap(find.text('En curso').first);
    await settle(tester);
    await tester.tap(find.text('0\u00a0h').hitTestable().last);
    await settle(tester);
    await tester.enterText(find.byType(TextField).hitTestable(), '20,5');
    // The keyboard goes as the sheet does: it's laid out again on its way.
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump(const Duration(milliseconds: 30));
    tester.view.resetViewInsets();
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect((await games.watch('c').first)!.hours, 20.5);
  });

  testWidgets('stars alone leave only the score', (tester) async {
    final games = await open(tester);
    await reviewIn(tester, stars: 3);

    expect(find.text('Le pusiste 3 de 5 lunas'), findsOneWidget);
    expect((await games.watch('c').first)!.rating, 3);
  });

  testWidgets('closing without stars or words writes nothing', (tester) async {
    final games = await open(tester);
    await tester.tap(find.text('En curso').first);
    await settle(tester);
    await tester.ensureVisible(find.text('Listo'));
    await tester.tap(find.text('Listo'));
    await settle(tester);
    final events = await games.watchEvents('c').first;
    expect(events.where((e) => e.text != null || e.rating != null), isEmpty);
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
