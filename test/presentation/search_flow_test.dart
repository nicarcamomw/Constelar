import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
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

  testWidgets(
    'a failing backend shows the error and a retry, not an endless spinner',
    (tester) async {
      final service = _FailingSearch();
      await pump(tester, service);
      await tester.enterText(find.byType(TextField), 'elden eing');
      await tester.pump(const Duration(milliseconds: 400)); // debounce
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('http 500'), findsOneWidget);
      expect(
        service.searches,
        1,
        reason: 'one request, not ten automatic retries',
      );
      final calls = service.searches;
      await tester.pump(const Duration(seconds: 30));
      expect(service.searches, calls, reason: 'nothing retries on its own');

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(service.searches, calls + 1);
    },
  );

  testWidgets('a build without backend says search is not connected', (
    tester,
  ) async {
    await pump(tester, const UnconfiguredGameSearch());
    expect(find.text('La búsqueda todavía no está conectada'), findsOneWidget);
    expect(find.text('Añadir a mano'), findsOneWidget);
  });
}

class _FailingSearch implements GameSearchService {
  int searches = 0;
  @override
  Future<List<GameResult>> search(String query) async {
    searches++;
    throw const SearchFailed('http 500');
  }

  @override
  Future<List<GameResult>> trending() async => const [];
  @override
  Future<List<GameResult>> similar(int igdbId) async => const [];
  @override
  Future<void> prefetchSimilar(Iterable<int> ids) async {}
  @override
  Future<GameResult?> game(int igdbId) async => null;
}
