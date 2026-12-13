import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_visuals.dart';
import 'package:constelar/presentation/widgets/search/refine.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// A library cover, by the title it says to a screen reader (none is
/// written under it).
Finder _cover(String title) => find.byWidgetPredicate(
  (w) => w is Semantics && (w.properties.label?.startsWith('$title,') ?? false),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('Sunny library: order and genre live in one sheet, and what '
      'is on shows as a pill to take off', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    // Dune (ciencia ficción, aventura) and Chihiro (animación, ...).
    for (final r in DemoMovieSearch.movies.take(2)) {
      await store.movies.save(
        Movie.fromResult(r, status: MovieStatus.porVer, now: DateTime(2026)),
      );
    }
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.go('/biblioteca');
    await _settle(tester);
    expect(_cover('Dune'), findsOneWidget);
    expect(_cover('El viaje de Chihiro'), findsOneWidget);
    // No genre row nor sort button in the page itself: they're in the sheet.
    expect(find.text('Todos los géneros'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Filtros'));
    await _settle(tester);
    expect(find.text('ORDEN'), findsOneWidget);
    await tester.tap(find.text('Animación'));
    await _settle(tester, 4);
    await tester.tap(find.text('Ver resultados'));
    await _settle(tester);

    expect(_cover('Dune'), findsNothing);
    expect(_cover('El viaje de Chihiro'), findsOneWidget);
    expect(find.bySemanticsLabel('Filtros, 1 activos'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Quitar Animación'));
    await _settle(tester);
    expect(_cover('Dune'), findsOneWidget);
    expect(find.bySemanticsLabel('Filtros'), findsOneWidget);
  });

  testWidgets('a library cover is only the poster and its status: film or '
      'series goes under it, the rating waits in its ficha', (tester) async {
    // A phone's width: three covers to a row.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 900);
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    final dune = DemoMovieSearch.movies.first;
    final serie = DemoMovieSearch.movies.firstWhere((m) => m.isSeries);
    for (final r in [dune, serie]) {
      await store.movies.save(
        Movie.fromResult(
          r,
          status: MovieStatus.vista,
          now: DateTime(2026),
        ).copyWith(rating: 4),
      );
    }
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.go('/biblioteca');
    await _settle(tester);
    expect(find.byType(SunRow), findsNothing);
    // Only the posters speak for them: no titles, no words for the kind.
    expect(find.text(dune.title), findsNothing);
    expect(find.text('Película'), findsNothing);
    final marks = tester.widgetList<KindMark>(find.byType(KindMark)).toList();
    expect(marks.map((m) => m.series), unorderedEquals([false, true]));
    // Its year and how long it lasts; a series, its seasons.
    expect(find.text('${dune.year} · 2h 35m'), findsOneWidget);
    expect(
      find.textContaining(RegExp('^${serie.year} · \\d+ temp\\.\$')),
      findsOneWidget,
    );
  });

  testWidgets('every status in one row, the chosen one named; films and '
      'series in one square that turns through them', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    final dune = DemoMovieSearch.movies.first;
    final serie = DemoMovieSearch.movies.firstWhere((m) => m.isSeries);
    await store.movies.save(
      Movie.fromResult(dune, status: MovieStatus.vista, now: DateTime(2026)),
    );
    await store.movies.save(
      Movie.fromResult(serie, status: MovieStatus.porVer, now: DateTime(2026)),
    );
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.go('/biblioteca');
    await _settle(tester);
    // No row scrolls sideways, and only "Todas" says its name.
    expect(find.text('Todas'), findsOneWidget);
    expect(find.text('Por ver'), findsNothing);
    expect(find.byType(KindSwitch<bool?>), findsNothing);

    await tester.tap(_cover('Por ver').first);
    await _settle(tester, 6);
    expect(find.text('Por ver'), findsOneWidget);
    expect(_cover(serie.title), findsOneWidget);
    expect(_cover(dune.title), findsNothing);
    await tester.tap(_cover('Por ver').first);
    await _settle(tester, 6);
    expect(_cover(dune.title), findsOneWidget);

    // Todo, then films, then series, then all again.
    final kind = find.byWidgetPredicate(
      (w) => w is SearchSquare && w.label.startsWith(RegExp('Todo|Pel|Ser')),
    );
    await tester.tap(kind);
    await _settle(tester, 6);
    expect(_cover(dune.title), findsOneWidget);
    expect(_cover(serie.title), findsNothing);
    await tester.tap(kind);
    await _settle(tester, 6);
    expect(_cover(dune.title), findsNothing);
    expect(_cover(serie.title), findsOneWidget);
    await tester.tap(kind);
    await _settle(tester, 6);
    expect(_cover(dune.title), findsOneWidget);
    expect(_cover(serie.title), findsOneWidget);
  });
}
