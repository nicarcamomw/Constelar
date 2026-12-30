import 'package:constelar/domain/catalog/platform_family.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart'
    show ResultTile;
import 'package:constelar/presentation/screens/sunny/movies/movie_grid.dart'
    show MovieTile;
import 'package:constelar/presentation/state/aside_providers.dart';
import 'package:constelar/presentation/state/explore_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/explore/aside_list.dart';
import 'package:constelar/presentation/widgets/explore/explore_parts.dart';
import 'package:constelar/presentation/widgets/explore/explore_shapes.dart';
import 'package:constelar/presentation/widgets/explore/surprise.dart';
import 'package:constelar/presentation/widgets/search/refine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/titled.dart' show toSearchList;
import '../helpers/catalog.dart';
import '../helpers/explore_page.dart';

/// One of the buttons at the top, by its mark.
Finder _button(IconData icon) => find.descendant(
  of: find.byWidgetPredicate((w) => w is KindSwitch),
  matching: find.byIcon(icon),
);

Future<void> _lens(WidgetTester tester, IconData icon) async {
  await tester.tap(_button(icon));
  await settle(tester, 25);
}

/// Holds [what] and says it isn't of interest.
Future<void> _putAside(WidgetTester tester, Finder what) async {
  await tester.longPress(what);
  await settle(tester, 6);
  await tester.tap(find.byIcon(asideIcon).last);
  await settle(tester, 20);
}

const _big = Size(3000, 5200);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('sunny: each button leaves only its own, none twice', (
    tester,
  ) async {
    await openExplore(tester, 'sunny', size: _big);
    final all = titlesShown(tester);
    List<MovieResult> tiles() => [
      for (final w in tester.widgetList<MovieTile>(find.byType(MovieTile)))
        w.result,
    ];

    Future<void> only(
      IconData icon,
      bool Function(MovieResult) shows,
      List<String> rows,
      List<String> notRows,
    ) async {
      await _lens(tester, icon);
      expect(tiles().length, greaterThan(40));
      expect([
        for (final r in tiles())
          if (!shows(r)) r.title,
      ], isEmpty);
      final titles = titlesShown(tester);
      expect(titles.toSet(), hasLength(titles.length));
      for (final id in rows) {
        expect(rowOf(id), findsOneWidget, reason: id);
        expect(inRow(id, find.byType(ExploreShelf)), findsOne, reason: id);
      }
      for (final id in notRows) {
        expect(rowOf(id), findsNothing, reason: id);
      }
      expect(find.byType(ExploreHeroCard), findsWidgets);
    }

    await only(
      Icons.movie_rounded,
      (r) => !r.isSeries,
      ['movies/top', 'movies/movies', 'movies/cartoons', 'movies/classics'],
      ['movies/series', 'movies'],
    );
    await only(
      Icons.live_tv_rounded,
      (r) => r.isSeries,
      ['series/top', 'series/series', 'series/upcoming', 'series/streamer:0'],
      ['series/movies', 'series/cartoons', 'series/liked:900'],
    );
    await only(
      Icons.castle_rounded,
      (r) => r.genres.contains('animacion') || r.title.startsWith('week'),
      ['cartoons/cartoons', 'cartoons/cartoonSeries', 'cartoons/decade'],
      ['cartoons/top', 'cartoons/movies'],
    );
    await _lens(tester, Icons.auto_awesome_mosaic_rounded);
    expect(titlesShown(tester), all);
    await closeExplore(tester);
  });

  testWidgets('tsuki: one of their consoles, and only its worlds; that '
      'console gone, all of them again', (tester) async {
    final c = await openExplore(tester, 'tsuki', size: _big);
    final all = titlesShown(tester);
    // Theirs, and no others.
    final items = tester
        .widget<KindSwitch<PlatformFamily?>>(
          find.byType(KindSwitch<PlatformFamily?>),
        )
        .items;
    expect([for (final i in items) i.value], [null, PlatformFamily.nintendo]);

    c.read(tsukiLensProvider.notifier).set(PlatformFamily.nintendo);
    await settle(tester, 25);
    final shown = [
      for (final w in tester.widgetList<ResultTile>(find.byType(ResultTile)))
        w.result,
    ];
    expect(shown.length, greaterThan(40));
    expect(shown.expand((r) => r.platforms).toSet(), {'Switch'});
    expect(find.text('Top 10 en Switch'), findsOneWidget);
    expect(find.text('Un mundo de Switch elegido para ti'), findsOneWidget);
    expect(rowOf('nintendo/family:nintendo'), findsNothing);

    // "Ver todo" goes on with it.
    await tester.tap(
      inRow('nintendo/decade', find.textContaining('Ver todo')).first,
    );
    await settle(tester);
    expect(c.read(gameFiltersProvider).families, {PlatformFamily.nintendo});
    expect(c.read(gameFiltersProvider).sort, GameSort.rating);
    appRouter.go('/explorar');
    await settle(tester);

    c.read(tsukiLensProvider.notifier).set(null);
    await settle(tester, 25);
    expect(titlesShown(tester), all);
    await closeExplore(tester);
  });

  testWidgets('pulled down with a button on: the ranking stays, the large '
      'cards change', (tester) async {
    final movies = RichMovies();
    await openExplore(tester, 'sunny', movies: movies);
    await _lens(tester, Icons.movie_rounded);
    String featured() => tester
        .widget<ExploreHeroCard>(find.byType(ExploreHeroCard).first)
        .title;
    final was = featured();
    movies.asked.clear();
    await tester.timedDrag(
      find.byType(SurpriseDoor),
      const Offset(0, 220),
      const Duration(milliseconds: 300),
    );
    await settle(tester, 30);
    expect(featured(), isNot(was));
    expect(movies.asked, contains('film p3'));
    expect(movies.asked, isNot(contains('film p1')));
    await closeExplore(tester);
  });

  for (final world in Ambiente.values) {
    final name = world.name;
    final sunny = world == Ambiente.sunny;
    final tile = sunny ? MovieTile : ResultTile;
    String titleOf(WidgetTester tester, Finder f) => switch (tester.widget(f)) {
      MovieTile(:final MovieResult result) => result.title,
      ResultTile(:final GameResult result) => result.name,
      ExploreHeroCard(:final title) => title,
      _ => throw StateError('not a title'),
    };

    testWidgets('$name: "No me interesa" takes it off its row at once, and '
        'undone it\'s back in its place', (tester) async {
      final c = await openExplore(tester, name, size: const Size(412, 2600));
      Finder at(int i) => inRow('top', find.byType(tile)).at(i);
      final first = titleOf(tester, at(0)), second = titleOf(tester, at(1));
      await tester.longPress(at(0));
      await settle(tester, 6);
      await tester.tap(find.byIcon(asideIcon).last);
      // Moving up into its place, not there at once.
      double? before;
      var moved = false;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 32));
        final f = find.byWidgetPredicate(
          (w) =>
              (w is MovieTile && w.result.title == second) ||
              (w is ResultTile && w.result.name == second),
        );
        final x = tester.getTopLeft(f.first).dx;
        moved |= before != null && x < before && x > 30;
        before = x;
      }
      expect(moved, isTrue);
      await settle(tester);
      expect(titleOf(tester, at(0)), second);
      expect(titlesShown(tester), isNot(contains(first)));
      // Its number stays its own.
      expect(
        tester
            .widget<RankedTile>(inRow('top', find.byType(RankedTile)).first)
            .rank,
        2,
      );
      expect(c.read(asideProvider(world)).titles.single.title, first);

      expect(find.text('No te lo mostraré más'), findsOneWidget);
      await tester.tap(find.text('Deshacer'));
      await settle(tester, 20);
      expect(titleOf(tester, at(0)), first);
      expect(c.read(asideProvider(world)).titles, isEmpty);
      await closeExplore(tester);
    });

    testWidgets('$name: a large card put aside gives way to the next; from '
        'the list at the foot it comes back', (tester) async {
      final c = await openExplore(tester, name, size: const Size(412, 5200));
      expect(find.byIcon(asideIcon), findsNothing);
      final card = find.byType(ExploreHeroCard);
      final gone = titleOf(tester, card.first);
      final next = titleOf(tester, card.at(1));
      await _putAside(tester, card.first);
      expect(titleOf(tester, card.first), next);
      expect(titlesShown(tester), isNot(contains(gone)));

      // Away and back, and asked again: still not there.
      appRouter.go('/inicio');
      await settle(tester);
      appRouter.go('/explorar');
      await settle(tester, 25);
      expect(titlesShown(tester), isNot(contains(gone)));

      await settle(tester, 40);
      await tester.tap(find.text('Lo que no te interesa · 1'));
      await settle(tester);
      await tester.tap(find.text(gone));
      await settle(tester);
      expect(find.textContaining('No hay nada aquí'), findsOneWidget);
      expect(c.read(asideProvider(world)).titles, isEmpty);
      await tester.tapAt(const Offset(200, 40));
      await settle(tester);
      expect(find.byIcon(asideIcon), findsNothing);
      await closeExplore(tester);
    });

    testWidgets('$name: "Sorpréndeme" goes by the button that\'s on, and '
        'doesn\'t bring back what isn\'t of interest', (tester) async {
      final c = await openExplore(tester, name);
      if (sunny) {
        c.read(sunnyLensProvider.notifier).set(SunnyLens.cartoons);
      } else {
        c.read(tsukiLensProvider.notifier).set(PlatformFamily.nintendo);
      }
      await settle(tester, 25);
      final find1 = sunny
          ? await c.read(sunnySurprisesProvider(SunnyLens.cartoons)).next()
          : null;
      expect(find1?.title.genres ?? ['animacion'], ['animacion']);
      final find2 = sunny
          ? null
          : await c
                .read(tsukiSurprisesProvider(PlatformFamily.nintendo))
                .next();
      expect(find2?.title.platforms ?? ['Switch'], ['Switch']);

      await tester.tap(find.byType(SurpriseDoor));
      await settle(tester, 36);
      final no = find.descendant(
        of: find.byType(SurpriseScreen),
        matching: find.text('No me interesa'),
      );
      await tester.tap(no);
      await settle(tester, 8);
      expect(no, findsNothing, reason: 'another one falls');
      await settle(tester, 36);
      expect(no, findsOneWidget);
      final aside = c.read(asideProvider(world)).titles.single;
      expect(
        find.descendant(
          of: find.byType(SurpriseScreen),
          matching: find.text(aside.title),
        ),
        findsNothing,
      );
      await closeExplore(tester);
    });

    testWidgets('$name: with the largest letters, each button\'s page fits', (
      tester,
    ) async {
      final c = await openExplore(
        tester,
        name,
        size: const Size(320, 5200),
        letters: 2,
      );
      for (final lens in SunnyLens.values) {
        if (sunny) {
          c.read(sunnyLensProvider.notifier).set(lens);
        } else {
          c
              .read(tsukiLensProvider.notifier)
              .set(lens.index.isOdd ? PlatformFamily.nintendo : null);
        }
        await settle(tester, 20);
        expect(tester.takeException(), isNull, reason: lens.name);
      }
      await closeExplore(tester);
    });
  }

  testWidgets('a large card held and let go without a slide chooses nothing, '
      'though a status opened under the finger', (tester) async {
    final c = await openExplore(tester, 'tsuki');
    final before = c.read(libraryByIgdbProvider).length;
    final card = find.byType(ExploreHeroCard).first;
    final finger = await tester.startGesture(tester.getCenter(card));
    await settle(tester, 12);
    expect(find.byIcon(asideIcon), findsOneWidget);
    await finger.up();
    await settle(tester);
    expect(find.byIcon(asideIcon), findsOneWidget, reason: 'still open');
    expect(c.read(libraryByIgdbProvider), hasLength(before));
    await tester.tap(find.byIcon(asideIcon));
    await settle(tester);

    // Slid to one, that one.
    final next = await tester.startGesture(tester.getCenter(card));
    await settle(tester, 12);
    await next.moveTo(tester.getCenter(find.byIcon(asideIcon).last));
    await settle(tester, 2);
    await next.up();
    await settle(tester);
    expect(c.read(asideProvider(Ambiente.tsuki)).titles, hasLength(2));
    await closeExplore(tester);
  });

  testWidgets('what\'s already in the library, or found in Buscar, can\'t be '
      'put aside', (tester) async {
    final c = await openExplore(tester, 'sunny');
    final card = find.byType(ExploreHeroCard).first;
    await tester.longPress(card);
    await settle(tester, 6);
    expect(find.byIcon(asideIcon), findsOneWidget);
    await tester.tap(find.byIcon(Icons.bookmark_rounded).last);
    await settle(tester);
    expect(c.read(moviesProvider).value, hasLength(5));
    await tester.longPress(card);
    await settle(tester, 6);
    expect(find.byIcon(asideIcon), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await settle(tester);

    appRouter.go('/buscar');
    await settle(tester, 25);
    await toSearchList(tester);
    await tester.longPress(find.byType(MovieTile).hitTestable().first);
    await settle(tester, 6);
    expect(find.byIcon(Icons.arrow_forward_rounded), findsWidgets);
    expect(find.byIcon(asideIcon), findsNothing);
    expect(find.byType(ConstelarApp), findsOneWidget);
    await closeExplore(tester);
  });
}
