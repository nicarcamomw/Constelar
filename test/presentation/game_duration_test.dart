import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

class _Details implements GameSearchService {
  _Details(this.result);
  final GameResult result;

  @override
  Future<GameResult?> game(int igdbId) async => result;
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

  test('time to beat: hours by how far, nothing when nobody reported it', () {
    final t = TimeToBeat.fromJson({
      'main': 27,
      'extras': 40.5,
      'complete': null,
      'count': 412,
    })!;
    expect([t.main, t.extras, t.complete, t.count], [27, 40.5, null, 412]);
    expect(TimeToBeat.fromJson({'count': 3}), isNull);
    expect(TimeToBeat.fromJson(null), isNull);
    final g = GameResult.fromJson({
      'id': 1,
      'name': 'Fortnite',
      'modes': ['multi', 'royale'],
      'onlineOnly': true,
    });
    expect(g.onlineOnly, isTrue);
    expect(g.modes, ['multi', 'royale']);
  });

  Future<void> open(
    WidgetTester tester,
    GameResult details, {
    double hours = 0,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'g',
          title: details.name,
          status: GameStatus.jugando,
          igdbId: details.id,
          hours: hours,
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(_Details(details)),
          clockProvider.overrideWithValue(() => at),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GameDetailScreen(id: 'g'),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'a game with a story: main, with extras, and 100 %, against your hours',
    (tester) async {
      await open(
        tester,
        const GameResult(
          id: 7,
          name: 'Hollow Knight',
          modes: ['single'],
          timeToBeat: TimeToBeat(
            main: 27,
            extras: 40,
            complete: 63,
            count: 412,
          ),
        ),
        hours: 12,
      );
      expect(find.text('DURACIÓN ESTIMADA'), findsOneWidget);
      expect(find.text('~27\u00a0h'), findsOneWidget);
      expect(find.text('~40\u00a0h'), findsOneWidget);
      expect(find.text('~63\u00a0h'), findsOneWidget);
      expect(find.text('Historia principal'), findsOneWidget);
      expect(find.text('Principal y secundarias'), findsOneWidget);
      expect(find.text('100\u00a0% completado'), findsOneWidget);
      expect(
        find.text('Llevas 12\u00a0h de unas 27\u00a0h de historia principal'),
        findsOneWidget,
      );
      expect(find.text('En solitario'), findsOneWidget);
      expect(find.text('Según 412 personas'), findsOneWidget);
      expect(find.text('Solo en línea'), findsNothing);
    },
  );

  testWidgets('online only: no story to finish, so no durations', (
    tester,
  ) async {
    await open(
      tester,
      const GameResult(
        id: 8,
        name: 'Fortnite',
        modes: ['multi', 'royale'],
        onlineOnly: true,
        timeToBeat: TimeToBeat(main: 10, count: 2),
      ),
      hours: 30,
    );
    expect(find.text('Solo en línea'), findsOneWidget);
    expect(find.text('En compañía · Battle royale'), findsOneWidget);
    expect(find.text('~10\u00a0h'), findsNothing);
    expect(find.textContaining('Llevas'), findsNothing);
  });

  testWidgets('nothing known: no card', (tester) async {
    await open(tester, const GameResult(id: 9, name: 'Indie'));
    expect(find.text('DURACIÓN ESTIMADA'), findsNothing);
  });
}
