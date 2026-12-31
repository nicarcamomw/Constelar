import 'package:constelar/core/theme/app_theme.dart';
import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_journal.dart';
import 'package:constelar/presentation/screens/library/status_sheet.dart';
import 'package:constelar/presentation/state/words_left.dart';
import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:constelar/presentation/widgets/kept_words.dart';
import 'package:constelar/presentation/widgets/game/game_visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  Future<String?> onPhone(MemoryStore store) =>
      store.prefs.watch(CloudSync.wordsKey).first;

  test('only words written and not saved are kept', () async {
    final store = MemoryStore();
    final left = WordsLeft(store.prefs);
    await left.settled;
    void written(String? saved, String text, {bool done = false}) {
      final c = WordsController(left, 'x', saved: saved)..text = text;
      if (done) c.done();
      c.dispose();
    }

    written(null, 'Una reseña larga');
    expect(left['x'], 'Una reseña larga');
    // Saved now: nothing left.
    written(null, 'Una reseña larga', done: true);
    expect(left['x'], isNull);
    // The same as saved, or an emptied field: what's saved shows.
    written('Igual', 'Igual');
    written('Algo', '  ');
    expect(left['x'], isNull);
    // Others' words are theirs.
    written('Antes', 'Después');
    final other = WordsController(left, 'y', saved: 'Suya');
    expect((other.text, other.restored.value), ('Suya', false));
    final back = WordsController(left, 'x', saved: 'Antes');
    expect((back.text, back.restored.value), ('Después', true));
    back.discard();
    expect((back.text, back.restored.value), ('Antes', false));
    back.dispose();
    other.dispose();
    await left.settled;
    expect(await onPhone(store), isNull);
  });

  test(
    'there after Android closes the app, and gone with the account',
    () async {
      final store = MemoryStore();
      final left = WordsLeft(store.prefs);
      // Still open, a moment after the last letter: the app goes then.
      final open = WordsController(left, 'x')..text = 'A medio escr';
      await Future<void>.delayed(
        WordsController.pause + const Duration(milliseconds: 100),
      );
      await left.settled;
      final next = WordsLeft(store.prefs);
      await next.settled;
      expect(next['x'], 'A medio escr');
      open.dispose();

      // Only so many, the oldest going first.
      for (var i = 0; i < WordsLeft.most; i++) {
        next.keep('n$i', 'nota $i');
      }
      expect(next['x'], isNull);
      expect(next['n0'], 'nota 0');

      next.clear();
      await next.settled;
      expect(await onPhone(store), isNull);
      expect(CloudSync.ownPrefs, contains(CloudSync.wordsKey));
      // What can't be read is nothing left, not an error.
      await store.prefs.set(CloudSync.wordsKey, '[roto');
      final broken = WordsLeft(store.prefs);
      await broken.settled;
      expect(broken['x'], isNull);
    },
  );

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
    expect(await onPhone(store), isNull);

    // Only its stars touched: they're kept too, and let go of the same way.
    final stars = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(RatingStars),
    );
    double? shown() => tester.widget<RatingStars>(stars).rating;
    await open();
    expect(shown(), isNull);
    tester.widget<RatingStars>(stars).onChanged!(4);
    await tester.pump();
    expect(shown(), 4);
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    await open();
    expect((shown(), unsaved.evaluate().length), (4, 1));
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(shown(), isNull);
    tester.widget<RatingStars>(stars).onChanged!(3);
    await tester.pump();
    await tester.tap(find.byType(SeronButton));
    await tester.pumpAndSettle();
    final all = await store.games.watchEvents('g').first;
    expect(all.last.rating, 3);
    expect(await onPhone(store), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the status sheet\'s review outlives the app closing', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(412, 1400)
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
    // As Android left it: written, with the sheet never closed.
    await store.prefs.set(
      'palabras_sin_guardar',
      '{"status:g":"Hermoso","status-stars:g":"4.0"}',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                // As the app does from its start.
                ref.watch(wordsLeftProvider);
                return TextButton(
                  onPressed: () => showStatusSheet(context, ref, game),
                  child: const Text('abrir'),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Hermoso'), findsOneWidget);
    expect(find.text('Descartar'), findsOneWidget);
    await tester.tap(find.widgetWithText(SeronButton, 'Listo'));
    await tester.pumpAndSettle();
    final all = await store.games.watchEvents('g').first;
    expect((all.last.text, all.last.rating), ('Hermoso', 4));
    expect(await onPhone(store), isNull);

    // Written and saved once: opened again, nothing's left.
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Hermoso'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the hours of a world: only a number is saved', (tester) async {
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
      hours: 3,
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
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => showStatusSheet(context, ref, game),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3\u00a0h').first);
    await tester.pumpAndSettle();
    final save = find.widgetWithText(SeronButton, 'Guardar');
    await tester.enterText(find.byType(TextField).last, 'tres');
    await tester.pump();
    expect(tester.widget<SeronButton>(save).onPressed, isNull);
    await tester.tap(save, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(save, findsOneWidget, reason: 'it waits for a number');
    await tester.enterText(find.byType(TextField).last, '4,5');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(save, findsNothing);
    expect(
      find.text('4,5\u00a0h').evaluate().isNotEmpty ||
          find.text('4.5\u00a0h').evaluate().isNotEmpty,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });
}
