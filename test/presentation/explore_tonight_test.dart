import 'dart:async';

import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart'
    show ResultTile;
import 'package:constelar/presentation/screens/sunny/movies/movie_grid.dart'
    show MovieTile;
import 'package:constelar/presentation/state/explore_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/picture_tone_provider.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:constelar/presentation/widgets/explore/explore_parts.dart';
import 'package:constelar/presentation/widgets/explore/hero_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/catalog.dart';
import '../helpers/explore_page.dart';

const _tall = Size(412, 5200);
const _red = Color(0xFFD02020), _blue = Color(0xFF2040D0);

/// The first card's picture is red, the others' blue.
List<Override> _tones(FutureOr<Color?> Function(int asked) of) {
  final seen = <String>[];
  return [
    pictureToneProvider.overrideWith((ref, url) {
      if (!seen.contains(url)) seen.add(url);
      return of(seen.indexOf(url));
    }),
  ];
}

HeroSkyState _sky(WidgetTester tester) => tester.state(find.byType(HeroSky));

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  group('for tonight', () {
    testWidgets('sunny: short ones, on the services they have; "Ver todo" '
        'goes on with it', (tester) async {
      final movies = RichMovies();
      final c = await openExplore(
        tester,
        'sunny',
        size: _tall,
        movies: movies,
        prefs: {'my_streamers': '[{"id":8,"name":"Netflix","logo":null}]'},
      );
      expect(inRow('tonight', find.text('Para esta noche')), findsOneWidget);
      expect(
        inRow(
          'tonight',
          find.text(
            'Películas de hasta 1\u00a0h 40\u00a0min · en tus plataformas',
          ),
        ),
        findsOneWidget,
      );
      final shown = tester
          .widgetList<MovieTile>(inRow('tonight', find.byType(MovieTile)))
          .map((w) => w.result);
      expect(shown, isNotEmpty);
      expect(shown.every((r) => !r.isSeries), isTrue);

      await tester.tap(inRow('tonight', find.textContaining('Ver todo')).first);
      await settle(tester);
      final f = c.read(movieFiltersProvider);
      expect((f.short, f.streamers.single.id), (true, 8));
      // And it can be taken off there.
      expect(find.text('Para una noche'), findsOneWidget);
      await closeExplore(tester);
    });

    testWidgets('sunny: with no services of theirs, anywhere; of series, '
        'their short episodes', (tester) async {
      final c = await openExplore(tester, 'sunny', size: _tall);
      expect(
        find.text('Películas de hasta 1\u00a0h 40\u00a0min'),
        findsOneWidget,
      );
      c.read(sunnyLensProvider.notifier).set(SunnyLens.series);
      await settle(tester, 25);
      expect(find.text('Con capítulos de 30 minutos o menos'), findsOneWidget);
      final shown = tester.widgetList<MovieTile>(
        inRow('series/tonight', find.byType(MovieTile)),
      );
      expect(shown, isNotEmpty);
      expect(shown.every((w) => w.result.isSeries), isTrue);
      await closeExplore(tester);
    });

    testWidgets('tsuki: over in a few hours, and in how many', (tester) async {
      final c = await openExplore(tester, 'tsuki', size: _tall);
      expect(find.text('Se terminan en 5 horas o menos'), findsOneWidget);
      expect(
        inRow('tonight', find.byType(ResultTile)),
        findsAtLeastNWidgets(3),
      );
      expect(inRow('tonight', find.text('2,5\u00a0h')), findsWidgets);
      expect(inRow('decade', find.text('2,5\u00a0h')), findsNothing);
      await tester.tap(inRow('tonight', find.textContaining('Ver todo')).first);
      await settle(tester);
      expect(
        c.read(gameFiltersProvider),
        const GameFilters(short: true, sort: GameSort.popular),
      );
      expect(find.text('Para una noche'), findsOneWidget);
      await closeExplore(tester);
    });

    for (final (hour, name) in [
      (9, 'Para hoy'),
      (15, 'Para esta tarde'),
      (22, 'Para esta noche'),
    ]) {
      testWidgets('at $hour it\'s "$name"', (tester) async {
        await openExplore(
          tester,
          'tsuki',
          size: _tall,
          now: DateTime(2026, 5, 20, hour),
        );
        expect(inRow('tonight', find.text(name)), findsOneWidget);
        await closeExplore(tester);
      });
    }

    testWidgets('fits with the largest letters on a narrow phone', (
      tester,
    ) async {
      for (final world in ['sunny', 'tsuki']) {
        await openExplore(
          tester,
          world,
          size: const Size(320, 6400),
          letters: 2,
          prefs: {'my_streamers': '[{"id":8,"name":"Netflix","logo":null}]'},
        );
        expect(rowOf('tonight'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await closeExplore(tester);
      }
    });
  });

  group('the large cards', () {
    double art(WidgetTester tester, int i) => tester
        .widgetList<HeroDrift>(
          find.descendant(
            of: find.byType(ExploreHeroCard).at(i),
            matching: find.byType(HeroDrift),
          ),
        )
        .map((w) => w.far)
        .reduce((a, b) => a > b ? a : b);

    testWidgets('the sky takes the color of the one in front, and between '
        'two, what\'s between', (tester) async {
      await openExplore(
        tester,
        'sunny',
        more: _tones((i) => i == 0 ? _red : _blue),
      );
      expect(_sky(tester).target, _red);
      final g = await tester.startGesture(
        tester.getCenter(find.byType(ExploreHeroCard).first),
      );
      await g.moveBy(const Offset(-30, 0));
      await g.moveBy(const Offset(-150, 0));
      await tester.pump();
      final between = _sky(tester).target;
      expect(between.r, inExclusiveRange(_blue.r, _red.r));
      expect(between.b, inExclusiveRange(_red.b, _blue.b));
      await g.moveBy(const Offset(-150, 0));
      await g.up();
      await settle(tester);
      expect(_sky(tester).target, _blue);
      await closeExplore(tester);
    });

    testWidgets('a picture that couldn\'t come leaves the sky its own; '
        'still coming, the sky waits', (tester) async {
      final late = Completer<Color?>();
      await openExplore(
        tester,
        'tsuki',
        more: [
          tsukiSceneProvider.overrideWith((ref, id) => 'https://x/$id.jpg'),
          ..._tones((i) => i == 0 ? late.future : throw StateError('no')),
        ],
      );
      expect(_sky(tester).target.a, 0);
      late.complete(_blue);
      await settle(tester);
      expect(_sky(tester).target, _blue);
      expect(tester.takeException(), isNull);
      await tester.fling(
        find.byType(ExploreHeroCard).first,
        const Offset(-250, 0),
        900,
      );
      await settle(tester);
      expect(_sky(tester).target.a, 0);
      await closeExplore(tester);
    });

    testWidgets('one put aside: the sky takes the next one\'s; no more '
        'cards, its own', (tester) async {
      final c = await openExplore(
        tester,
        'sunny',
        more: _tones((i) => i == 0 ? _red : _blue),
      );
      await tester.longPress(find.byType(ExploreHeroCard).first);
      await settle(tester, 6);
      await tester.tap(find.byIcon(Icons.visibility_off_rounded).last);
      await settle(tester, 20);
      expect(_sky(tester).target, _blue);
      // Another button: its own cards', whichever.
      c.read(sunnyLensProvider.notifier).set(SunnyLens.series);
      await settle(tester, 25);
      expect(_sky(tester).target, _blue);
      expect(tester.takeException(), isNull);
      await closeExplore(tester);
    });

    testWidgets('its picture and its poster go at their own pace', (
      tester,
    ) async {
      await openExplore(tester, 'sunny');
      final card = find.byType(ExploreHeroCard).first;
      final cover = find
          .descendant(of: card, matching: find.byType(HeroDrift))
          .at(1);
      double ahead() => tester
          .widget<Transform>(
            find.descendant(of: cover, matching: find.byType(Transform)).first,
          )
          .transform
          .getTranslation()
          .x;

      expect(art(tester, 0), greaterThan(20));
      expect(ahead(), 0);
      final g = await tester.startGesture(tester.getCenter(card));
      await g.moveBy(const Offset(-30, 0));
      await g.moveBy(const Offset(-150, 0));
      await tester.pump();
      expect(ahead(), lessThan(-5));
      await g.up();
      await settle(tester);
      await closeExplore(tester);
    });

    testWidgets('with animations reduced, all of a piece', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await openExplore(tester, 'sunny', more: _tones((_) => _red));
      expect(_sky(tester).target, _red);
      expect(
        find.descendant(
          of: find.byType(HeroDrift).first,
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
      await closeExplore(tester);
    });
  });
}
