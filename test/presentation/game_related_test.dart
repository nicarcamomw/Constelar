import 'package:constelar/presentation/screens/search/result_sheet.dart';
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

class _Igdb implements GameSearchService {
  _Igdb(this.details, this.similars);
  final GameResult details;
  final List<GameResult> similars;

  @override
  Future<GameResult?> game(int igdbId) async =>
      igdbId == details.id ? details : null;
  @override
  Future<List<GameResult>> search(String query) async => const [];
  @override
  Future<List<GameResult>> trending() async => const [];
  @override
  Future<List<GameResult>> similar(int igdbId) async => similars;
  @override
  Future<void> prefetchSimilar(Iterable<int> ids) async {}
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('extras come from JSON with their kind; unknown kinds are skipped', () {
    final g = GameResult.fromJson({
      'id': 1,
      'name': 'Elden Ring',
      'extras': [
        {
          'id': 2,
          'name': 'Shadow of the Erdtree',
          'year': 2024,
          'kind': 'expansion',
        },
        {'id': 3, 'name': 'Odd', 'kind': 'bundle'},
        {'name': 'No id', 'kind': 'dlc'},
      ],
    });
    expect(g.extras.single.game.name, 'Shadow of the Erdtree');
    expect(g.extras.single.game.year, 2024);
    expect(g.extras.single.kind, ExtraKind.expansion);
    expect(GameResult.fromJson({'id': 1, 'name': 'X'}).extras, isEmpty);
  });

  Future<void> open(
    WidgetTester tester,
    GameResult details,
    List<GameResult> similars,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'g',
          title: details.name,
          status: GameStatus.jugando,
          igdbId: details.id,
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(_Igdb(details, similars)),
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

  testWidgets('after the reviews, DLCs and add-ons, and last similar games', (
    tester,
  ) async {
    await open(
      tester,
      const GameResult(
        id: 1,
        name: 'Elden Ring',
        extras: [
          GameExtra(
            game: GameResult(id: 2, name: 'Shadow of the Erdtree', year: 2024),
            kind: ExtraKind.expansion,
          ),
          GameExtra(
            game: GameResult(id: 3, name: 'Colosseum Pack'),
            kind: ExtraKind.dlc,
          ),
        ],
      ),
      const [
        GameResult(id: 10, name: 'Dark Souls III', genres: ['Soulslike']),
        GameResult(id: 11, name: 'Lies of P', year: 2023),
      ],
    );

    expect(find.text('DLC Y COMPLEMENTOS'), findsOneWidget);
    expect(find.text('Shadow of the Erdtree'), findsOneWidget);
    expect(find.text('Expansión · 2024'), findsOneWidget);
    expect(find.text('DLC'), findsOneWidget);
    expect(find.text('MUNDOS SIMILARES'), findsOneWidget);
    expect(find.text('Dark Souls III'), findsOneWidget);
    expect(find.text('Explorar'), findsOneWidget);

    // In this order: reviews, extras, similar games.
    double y(Finder f) => tester.getTopLeft(f).dy;
    expect(
      y(find.text('RESEÑAS')),
      lessThan(y(find.text('DLC Y COMPLEMENTOS'))),
    );
    expect(
      y(find.text('DLC Y COMPLEMENTOS')),
      lessThan(y(find.text('MUNDOS SIMILARES'))),
    );

    // A DLC opens its own page, ready to add.
    await tester.tap(find.text('Shadow of the Erdtree'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(GameResultPage), findsOneWidget);
    expect(find.text('Shadow of the Erdtree'), findsOneWidget);
  });

  testWidgets('no extras: no card; no similar games: just the way in', (
    tester,
  ) async {
    await open(tester, const GameResult(id: 1, name: 'Tetris'), const []);
    expect(find.text('DLC Y COMPLEMENTOS'), findsNothing);
    expect(find.text('Mundos similares'), findsOneWidget);
    expect(find.text('Explorar'), findsNothing);
  });
}
