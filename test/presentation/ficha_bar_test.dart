import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/ficha_header.dart';
import 'package:constelar/presentation/widgets/peek_art.dart';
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
    // How big the cover is drawn, 1 whole; the way down to it is the same
    // at rest, so nothing of it is built again as the page begins to move.
    double shrink() => tester
        .widgetList<Transform>(
          find.descendant(
            of: find.byType(ShrinkAway),
            matching: find.byType(Transform),
          ),
        )
        .first
        .transform
        .entry(0, 0);
    double fade() => tester
        .widgetList<Opacity>(
          find.descendant(
            of: find.byType(ShrinkAway),
            matching: find.byType(Opacity),
          ),
        )
        .first
        .opacity;
    final cover = find.descendant(
      of: find.byType(ShrinkAway),
      matching: find.byType(PeekArt),
    );
    final made = tester.element(cover);
    var remade = 0;
    debugOnRebuildDirtyWidget = (e, _) {
      if (identical(e, made)) remade++;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    // At the top: the cover whole, the bar just its buttons.
    expect(inBar, findsNothing);
    expect(shrink(), 1);
    expect(fade(), 1);

    // Halfway: the cover smaller, the title not in yet.
    await tester.drag(find.byType(ListView), const Offset(0, -120));
    await settle();
    expect(shrink(), lessThan(1));
    expect(tester.element(cover), same(made));
    expect(remade, 0, reason: 'the cover follows the finger as it is');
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
    expect(shrink(), 1);
    expect(fade(), 1);
    debugOnRebuildDirtyWidget = null;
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
