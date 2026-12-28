import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/home/tsuki_card.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/world_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('hours a world already had as it came light no day of the week; '
      'the ones after do', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime(2026, 6, 10, 20);
    final came = DateTime(2026, 6, 10, 9);
    final store = MemoryStore();
    final world = Game(
      id: 'g',
      title: 'Hollow Knight',
      status: GameStatus.jugando,
      hours: 200,
      addedAt: came,
      updatedAt: came,
    );
    await store.games.save(world);
    await store.seron.credit(SeronRules.creditsFor(world, now));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: TsukiCard())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    int lit() => tester.widget<WorldWeek>(find.byType(WorldWeek)).lit;
    expect(lit(), 0);

    final more = world.copyWith(
      hours: 201,
      updatedAt: DateTime(2026, 6, 10, 19),
    );
    await store.games.save(more);
    await store.seron.credit(SeronRules.creditsFor(more, now));
    await tester.pumpAndSettle();
    expect(lit(), 1);
  });
}
