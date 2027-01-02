import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/library/library_screen.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/library/shelves.dart';
import 'package:constelar/presentation/widgets/library/tonight_card.dart';
import 'package:constelar/presentation/widgets/glow_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:constelar/l10n/l10n.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<MemoryGameRepository> pump(
    WidgetTester tester, [
    List<Game> games = const [],
    DateTime? now,
  ]) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = MemoryGameRepository(games);
    final store = MemoryStore(games: repo);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now ?? DateTime(2026, 11, 28)),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: LibraryScreen()),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return repo;
  }

  Future<void> settle(WidgetTester tester, [int n = 10]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// A cover in a shelf or the grid (not a pick in "Para esta noche").
  Finder cover(String title) => find.byElementPredicate(
    (e) =>
        e.widget is GameGridTile &&
        (e.widget as GameGridTile).game.title == title,
  );

  final at = DateTime(2026, 11, 1);
  Game game(String id, String title, GameStatus status, {bool owned = false}) =>
      Game(
        id: id,
        title: title,
        status: status,
        addedAt: at,
        updatedAt: at,
        owned: owned,
      );

  testWidgets('worlds sit on a shelf per status; all together, the status '
      'pills filter them', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, [
      game('a', 'Hades', GameStatus.jugando),
      game('b', 'Celeste', GameStatus.terminado),
    ]);
    expect(find.byType(LibraryShelf), findsNWidgets(2));
    expect(find.text('En curso'), findsOneWidget);
    expect(find.text('Terminados'), findsOneWidget);
    expect(cover('Hades'), findsOneWidget);
    expect(cover('Celeste'), findsOneWidget);
    // The shelf says the status: not each cover.
    expect(find.bySemanticsLabel(RegExp('^Hades, En curso')), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Ver por estados'));
    await settle(tester);
    expect(find.byType(LibraryShelf), findsNothing);
    // Statuses with nothing in them stay out of the pills.
    expect(find.bySemanticsLabel('Pendientes, 0'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Terminados, 1'));
    await settle(tester);
    expect(find.text('Hades'), findsNothing);
    expect(find.text('Celeste'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a game with no end says no percent, nor draws it empty', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, [
      game('a', 'Hades', GameStatus.jugando),
      game(
        'b',
        'Tekken 8',
        GameStatus.jugando,
      ).copyWith(genres: const ['Lucha']),
    ]);
    Finder bar(String title) =>
        find.descendant(of: cover(title), matching: find.byType(GlowProgress));
    expect(bar('Hades'), findsOneWidget);
    expect(bar('Tekken 8'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^Hades.*0.%')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Tekken 8.*%')), findsNothing);
    semantics.dispose();
  });

  testWidgets('a shelf\'s bag count shows only the worlds the Controller '
      'has, and who has waited longest is named under Pendientes', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, [
      game('a', 'Outer Wilds', GameStatus.pendiente, owned: true),
      game('b', 'Tunic', GameStatus.pendiente),
    ], DateTime(2027, 2, 1));
    expect(cover('Outer Wilds'), findsOneWidget);
    expect(cover('Tunic'), findsOneWidget);
    expect(
      find.textContaining('espera desde noviembre de 2026'),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('Comprados, 1'));
    await settle(tester);
    expect(cover('Outer Wilds'), findsOneWidget);
    expect(cover('Tunic'), findsNothing);
    semantics.dispose();
  });

  testWidgets('"Para esta noche" picks what is under way first, then what '
      'is already the Controller\'s', (tester) async {
    await pump(tester, [
      game('a', 'Hades', GameStatus.jugando),
      game('b', 'Celeste', GameStatus.terminado),
      game('c', 'Tunic', GameStatus.pendiente, owned: true),
    ], DateTime(2026, 11, 28, 22));
    final card = find.byType(TonightCard);
    expect(card, findsOneWidget);
    expect(find.text('Para esta noche'), findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('Hades')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Ya lo tienes')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Celeste')),
      findsNothing,
    );
  });

  testWidgets('held, a cover opens the statuses in an arc: one touched '
      'moves it there, with a way back', (tester) async {
    final semantics = tester.ensureSemantics();
    final repo = await pump(tester, [
      game('a', 'Hades', GameStatus.jugando),
      game('b', 'Celeste', GameStatus.terminado),
    ]);
    await tester.longPress(cover('Hades'));
    await settle(tester, 6);
    expect(find.text('Desliza a un estado y suelta'), findsOneWidget);
    expect(find.bySemanticsLabel('Más'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Terminado'));
    await settle(tester, 12);
    expect((await repo.watch('a').first)!.status, GameStatus.terminado);
    expect(find.text('Desliza a un estado y suelta'), findsNothing);
    expect(find.text('«Hades» pasó a Terminados'), findsOneWidget);
    expect(find.text('En curso'), findsNothing);

    await tester.tap(find.text('Deshacer'));
    await settle(tester, 12);
    expect((await repo.watch('a').first)!.status, GameStatus.jugando);
    semantics.dispose();
  });

  testWidgets('moved to a shelf that emptied before: it goes there, and the '
      'shelf is back', (tester) async {
    final semantics = tester.ensureSemantics();
    final repo = await pump(tester, [
      game('a', 'Hades', GameStatus.jugando),
      game('b', 'Celeste', GameStatus.terminado),
    ]);
    for (final (label, status) in [
      ('Terminado', GameStatus.terminado),
      ('En curso', GameStatus.jugando),
    ]) {
      await tester.longPress(cover('Hades'));
      await settle(tester, 6);
      await tester.tap(find.bySemanticsLabel(label));
      await settle(tester, 15);
      expect(tester.takeException(), isNull);
      expect((await repo.watch('a').first)!.status, status);
      expect(find.text('Desliza a un estado y suelta'), findsNothing);
    }
    semantics.dispose();
  });

  testWidgets('its cover gone while the arc is open (another phone moved it): '
      'the status picked still counts, with its way back', (tester) async {
    final semantics = tester.ensureSemantics();
    final repo = await pump(tester, [
      game('a', 'Hades', GameStatus.jugando),
      game('b', 'Celeste', GameStatus.terminado),
    ]);
    await tester.longPress(cover('Hades'));
    await settle(tester, 6);
    await repo.delete('b');
    await repo.save(game('a', 'Hades', GameStatus.pendiente));
    await settle(tester, 6);
    await tester.tap(find.bySemanticsLabel('Terminado'));
    await settle(tester, 12);
    expect(tester.takeException(), isNull);
    expect((await repo.watch('a').first)!.status, GameStatus.terminado);
    expect(find.text('«Hades» pasó a Terminados'), findsOneWidget);
    expect(find.text('Deshacer'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('"Ver todo" opens a status whole, the others as pills on top', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    appRouter.go('/inicio');
    final store = MemoryStore(
      games: MemoryGameRepository([
        game('a', 'Hades', GameStatus.jugando),
        game('b', 'Celeste', GameStatus.terminado),
      ]),
    );
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await settle(tester, 14);
    appRouter.go('/biblioteca');
    await settle(tester, 14);
    await tester.tap(find.text('Ver todo').first);
    await settle(tester, 10);
    expect(find.byType(GameShelfScreen), findsOneWidget);
    expect(cover('Hades'), findsOneWidget);
    expect(cover('Celeste'), findsNothing);
    await tester.tap(find.widgetWithText(GlassChip, 'Terminados'));
    await settle(tester, 6);
    expect(cover('Hades'), findsNothing);
    expect(cover('Celeste'), findsOneWidget);
    // No pill for a status with nothing in it.
    expect(find.widgetWithText(GlassChip, 'Pendientes'), findsNothing);
  });

  testWidgets('the row of statuses brings the chosen one whole into sight', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Rect pill(int i) => tester.getRect(find.byType(GlassChip).at(i));
    Widget row(int chosen) => MaterialApp(
      home: Scaffold(
        body: ShelfPills(
          top: 0,
          pills: [
            for (var i = 0; i < 6; i++)
              GlassChip(
                label: 'Estado número $i',
                selected: i == chosen,
                onTap: () {},
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(row(3));
    await tester.pump();
    expect(pill(3).center.dx, closeTo(160, 1));
    await tester.pumpWidget(row(5));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(pill(5).right, lessThanOrEqualTo(320));
    expect(pill(5).left, greaterThanOrEqualTo(0));
  });
}
