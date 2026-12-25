import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/stats/year_review.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_visuals.dart'
    show MoviePoster;
import 'package:constelar/presentation/screens/year/year_card.dart';
import 'package:constelar/presentation/screens/year/year_screen.dart';
import 'package:constelar/presentation/screens/year/year_summary_card.dart';
import 'package:constelar/presentation/state/year_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

final _at = DateTime(2026, 1, 1);

/// A year with only Sunny in it: two movies, the same director.
YearReview _sunnyOnly() {
  Movie m(String t, int day) => Movie(
    id: t,
    title: t,
    status: MovieStatus.vista,
    runtime: 120,
    directors: const ['Agnès Varda'],
    viewings: [_at.add(Duration(days: day))],
    addedAt: _at,
    updatedAt: _at,
  );
  final movies = [m('Cléo', 40), m('Sans toit', 90)];
  return YearReview(
    year: 2026,
    stars: const [],
    hours: 0,
    genre: null,
    platform: null,
    bestWorld: null,
    seron: 0,
    seen: movies,
    moviesSeen: 2,
    seriesFinished: 0,
    minutes: 240,
    byMonth: const [0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0],
    director: 'Agnès Varda',
    directorWorks: 2,
    bestWork: null,
    solen: 40,
    activeDays: const {40, 90},
    longestStreak: 1,
    sky: const [
      YearStar(day: 40, sunny: true, title: 'Cléo'),
      YearStar(day: 90, sunny: true, title: 'Sans toit'),
    ],
  );
}

/// A year in both worlds with its best ones, or ([bare]) only a day in it.
YearReview _best({bool bare = false}) => YearReview(
  year: 2026,
  stars: const [],
  hours: bare ? 0 : 120,
  genre: bare ? null : 'RPG',
  platform: null,
  bestWorld: bare
      ? null
      : Game(
          id: 'g',
          title: 'Hades',
          status: GameStatus.terminado,
          rating: 5,
          addedAt: _at,
          updatedAt: _at,
        ),
  seron: 0,
  seen: const [],
  moviesSeen: 0,
  seriesFinished: 0,
  minutes: bare ? 0 : 1800,
  byMonth: List.filled(12, 0),
  director: null,
  directorWorks: 0,
  bestWork: bare
      ? null
      : Movie(
          id: 'tv:1',
          title: 'Arcane: la caída de Piltover y Zaun',
          isSeries: true,
          status: MovieStatus.vista,
          rating: 4.5,
          addedAt: _at,
          updatedAt: _at,
        ),
  solen: 0,
  activeDays: const {40},
  longestStreak: bare ? 1 : 12,
  sky: const [],
);

final _empty = YearReview.of(
  year: 2026,
  games: const [],
  movies: const [],
  ledger: const [],
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    YearReview? review,
    bool season = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          yearReviewProvider.overrideWithValue(review),
          // What Inicio's card reads of the same year.
          yearGlanceProvider.overrideWithValue(
            review == null
                ? null
                : (
                    year: review.year,
                    active: review.activeDays,
                    empty: review.isEmpty,
                  ),
          ),
          yearSeasonProvider.overrideWithValue((year: 2026, season: season)),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: home),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
  }

  int pagesOf(WidgetTester tester) =>
      (tester.widget<PageView>(find.byType(PageView)).childrenDelegate
              as SliverChildBuilderDelegate)
          .childCount!;

  testWidgets('only the chapters with something to tell', (tester) async {
    await pump(tester, const YearScreen(), review: _sunnyOnly());
    // Intro, seen, time, the director, the days, Solen, the sky.
    expect(pagesOf(tester), 7);
    expect(find.text('TU AÑO EN CONSTELAR'), findsOneWidget);
    // A tap on the right goes on.
    await tester.tapAt(const Offset(380, 600));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('películas vistas'), findsOneWidget);
    // On the left, back.
    await tester.tapAt(const Offset(30, 600));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Desliza para recorrerlo'), findsOneWidget);
  });

  testWidgets('the year\'s sky, last, with the way to share it', (
    tester,
  ) async {
    await pump(tester, const YearScreen(), review: _sunnyOnly());
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;
    pages.jumpToPage(6);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('TU CIELO 2026'), findsOneWidget);
    expect(find.text('Compartir'), findsOneWidget);
    expect(find.text('vistas'), findsOneWidget);
  });

  testWidgets('the year\'s summary, as the other card to share', (
    tester,
  ) async {
    await pump(tester, const YearScreen(), review: _best());
    final pages = tester.widget<PageView>(find.byType(PageView));
    pages.controller!.jumpToPage(pagesOf(tester) - 1);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('TU CIELO 2026'), findsOneWidget);
    await tester.tap(find.text('Mi resumen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('TU CIELO 2026'), findsNothing);
    final card = find.byType(YearSummaryCard);
    final size = tester.getSize(card);
    expect(size.height / size.width, closeTo(16 / 9, 0.01));
    for (final said in [
      'Mi 2026 en Constelar',
      'MUNDO DEL AÑO',
      'Hades',
      'SERIE DEL AÑO',
      'Arcane: la caída de Piltover y Zaun',
      '120',
      'horas jugadas',
      '30',
      'horas vistas',
      '12',
    ]) {
      expect(
        find.descendant(of: card, matching: find.text(said)),
        findsOneWidget,
        reason: said,
      );
    }
    // Their notes level, whatever the titles take.
    expect(
      tester.getCenter(find.text('5')).dy,
      tester.getCenter(find.text('4,5')).dy,
    );
    // Touching it doesn't turn the page; the sky comes back.
    await tester.tap(find.text('Mi cielo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('TU CIELO 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with nothing to sum up, only the sky is offered', (
    tester,
  ) async {
    final review = _best(bare: true);
    expect(YearSummaryCard.tells(review), isFalse);
    await pump(tester, const YearScreen(), review: review);
    final pages = tester.widget<PageView>(find.byType(PageView));
    pages.controller!.jumpToPage(pagesOf(tester) - 1);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Compartir'), findsOneWidget);
    expect(find.text('Mi resumen'), findsNothing);
  });

  testWidgets('still coming: it doesn\'t say the year is empty', (
    tester,
  ) async {
    await pump(tester, const YearScreen());
    expect(find.text('TU AÑO EN CONSTELAR'), findsOneWidget);
    expect(find.textContaining('recién empieza a brillar'), findsNothing);
    expect(find.text('Desliza para recorrerlo'), findsNothing);
  });

  testWidgets('an empty year says so, in one page', (tester) async {
    await pump(tester, const YearScreen(), review: _empty);
    expect(pagesOf(tester), 1);
    expect(find.textContaining('recién empieza a brillar'), findsOneWidget);
  });

  testWidgets('with reduced motion every page is there at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [yearReviewProvider.overrideWithValue(_sunnyOnly())],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const YearScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;
    pages.jumpToPage(1);
    await tester.pump();
    await tester.pump();
    // No count-up: the number at once.
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('Inicio offers it only in its season; the profile always', (
    tester,
  ) async {
    await pump(
      tester,
      const YearCard(onlyInSeason: true),
      review: _sunnyOnly(),
      season: false,
    );
    expect(find.text('Tu año en Constelar'), findsNothing);
    await pump(tester, const YearCard(), review: _sunnyOnly(), season: false);
    expect(find.text('Tu año en Constelar'), findsOneWidget);
    await pump(
      tester,
      const YearCard(onlyInSeason: true),
      review: _sunnyOnly(),
    );
    expect(find.text('Tu año en Constelar'), findsOneWidget);
    // Nothing to tell yet: no card anywhere.
    await pump(tester, const YearCard(), review: _empty);
    expect(find.text('Tu año en Constelar'), findsNothing);
  });

  testWidgets('the posters of the year are asked of TMDB, whole', (
    tester,
  ) async {
    final base = _sunnyOnly();
    final seen = Movie(
      id: 'tmdb:1',
      title: 'Cléo',
      poster: '/cleo.jpg',
      status: MovieStatus.vista,
      viewings: [_at.add(const Duration(days: 40))],
      addedAt: _at,
      updatedAt: _at,
    );
    await pump(
      tester,
      const YearScreen(),
      review: YearReview(
        year: base.year,
        stars: base.stars,
        hours: base.hours,
        genre: null,
        platform: null,
        bestWorld: null,
        seron: 0,
        seen: [seen],
        moviesSeen: 1,
        seriesFinished: 0,
        minutes: base.minutes,
        byMonth: base.byMonth,
        director: null,
        directorWorks: 0,
        bestWork: seen,
        solen: base.solen,
        activeDays: base.activeDays,
        longestStreak: 1,
        sky: base.sky,
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.tapAt(const Offset(380, 500));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final posters = tester.widgetList<MoviePoster>(find.byType(MoviePoster));
    expect(posters, isNotEmpty);
    for (final p in posters) {
      expect(p.url, 'https://image.tmdb.org/t/p/w342/cleo.jpg');
    }
  });
}
