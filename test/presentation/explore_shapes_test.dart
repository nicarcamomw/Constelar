import 'dart:async';

import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/release_day.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_grid.dart'
    show MovieTile;
import 'package:constelar/presentation/state/explore_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart'
    show gamesProvider;
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_visuals.dart';
import 'package:constelar/presentation/widgets/explore/explore_parts.dart';
import 'package:constelar/presentation/widgets/explore/explore_shapes.dart';
import 'package:constelar/presentation/widgets/explore/surprise.dart';
import 'package:constelar/presentation/widgets/game/game_visuals.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/catalog.dart';
import '../helpers/explore_page.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  for (final world in ['sunny', 'tsuki']) {
    testWidgets('$world: no title twice, the ranking whole and numbered, what '
        'comes with its days left', (tester) async {
      await openExplore(tester, world, size: const Size(3000, 5200));
      final titles = titlesShown(tester);
      expect(titles.length, greaterThan(60));
      final twice = [...titles];
      titles.toSet().forEach(twice.remove);
      expect(twice, isEmpty);

      final ranks = tester
          .widgetList<RankedTile>(find.byType(RankedTile))
          .toList();
      expect([for (final r in ranks) r.rank], [for (var i = 1; i < 11; i++) i]);
      expect(find.bySemanticsLabel(RegExp('^Número 10')), findsOneWidget);

      final coming = tester
          .widgetList<ComingCard>(find.byType(ComingCard))
          .toList();
      expect(coming.first.countdown, world == 'sunny' ? 'En 22 días' : 'Hoy');
      // Already out: not one of them.
      if (world == 'sunny') expect(titles, isNot(contains('soon 0')));

      // Three of theirs, and only the consoles they have.
      if (world == 'sunny') {
        expect(rowOf('streamer:2'), findsOneWidget);
        expect(find.text('Mía 0'), findsNothing);
      } else {
        expect(rowOf('family:nintendo'), findsOneWidget);
        expect(rowOf('family:xbox'), findsNothing);
      }
      expect(find.byType(LikedBanner), findsOneWidget);
      await closeExplore(tester);
    });

    testWidgets(
      '$world: a large card is held to keep it, like the small ones',
      (tester) async {
        final c = await openExplore(tester, world);
        final card = find.byType(ExploreHeroCard).first;
        final name = tester.widget<ExploreHeroCard>(card).title;
        await tester.longPress(card);
        await settle(tester, 6);
        // Let go beside them, the arc waits to be touched.
        await tester.tap(
          find
              .byIcon(
                world == 'sunny'
                    ? MovieStatus.porVer.icon
                    : GameStatus.pendiente.icon,
              )
              .last,
        );
        await settle(tester);
        final kept = world == 'sunny'
            ? (c.read(moviesProvider).value ?? []).any((m) => m.title == name)
            : c.read(libraryByIgdbProvider).values.any((g) => g.title == name);
        expect(kept, isTrue);
        expect(
          tester.widget<ExploreHeroCard>(card).title,
          name,
          reason: 'not from under the finger',
        );
        expect(tester.widget<ExploreHeroCard>(card).mark, isNotNull);
        await closeExplore(tester);
      },
    );

    testWidgets('$world: "Porque te gustó" opens what it starts from', (
      tester,
    ) async {
      await openExplore(tester, world, size: const Size(412, 3000));
      await tester.tap(find.byType(LikedBanner));
      await settle(tester);
      final path =
          appRouter.routerDelegate.currentConfiguration.last.matchedLocation;
      expect(path, startsWith(world == 'sunny' ? '/pelicula/m' : '/juego/g'));
      await closeExplore(tester);
    });

    testWidgets('$world: with the largest letters and on its side, all of it '
        'fits', (tester) async {
      await openExplore(tester, world, size: const Size(320, 4000), letters: 2);
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(320, 640);
      await settle(tester);
      await tester.tap(find.byType(SurpriseDoor));
      await settle(tester, 40);
      expect(find.text('Ver ficha'), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(892, 412);
      await settle(tester);
      expect(tester.takeException(), isNull);
      await closeExplore(tester);
    });

    testWidgets('$world: "Sorpréndeme" brings one they like, keeps it, and '
        'another', (tester) async {
      final c = await openExplore(tester, world);
      await tester.tap(find.byType(SurpriseDoor));
      await settle(tester, 6);
      expect(find.text('Ver ficha'), findsNothing, reason: 'still falling');
      await settle(tester, 30);
      expect(find.textContaining('De lo tuyo'), findsOneWidget);

      int had() => world == 'sunny'
          ? c.read(moviesProvider).value!.length
          : c.read(gamesProvider).value!.length;
      final before = had();
      final keep = world == 'sunny' ? 'Por ver' : 'Pendiente';
      await tester.tap(find.text(keep).last);
      await settle(tester);
      expect(had(), before + 1);
      expect(
        find.descendant(
          of: find.byType(SurpriseScreen),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );

      final again = find.text(world == 'sunny' ? 'Otra' : 'Otro');
      await tester.tap(again);
      await settle(tester, 8);
      expect(again, findsNothing);
      await settle(tester, 30);
      expect(again, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SurpriseScreen),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsNothing,
        reason: 'another one, not kept yet',
      );

      await tester.tap(find.text('Ver ficha'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await closeExplore(tester);
    });
  }

  testWidgets('no signal: "Sorpréndeme" says so and tries again', (
    tester,
  ) async {
    final movies = RichMovies();
    await openExplore(tester, 'sunny', movies: movies);
    movies.broken = true;
    await tester.tap(find.byType(SurpriseDoor));
    await settle(tester, 35);
    expect(find.text('Ver ficha'), findsNothing);
    movies.broken = false;
    await tester.tap(find.text('Reintentar').last);
    await settle(tester, 35);
    expect(find.text('Ver ficha'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await settle(tester);
    expect(find.byType(SurpriseScreen), findsNothing);
    await closeExplore(tester);
  });

  testWidgets('pulled down, other titles come and the ranking stays; with no '
      'signal, what there was', (tester) async {
    final movies = RichMovies();
    final c = await openExplore(tester, 'sunny', movies: movies);
    String featured() => tester
        .widget<ExploreHeroCard>(find.byType(ExploreHeroCard).first)
        .title;
    Future<void> pull() async {
      await tester.timedDrag(
        find.byType(SurpriseDoor),
        const Offset(0, 220),
        const Duration(milliseconds: 300),
      );
      await settle(tester, 30);
    }

    final was = featured();
    await tester.timedDrag(
      find.byType(SurpriseDoor),
      const Offset(0, 220),
      const Duration(milliseconds: 300),
    );
    // All along the change, one or the other is there to be seen.
    var crossed = false;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 32));
      final seen = [
        for (final f in tester.widgetList<FadeTransition>(
          find.descendant(
            of: find.byType(Renewed).first,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is FadeTransition &&
                  '${w.child.runtimeType}' == '_HeroPages',
            ),
          ),
        ))
          f.opacity.value,
      ];
      crossed |= seen.length == 2;
      expect(seen.any((o) => o > 0.6), isTrue, reason: 'a hole at $i: $seen');
    }
    expect(crossed, isTrue);
    expect(c.read(exploreRoundProvider), 1);
    expect(featured(), isNot(was));
    expect(movies.asked, contains('film p2'));
    expect(movies.asked, isNot(contains('week p2')));

    movies.broken = true;
    final now = featured();
    await pull();
    expect(featured(), now);
    expect(find.byType(SurpriseDoor), findsOneWidget);
    expect(
      find.text('No pude traer cosas nuevas. Revisa tu conexión.'),
      findsOneWidget,
    );
    await settle(tester, 40);
    await closeExplore(tester);
  });

  testWidgets('the services come late: nothing under them moves', (
    tester,
  ) async {
    final known = Completer<List<Streamer>>();
    await openExplore(
      tester,
      'sunny',
      size: const Size(412, 6000),
      more: [exploreStreamersProvider.overrideWith((_) => known.future)],
    );
    final before = tester.getTopLeft(rowOf('decade'));
    expect(inRow('streamer:0', find.byType(MovieTile)), findsNothing);
    known.complete(const [
      Streamer(id: 1, name: 'Uno'),
      Streamer(id: 2, name: 'Dos'),
      Streamer(id: 3, name: 'Tres'),
    ]);
    await settle(tester, 20);
    expect(inRow('streamer:0', find.byType(MovieTile)), findsWidgets);
    expect(tester.getTopLeft(rowOf('decade')), before);
    await closeExplore(tester);
  });

  test('a day to come: how long until it, or only what is known', () {
    final es = lookupAppLocalizations(const Locale('es'));
    Coming on(DateTime? d, {int? year, DatePrecision p = DatePrecision.day}) =>
        Coming(d, year: year, precision: p, now: catalogDay);
    expect(on(DateTime(2026, 5, 20)).countdown(es), 'Hoy');
    expect(on(DateTime(2026, 5, 21)).countdown(es), 'Mañana');
    expect(on(DateTime(2026, 5, 19)).gone, isTrue);
    // The last day of a quarter is "sometime in it".
    final quarter = on(DateTime(2026, 9, 30));
    expect(quarter.countdown(es), isNull);
    expect(quarter.line(es, catalogDay), isNot(contains('30')));
    expect(on(null, year: 2027).line(es, catalogDay), '2027');
    final sorted = [on(null), quarter, on(DateTime(2026, 6, 2))]
      ..sort((a, b) => a.compareTo(b));
    expect(sorted.map((c) => c.day?.month), [6, 9, null]);
  });
}
