import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_library_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_visuals.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:constelar/presentation/widgets/search/pick_grid.dart';
import 'package:constelar/presentation/widgets/library/tonight_card.dart';

import 'package:constelar/presentation/widgets/library/shelves.dart';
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
Finder _cover(String title) => find.byElementPredicate(
  (e) =>
      e.widget is Semantics &&
      ((e.widget as Semantics).properties.label?.startsWith('$title,') ??
          false) &&
      // Not a pick in "Para esta noche".
      e.findAncestorWidgetOfExactType<TonightCard>() == null,
);

/// A card in the filters sheet (its name also shows in the pills of
/// what's on).
Finder _card(String label) =>
    find.descendant(of: find.byType(PickGrid), matching: find.text(label));

/// A status's shelf by its name (the numbers on top use the same words).
Finder _shelf(String title) =>
    find.descendant(of: find.byType(LibraryShelf), matching: find.text(title));

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('a whole shelf: three covers to a row on a phone, more on a '
      'tablet', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    for (var i = 0; i < 9; i++) {
      await store.movies.save(
        Movie(
          id: 'm$i',
          title: 'Título $i',
          status: MovieStatus.porVer,
          addedAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      );
    }
    Future<int> across(Size size) async {
      await tester.binding.setSurfaceSize(size);
      await _settle(tester);
      final top = tester.getTopLeft(_cover('Título 0')).dy;
      return [
        for (var i = 0; i < 9; i++)
          if (_cover('Título $i').evaluate().isNotEmpty &&
              tester.getTopLeft(_cover('Título $i')).dy == top)
            i,
      ].length;
    }

    await tester.binding.setSurfaceSize(const Size(412, 900));
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.go('/biblioteca/estado/porVer');
    await _settle(tester);
    expect(await across(const Size(412, 900)), 3);
    expect(await across(const Size(840, 1100)), greaterThan(4));
    expect(tester.takeException(), isNull);
  });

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
    // No button to apply: each tick filters the grid behind at once.
    expect(find.text('Ver resultados'), findsNothing);
    await tester.tap(_card('Animación'));
    await _settle(tester, 4);
    expect(_cover('Dune'), findsNothing);
    expect(_cover('El viaje de Chihiro'), findsOneWidget);
    // Several genres together: a title with any of them.
    await tester.tap(_card('Aventura'));
    await _settle(tester, 4);
    expect(_cover('Dune'), findsOneWidget);
    await tester.tap(_card('Aventura'));
    await _settle(tester, 4);
    expect(_cover('Dune'), findsNothing);
    // Closed like any sheet.
    await tester.tapAt(const Offset(20, 20));
    await _settle(tester);

    expect(_cover('El viaje de Chihiro'), findsOneWidget);
    expect(find.bySemanticsLabel('Filtros, 1 activos'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Quitar Animación'));
    await _settle(tester);
    expect(_cover('Dune'), findsOneWidget);
    expect(find.bySemanticsLabel('Filtros'), findsOneWidget);
  });

  testWidgets('what is marked to be seen again: its count on Vistas leaves '
      'only that', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    for (final (i, r) in DemoMovieSearch.movies.take(2).indexed) {
      await store.movies.save(
        Movie.fromResult(
          r,
          status: MovieStatus.vista,
          now: DateTime(2026),
        ).copyWith(again: i == 0),
      );
    }
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.go('/biblioteca');
    await _settle(tester);
    final count = find.bySemanticsLabel('Volver a ver, 1');
    await tester.ensureVisible(count);
    await tester.tap(count);
    await _settle(tester);
    expect(_cover('Dune'), findsOneWidget);
    expect(_cover('El viaje de Chihiro'), findsNothing);
    await tester.tap(count);
    await _settle(tester);
    expect(_cover('El viaje de Chihiro'), findsOneWidget);
    // The same from the filters.
    await tester.tap(find.bySemanticsLabel('Filtros'));
    await _settle(tester);
    await tester.ensureVisible(_card('Volver a ver'));
    await tester.pump();
    await tester.tap(_card('Volver a ver'));
    await _settle(tester);
    expect(_cover('El viaje de Chihiro'), findsNothing);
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
    // Only the posters speak for them: no titles under them (one without a
    // picture says its own, in it), no words for the kind.
    expect(
      find.descendant(
        of: find.byType(MoviePoster),
        matching: find.text(dune.title),
      ),
      findsOneWidget,
    );
    expect(find.text(dune.title), findsOneWidget);
    expect(find.text('Película'), findsNothing);
    // Under each cover, its kind's icon (the shelf's title counts them too).
    final marks = tester
        .widgetList<KindMark>(
          find.descendant(
            of: _cover(dune.title).first,
            matching: find.byType(KindMark),
          ),
        )
        .toList();
    expect(marks.single.series, isFalse);
    // Its year and how long it lasts; a series, its seasons.
    expect(find.text('${dune.year} · 2h 35m'), findsOneWidget);
    expect(
      find.textContaining(RegExp('^${serie.year} · \\d+ temp\\.\$')),
      findsOneWidget,
    );
  });

  testWidgets('a shelf for each status, with how many films and series and '
      'its covers in a row; "Ver todos" opens it whole, the statuses on top '
      'and the filters in the corner', (tester) async {
    final sem = tester.ensureSemantics();
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    final films = DemoMovieSearch.movies.where((m) => !m.isSeries).toList();
    final serie = DemoMovieSearch.movies.firstWhere((m) => m.isSeries);
    for (final (i, r) in films.take(3).indexed) {
      await store.movies.save(
        Movie.fromResult(
          r,
          status: i == 0 ? MovieStatus.porVer : MovieStatus.vista,
          now: DateTime(2026),
        ),
      );
    }
    await store.movies.save(
      Movie.fromResult(serie, status: MovieStatus.vista, now: DateTime(2026)),
    );
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.go('/biblioteca');
    await _settle(tester);
    // Por ver and Vistas, each with its covers; no shelf for what's empty.
    expect(_shelf('Por ver'), findsOneWidget);
    expect(_shelf('Vistas'), findsOneWidget);
    expect(_shelf('Abandonadas'), findsNothing);
    expect(_cover(films[0].title), findsOneWidget);
    expect(_cover(serie.title), findsOneWidget);
    // Vistas: 2 films and 1 series, each count by its icon.
    final vistas = find.ancestor(
      of: _shelf('Vistas'),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(of: vistas.first, matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: vistas.first, matching: find.text('1')),
      findsOneWidget,
    );

    // Centered first: at the bottom, the nav bar may cover it.
    await tester.runAsync(
      () => Scrollable.ensureVisible(
        tester.element(find.text('Ver todo').last),
        alignment: 0.5,
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('Ver todo').last);
    await _settle(tester);
    expect(find.byType(MovieShelfScreen), findsOneWidget);
    expect(_cover(films[1].title), findsOneWidget);
    expect(_cover(serie.title), findsOneWidget);
    expect(_cover(films[0].title), findsNothing);
    // The other status from its pill, here.
    await tester.tap(find.widgetWithText(GlassChip, 'Por ver'));
    await _settle(tester, 6);
    expect(_cover(films[0].title), findsOneWidget);
    expect(_cover(serie.title), findsNothing);
    await tester.tap(find.widgetWithText(GlassChip, 'Vistas'));
    await _settle(tester, 6);

    // Films or series: a card each in the corner's filters. One picked
    // leaves only that kind; none, both.
    await tester.tap(find.bySemanticsLabel('Filtros'));
    await _settle(tester);
    await tester.tap(_card('Películas'));
    await _settle(tester, 6);
    expect(_cover(films[1].title), findsOneWidget);
    expect(_cover(serie.title), findsNothing);
    await tester.tap(_card('Series'));
    await _settle(tester, 6);
    expect(_cover(films[1].title), findsNothing);
    expect(_cover(serie.title), findsOneWidget);
    await tester.tap(_card('Series'));
    await _settle(tester, 6);
    expect(_cover(films[1].title), findsOneWidget);
    expect(_cover(serie.title), findsOneWidget);
    sem.dispose();
  });

  testWidgets('the corner square turns shelves into one grid with the '
      'statuses as pills, and back; a status shows on a cover only where '
      'statuses mix', (tester) async {
    final sem = tester.ensureSemantics();
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    final films = DemoMovieSearch.movies.where((m) => !m.isSeries).toList();
    await store.movies.save(
      Movie.fromResult(
        films[0],
        status: MovieStatus.porVer,
        now: DateTime(2026),
      ),
    );
    await store.movies.save(
      Movie.fromResult(
        films[1],
        status: MovieStatus.vista,
        now: DateTime(2026),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.go('/biblioteca');
    await _settle(tester);
    // Shelves: each says its status, so the covers don't.
    expect(find.text('Ver todo'), findsNWidgets(2));
    expect(find.byType(MovieStatusDot), findsNothing);

    await tester.tap(find.bySemanticsLabel('Ver por estados'));
    await _settle(tester);
    expect(await store.prefs.watch('sunny_library_view').first, 'grid');
    expect(find.text('Ver todo'), findsNothing);
    expect(find.text('Todas'), findsOneWidget);
    expect(find.byType(MovieStatusDot), findsNWidgets(2));
    // A status picked: its covers, without the now needless mark.
    await tester.tap(_cover('Vista').first);
    await _settle(tester, 6);
    expect(_cover(films[1].title), findsOneWidget);
    expect(_cover(films[0].title), findsNothing);
    expect(find.byType(MovieStatusDot), findsNothing);

    await tester.tap(find.bySemanticsLabel('Ver todo junto'));
    await _settle(tester);
    expect(find.text('Ver todo'), findsNWidgets(2));
    sem.dispose();
  });

  testWidgets('held, a poster opens its statuses in an arc; touched, it '
      'moves to that shelf, and the snack takes it back', (tester) async {
    final sem = tester.ensureSemantics();
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    final films = DemoMovieSearch.movies.where((m) => !m.isSeries).toList();
    final dune = Movie.fromResult(
      films[0],
      status: MovieStatus.porVer,
      now: DateTime(2026),
    );
    await store.movies.save(dune);
    await store.movies.save(
      Movie.fromResult(
        films[1],
        status: MovieStatus.vista,
        now: DateTime(2026),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.go('/biblioteca');
    await _settle(tester);

    await tester.longPress(_cover(films[0].title));
    await _settle(tester, 6);
    expect(find.text('Desliza a un estado y suelta'), findsOneWidget);
    // A film: to see, seen or dropped (no "Viendo").
    expect(find.bySemanticsLabel('Viendo'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Vista'));
    await _settle(tester, 12);
    expect(
      (await store.movies.watch(dune.id).first)!.status,
      MovieStatus.vista,
    );
    expect(_shelf('Por ver'), findsNothing);
    expect(find.text('«${films[0].title}» pasó a Vistas'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await _settle(tester, 12);
    expect(
      (await store.movies.watch(dune.id).first)!.status,
      MovieStatus.porVer,
    );
    expect(_shelf('Por ver'), findsOneWidget);
    sem.dispose();
  });
}
