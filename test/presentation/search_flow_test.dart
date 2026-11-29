import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:constelar/l10n/l10n.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<MemoryGameRepository> pump(
    WidgetTester tester,
    GameSearchService service,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = MemoryGameRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameRepositoryProvider.overrideWithValue(repo),
          gameSearchServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SearchScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('shows trending, searches, and adds a result to the library', (
    tester,
  ) async {
    final repo = await pump(tester, DemoGameSearch());
    expect(find.text('BRILLANDO ESTE AÑO'), findsOneWidget);
    expect(find.text('Hollow Knight'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'celes');
    await tester.pump(const Duration(milliseconds: 400)); // debounce
    await tester.pumpAndSettle();
    expect(find.text('RESULTADOS'), findsOneWidget);
    expect(find.text('Celeste'), findsOneWidget);
    expect(find.text('Hollow Knight'), findsNothing);

    await tester.tap(find.text('Celeste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pendiente'));
    await tester.pumpAndSettle();

    final saved = await repo.watchAll().first;
    expect(saved.single.title, 'Celeste');
    expect(saved.single.status, GameStatus.pendiente);
    expect(saved.single.igdbId, 26226);
    expect(saved.single.genres, ['Plataformas', 'Indie']);
  });

  testWidgets('a build without backend says search is not connected', (
    tester,
  ) async {
    await pump(tester, const UnconfiguredGameSearch());
    expect(find.text('La búsqueda todavía no está conectada'), findsOneWidget);
    expect(find.text('Añadir a mano'), findsOneWidget);
  });
}
