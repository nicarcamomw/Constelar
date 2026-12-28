import 'dart:async';

import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/navigation/pop_if_shown.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/screens/game/game_journal.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// IGDB out of reach until [online]; then it knows only the world 7.
class _Flaky extends DemoGameSearch {
  var online = false;

  @override
  Future<GameResult?> game(int igdbId) async {
    if (!online) throw const SearchFailed('offline', SearchTrouble.offline);
    return igdbId == 7
        ? const GameResult(id: 7, name: 'Volvió la señal')
        : null;
  }
}

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  final at = DateTime(2026, 11, 20);

  Future<_Flaky> open(
    WidgetTester tester,
    Widget page, {
    MemoryGameRepository? games,
    bool online = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final igdb = _Flaky()..online = online;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...MemoryStore(games: games ?? MemoryGameRepository()).overrides,
          gameSearchServiceProvider.overrideWithValue(igdb),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 30)),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: page,
        ),
      ),
    );
    await _settle(tester);
    return igdb;
  }

  testWidgets('a world that is no longer there says so, not its loading shape '
      'for ever', (tester) async {
    await open(tester, const GameDetailScreen(id: 'borrado'));
    expect(find.text('Esto ya no está en Constelar'), findsOneWidget);
    expect(find.byTooltip('Volver'), findsOneWidget);
  });

  testWidgets("one IGDB can't reach says why, and comes once retried", (
    tester,
  ) async {
    final igdb = await open(tester, const GameDetailScreen(igdbId: 7));
    expect(find.text('Sin conexión'), findsOneWidget);
    igdb.online = true;
    await tester.tap(find.text('Reintentar'));
    await _settle(tester);
    expect(find.text('Sin conexión'), findsNothing);
    expect(find.text('Volvió la señal'), findsWidgets);
  });

  testWidgets('one IGDB does not know is said to be gone', (tester) async {
    await open(tester, const GameDetailScreen(igdbId: 0), online: true);
    expect(find.text('Esto ya no está en Constelar'), findsOneWidget);
  });

  testWidgets('the day it became a star takes its place in the history', (
    tester,
  ) async {
    final game = Game(
      id: 'h',
      title: 'Hades',
      status: GameStatus.terminado,
      addedAt: at,
      updatedAt: DateTime(2026, 11, 28),
      finishedAt: DateTime(2026, 11, 25),
    );
    final games = MemoryGameRepository([game]);
    await games.addEvent(
      GameEvent(
        gameId: 'h',
        kind: GameEventKind.review,
        at: DateTime(2026, 11, 28),
        text: 'Una maravilla.',
      ),
    );
    await open(
      tester,
      Scaffold(
        body: SingleChildScrollView(child: HistoryCard(game: game)),
      ),
      games: games,
    );
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    // The latest on top: the review came after the star.
    expect(y('Escribiste una reseña'), lessThan(y('Pasó a Terminado')));
  });

  testWidgets('a session is written down at the hour of the tap, however long '
      'the page has been open', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final game = Game(
      id: 'h',
      title: 'Hades',
      status: GameStatus.jugando,
      addedAt: at,
      updatedAt: at,
    );
    final games = MemoryGameRepository([game]);
    var now = DateTime(2026, 11, 30, 22);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...MemoryStore(games: games).overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: HistoryCard(game: game)),
          ),
        ),
      ),
    );
    await _settle(tester);
    // Played past midnight, the page left open.
    now = DateTime(2026, 12, 1, 0, 30);
    await tester.tap(find.byTooltip('Anotar una sesión'));
    await _settle(tester);
    await tester.tap(find.text('Guardar'));
    await _settle(tester);
    final session = (await games.watchEvents('h').first).singleWhere(
      (e) => e.kind == GameEventKind.session,
    );
    expect(session.at, now);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('two quick saves close the sheet, not the page under it', (
    tester,
  ) async {
    final saves = [Completer<void>(), Completer<void>()];
    var n = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      builder: (context) => TextButton(
                        onPressed: () async {
                          await saves[n++].future;
                          if (context.mounted) popIfShown(context);
                        },
                        child: const Text('guardar'),
                      ),
                    ),
                    child: const Text('ficha'),
                  ),
                ),
              ),
            ),
            child: const Text('inicio'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ficha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('guardar'));
    await tester.tap(find.text('guardar'));
    saves[0].complete();
    saves[1].complete();
    await tester.pumpAndSettle();
    expect(find.text('guardar'), findsNothing);
    expect(find.text('ficha'), findsOneWidget);
  });
}
