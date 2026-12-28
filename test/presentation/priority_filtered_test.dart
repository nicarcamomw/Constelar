import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/library_query.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_query.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/library/library_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_library_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/library_view_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// The order of what's under way, changed while a filter hides some of it:
/// the hidden ones keep their place.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<ProviderContainer> pump(
    WidgetTester tester,
    MemoryStore store,
    Widget screen,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 28)),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: screen),
        ),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byType(Scaffold)));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The titles in the sheet, top to bottom; the last one, taken to the top.
  Future<List<String>> lastToTheTop(
    WidgetTester tester,
    List<String> titles,
  ) async {
    await tester.tap(find.text('Ordenar').first);
    await settle(tester);
    final list = find.byType(ReorderableListView);
    Finder row(String t) => find.descendant(of: list, matching: find.text(t));
    final shown =
        [
          for (final t in titles)
            if (row(t).evaluate().isNotEmpty) t,
        ]..sort(
          (a, b) => tester
              .getCenter(row(a))
              .dy
              .compareTo(tester.getCenter(row(b)).dy),
        );
    final handle = tester.getCenter(
      find.byIcon(Icons.drag_handle_rounded).last,
    );
    final up = tester.getCenter(row(shown.first)).dy - handle.dy - 30;
    final g = await tester.startGesture(handle);
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(Offset(0, up / 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await settle(tester);
    return shown;
  }

  final at = DateTime(2026, 11, 1);

  testWidgets('Tsuki: filtered and by title, the sheet has every world being '
      'played, in the kept order', (tester) async {
    Game game(String id, String title, String genre) => Game(
      id: id,
      title: title,
      genres: [genre],
      status: GameStatus.jugando,
      addedAt: at,
      updatedAt: at,
    );
    final store = MemoryStore(
      games: MemoryGameRepository([
        game('a', 'Animal Well', 'Plataformas'),
        game('b', 'Balatro', 'Cartas'),
        game('c', 'Celeste', 'Plataformas'),
      ]),
    );
    final c = await pump(tester, store, const LibraryScreen());
    await settle(tester);
    c.read(tsukiPlayingOrderProvider.notifier).set(['c', 'b', 'a']);
    c.read(libraryQueryProvider.notifier)
      ..toggleGenre('Plataformas')
      ..setSort(LibrarySort.titulo);
    await settle(tester);

    expect(await lastToTheTop(tester, ['Animal Well', 'Balatro', 'Celeste']), [
      'Celeste',
      'Balatro',
      'Animal Well',
    ]);
    expect(c.read(tsukiPlayingOrderProvider), ['a', 'c', 'b']);
  });

  testWidgets('Sunny: the same, with what is being watched', (tester) async {
    Movie show(String id, String title, String genre) => Movie(
      id: id,
      title: title,
      isSeries: true,
      episodes: 10,
      episodesSeen: 2,
      genres: [genre],
      status: MovieStatus.viendo,
      addedAt: at,
      updatedAt: at,
    );
    final store = MemoryStore();
    await store.movies.saveAll([
      show('a', 'Andor', 'drama'),
      show('b', 'Bluey', 'animacion'),
      show('c', 'Chernobyl', 'drama'),
    ]);
    final c = await pump(tester, store, const MovieLibraryScreen());
    await settle(tester);
    c.read(sunnyWatchingOrderProvider.notifier).set(['c', 'b', 'a']);
    c.read(movieQueryProvider.notifier)
      ..toggleGenre('drama')
      ..setSort(MovieSort.titulo);
    await settle(tester);

    expect(await lastToTheTop(tester, ['Andor', 'Bluey', 'Chernobyl']), [
      'Chernobyl',
      'Bluey',
      'Andor',
    ]);
    expect(c.read(sunnyWatchingOrderProvider), ['a', 'c', 'b']);
  });
}
