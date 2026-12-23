import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/ficha_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('scrolled down, the cover goes into the bar beside the title; '
      'the title takes the page back up', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hades',
          status: GameStatus.jugando,
          hours: 12,
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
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
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    final inBar = find.descendant(
      of: find.byType(FichaBar),
      matching: find.text('Hades'),
    );
    Transform? shrink() => tester
        .widgetList<Transform>(
          find.descendant(
            of: find.byType(ShrinkAway),
            matching: find.byType(Transform),
          ),
        )
        .firstOrNull;
    // At the top: the cover whole, the bar just its buttons.
    expect(inBar, findsNothing);
    expect(shrink(), isNull, reason: 'nothing over the cover at rest');

    // Halfway: the cover smaller, the title not in yet.
    await tester.drag(find.byType(ListView), const Offset(0, -120));
    await settle();
    expect(shrink(), isNotNull);
    expect(inBar, findsNothing);

    // Past it: the title in the bar.
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await settle();
    expect(inBar, findsOneWidget);

    // Its title takes it back up, and the bar lets it go.
    await tester.tap(inBar);
    await settle();
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels,
      0,
    );
    expect(inBar, findsNothing);
    expect(shrink(), isNull);
  });

  testWidgets('a page too short to pass its title keeps the one, never a '
      'second half seen in the bar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> show(double height) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FichaScroll(
            reach: 300,
            child: Stack(
              children: [
                ListView(children: [SizedBox(height: height)]),
                const FichaBar(
                  back: SizedBox(width: 44),
                  title: 'Hades',
                  color: Colors.black,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await show(1000);
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Hades'), findsNothing);

    await show(2000);
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Hades'), findsOneWidget);
  });
}
