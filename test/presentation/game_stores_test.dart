import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/screens/game/game_stores.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

class _Details implements GameSearchService {
  @override
  Future<GameResult?> game(int igdbId) async => GameResult(
    id: igdbId,
    name: 'Hollow Knight',
    stores: GameStore.listFromJson([
      {'store': 'steam', 'url': 'https://store.steampowered.com/app/367520'},
      {'store': 'nintendo', 'url': 'https://www.nintendo.com/store/hk'},
    ]),
  );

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

  test('stores come from json: known stores, secure links only', () {
    final stores = GameStore.listFromJson([
      {'store': 'steam', 'url': 'https://store.steampowered.com/app/1'},
      {'store': 'gog', 'url': 'http://gog.com/x'},
      {'store': 'zune', 'url': 'https://zune.net/x'},
      {'store': 'xbox'},
      'nope',
    ]);
    expect(stores.map((s) => s.store), [StoreKind.steam]);
    expect(stores.single.url.host, 'store.steampowered.com');
    expect(GameStore.listFromJson(null), isEmpty);
  });

  test('each platform buys from its own stores', () {
    expect(storeServes(StoreKind.steam, 'PC'), isTrue);
    expect(storeServes(StoreKind.steam, 'Steam Deck'), isTrue);
    expect(storeServes(StoreKind.steam, 'Switch'), isFalse);
    expect(storeServes(StoreKind.nintendo, 'Switch 2'), isTrue);
    expect(storeServes(StoreKind.playstation, 'PlayStation 4'), isTrue);
    expect(storeServes(StoreKind.xbox, 'Xbox Series S'), isTrue);
    expect(storeServes(StoreKind.google, 'Móvil'), isTrue);
    expect(storeServes(StoreKind.steam, null), isFalse);
  });

  Future<void> open(WidgetTester tester, GameStatus status) async {
    await tester.binding.setSurfaceSize(const Size(412, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hollow Knight',
          status: status,
          igdbId: 14593,
          platform: 'Switch',
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(_Details()),
          clockProvider.overrideWithValue(() => at),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GameDetailScreen(id: 'h'),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('waiting: where to get it, its platform\'s store first', (
    tester,
  ) async {
    await open(tester, GameStatus.pendiente);
    expect(find.text('DÓNDE CONSEGUIRLO'), findsOneWidget);
    expect(find.text('Para tu Switch'), findsOneWidget);
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('Para tu Switch'), lessThan(y('Nintendo eShop')));
    expect(y('Nintendo eShop'), lessThan(y('Steam')));
  });

  testWidgets('already being lived: no stores', (tester) async {
    await open(tester, GameStatus.jugando);
    expect(find.text('DÓNDE CONSEGUIRLO'), findsNothing);
  });
}
