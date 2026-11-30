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
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../helpers/memory_store.dart';

class _Details implements GameSearchService {
  @override
  Future<GameResult?> game(int igdbId) async => GameResult(
    id: igdbId,
    name: 'Grand Theft Auto VI',
    releaseDate: DateTime(2026, 11, 19),
    platformNames: const ['PlayStation 5', 'Xbox Series X|S', 'PC (Windows)'],
    releases: [
      GameRelease(platform: 'PlayStation 5', date: DateTime(2026, 11, 19)),
      GameRelease(platform: 'Xbox Series X|S', date: DateTime(2026, 11, 19)),
      const GameRelease(platform: 'PC (Windows)', label: 'TBD'),
    ],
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
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting();
    Intl.defaultLocale = 'es';
  });

  testWidgets(
    'under the name: the launch day, every platform\'s day, and where it is',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final at = DateTime(2026, 11, 20);
      final store = MemoryStore(
        games: MemoryGameRepository([
          Game(
            id: 'g',
            title: 'Grand Theft Auto VI',
            status: GameStatus.pendiente,
            igdbId: 1020,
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
            clockProvider.overrideWithValue(() => DateTime(2026, 11, 30)),
          ],
          child: MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const GameDetailScreen(id: 'g'),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('19 de noviembre de 2026'), findsOneWidget);
      expect(
        find.text('Xbox Series X|S'),
        findsOneWidget,
        reason: 'the platforms, below',
      );

      await tester.tap(find.text('19 de noviembre de 2026'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Lanzamiento'), findsOneWidget);
      expect(find.text('TBD'), findsOneWidget);
      expect(find.text('19 de noviembre de 2026'), findsNWidgets(3));
    },
  );
}
