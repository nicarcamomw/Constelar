import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sunny/movies/cine_stats_screen.dart';
import 'package:constelar/presentation/widgets/stats/charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> open(WidgetTester tester, {double letters = 1}) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final now = DateTime.now();
    final movies = MemoryMovieRepository();
    for (var i = 0; i < 12; i++) {
      await movies.save(
        Movie(
          id: 'm$i',
          title: 'Título $i',
          status: i < 9 ? MovieStatus.vista : MovieStatus.porVer,
          runtime: 180 + i,
          year: 1970 + i * 5,
          genres: const ['drama'],
          directors: const ['Agnès Varda'],
          rating: i == 3 ? 5 : null,
          viewings: [if (i < 9) now, if (i == 0) now],
          addedAt: now,
          updatedAt: now,
        ),
      );
    }
    final store = MemoryStore(movies: movies);
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(letters)),
            child: child!,
          ),
          home: const CineStatsScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('the hours count up to the whole figure, with the works worth '
      'naming under them', (tester) async {
    await open(tester);
    expect(find.text('1 día entero de cine'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    // The figure, and the room kept for it.
    expect(find.textContaining('\u00a0h'), findsWidgets);
    expect(find.text('un día entero de cine'), findsOneWidget);
    expect(find.text('TU FAVORITA'), findsOneWidget);
    expect(find.text('LA MÁS LARGA QUE VISTE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a finger along the months goes from one to the next', (
    tester,
  ) async {
    await open(tester);
    await tester.pump(const Duration(seconds: 2));
    final chart = find.byType(MonthColumns);
    await tester.ensureVisible(chart);
    await tester.pump(const Duration(seconds: 1));
    final header = find.descendant(
      of: chart,
      matching: find.textContaining(' vista'),
    );
    expect(tester.widget<Text>(header).data, contains('10 vistas'));
    final foot = tester.getBottomLeft(chart) + const Offset(20, -40);
    final finger = await tester.startGesture(foot);
    await finger.moveBy(const Offset(40, 0));
    await finger.moveBy(const Offset(20, 0));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<Text>(header).data, contains('0 vistas'));
    await finger.up();
  });

  testWidgets('it all fits with large letters', (tester) async {
    await open(tester, letters: 2);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(seconds: 1));
      await tester.drag(find.byType(ListView), const Offset(0, -700));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
