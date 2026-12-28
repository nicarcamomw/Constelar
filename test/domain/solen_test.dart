import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/domain/sunny/solen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 12, 1, 21);
  final t1 = DateTime(2026, 12, 3, 22);
  final now = DateTime(2026, 12, 6);

  Movie movie({
    MovieStatus status = MovieStatus.vista,
    int? runtime = 120,
    List<DateTime>? viewings,
    String? review,
  }) => Movie(
    id: 'tmdb:1',
    tmdbId: 1,
    title: 'Uno',
    runtime: runtime,
    status: status,
    review: review,
    viewings: viewings ?? (status.isSeen ? [t0] : const []),
    addedAt: t0,
    updatedAt: t1,
  );

  int total(Movie m) =>
      SolenRules.creditsFor(m, now).fold(0, (s, c) => s + c.amount);

  group('Solen', () {
    test('a movie: entering, seeing it (by its minutes), a review', () {
      expect(total(movie(status: MovieStatus.porVer)), SolenRules.added);
      expect(total(movie()), 10 + 100 + 120);
      // A five-hour cut counts four; an unknown runtime, a hundred.
      expect(total(movie(runtime: 300)), 10 + 100 + 240);
      expect(total(movie(runtime: null)), 10 + 100 + 100);
      expect(total(movie(review: 'Corta.')), 230, reason: 'too short');
      expect(total(movie(review: 'Una película que no se olvida.')), 260);
    });

    test('seeing it again counts a few times, then no more', () {
      List<DateTime> times(int n) => [
        for (var i = 0; i < n; i++) t0.add(Duration(days: i)),
      ];
      expect(total(movie(viewings: times(2))), 230 + 40);
      expect(total(movie(viewings: times(4))), 230 + 120);
      expect(total(movie(viewings: times(9))), 230 + 120);
    });

    test('a series: its episodes as they are seen, and finishing it', () {
      final bb = Movie.fromResult(
        const MovieResult(
          id: 1396,
          title: 'Breaking Bad',
          isSeries: true,
          runtime: 47,
          episodes: 62,
        ),
        status: MovieStatus.porVer,
        now: t0,
      );
      expect(total(bb), 10);
      final halfway = bb.withEpisodesSeen(31, t1);
      expect(total(halfway), 10 + 31 * 47);
      final done = halfway.withEpisodesSeen(62, t1);
      expect(total(done), 10 + 62 * 47 + SolenRules.seriesFinished);
    });

    test('the same work twice pays once; a movie and a series never mix', () {
      final a = movie();
      final b = Movie(
        id: 'tv:1',
        tmdbId: 1,
        isSeries: true,
        title: 'Uno',
        status: MovieStatus.porVer,
        addedAt: t0,
        updatedAt: t0,
      );
      final credits = SolenRules.creditsForAll([a, a, b], now);
      expect(
        credits.where((c) => c.source == SeronSource.solenObra),
        hasLength(2),
      );
      expect(SolenRules.of([a, a]), SolenRules.of([a]));
    });

    test("Solen lines are Sunny's, never Seron's", () {
      for (final c in SolenRules.creditsFor(movie(), now)) {
        expect(c.source.isSolen, isTrue);
      }
      expect(SeronSource.mundo.isSolen, isFalse);
      expect(SeronSource.racha.isSolen, isFalse);
    });

    test('Nv. 1000 takes years: over a thousand movies', () {
      final perMovie = total(movie());
      final movies =
          SeronStanding.levelStart(SeronStanding.maxLevel) / perMovie;
      expect(movies, greaterThan(1000));
    });
  });

  group('Series', () {
    final tv = Movie(
      id: 'tv:1396',
      tmdbId: 1396,
      isSeries: true,
      title: 'Breaking Bad',
      episodes: 62,
      status: MovieStatus.porVer,
      addedAt: t0,
      updatedAt: t0,
    );

    test('the first episode starts it; the last one finishes it', () {
      final one = tv.withEpisodesSeen(1, t1);
      expect(one.status, MovieStatus.viendo);
      expect(one.seriesProgress, closeTo(1 / 62, 1e-9));
      final all = one.withEpisodesSeen(80, t1);
      expect(all.episodesSeen, 62, reason: 'never more than it has');
      expect(all.status, MovieStatus.vista);
      expect(all.viewings, [t1]);
      expect(all.withEpisodesSeen(61, t1).status, MovieStatus.viendo);
      // Its only season unmarked: none seen, and TMDB's answer to the page
      // doesn't mark it whole again.
      final none = all.withEpisodesSeen(0, t1);
      expect((none.status, none.episodesSeen), (MovieStatus.porVer, 0));
      const told = MovieResult(
        id: 1,
        title: 'x',
        isSeries: true,
        episodes: 62,
        runtime: 50,
      );
      expect((none.enrichedWith(told, t1) ?? none).episodesSeen, 0);
    });

    test('marking it finished sees every episode', () {
      expect(tv.withStatus(MovieStatus.vista, t1).episodesSeen, 62);
    });

    test('new episodes arrive with the details', () {
      final d = const MovieResult(
        id: 1396,
        title: 'Breaking Bad',
        isSeries: true,
        seasons: 5,
        episodes: 64,
      );
      final next = tv.enrichedWith(d, t1)!;
      expect(next.episodes, 64);
      expect(next.seasons, 5);
    });

    DateTime? episodesDay(Movie m, DateTime at) => SolenRules.creditsFor(
      m,
      at,
    ).where((c) => c.source == SeronSource.solenEpisodios).firstOrNull?.at;
    const known = MovieResult(
      id: 1396,
      title: 'Breaking Bad',
      isSeries: true,
      runtime: 47,
      seasons: 5,
      episodes: 62,
    );
    Movie unknown({int seen = 0}) => Movie(
      id: 'tv:1396',
      tmdbId: 1396,
      isSeries: true,
      title: 'Breaking Bad',
      episodesSeen: seen,
      status: seen > 0 ? MovieStatus.viendo : MovieStatus.porVer,
      addedAt: t0,
      updatedAt: t0,
    );

    test('finished with no signal: its episodes, on the day it was', () {
      final off = unknown().withStatus(MovieStatus.vista, t1);
      expect(off.episodesSeen, 0);
      final told = off.enrichedWith(known, now)!;
      expect(told.episodesSeen, 62);
      expect(told.updatedAt, now);
      expect(episodesDay(told, now), t1);
      // Some of them counted already: the rest too.
      final some = unknown(seen: 5)
          .withStatus(MovieStatus.vista, t1)
          .enrichedWith(known, now)!;
      expect(some.episodesSeen, 62);
      expect(episodesDay(some, now), t1);
    });

    test("what TMDB fills in later isn't today's", () {
      final seen = unknown().withEpisodesSeen(3, t1);
      expect(episodesDay(seen, now), t1);
      expect(episodesDay(seen.enrichedWith(known, now)!, now), t1);
      // One from before the day was kept.
      expect(episodesDay(unknown(seen: 3).enrichedWith(known, now)!, now), t0);
      // New episodes of one finished stay to be seen.
      final done = tv.withStatus(MovieStatus.vista, t1);
      const more = MovieResult(
        id: 1396,
        title: 'Breaking Bad',
        isSeries: true,
        episodes: 64,
      );
      expect(done.enrichedWith(more, now)!.episodesSeen, 62);
    });

    test('taking a step back brings its day back too', () {
      final one = tv.withEpisodesSeen(1, t1);
      final two = one.withEpisodesSeen(2, now);
      expect(two.episodesAt, now);
      final back = two.takenBack(one, two, now);
      expect(back.episodesSeen, 1);
      expect(back.episodesAt, t1);
    });

    test('a movie and a series with the same TMDB id are two titles', () {
      expect(Movie.idFor(1), 'tmdb:1');
      expect(Movie.idFor(1, series: true), 'tv:1');
    });
  });
}
