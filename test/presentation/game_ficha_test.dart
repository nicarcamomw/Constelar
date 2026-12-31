import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/game/game_visuals.dart';
import 'package:constelar/presentation/widgets/glide_rating.dart';
import 'package:constelar/presentation/widgets/progress_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  final at = DateTime(2026, 11, 20);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<MemoryGameRepository> open(
    WidgetTester tester,
    GameStatus status, {
    int progress = 7,
  }) async {
    await tester.binding.setSurfaceSize(const Size(360, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final games = MemoryGameRepository([
      Game(
        id: 'h',
        title: 'Hades',
        status: status,
        hours: 38.5,
        progress: progress,
        addedAt: at,
        updatedAt: at,
        finishedAt: status.isStar ? DateTime(2026, 11, 25) : null,
      ),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...MemoryStore(games: games).overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 30)),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GameDetailScreen(id: 'h'),
        ),
      ),
    );
    await settle(tester);
    return games;
  }

  testWidgets('without a picture the cover keeps its shape', (tester) async {
    await open(tester, GameStatus.jugando);
    final size = tester.getSize(find.byType(HeroArt));
    expect(size.width / size.height, closeTo(kCoverAspect, 0.01));
  });

  testWidgets('finished: its ring is whole, with its star, and the progress '
      'it was left at stays saved', (tester) async {
    final games = await open(tester, GameStatus.terminado);
    final ring = tester.widget<ProgressRing>(find.byType(ProgressRing));
    expect(ring.value, 1);
    expect(find.text('7\u00a0%'), findsNothing);
    expect((await games.watch('h').first)!.progress, 7);
    // The day it became a star is in its history, once.
    await tester.scrollUntilVisible(
      find.text('Pasó a Terminado'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pasó a Terminado'), findsOneWidget);
  });

  testWidgets('an hour added by mistake is taken back from the same card', (
    tester,
  ) async {
    final games = await open(tester, GameStatus.jugando);
    final minus = find.byTooltip('Quitar la hora que sumaste');
    expect(minus, findsNothing);
    await tester.tap(find.byTooltip('Sumar 1 hora'));
    await settle(tester);
    expect((await games.watch('h').first)!.hours, 39.5);
    await tester.tap(minus);
    await settle(tester);
    expect((await games.watch('h').first)!.hours, 38.5);
    expect(minus, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the note is given on the page, without a review', (
    tester,
  ) async {
    final games = await open(tester, GameStatus.jugando);
    final moons = find.byType(GlideRating);
    final box = tester.getRect(moons);
    await tester.tapAt(Offset(box.right - 6, box.center.dy));
    await settle(tester);
    expect((await games.watch('h').first)!.rating, 5);
    expect(await games.watchEvents('h').first, isEmpty);
  });

  testWidgets('a world still waiting has no note to give', (tester) async {
    await open(tester, GameStatus.pendiente);
    expect(find.byType(GlideRating), findsNothing);
  });
}
