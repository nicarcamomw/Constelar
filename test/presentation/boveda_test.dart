import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/boveda/boveda_screen.dart';
import 'package:constelar/presentation/screens/boveda/bovedas_screen.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('inside a world: keep it in a new Bóveda, then open it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hades',
          status: GameStatus.jugando,
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    final router = GoRouter(
      initialLocation: '/juego/h',
      routes: [
        GoRoute(
          path: '/juego/:id',
          builder: (_, s) => GameDetailScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(path: '/bovedas', builder: (_, _) => const BovedasScreen()),
        GoRoute(
          path: '/boveda/:id',
          builder: (_, s) => BovedaScreen(id: s.pathParameters['id']!),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 30)),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await settle(tester);

    // The status is the bar itself; the square beside it only retires:
    // the Bóveda and the platform have their own place on the page.
    expect(find.text('Jugando'), findsWidgets);
    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await settle(tester);
    expect(find.text('Retirar de "Jugando"'), findsOneWidget);
    expect(find.text('Añadir a una bóveda'), findsNothing);
    await tester.tapAt(const Offset(200, 40));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Guardar en bóveda'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    await tester.tap(find.text('Guardar en bóveda'));
    await settle(tester);

    // No Bóvedas yet: the sheet asks for a name straight away.
    await tester.enterText(find.byType(TextField).last, 'Para volver');
    await tester.tap(find.text('Crear'));
    await settle(tester);
    final saved = await store.bovedas.watchAll().first;
    expect(saved.single.name, 'Para volver');
    expect(saved.single.gameIds, ['h']);
    expect(saved.single.isPublic, isFalse, reason: 'made private');
    expect(find.text('1 mundo'), findsOneWidget);

    // Tapping it takes the world out again, and back in.
    await tester.tap(find.text('Para volver'));
    await settle(tester);
    expect((await store.bovedas.watchAll().first).single.gameIds, isEmpty);
    await tester.tap(find.text('Para volver'));
    await settle(tester);

    await tester.tap(find.text('Tus bóvedas'));
    await settle(tester);
    expect(find.text('Bóvedas'), findsOneWidget);
    await tester.tap(find.text('Para volver'));
    await settle(tester);
    expect(find.text('Hades'), findsOneWidget);
    expect(find.text('1 mundo'), findsOneWidget);
  });

  testWidgets('the square retires a world from IGDB: its page stays, clean, '
      'and the undo brings the ficha back', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'hk',
          title: 'Hollow Knight',
          igdbId: 14593,
          status: GameStatus.jugando,
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    final router = GoRouter(
      initialLocation: '/juego/hk',
      routes: [
        GoRoute(
          path: '/juego/:id',
          builder: (_, s) => GameDetailScreen(id: s.pathParameters['id']!),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 30)),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await settle(tester);
    await tester.tap(find.text('Retirar de "Jugando"'));
    await settle(tester);
    expect(await store.games.watch('hk').first, isNull);
    // Clean: the same page, nothing lit, nothing of a kept world's.
    expect(find.text('Hollow Knight'), findsWidgets);
    expect(find.byIcon(Icons.more_horiz_rounded), findsNothing);
    expect(find.text('Abandonado'), findsNothing);
    await tester.tap(find.text('Deshacer'));
    await settle(tester);
    expect(find.byIcon(Icons.more_horiz_rounded), findsOneWidget);
    expect(find.text('Abandonado'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('a world from IGDB not kept: its ficha, none lit; a state '
      'keeps it right there, the page staying', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    final router = GoRouter(
      initialLocation: '/juego/igdb/14593',
      routes: [
        GoRoute(
          path: '/juego/igdb/:igdb',
          builder: (_, s) => GameDetailScreen(
            igdbId: int.parse(s.pathParameters['igdb']!),
            initial: const GameResult(
              id: 14593,
              name: 'Hollow Knight',
              genres: ['metroidvania'],
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 30)),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Hollow Knight'), findsWidgets);
    // Not kept: no way to drop it nor the square with the rest.
    expect(find.text('Abandonado'), findsNothing);
    expect(find.byIcon(Icons.more_horiz_rounded), findsNothing);

    await tester.tap(find.text('Pendiente'));
    await settle(tester);
    final kept = await store.games.watchAll().first;
    expect(kept.single.igdbId, 14593);
    expect(kept.single.status, GameStatus.pendiente);
    // The same page, now a kept world's.
    expect(find.byType(GameDetailScreen), findsOneWidget);
    expect(find.byIcon(Icons.more_horiz_rounded), findsOneWidget);
    expect(find.text('Abandonado'), findsOneWidget);

    await tester.tap(find.text('Jugando'));
    await settle(tester);
    expect(
      (await store.games.watchAll().first).single.status,
      GameStatus.jugando,
    );
    await tester.pump(const Duration(seconds: 6));
  });
}
