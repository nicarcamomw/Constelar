import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a world lit counts its time, and adds it when put out', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var now = DateTime(2026, 12, 20, 21);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hollow Knight',
          status: GameStatus.jugando,
          hours: 3,
          addedAt: now,
          updatedAt: now,
        ),
      ]),
    );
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
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GameDetailScreen(id: 'h'),
        ),
      ),
    );
    Future<void> wait([int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait(12);
    expect(find.text('Encender este mundo'), findsOneWidget);
    await tester.tap(find.text('Encender este mundo'));
    await wait();
    expect(find.text('ENCENDIDO'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);

    // An hour and a half later, the clock says so.
    now = now.add(const Duration(hours: 1, minutes: 30));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1:30:00'), findsOneWidget);

    await tester.tap(find.text('Apagar'));
    await wait();
    final game = await store.games.watch('h').first;
    expect(game!.hours, 4.5);
    expect(find.text('Encender este mundo'), findsOneWidget);
    expect(find.text('+1,5 h a Hollow Knight'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });
}
