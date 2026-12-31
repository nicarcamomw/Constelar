import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/stats/stats_screen.dart';
import 'package:constelar/presentation/widgets/stats/charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pump(WidgetTester tester, List<Game> games) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore(games: MemoryGameRepository(games));
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const StatsScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
  }

  final at = DateTime(2026, 11, 1);

  testWidgets('locked below 2.000 Seron, with the way to open it', (
    tester,
  ) async {
    await pump(tester, [
      Game(
        id: 'a',
        title: 'Hades',
        status: GameStatus.jugando,
        hours: 10,
        addedAt: at,
        updatedAt: at,
      ),
    ]);
    expect(find.text('TU SERON'), findsOneWidget);
    expect(find.textContaining('/ 2.000'), findsOneWidget);
    expect(find.text('ESTRELLAS POR MES'), findsNothing);
  });

  testWidgets('before they open: the totals are yours already, and what is '
      'left is told', (tester) async {
    await pump(tester, [
      Game(
        id: 'a',
        title: 'Hades',
        status: GameStatus.terminado,
        hours: 10,
        addedAt: at,
        updatedAt: at,
        finishedAt: at,
      ),
    ]);
    expect(find.text('10\u00a0h'), findsOneWidget);
    expect(find.text('ESTRELLAS POR MES'), findsOneWidget);
    expect(find.text('Se abren con 2.000 Seron'), findsOneWidget);
    expect(find.text('Horas por constelación'), findsOneWidget);
    expect(find.textContaining('Te faltan'), findsOneWidget);
    expect(find.text('Añadir mi primer mundo'), findsNothing);
  });

  testWidgets('with nothing kept: no zeros, but how to begin', (tester) async {
    await pump(tester, const []);
    expect(find.byType(StatTile), findsNothing);
    expect(
      find.text('Te faltan 2.000 Seron: unas 200\u00a0h de juego'),
      findsOne,
    );
    expect(find.text('Añadir mi primer mundo'), findsOneWidget);
  });

  testWidgets('the numbers of a row stand level and apart', (tester) async {
    await pump(tester, [
      Game(
        id: 'a',
        title: 'Hades',
        status: GameStatus.terminado,
        hours: 2730.5,
        addedAt: at,
        updatedAt: at,
        finishedAt: at,
      ),
    ]);
    await tester.binding.setSurfaceSize(const Size(320, 900));
    await tester.pump(const Duration(seconds: 1));
    final tiles = find.byType(StatTile);
    Rect number(int i) => tester.getRect(
      find.descendant(of: tiles.at(i), matching: find.byType(FittedBox)),
    );
    // "de lo que empiezas, lo terminas" takes two lines beside "en total".
    expect(number(2).top, number(3).top);
    expect(number(2).right, lessThan(number(3).left - 8));
  });

  testWidgets('open: totals and every chart, labels in text', (tester) async {
    await pump(tester, [
      Game(
        id: 'a',
        title: 'Hades',
        status: GameStatus.terminado,
        hours: 250,
        genres: const ['Roguelike'],
        platform: 'Switch',
        addedAt: at,
        updatedAt: at,
        finishedAt: at,
      ),
    ]);
    expect(find.text('Estadísticas'), findsOneWidget);
    expect(find.text('250\u00a0h'), findsWidgets);
    expect(find.text('ESTRELLAS POR MES'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Roguelike'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Roguelike'), findsOneWidget);
    // Entry animations started while scrolling keep a delay timer: let them run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
