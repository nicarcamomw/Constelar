import 'dart:async';

import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:constelar/l10n/l10n.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<MemoryGameRepository> pump(
    WidgetTester tester,
    GameSearchService service, {
    MemoryPrefsRepository? prefs,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = MemoryGameRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // The result's page has the sky behind it: the rest in memory too.
          ...MemoryStore(games: repo, prefs: prefs).overrides,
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
    // The result's own page: its big cover first, the statuses below it.
    await tester.ensureVisible(find.text('Pendiente'));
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

  testWidgets('covers show the consoles a game is on, unless turned off', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final prefs = MemoryPrefsRepository();
    addTearDown(prefs.dispose);
    await pump(tester, DemoGameSearch(), prefs: prefs);
    // Hollow Knight: PC, Switch, PS4 and Xbox One, one mark per family.
    // (Read with the tile: "Hollow Knight, 2017, En PlayStation, ...".)
    expect(
      find.bySemanticsLabel(
        RegExp('Hollow Knight.*En PlayStation, Xbox, Switch, PC', dotAll: true),
      ),
      findsOneWidget,
    );

    await prefs.set('search_consoles', 'off');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('En PlayStation')), findsNothing);
    semantics.dispose();
  });

  testWidgets('typing keeps the last results until the next ones come', (
    tester,
  ) async {
    final service = _SlowSearch();
    await pump(tester, service);
    await tester.enterText(find.byType(TextField), 'hollow');
    await tester.pump(const Duration(milliseconds: 400));
    service.answer('hollow', const [GameResult(id: 1, name: 'Hollow Knight')]);
    await tester.pumpAndSettle();
    expect(find.text('Hollow Knight'), findsOneWidget);

    // A letter more: the old results stay (dimmed), no spinner in their place.
    await tester.enterText(find.byType(TextField), 'hollow k');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('Hollow Knight'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    service.answer('hollow k', const [GameResult(id: 2, name: 'Hollow K')]);
    await tester.pumpAndSettle();
    expect(find.text('Hollow K'), findsOneWidget);
    expect(find.text('Hollow Knight'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('Enter searches at once, without waiting for the pause', (
    tester,
  ) async {
    final service = _SlowSearch();
    await pump(tester, service);
    await tester.enterText(find.byType(TextField), 'celeste');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(service.asked, ['celeste']);
    // And the pause that follows doesn't ask a second time.
    await tester.pump(const Duration(milliseconds: 400));
    expect(service.asked, ['celeste']);
    service.answer('celeste', const []);
    await tester.pumpAndSettle();
  });

  testWidgets('a build without backend says search is not connected', (
    tester,
  ) async {
    await pump(tester, const UnconfiguredGameSearch());
    expect(find.text('La búsqueda todavía no está conectada'), findsOneWidget);
    // Only what IGDB knows can be kept: nothing to add by hand.
    expect(find.text('Añadir a mano'), findsNothing);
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

/// Answers each search only when told to.
class _SlowSearch implements GameSearchService {
  final asked = <String>[];
  final _pending = <String, Completer<List<GameResult>>>{};

  void answer(String q, List<GameResult> results) =>
      _pending[q]!.complete(results);

  @override
  Future<List<GameResult>> search(String query) {
    asked.add(query);
    return (_pending[query] = Completer()).future;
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
