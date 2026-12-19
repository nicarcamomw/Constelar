import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/presentation/screens/sunny/movies/person_screen.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_detail_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_sheets.dart';
import 'package:constelar/presentation/screens/sunny/movies/tonight_sheet.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/hero_flight.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets(
    'Sunny: find a movie, mark it seen, rate it in its page, see it home',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = MemoryStore();
      await store.prefs.set('language', 'es');
      await store.prefs.set('ambiente', 'sunny');
      await tester.pumpWidget(
        ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
      );
      await _settle(tester);
      expect(find.text('Tu cine está vacío'), findsOneWidget);

      // Buscar: this week's movies (the demo catalog in tests).
      await tester.tap(find.text('Buscar'));
      await _settle(tester);
      expect(find.text('ESTA SEMANA'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'chihiro');
      await _settle(tester, 8);
      expect(find.text('El viaje de Chihiro'), findsOneWidget);

      // A result opens its full ficha, not a sheet.
      await tester.tap(find.text('El viaje de Chihiro'));
      await _settle(tester);
      expect(find.byType(MovieDetailScreen), findsOneWidget);
      expect(find.byType(MovieSheet), findsNothing);
      expect(find.text('Dirigida por '), findsOneWidget);
      expect(find.text('Hayao Miyazaki'), findsOneWidget);
      await tester.tap(find.text('La vi'));
      await _settle(tester);

      final saved = (await store.movies.watch('tmdb:129').first)!;
      expect(saved.status, MovieStatus.vista);
      expect(saved.viewings, hasLength(1));
      expect(saved.runtime, 125);

      // The same page, now its own: rate it four suns.
      expect(find.byType(MovieDetailScreen), findsOneWidget);
      // Under the big poster: scroll down to it.
      await tester.scrollUntilVisible(
        find.text('La viste una vez'),
        200,
        scrollable: _page(),
      );
      expect(find.text('La viste una vez'), findsOneWidget);
      await tester.ensureVisible(find.bySemanticsLabel('4 de 5 soles'));
      // Out from under the notice at the top.
      await tester.drag(_page(), const Offset(0, 220));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.bySemanticsLabel('4 de 5 soles'));
      await _settle(tester, 4);
      expect((await store.movies.watch('tmdb:129').first)!.rating, 4);

      // Home shows the cinema now.
      appRouter.go('/inicio');
      await _settle(tester);
      expect(find.text('1 vistas · 0 por ver'), findsOneWidget);

      // The library's numbers open the cinema in numbers.
      appRouter.go('/biblioteca');
      await _settle(tester);
      await tester.tap(find.text('Ver estadísticas'));
      await _settle(tester, 20);
      expect(find.text('Tu cine en números'), findsOneWidget);
      expect(find.text('película vista'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hayao Miyazaki'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Hayao Miyazaki'), findsOneWidget);
    },
  );

  testWidgets('a series: found among the movies, watched episode by '
      'episode, and Sunny shines for it', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    expect(find.text('0 Solen'), findsOneWidget);

    await tester.tap(find.text('Buscar'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Series'));
    await _settle(tester, 4);
    expect(find.text('Dune'), findsNothing, reason: 'only series');
    await tester.tap(find.text('Breaking Bad'));
    await _settle(tester);
    expect(find.text('Creada por '), findsOneWidget);
    expect(find.text('Vince Gilligan'), findsOneWidget);
    await tester.tap(find.text('Viendo'));
    await _settle(tester);
    final saved = (await store.movies.watch('tv:1396').first)!;
    expect(saved.isSeries, isTrue);
    expect(saved.status, MovieStatus.viendo);
    expect(saved.episodes, 62);

    appRouter.push('/pelicula/${Uri.encodeComponent(saved.id)}');
    await _settle(tester);
    await tester.scrollUntilVisible(
      find.text('0 de 62 episodios'),
      200,
      scrollable: _page(),
    );
    expect(find.text('0 de 62 episodios'), findsOneWidget);
    await tester.tap(find.text('+1 episodio'));
    await _settle(tester, 4);
    await tester.tap(find.text('+1 episodio'));
    await _settle(tester, 4);
    expect(find.text('2 de 62 episodios'), findsOneWidget);
    expect((await store.movies.watch('tv:1396').first)!.episodesSeen, 2);

    // Its seasons, the current one open: episodes with their names. A tap
    // marks up to there; tapping a seen one unmarks from it.
    Future<void> tapText(String text) async {
      // In the middle of the screen, clear of the back button on top.
      await Scrollable.ensureVisible(
        tester.element(find.text(text)),
        alignment: 0.5,
      );
      await _settle(tester, 2);
      await tester.tap(find.text(text));
      await _settle(tester, 4);
    }

    Future<int> seen() async =>
        (await store.movies.watch('tv:1396').first)!.episodesSeen;

    await tester.scrollUntilVisible(
      find.text('Piloto'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('TEMPORADAS'), findsOneWidget);
    expect(find.text('T5'), findsOneWidget);
    expect(find.text('El gato está en la bolsa'), findsOneWidget);
    await tapText('Episodio 4');
    expect(await seen(), 4);
    await tapText('El gato está en la bolsa');
    expect(await seen(), 1);
    await tapText('El gato está en la bolsa');
    expect(await seen(), 2);
    // Season 2 starts after the 7 of the first.
    await tapText('T2');
    await tapText('Episodio 3');
    expect(await seen(), 10);
    await tapText('T1');
    await tapText('Episodio 3');
    expect(await seen(), 2);
    // A whole season at once, and back to its start.
    await tapText('Marcar temporada');
    expect(await seen(), 7);
    await tapText('Temporada vista');
    expect(await seen(), 0);
    await tapText('Episodio 3');
    expect(await seen(), 3);

    // Episodes of 47 minutes, and the series itself: Solen.
    appRouter.go('/inicio');
    await _settle(tester);
    // Solen keeps the most ever seen (10 episodes, back to 2 later).
    expect(find.text('480 Solen'), findsOneWidget);
  });

  testWidgets('a series not kept yet: marking an episode keeps it as Viendo', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    await tester.tap(find.text('Buscar'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Series'));
    await _settle(tester, 4);
    await tester.tap(find.text('Breaking Bad'));
    await _settle(tester);
    await tester.scrollUntilVisible(
      find.text('Episodio 4'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text('Episodio 4')),
      alignment: 0.5,
    );
    await _settle(tester, 2);
    expect(await store.movies.watch('tv:1396').first, isNull);
    await tester.tap(find.text('Episodio 4'));
    await _settle(tester, 4);
    final kept = (await store.movies.watch('tv:1396').first)!;
    expect(kept.status, MovieStatus.viendo);
    expect(kept.episodesSeen, 4);
    expect(find.text('Guardada en Viendo'), findsOneWidget);
  });

  testWidgets('episodes not seen yet keep their summary under a veil, '
      'lifted by a touch; off in Perfil, none', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.push('/pelicula/tv:1396');
    await _settle(tester);
    await tester.scrollUntilVisible(
      find.text('El gato está en la bolsa'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text('El gato está en la bolsa')),
      alignment: 0.5,
    );
    await _settle(tester, 2);
    // The first episode tells only the premise; the second waits.
    expect(find.text('Aún no lo ves'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Walt y Jesse')),
      findsNothing,
      reason: 'a veiled summary is not read aloud either',
    );
    await tester.tap(find.text('Aún no lo ves'));
    await _settle(tester, 4);
    expect(find.text('Aún no lo ves'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Walt y Jesse')), findsOneWidget);
    // Lifting it marks nothing.
    expect(await store.movies.watch('tv:1396').first, isNull);

    await store.prefs.set('spoilers', 'off');
    appRouter.pop();
    await _settle(tester);
    appRouter.push('/pelicula/tv:1396');
    await _settle(tester);
    await tester.scrollUntilVisible(
      find.text('El gato está en la bolsa'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _settle(tester, 2);
    expect(find.text('Aún no lo ves'), findsNothing);
  });

  testWidgets('my services: where to watch says if it is on them', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    Future<void> dune() async {
      appRouter.push('/pelicula/tmdb:438631');
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text('ARRIENDO'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await _settle(tester, 2);
    }

    await dune();
    expect(find.text('Elige tus plataformas'), findsOneWidget);
    await store.prefs.set(
      'my_streamers',
      '[{"id":1899,"name":"Max","logo":null}]',
    );
    await _settle(tester, 2);
    expect(find.text('Lo tienes en Max'), findsOneWidget);
    await store.prefs.set(
      'my_streamers',
      '[{"id":8,"name":"Netflix","logo":null}]',
    );
    await _settle(tester, 2);
    expect(find.text('No está en tus plataformas'), findsOneWidget);
  });

  testWidgets('"What should I watch?" never repeats the same one twice', (
    tester,
  ) async {
    final at = DateTime(2026, 12, 1);
    Movie m(String t) => Movie(
      id: t,
      title: t,
      status: MovieStatus.porVer,
      addedAt: at,
      updatedAt: at,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TonightSheet(
            toSee: [m('Uno'), m('Dos'), m('Tres')],
            random: math.Random(7),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    String shown() => [
      'Uno',
      'Dos',
      'Tres',
    ].firstWhere((t) => find.text(t).evaluate().isNotEmpty);
    var last = shown();
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Otra'));
      await tester.pump(const Duration(milliseconds: 500));
      final now = shown();
      expect(now, isNot(last));
      last = now;
    }
  });

  testWidgets('Buscar in Sunny: hold a poster to keep it for later; what led '
      'somewhere comes back as a recent search', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    await tester.tap(find.text('Buscar').last);
    await _settle(tester);

    // Held: where to keep it, by the finger; Por ver, with a way back.
    await tester.longPress(find.text('Dune'));
    await _settle(tester, 4);
    expect(find.text('Ver ficha'), findsOneWidget);
    expect(find.text('Abandonada'), findsNothing, reason: 'not for new ones');
    await tester.tap(find.text('Por ver'));
    // The cover flies into its status before the moon goes.
    await _settle(tester, 8);
    expect(
      (await store.movies.watch('tmdb:438631').first)!.status,
      MovieStatus.porVer,
    );
    expect(find.text('«Dune» quedó en Por ver'), findsOneWidget);

    // Held again: it's kept, so the menu moves it.
    await tester.longPress(find.text('Dune'));
    await _settle(tester, 4);
    expect(find.text('Ver ficha'), findsOneWidget);
    expect(find.text('Abandonada'), findsOneWidget);
    await tester.tap(find.text('Vista'));
    await _settle(tester, 6);
    expect(
      (await store.movies.watch('tmdb:438631').first)!.status,
      MovieStatus.vista,
    );

    // A search that led to a title is kept.
    await tester.enterText(find.byType(TextField), 'chihiro');
    await _settle(tester, 8);
    await tester.tap(find.text('El viaje de Chihiro'));
    await _settle(tester);
    appRouter.pop(); // back from its ficha
    await _settle(tester);
    await tester.tap(find.byTooltip('Cerrar'));
    await _settle(tester);
    // The history, beside the filters: the title opened and the search.
    await tester.tap(find.byTooltip('Historial'));
    await _settle(tester);
    expect(find.text('LO QUE ABRISTE'), findsOneWidget);
    expect(find.text('El viaje de Chihiro'), findsWidgets);
    await tester.tap(find.text('chihiro'));
    await _settle(tester, 8);
    expect(find.text('El viaje de Chihiro'), findsOneWidget);
  });

  Future<MemoryStore> open(
    WidgetTester tester, {
    List<Override> extra = const [],
    Future<void> Function(MemoryStore)? before,
  }) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await before?.call(store);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...store.overrides, ...extra],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('Buscar').last);
    await _settle(tester);
    return store;
  }

  testWidgets('back from a ficha, its poster flies home and shines there, '
      'even kept in Biblioteca too', (tester) async {
    await open(tester);
    // Kept: Biblioteca, the tab behind, has its poster too.
    await tester.longPress(find.text('Dune'));
    await _settle(tester, 4);
    await tester.tap(find.text('La vi'));
    await _settle(tester, 30);
    // Seen there once, so it holds it while Buscar is in sight.
    await tester.tap(find.text('Biblioteca').last);
    await _settle(tester);
    await tester.tap(find.text('Buscar').last);
    await _settle(tester);
    await tester.tap(find.text('Dune'));
    await _settle(tester);
    expect(find.byType(MovieDetailScreen), findsOneWidget);

    bool shining() => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(LandingGlow),
            matching: find.byType(CustomPaint),
          ),
        )
        .any((p) => p.painter != null);
    expect(shining(), isFalse);
    appRouter.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byType(FittedBox).hitTestable(),
      findsWidgets,
      reason: 'the poster in flight',
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull, reason: 'one hero per tag');
    expect(find.byType(MovieDetailScreen), findsNothing);
    expect(shining(), isTrue, reason: 'landed, it shines');
    await _settle(tester, 14);
    expect(shining(), isFalse, reason: 'and lets go');
  });

  testWidgets('a title not yet kept opens its full page, and keeping it '
      'there turns the page into its own ficha', (tester) async {
    final store = await open(tester);
    await tester.longPress(find.text('Dune'));
    await _settle(tester, 4);
    await tester.tap(find.text('Ver ficha'));
    await _settle(tester);
    expect(find.byType(MovieDetailScreen), findsOneWidget);
    expect(find.byType(MovieSheet), findsNothing, reason: 'a page, no popup');
    expect(find.text('Quitar de tu cine'), findsNothing);
    expect(find.text('Abandonada'), findsNothing);

    await tester.tap(find.text('Por ver'));
    await _settle(tester, 8);
    expect(
      (await store.movies.watch('tmdb:438631').first)!.status,
      MovieStatus.porVer,
    );
    expect(find.text('Almacenando Solen'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Quitar de tu cine'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Quitar de tu cine'), findsOneWidget);
    // The notice leaves on its own.
    await _settle(tester, 60);
    expect(find.text('Almacenando Solen'), findsNothing);
  });

  testWidgets('Buscar por persona: Zendaya, and her titles with her role', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.bySemanticsLabel('Personas'));
    await _settle(tester);
    expect(find.text('PERSONAS POPULARES'), findsOneWidget);
    expect(find.text('Explorar por género'.toUpperCase()), findsNothing);

    await tester.enterText(find.byType(TextField), 'zendaya');
    await _settle(tester, 8);
    // Its whole name, what they do, and what they're known for.
    expect(find.text('Actuación'), findsOneWidget);
    expect(find.textContaining('Dune', findRichText: true), findsWidgets);
    await tester.tap(find.text('Zendaya'));
    await _settle(tester);
    expect(find.byType(PersonScreen), findsOneWidget);
    expect(find.text('SUS TÍTULOS'), findsOneWidget);
    expect(find.text('1 título'), findsOneWidget);
    expect(find.text('2021 · Chani'), findsOneWidget);

    // Nobody by that name.
    Navigator.of(tester.element(find.byType(PersonScreen))).pop();
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'nadie');
    await _settle(tester, 8);
    expect(find.text('Nadie llamado «nadie»'), findsOneWidget);
  });

  testWidgets('"nolan" in Todo: only titles, first; the person under '
      'Personas, and a director is a tap away from their titles', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'nolan');
    await _settle(tester, 8);
    expect(find.text('PERSONAS'), findsNothing);
    expect(find.text('Christopher Nolan'), findsNothing);
    expect(find.text('Interestelar'), findsOneWidget);
    // People have their own kind.
    await tester.tap(find.bySemanticsLabel('Personas'));
    await _settle(tester, 6);
    await tester.tap(find.text('Christopher Nolan'));
    await _settle(tester);
    expect(find.byType(PersonScreen), findsOneWidget);
    expect(find.text('2014 · Dirección'), findsOneWidget);
    Navigator.of(tester.element(find.byType(PersonScreen))).pop();
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Todo'));
    await _settle(tester, 6);

    // From a movie's sheet, its director's name.
    await tester.tap(find.text('Interestelar'));
    await _settle(tester);
    expect(find.text('Dirigida por '), findsOneWidget);
    await tester.tap(find.text('Christopher Nolan').last);
    await _settle(tester);
    expect(find.byType(PersonScreen), findsOneWidget);
  });

  testWidgets('the keyboard stays down once the filters show results', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'dune');
    await _settle(tester, 4);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.bySemanticsLabel(RegExp('^Filtros')));
    await _settle(tester);
    await tester.tap(find.text('Comedia'));
    await _settle(tester, 4);
    await tester.tap(find.text('Ver resultados'));
    await _settle(tester);
    expect(tester.testTextInput.isVisible, isFalse);
    // The words stay.
    expect(find.text('dune'), findsOneWidget);
  });

  testWidgets('a genre, from the filters; series only offer their genres', (
    tester,
  ) async {
    await open(tester);
    // Not on the page itself: in the filters.
    expect(find.text('Comedia'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Filtros'));
    await _settle(tester);
    await tester.tap(find.text('Comedia'));
    await _settle(tester, 4);
    await tester.tap(find.text('Ver resultados'));
    await _settle(tester);
    expect(find.text('COMEDIA'), findsOneWidget);
    expect(find.text('Parásitos'), findsOneWidget);
    expect(find.text('Dune'), findsNothing);

    // Series: no Terror in TMDB's series genres.
    await tester.tap(find.bySemanticsLabel('Series'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Filtros')));
    await _settle(tester);
    // Comedia is a series genre too (picked, and as its pill behind).
    expect(find.text('Comedia'), findsWidgets);
    expect(find.text('Terror'), findsNothing);
    await tester.tap(find.text('Ver resultados'));
    await _settle(tester);
    await tester.tap(find.text('Quitar género'));
    await _settle(tester);
    expect(find.text('ESTA SEMANA'), findsOneWidget);
    expect(find.text('Breaking Bad'), findsOneWidget);
  });

  testWidgets('what I already have can stay out of Buscar', (tester) async {
    await open(
      tester,
      before: (store) async {
        await store.prefs.set('search_hide_owned', 'on');
        await store.movies.save(
          Movie.fromResult(
            DemoMovieSearch.movies.first,
            status: MovieStatus.porVer,
            now: DateTime(2026),
          ),
        );
      },
    );
    expect(find.text('Dune'), findsNothing);
    expect(find.text('1 que ya tienes está oculta'), findsOneWidget);
    expect(find.text('Interestelar'), findsOneWidget);
  });

  testWidgets('ver más: the next page comes as the end nears', (tester) async {
    final pages = _Pages();
    await open(
      tester,
      extra: [movieSearchServiceProvider.overrideWithValue(pages)],
    );
    expect(pages.asked, [1]);
    expect(find.text('Película 1'), findsOneWidget);
    final vertical = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Película 13'),
      400,
      scrollable: vertical,
    );
    await _settle(tester, 4);
    expect(pages.asked, [1, 2]);
    await tester.scrollUntilVisible(
      find.text('Eso es todo'),
      400,
      scrollable: vertical,
    );
    await _settle(tester, 4);
    expect(pages.asked, [1, 2, 3]);
    expect(find.text('Película 50'), findsOneWidget);
  });
}

/// This week's, in three pages (20, 20, 10), one repeated across pages.
class _Pages extends DemoMovieSearch {
  _Pages();

  final asked = <int>[];

  @override
  Future<ResultPage<MovieResult>> trending({bool? series, int page = 1}) async {
    asked.add(page);
    final from = (page - 1) * 20 + 1;
    final to = page == 3 ? 50 : from + 19;
    return ResultPage(
      [
        // The last of the page before shows up again: shown once.
        if (page > 1) MovieResult(id: from - 1, title: 'Película ${from - 1}'),
        for (var i = from; i <= to; i++)
          MovieResult(id: i, title: 'Película $i'),
      ],
      page: page,
      totalPages: 3,
    );
  }
}

/// The movie page's own scroll (not a carousel inside it).
Finder _page() => find
    .descendant(
      of: find.byType(MovieDetailScreen),
      matching: find.byType(Scrollable),
    )
    .first;
