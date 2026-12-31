import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/screens/library/library_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

final _at = DateTime(2026, 11, 20);

Game _game({GameStatus status = GameStatus.jugando, String? notes}) => Game(
  id: 'h',
  title: 'Hollow Knight',
  status: status,
  hours: 3,
  progress: 40,
  notes: notes,
  addedAt: _at,
  updatedAt: _at,
);

Widget _app(MemoryStore store, Widget home) => ProviderScope(
  overrides: [...store.overrides, clockProvider.overrideWithValue(() => _at)],
  child: MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: home),
  ),
);

Future<void> _wait(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('Biblioteca opens by shelves; all together it can be covers '
      'or a list, and stays that way', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final semantics = tester.ensureSemantics();
    final store = MemoryStore(games: MemoryGameRepository([_game()]));
    await tester.pumpWidget(_app(store, const LibraryScreen()));
    await _wait(tester);
    expect(find.byType(GameGridTile), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Ver por estados'));
    await _wait(tester);
    expect(find.byType(GameTile), findsOneWidget);
    expect(await store.prefs.watch('tsuki_library_layout').first, 'all');

    await tester.tap(find.bySemanticsLabel('Filtros'));
    await _wait(tester);
    await tester.tap(find.text('Carátulas'));
    await _wait(tester);
    await tester.tapAt(const Offset(20, 20));
    await _wait(tester);
    expect(find.byType(GameGridTile), findsOneWidget);
    expect(find.byType(GameTile), findsNothing);
    expect(await store.prefs.watch('library_view').first, 'grid');

    // Opened again later: still all together, as covers.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(store, const LibraryScreen()));
    await _wait(tester);
    expect(find.byType(GameGridTile), findsOneWidget);
    expect(find.text('Todos'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    semantics.dispose();
  });

  testWidgets(
    'the ficha shows the hours and progress, and +1\u00a0h adds one',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final games = MemoryGameRepository([_game()]);
      final store = MemoryStore(games: games);
      await tester.pumpWidget(_app(store, const GameDetailScreen(id: 'h')));
      await _wait(tester);
      expect(find.text('3\u00a0h'), findsOneWidget);
      expect(find.text('40\u00a0%'), findsOneWidget);

      await tester.tap(find.byTooltip('Sumar 1 hora'));
      await tester.tap(find.byTooltip('Sumar 1 hora'));
      await _wait(tester);
      expect((await games.watch('h').first)!.hours, 5);
      expect(find.text('5\u00a0h'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    },
  );

  testWidgets('notes save on the world as it is, and when the app is left', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final games = MemoryGameRepository([_game()]);
    final store = MemoryStore(games: games);
    await tester.pumpWidget(_app(store, const GameDetailScreen(id: 'h')));
    await _wait(tester);

    await tester.scrollUntilVisible(
      find.text('APUNTES'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await _wait(tester, 3);
    final field = find.descendant(
      of: find
          .ancestor(of: find.text('APUNTES'), matching: find.byType(Column))
          .first,
      matching: find.byType(EditableText),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.enterText(field, 'Falta el Palacio Blanco');
    expect(find.text('Falta el Palacio Blanco'), findsOneWidget);
    // Meanwhile the world changes elsewhere (the status sheet, the cloud).
    await games.save((await games.watch('h').first)!.copyWith(hours: 9));
    // Before the pause after typing is over, the app goes to the background.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    await _wait(tester, 3);
    final saved = (await games.watch('h').first)!;
    expect(saved.notes, 'Falta el Palacio Blanco');
    expect(saved.hours, 9, reason: 'the note does not undo the other change');
    expect(find.text('Guardado'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
