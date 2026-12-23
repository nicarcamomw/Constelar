import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

final _now = DateTime(2026, 12, 13, 22, 10);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a viewing is marked today: no day gone can be picked', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final first = DateTime(2026, 11, 2, 21);
    final movies = MemoryMovieRepository([
      Movie(
        id: 'm',
        title: 'Dune',
        status: MovieStatus.vista,
        viewings: [first],
        addedAt: first,
        updatedAt: first,
      ),
    ]);
    final store = MemoryStore(movies: movies);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => _now),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const MovieDetailScreen(id: 'm'),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final again = find.text('La vi otra vez');
    await tester.scrollUntilVisible(
      again,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(again);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(again);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(DatePickerDialog), findsNothing);
    final saved = (await movies.watch('m').first)!;
    expect(saved.viewings, [first, _now]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
