import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/presentation/navigation/progress_host.dart';
import 'package:constelar/presentation/screens/usurpador/trophy_reveal_screen.dart';
import 'package:constelar/presentation/screens/usurpador/usurpador_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

import 'package:constelar/l10n/l10n.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final now = DateTime(2026, 11, 29, 21);

  Future<MemoryStore> pump(WidgetTester tester, List<Game> games) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore(games: MemoryGameRepository(games));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Center(child: Text('INICIO'))),
        ),
        GoRoute(
          path: '/trofeo/:id',
          builder: (_, s) => TrophyRevealScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/usurpador/:id',
          builder: (_, s) => UsurpadorScreen(id: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...store.overrides, clockProvider.overrideWithValue(() => now)],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (_, child) => ProgressHost(router: router, child: child!),
        ),
      ),
    );
    await tester.pump();
    return store;
  }

  Game world(GameStatus status, double hours) =>
      Game(id: 'elden', title: 'Elden Ring', status: status, hours: hours, addedAt: now, updatedAt: now);

  testWidgets('the library\'s Seron reaches the ledger on its own', (tester) async {
    final store = await pump(tester, [world(GameStatus.terminado, 10)]);
    await tester.pump(const Duration(milliseconds: 100));
    final entries = await store.seron.watchEntries().first;
    expect(entries.fold(0, (s, e) => s + e.amount), SeronRules.added + 100 + SeronRules.finished);
    expect(find.text('INICIO'), findsOneWidget);
    expect(find.byType(TrophyRevealScreen), findsNothing, reason: 'not enough for Getsumen');
  });

  testWidgets('earning a Usurpador reveals it once, and it stays earned', (tester) async {
    final store = await pump(tester, [world(GameStatus.completo, 300)]); // 3820 Seron, one 100 %
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TrophyRevealScreen), findsOneWidget);

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('NUEVO USURPADOR'), findsOneWidget);
    expect(find.text('Getsumen'), findsOneWidget);

    final trophies = await store.trophies.watchAll().first;
    expect(trophies.single.id, 'getsumen');
    expect(trophies.single.earnedAt, now);
    expect(trophies.single.seenAt, now, reason: 'shown, so it won\'t show again');

    await tester.tap(find.text('Leer su historia'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TrophyRevealScreen), findsNothing);
    expect(find.byType(UsurpadorScreen), findsOneWidget);
    expect(find.text('El que cayó en la luna'), findsOneWidget);

    // Deleting the world takes nothing back.
    await store.games.delete('elden');
    await tester.pump(const Duration(milliseconds: 100));
    expect((await store.trophies.watchAll().first).single.id, 'getsumen');
    expect(find.text('El que cayó en la luna'), findsOneWidget);
  });
}
