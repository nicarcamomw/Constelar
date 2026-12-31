import 'dart:async';

import 'package:constelar/presentation/widgets/glow.dart' show GlowText;
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/presentation/screens/sunny/movies/person_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart'
    show clockProvider;
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_detail_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_rows.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_visuals.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_sheets.dart';
import 'package:constelar/presentation/screens/sunny/movies/tonight_sheet.dart';
import 'package:constelar/presentation/widgets/glass/status_bar.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/hero_flight.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/titled.dart';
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
      expect(titled('Tu cine está vacío'), findsOneWidget);

      // Buscar: this week's movies (the demo catalog in tests).
      await tester.tap(titled('Buscar'));
      await _settle(tester);
      expect(titled('ESTA SEMANA'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'chihiro');
      await _settle(tester, 8);
      expect(titled('El viaje de Chihiro'), findsOneWidget);

      // A result opens its full ficha, not a sheet.
      await tester.tap(titled('El viaje de Chihiro'));
      await _settle(tester);
      expect(find.byType(MovieDetailScreen), findsOneWidget);
      expect(find.byType(MovieSheet), findsNothing);
      expect(titled('Dirigida por '), findsOneWidget);
      expect(titled('Hayao Miyazaki'), findsOneWidget);
      // The bar says what it'll be once kept: "Vista", not "La vi".
      expect(
        find.descendant(of: find.byType(StatusBar), matching: titled('La vi')),
        findsNothing,
      );
      await tester.tap(
        find.descendant(of: find.byType(StatusBar), matching: titled('Vista')),
      );
      await _settle(tester);

      final saved = (await store.movies.watch('tmdb:129').first)!;
      expect(saved.status, MovieStatus.vista);
      expect(saved.viewings, hasLength(1));
      expect(saved.runtime, 125);

      // The same page, now its own: rate it four suns.
      expect(find.byType(MovieDetailScreen), findsOneWidget);
      // Under the big poster: scroll down to it.
      await tester.scrollUntilVisible(
        titled('La viste una vez'),
        200,
        scrollable: _page(),
      );
      expect(titled('La viste una vez'), findsOneWidget);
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
      expect(
        find.bySemanticsLabel(RegExp(r'^1 Vistas · .+ Horas · 0 Por ver$')),
        findsOneWidget,
      );

      // The library's numbers open the cinema in numbers.
      appRouter.go('/biblioteca');
      await _settle(tester);
      await tester.tap(titled('Ver estadísticas'));
      await _settle(tester, 20);
      expect(titled('Tu cine en números'), findsOneWidget);
      expect(titled('película vista'), findsOneWidget);
      await tester.scrollUntilVisible(
        titled('Hayao Miyazaki'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(titled('Hayao Miyazaki'), findsOneWidget);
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
    expect(find.text('SOLEN ACUMULADO'), findsOneWidget);
    expect(find.widgetWithText(GlowText, '0'), findsOneWidget);

    await tester.tap(titled('Buscar'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Series'));
    await _settle(tester, 4);
    await toSearchList(tester);
    expect(titled('Dune'), findsNothing, reason: 'only series');
    // A series under its poster: its year and how many episodes it has.
    expect(find.text('2008 · 62 caps.'), findsOneWidget);
    await tester.tap(titled('Breaking Bad'));
    await _settle(tester);
    expect(titled('Creada por '), findsOneWidget);
    expect(titled('Vince Gilligan'), findsOneWidget);
    await tester.tap(titled('Viendo'));
    await _settle(tester);
    final saved = (await store.movies.watch('tv:1396').first)!;
    expect(saved.isSeries, isTrue);
    expect(saved.status, MovieStatus.viendo);
    expect(saved.episodes, 62);

    appRouter.push('/pelicula/${Uri.encodeComponent(saved.id)}');
    await _settle(tester);
    await tester.scrollUntilVisible(
      titled('0 de 62 episodios'),
      200,
      scrollable: _page(),
    );
    expect(titled('0 de 62 episodios'), findsOneWidget);
    // In the middle of the screen, clear of its bars.
    await Scrollable.ensureVisible(
      tester.element(titled('+1 episodio')),
      alignment: 0.5,
    );
    await _settle(tester, 4);
    await tester.tap(titled('+1 episodio'));
    await _settle(tester, 4);
    await tester.tap(titled('+1 episodio'));
    await _settle(tester, 4);
    expect(titled('2 de 62 episodios'), findsOneWidget);
    expect((await store.movies.watch('tv:1396').first)!.episodesSeen, 2);

    // Its seasons, the current one open: episodes with their names. A tap
    // marks up to there; tapping a seen one unmarks from it.
    Future<void> tapText(String text) async {
      // In the middle of the screen, clear of the back button on top.
      await Scrollable.ensureVisible(
        tester.element(titled(text)),
        alignment: 0.5,
      );
      await _settle(tester, 2);
      await tester.tap(titled(text));
      // Another season fades in over the last: done by then.
      await _settle(tester, 6);
    }

    Future<int> seen() async =>
        (await store.movies.watch('tv:1396').first)!.episodesSeen;

    await tester.scrollUntilVisible(
      titled('Piloto'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(titled('TEMPORADAS'), findsOneWidget);
    expect(titled('T5'), findsOneWidget);
    expect(titled('El gato está en la bolsa'), findsOneWidget);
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
    // Solen keeps the most ever seen (10 episodes, back to 2 later): 480.
    // Those hours completed the week's Travesía, too: 175 more.
    expect(find.widgetWithText(GlowText, '655'), findsOneWidget);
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
    await tester.tap(titled('Buscar'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Series'));
    await _settle(tester, 4);
    await toSearchList(tester);
    await tester.tap(titled('Breaking Bad'));
    await _settle(tester);
    await tester.scrollUntilVisible(
      titled('Episodio 4'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(titled('Episodio 4')),
      alignment: 0.5,
    );
    await _settle(tester, 2);
    expect(await store.movies.watch('tv:1396').first, isNull);
    await tester.tap(titled('Episodio 4'));
    await _settle(tester, 4);
    final kept = (await store.movies.watch('tv:1396').first)!;
    expect(kept.status, MovieStatus.viendo);
    expect(kept.episodesSeen, 4);
    expect(titled('Guardada en Viendo'), findsOneWidget);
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
      titled('El gato está en la bolsa'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(
      tester.element(titled('El gato está en la bolsa')),
      alignment: 0.5,
    );
    await _settle(tester, 2);
    // The first episode tells only the premise; the second waits.
    expect(titled('Aún no lo ves'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Walt y Jesse')),
      findsNothing,
      reason: 'a veiled summary is not read aloud either',
    );
    await tester.tap(titled('Aún no lo ves'));
    await _settle(tester, 4);
    expect(titled('Aún no lo ves'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Walt y Jesse')), findsOneWidget);
    // Lifting it marks nothing.
    expect(await store.movies.watch('tv:1396').first, isNull);

    await store.prefs.set('spoilers', 'off');
    appRouter.pop();
    await _settle(tester);
    appRouter.push('/pelicula/tv:1396');
    await _settle(tester);
    await tester.scrollUntilVisible(
      titled('El gato está en la bolsa'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _settle(tester, 2);
    expect(titled('Aún no lo ves'), findsNothing);
  });

  testWidgets('the next episode to see is never veiled: marking the first '
      'clears the second', (tester) async {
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
    final second = titled('El gato está en la bolsa');
    await tester.scrollUntilVisible(
      second,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(second), alignment: 0.5);
    await _settle(tester, 2);
    expect(find.bySemanticsLabel(RegExp('Walt y Jesse')), findsNothing);
    await tester.tap(titled('E1'));
    await _settle(tester, 6);
    expect((await store.movies.watch('tv:1396').first)?.episodesSeen, 1);
    expect(titled('Aún no lo ves'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Walt y Jesse')), findsOneWidget);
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
        titled('ARRIENDO'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await _settle(tester, 2);
    }

    await dune();
    expect(titled('Elige tus plataformas'), findsOneWidget);
    await store.prefs.set(
      'my_streamers',
      '[{"id":1899,"name":"Max","logo":null}]',
    );
    await _settle(tester, 2);
    expect(titled('Lo tienes en Max'), findsOneWidget);
    await store.prefs.set(
      'my_streamers',
      '[{"id":8,"name":"Netflix","logo":null}]',
    );
    await _settle(tester, 2);
    expect(titled('No está en tus plataformas'), findsOneWidget);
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
    ].firstWhere((t) => titled(t).evaluate().isNotEmpty);
    var last = shown();
    for (var i = 0; i < 5; i++) {
      await tester.tap(titled('Otra'));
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
    await meetTheFirstOfSunny(store);
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    await tester.tap(titled('Buscar').last);
    await _settle(tester);

    await toSearchList(tester);
    // Held: where to keep it, by the finger; Por ver, with a way back.
    await tester.longPress(titled('Dune'));
    await _settle(tester, 4);
    expect(titled('Ver ficha'), findsOneWidget);
    expect(titled('Abandonada'), findsNothing, reason: 'not for new ones');
    await tester.tap(titled('Por ver'));
    // The cover flies into its status before the moon goes.
    await _settle(tester, 8);
    expect(
      (await store.movies.watch('tmdb:438631').first)!.status,
      MovieStatus.porVer,
    );
    expect(titled('«Dune» quedó en Por ver'), findsOneWidget);

    // Held again: it's kept, so the menu moves it.
    await tester.longPress(titled('Dune'));
    await _settle(tester, 4);
    expect(titled('Ver ficha'), findsOneWidget);
    expect(titled('Abandonada'), findsOneWidget);
    await tester.tap(titled('Vista'));
    await _settle(tester, 6);
    expect(
      (await store.movies.watch('tmdb:438631').first)!.status,
      MovieStatus.vista,
    );

    // A search that led to a title is kept.
    await tester.enterText(find.byType(TextField), 'chihiro');
    await _settle(tester, 8);
    await tester.tap(titled('El viaje de Chihiro'));
    await _settle(tester);
    appRouter.pop(); // back from its ficha
    await _settle(tester);
    await tester.tap(find.byTooltip('Cerrar'));
    await _settle(tester);
    // The history, beside the filters: the title opened and the search.
    await tester.tap(find.byTooltip('Historial'));
    await _settle(tester);
    expect(titled('LO QUE ABRISTE'), findsOneWidget);
    expect(titled('El viaje de Chihiro'), findsWidgets);
    await tester.tap(titled('chihiro'));
    await _settle(tester, 8);
    expect(titled('El viaje de Chihiro'), findsOneWidget);
  });

  Future<MemoryStore> open(
    WidgetTester tester, {
    List<Override> extra = const [],
    Future<void> Function(MemoryStore)? before,
    bool list = true,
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
    await tester.tap(titled('Buscar').last);
    await _settle(tester);
    if (list) await toSearchList(tester);
    return store;
  }

  testWidgets('back from a ficha, its poster flies home and shines there, '
      'even kept in Biblioteca too', (tester) async {
    await open(tester);
    // Kept: Biblioteca, the tab behind, has its poster too.
    await tester.longPress(titled('Dune'));
    await _settle(tester, 4);
    await tester.tap(find.text('La vi'));
    await _settle(tester, 30);
    // Seen there once, so it holds it while Buscar is in sight.
    await tester.tap(find.text('Biblioteca').last);
    await _settle(tester);
    await tester.tap(find.text('Buscar').last);
    await _settle(tester);
    await tester.tap(titled('Dune'));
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

  testWidgets('a movie shows its saga: this one ringed among the rest, how '
      'many are seen, and each a tap away', (tester) async {
    final store = await open(
      tester,
      before: (store) async {
        await meetTheFirstOfSunny(store);
        await store.movies.save(
          Movie.fromResult(
            DemoMovieSearch.movies.first,
            status: MovieStatus.vista,
            now: DateTime(2026, 12, 1),
          ),
        );
      },
      extra: [clockProvider.overrideWithValue(() => DateTime(2025, 6, 1))],
    );
    await tester.tap(titled('Dune'));
    await _settle(tester);
    final page = find
        .descendant(
          of: find.byType(MovieDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('SAGA DUNE'),
      300,
      scrollable: page,
    );
    await _settle(tester);
    // The third isn't out yet: it doesn't count.
    expect(find.text('1 de 2 vistas'), findsOneWidget);
    expect(find.text('Esta película'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);
    await tester.ensureVisible(find.text('2024'));
    await _settle(tester, 4);
    await tester.tap(find.text('Dune: Parte dos').last);
    await _settle(tester);
    expect(tester.takeException(), isNull, reason: 'one hero per tag');
    final next = find.byType(MovieDetailScreen).last;
    expect(tester.widget<MovieDetailScreen>(next).id, 'tmdb:693134');
    expect(await store.movies.watch('tmdb:693134').first, isNull);
  });

  testWidgets('a saga within a universe: a row each, the shared posters with '
      'one flight, and none for a universe that adds nothing', (tester) async {
    await open(
      tester,
      extra: [
        movieSearchServiceProvider.overrideWithValue(const _Universes()),
        clockProvider.overrideWithValue(() => DateTime(2025, 6, 1)),
      ],
    );
    await tester.tap(titled('Dune'));
    await _settle(tester);
    final page = find
        .descendant(
          of: find.byType(MovieDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('UNIVERSO DUNE'),
      300,
      scrollable: page,
    );
    await _settle(tester);
    expect(find.text('LO MISMO'), findsNothing);
    expect(find.text('Fase 1 · 2024'), findsOneWidget);
    expect(find.text('0 de 3 vistas'), findsOneWidget);
    // The next one, from the universe's row: also in the saga over it.
    final again = find.descendant(
      of: find.byType(SagaRow).at(1),
      matching: find.text('Dune: Parte dos'),
    );
    await tester.ensureVisible(again.first);
    await _settle(tester, 4);
    await tester.tap(again.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull, reason: 'one hero per tag');
    await _settle(tester);
    expect(find.byType(MovieDetailScreen), findsOneWidget);
    appRouter.pop();
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await _settle(tester, 2);
  });

  testWidgets('a title not yet kept opens its full page, and keeping it '
      'there turns the page into its own ficha', (tester) async {
    final store = await open(tester);
    await tester.longPress(titled('Dune'));
    await _settle(tester, 4);
    await tester.tap(titled('Ver ficha'));
    await _settle(tester);
    expect(find.byType(MovieDetailScreen), findsOneWidget);
    expect(find.byType(MovieSheet), findsNothing, reason: 'a page, no popup');
    expect(titled('Quitar de Por ver'), findsNothing);
    expect(titled('Abandonada'), findsNothing);

    await tester.tap(titled('Por ver'));
    await _settle(tester, 8);
    expect(
      (await store.movies.watch('tmdb:438631').first)!.status,
      MovieStatus.porVer,
    );
    // The page itself says it: no notice over its way back.
    expect(titled('Almacenando Solen'), findsNothing);
    // Kept: under the status, the way out of its section.
    expect(titled('Quitar de Por ver'), findsOneWidget);
  });

  testWidgets('how many episodes are seen, written in a sheet', (tester) async {
    final at = DateTime(2026, 11, 20);
    final store = await open(
      tester,
      before: (s) => s.movies.save(
        Movie(
          id: 'x',
          title: 'Una serie',
          isSeries: true,
          episodes: 20,
          episodesSeen: 3,
          status: MovieStatus.viendo,
          addedAt: at,
          updatedAt: at,
        ),
      ),
    );
    unawaited(appRouter.push('/pelicula/x'));
    await _settle(tester);
    final count = find.textContaining('de 20 episodios');
    await tester.scrollUntilVisible(
      count,
      200,
      scrollable: find
          .descendant(
            of: find.byType(MovieDetailScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _settle(tester);
    await tester.tap(count);
    await _settle(tester);
    expect(find.text('/ 20'), findsOneWidget);
    // Letters don't go in, and with no number it waits instead of closing as
    // if it had saved.
    await tester.enterText(find.byType(TextField).last, 'ocho');
    await tester.pump();
    await tester.tap(find.text('Guardar'), warnIfMissed: false);
    await _settle(tester);
    expect(find.text('/ 20'), findsOneWidget);
    expect((await store.movies.watch('x').first)!.episodesSeen, 3);
    await tester.enterText(find.byType(TextField).last, '8');
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await _settle(tester);
    expect((await store.movies.watch('x').first)!.episodesSeen, 8);
    expect(tester.takeException(), isNull);
    await _settle(tester, 2);
  });

  testWidgets('"Quitar de" under the status retires a title: the page '
      'stays, clean, and the undo brings it back', (tester) async {
    final store = await open(tester);
    await tester.longPress(titled('Dune'));
    await _settle(tester, 4);
    await tester.tap(titled('Ver ficha'));
    await _settle(tester);
    await tester.tap(titled('Por ver'));
    await _settle(tester, 30);
    await tester.tap(titled('Quitar de Por ver'));
    await _settle(tester, 8);
    expect(await store.movies.watch('tmdb:438631').first, isNull);
    expect(find.byType(MovieDetailScreen), findsOneWidget, reason: 'stays');
    expect(titled('Quitar de Por ver'), findsNothing);
    expect(titled('Abandonada'), findsNothing, reason: 'clean again');
    await tester.tap(titled('Deshacer'));
    await _settle(tester, 8);
    expect(
      (await store.movies.watch('tmdb:438631').first)!.status,
      MovieStatus.porVer,
    );
    expect(titled('Quitar de Por ver'), findsOneWidget);
    await _settle(tester, 60);
  });

  testWidgets('Buscar por persona: Zendaya, and her titles with her role', (
    tester,
  ) async {
    await open(tester, list: false);
    await tester.tap(find.bySemanticsLabel('Personas'));
    await _settle(tester);
    expect(titled('PERSONAS POPULARES'), findsOneWidget);
    expect(titled('Explorar por género'.toUpperCase()), findsNothing);

    await tester.enterText(find.byType(TextField), 'zendaya');
    await _settle(tester, 8);
    // Its whole name, what they do, and what they're known for.
    expect(titled('Actuación'), findsOneWidget);
    expect(find.textContaining('Dune', findRichText: true), findsWidgets);
    await tester.tap(titled('Zendaya'));
    await _settle(tester);
    expect(find.byType(PersonScreen), findsOneWidget);
    expect(titled('SUS TÍTULOS'), findsOneWidget);
    expect(titled('1 título'), findsOneWidget);
    expect(titled('2021 · Chani'), findsOneWidget);

    // Nobody by that name.
    Navigator.of(tester.element(find.byType(PersonScreen))).pop();
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'nadie');
    await _settle(tester, 8);
    expect(titled('Nadie llamado «nadie»'), findsOneWidget);
  });

  testWidgets('"nolan" in Todo: only titles, first; the person under '
      'Personas, and a director is a tap away from their titles', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'nolan');
    await _settle(tester, 8);
    expect(titled('PERSONAS'), findsNothing);
    expect(titled('Christopher Nolan'), findsNothing);
    expect(titled('Interestelar'), findsOneWidget);
    // No name under the poster (without a picture it's in it, only there):
    // its year and its length.
    expect(
      find.descendant(
        of: find.byType(MoviePoster),
        matching: find.text('Interestelar'),
      ),
      findsOneWidget,
    );
    expect(find.text('Interestelar'), findsOneWidget);
    expect(find.text('2014 · 2h 49m'), findsOneWidget);
    // People have their own kind.
    await tester.tap(find.bySemanticsLabel('Personas'));
    await _settle(tester, 6);
    await tester.tap(titled('Christopher Nolan'));
    await _settle(tester);
    expect(find.byType(PersonScreen), findsOneWidget);
    expect(titled('2014 · Dirección'), findsOneWidget);
    Navigator.of(tester.element(find.byType(PersonScreen))).pop();
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('Todo'));
    await _settle(tester, 6);

    // From a movie's sheet, its director's name.
    await tester.tap(titled('Interestelar'));
    await _settle(tester);
    expect(titled('Dirigida por '), findsOneWidget);
    await tester.tap(titled('Christopher Nolan').last);
    await _settle(tester);
    expect(find.byType(PersonScreen), findsOneWidget);
  });

  testWidgets('the keyboard stays down once the filters show results', (
    tester,
  ) async {
    await open(tester, list: false);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'dune');
    await _settle(tester, 4);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.bySemanticsLabel(RegExp('^Filtros')));
    await _settle(tester);
    await tester.tap(titled('Comedia'));
    await _settle(tester, 4);
    await tester.tap(showButton);
    await _settle(tester);
    expect(tester.testTextInput.isVisible, isFalse);
    // The words stay.
    expect(find.text('dune'), findsOneWidget);
  });

  testWidgets('a genre, from the filters; series only offer their genres', (
    tester,
  ) async {
    await open(tester, list: false);
    await tester.tap(find.bySemanticsLabel('Filtros'));
    await _settle(tester);
    await tester.tap(titled('Comedia').last);
    await _settle(tester, 4);
    await tester.tap(showButton);
    await _settle(tester);
    expect(titled('COMEDIA'), findsOneWidget);
    expect(titled('Parásitos'), findsOneWidget);
    expect(titled('Dune'), findsNothing);

    // Series: no Terror in TMDB's series genres.
    await tester.tap(find.bySemanticsLabel('Series'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Filtros')));
    await _settle(tester);
    // Comedia is a series genre too (picked, and as its pill behind).
    expect(titled('Comedia'), findsWidgets);
    expect(titled('Terror'), findsNothing);
    await tester.tap(showButton);
    await _settle(tester);
    await tester.tap(titled('Quitar género'));
    await _settle(tester);
    await toSearchList(tester);
    expect(titled('ESTA SEMANA'), findsOneWidget);
    expect(titled('Breaking Bad'), findsOneWidget);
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
    expect(titled('Dune'), findsNothing);
    expect(titled('1 que ya tienes está oculta'), findsOneWidget);
    expect(titled('Interestelar'), findsOneWidget);
  });

  testWidgets('ver más: the next page comes as the end nears', (tester) async {
    final pages = _Pages();
    await open(
      tester,
      list: false,
      extra: [movieSearchServiceProvider.overrideWithValue(pages)],
    );
    expect(pages.asked, [1]);
    final vertical = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      titled('Película 13'),
      400,
      scrollable: vertical,
    );
    await _settle(tester, 4);
    expect(pages.asked, [1, 2]);
    await tester.scrollUntilVisible(
      titled('Eso es todo'),
      400,
      scrollable: vertical,
    );
    await _settle(tester, 4);
    expect(pages.asked, [1, 2, 3]);
    expect(titled('Película 50'), findsOneWidget);
  });
}

/// This week's, in three pages (20, 20, 10), one repeated across pages.
/// Dune in a universe that adds an older one, and in another that adds none.
class _Universes extends DemoMovieSearch {
  const _Universes();

  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) async {
    final m = await super.movie(tmdbId, series: series);
    return m == null || m.sagas.isEmpty
        ? m
        : MovieResult(
            id: m.id,
            title: m.title,
            year: m.year,
            sagas: [
              ...m.sagas,
              const MovieSaga(id: 'universo', name: 'Universo Dune'),
              const MovieSaga(id: 'igual', name: 'Lo mismo'),
            ],
          );
  }

  @override
  Future<List<MovieResult>> saga(String id) async {
    final own = await super.saga('726871');
    return switch (id) {
      'universo' => [
        const MovieResult(id: 841, title: 'Dune (1984)', year: 1984),
        for (final m in own)
          MovieResult(id: m.id, title: m.title, year: m.year, phase: 1),
      ],
      _ => own,
    };
  }
}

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
