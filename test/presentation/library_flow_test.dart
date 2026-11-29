import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/presentation/screens/library/library_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:constelar/l10n/l10n.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<MemoryGameRepository> pump(
    WidgetTester tester, [
    List<Game> games = const [],
  ]) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = MemoryGameRepository(games);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 28)),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: LibraryScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('empty library offers to add a game, and examples fill it', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Tu cielo está a oscuras'), findsOneWidget);
    await tester.tap(find.text('Probar con ejemplos'));
    await tester.pumpAndSettle();
    expect(find.text('Hollow Knight'), findsOneWidget);
    expect(find.text('Tu cielo está a oscuras'), findsNothing);
  });

  testWidgets('adding a game by hand puts it in the list', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Añadir mi primer juego'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Outer Wilds');
    await tester.tap(find.text('Pendiente').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Encender este mundo'));
    await tester.tap(find.text('Encender este mundo'));
    await tester.pumpAndSettle();
    expect(find.text('Outer Wilds'), findsOneWidget);
    expect(find.text('Pendiente'), findsWidgets);
  });

  testWidgets('status chips filter the list', (tester) async {
    final at = DateTime(2026, 11, 1);
    await pump(tester, [
      Game(
        id: 'a',
        title: 'Hades',
        status: GameStatus.jugando,
        addedAt: at,
        updatedAt: at,
      ),
      Game(
        id: 'b',
        title: 'Celeste',
        status: GameStatus.terminado,
        addedAt: at,
        updatedAt: at,
      ),
    ]);
    expect(find.text('Hades'), findsOneWidget);
    expect(find.text('Celeste'), findsOneWidget);
    await tester.tap(find.text('Terminados'));
    await tester.pumpAndSettle();
    expect(find.text('Hades'), findsNothing);
    expect(find.text('Celeste'), findsOneWidget);
  });
}
