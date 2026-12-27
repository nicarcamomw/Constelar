import 'package:constelar/core/theme/app_theme.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_journal.dart';
import 'package:constelar/presentation/state/words_left.dart';
import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:constelar/presentation/widgets/kept_words.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(wordsLeft.clear);

  test('only words written and not saved are kept', () {
    void written(String? saved, String text, {bool done = false}) {
      final c = WordsController('x', saved: saved)..text = text;
      if (done) c.done();
      c.dispose();
    }

    written(null, 'Una reseña larga');
    expect(wordsLeft, {'x': 'Una reseña larga'});
    // Saved now: nothing left.
    written(null, 'Una reseña larga', done: true);
    expect(wordsLeft, isEmpty);
    // The same as saved, or an emptied field: what's saved shows.
    written('Igual', 'Igual');
    written('Algo', '  ');
    expect(wordsLeft, isEmpty);
    // Others' words are theirs.
    written('Antes', 'Después');
    final other = WordsController('y', saved: 'Suya');
    expect((other.text, other.restored.value), ('Suya', false));
    final back = WordsController('x', saved: 'Antes');
    expect((back.text, back.restored.value), ('Después', true));
    back.discard();
    expect((back.text, back.restored.value), ('Antes', false));
    back.dispose();
    other.dispose();
    expect(wordsLeft, isEmpty);
  });

  testWidgets('a review closed by accident is there when opened again', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(412, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    final at = DateTime(2026, 12, 1);
    final game = Game(
      id: 'g',
      title: 'Hollow Knight',
      status: GameStatus.jugando,
      addedAt: at,
      updatedAt: at,
    );
    await store.games.save(game);
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListView(children: [ReviewsCard(game: game)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final write = find.text('Escribir reseña');
    final unsaved = find.text('Lo que escribiste y no guardaste');
    Future<void> open() async {
      await tester.tap(write.first);
      await tester.pumpAndSettle();
    }

    await open();
    expect(unsaved, findsNothing);
    await tester.enterText(find.byType(TextField), 'Hallownest es enorme');
    // A touch outside: the sheet goes, unsaved.
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);

    await open();
    expect(find.text('Hallownest es enorme'), findsOneWidget);
    expect(unsaved, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(SeronButton));
    await tester.pumpAndSettle();
    final events = await store.games.watchEvents('g').first;
    expect(events.single.text, 'Hallownest es enorme');

    // Saved: the next one starts clean. Left again, it can be let go.
    await open();
    expect(unsaved, findsNothing);
    await tester.enterText(find.byType(TextField), 'Otra cosa');
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    await open();
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(find.text('Otra cosa'), findsNothing);
    expect(unsaved, findsNothing);
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(wordsLeft, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
