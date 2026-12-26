import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/home/memory_card.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pump(
    WidgetTester tester,
    Ambiente ambiente, {
    required DateTime now,
  }) async {
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hades',
          status: GameStatus.terminado,
          addedAt: DateTime(2024, 9),
          finishedAt: DateTime(2024, 10, 7, 23),
          updatedAt: DateTime(2024, 10, 7, 23),
        ),
      ]),
    );
    await store.movies.save(
      Movie(
        id: 'tmdb:129',
        title: 'El viaje de Chihiro',
        status: MovieStatus.vista,
        viewings: [DateTime(2025, 10, 7, 21)],
        addedAt: DateTime(2025, 9),
        updatedAt: DateTime(2025, 10, 7, 21),
      ),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: MemoryCard(ambiente: ambiente)),
        ),
        for (final kind in ['juego', 'pelicula'])
          GoRoute(
            path: '/$kind/:id',
            builder: (_, s) =>
                Scaffold(body: Text('$kind ${s.pathParameters['id']}')),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("Tsuki's: what was finished on this date opens its ficha", (
    tester,
  ) async {
    await pump(tester, Ambiente.tsuki, now: DateTime(2026, 10, 7, 18));
    expect(find.text('Hace 2 años'), findsOneWidget);
    expect(find.textContaining('Chihiro'), findsNothing);
    await tester.tap(find.text('Terminaste Hades'));
    await tester.pumpAndSettle();
    expect(find.text('juego h'), findsOneWidget);
  });

  testWidgets("Sunny's: what was seen", (tester) async {
    await pump(tester, Ambiente.sunny, now: DateTime(2026, 10, 7, 18));
    expect(find.text('Hace un año'), findsOneWidget);
    await tester.tap(find.text('Viste El viaje de Chihiro'));
    await tester.pumpAndSettle();
    expect(find.text('pelicula tmdb:129'), findsOneWidget);
  });

  testWidgets('a day with no past takes no room', (tester) async {
    await pump(tester, Ambiente.tsuki, now: DateTime(2026, 10, 8, 18));
    expect(tester.getSize(find.byType(MemoryCard)).height, 0);
    expect(find.textContaining('Hades'), findsNothing);
  });
}
