import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// Counts how often a launch day is asked for.
class _Counting implements GameSearchService {
  int asked = 0;

  @override
  Future<GameResult?> game(int igdbId) async {
    asked++;
    return GameResult(
      id: igdbId,
      name: 'Estrella Lejana',
      releaseDate: DateTime(2027, 3),
    );
  }

  @override
  Future<List<GameResult>> search(String query) async => const [];
  @override
  Future<List<GameResult>> trending() async => const [];
  @override
  Future<List<GameResult>> similar(int igdbId) async => const [];
  @override
  Future<void> prefetchSimilar(Iterable<int> ids) async {}
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('back in the app after a long sleep, launch days are asked for '
      'again; after a short one, not', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 12, 7, 9);
    final search = _Counting();
    final at = DateTime(2026, 10);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'g',
          title: 'Estrella Lejana',
          status: GameStatus.pendiente,
          igdbId: 42,
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
          gameSearchServiceProvider.overrideWithValue(search),
        ],
        child: const ConstelarApp(),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(search.asked, 1, reason: 'asked as the app opened');

    Future<void> sleepUntil(DateTime then) async {
      final life = tester.binding.handleAppLifecycleStateChanged;
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        life(s);
      }
      now = then;
      for (final s in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        life(s);
      }
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await sleepUntil(DateTime(2026, 12, 7, 11));
    expect(search.asked, 1, reason: 'still fresh');
    await sleepUntil(DateTime(2026, 12, 9, 20));
    expect(search.asked, 2, reason: 'two days asleep');
  });
}
