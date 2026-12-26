import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/navigation/progress_host.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('sealed on the ficha, out of sight; it opens when the world is '
      'finished', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime(2026, 12, 20, 21);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hollow Knight',
          status: GameStatus.pendiente,
          addedAt: now,
          updatedAt: now,
        ),
      ]),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const GameDetailScreen(id: 'h'),
        ),
        // The star it lights may bring an Usurpador, told apart.
        GoRoute(path: '/trofeo/:id', builder: (_, _) => const SizedBox()),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        ...store.overrides,
        gameSearchServiceProvider.overrideWithValue(DemoGameSearch()),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (_, child) => ProgressHost(router: router, child: child!),
        ),
      ),
    );
    Future<void> wait([int n = 10]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<Game> kept() async => (await store.games.watch('h').first)!;

    await wait(15);
    await tester.tap(find.text('Cápsula del tiempo'));
    await wait();
    await tester.enterText(find.byType(TextField).last, ' Que me atrape ');
    await tester.tap(find.text('Sellar'));
    await wait();
    expect((await kept()).capsule!.text, 'Que me atrape');
    expect(find.text('Cápsula sellada'), findsOneWidget);
    expect(find.text('Que me atrape'), findsNothing, reason: 'closed');

    // Finished: told, and in sight.
    await container
        .read(libraryActionsProvider)
        .setStatusOf('h', GameStatus.terminado);
    await wait();
    while (router.canPop()) {
      router.pop();
      await wait();
    }
    await wait(20);
    expect(find.text('LO QUE ESPERABAS'), findsOneWidget);
    expect(find.text('Que me atrape'), findsOneWidget);
    for (
      var i = 0;
      i < 30 && !tester.any(find.text('Se abrió tu cápsula de Hollow Knight'));
      i++
    ) {
      await wait(5);
    }
    await tester.tap(find.text('Leer'));
    await wait();
    expect(find.text('Que me atrape'), findsNWidgets(2));
    router.pop();
    await wait();

    // Let go, and taken back.
    await tester.tap(find.byTooltip('Borrar cápsula'));
    await wait();
    expect((await kept()).capsule, isNull);
    expect(find.text('LO QUE ESPERABAS'), findsNothing);
    await tester.tap(find.text('Deshacer'));
    await wait();
    expect((await kept()).capsule!.text, 'Que me atrape');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  });
}
