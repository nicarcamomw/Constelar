import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/widgets/racha/racha_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../helpers/memory_store.dart';

final _now = DateTime(2026, 12, 10, 21);
final _yesterday = DateTime(2026, 12, 9, 22);

final _game = Game(
  id: 'h',
  title: 'Hollow Knight',
  status: GameStatus.jugando,
  hours: 3,
  addedAt: DateTime(2026, 11, 1),
  updatedAt: _yesterday,
);

final _series = Movie(
  id: 's',
  title: 'Severance',
  status: MovieStatus.viendo,
  isSeries: true,
  episodes: 19,
  episodesSeen: 4,
  addedAt: DateTime(2026, 11, 1),
  updatedAt: DateTime(2026, 12, 8),
);

Widget _app(MemoryStore store) => ProviderScope(
  overrides: [...store.overrides, clockProvider.overrideWithValue(() => _now)],
  child: MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      // The keeper turns the library into the ledger, as the app does.
      body: Consumer(
        builder: (context, ref, _) {
          ref.watch(progressKeeperProvider);
          return const SingleChildScrollView(child: RachaSheet());
        },
      ),
    ),
  ),
);

Future<void> _wait(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting();
  });

  Future<MemoryStore> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryStore(
      games: MemoryGameRepository([_game]),
      movies: MemoryMovieRepository([_series]),
    );
    await tester.pumpWidget(_app(store));
    await _wait(tester);
    return store;
  }

  testWidgets('before today counts, the sheet offers what lights it: an hour', (
    tester,
  ) async {
    final store = await open(tester);
    // Yesterday's hour and the episode the day before: two days.
    expect(find.text('2 días seguidos'), findsOneWidget);
    expect(find.text('PARA ENCENDERLA HOY'), findsOneWidget);
    expect(find.text('Hollow Knight'), findsOneWidget);
    expect(find.text('3\u00a0h'), findsOneWidget);
    expect(find.text('Severance'), findsOneWidget);
    expect(find.text('4 de 19 episodios'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Sumar 1 hora, Hollow Knight'));
    // A second tap before it lights adds nothing.
    await tester.tap(
      find.bySemanticsLabel('Sumar 1 hora, Hollow Knight'),
      warnIfMissed: false,
    );
    await _wait(tester);

    final saved = await store.games.watch('h').first;
    expect(saved!.hours, 4);
    expect(find.text('3 días seguidos'), findsOneWidget);
    expect(find.text('HOY LA ENCENDIÓ'), findsOneWidget);
    expect(find.text('PARA ENCENDERLA HOY'), findsNothing);
    expect(find.text('+1\u00a0h'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('or an episode of the series being watched', (tester) async {
    final store = await open(tester);
    await tester.tap(find.bySemanticsLabel('+1 episodio, Severance'));
    await _wait(tester);
    final saved = await store.movies.watch('s').first;
    expect(saved!.episodesSeen, 5);
    expect(find.text('HOY LA ENCENDIÓ'), findsOneWidget);
    expect(find.text('Episodios'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
