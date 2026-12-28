import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/tonight.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:flutter_test/flutter_test.dart';

Movie _m(
  String id, {
  MovieStatus status = MovieStatus.porVer,
  int? runtime,
  bool series = false,
  int seen = 0,
  List<String> genres = const [],
  DateTime? added,
  DateTime? updated,
}) => Movie(
  id: id,
  title: id,
  status: status,
  isSeries: series,
  runtime: runtime,
  episodes: series ? 10 : null,
  episodesSeen: seen,
  genres: genres,
  addedAt: added ?? DateTime(2026, 12, 1),
  updatedAt: updated ?? DateTime(2026, 12, 1),
);

void main() {
  test('the part of the day, and what fits of the night', () {
    expect(dayPartOf(DateTime(2026, 12, 14, 9)), DayPart.morning);
    expect(dayPartOf(DateTime(2026, 12, 14, 15)), DayPart.afternoon);
    expect(dayPartOf(DateTime(2026, 12, 14, 21)), DayPart.night);
    expect(dayPartOf(DateTime(2026, 12, 15, 2)), DayPart.night);
    expect(minutesLeftTonight(DateTime(2026, 12, 14, 15)), isNull);
    expect(minutesLeftTonight(DateTime(2026, 12, 14, 21)), 270);
    expect(minutesLeftTonight(DateTime(2026, 12, 15, 0, 30)), 60);
    // Late past half past one: still an hour.
    expect(minutesLeftTonight(DateTime(2026, 12, 15, 3)), 60);
  });

  test('a series under way comes first, with its next episode', () {
    final picks = tonightMovies([
      _m('film', runtime: 100),
      _m(
        'serie',
        series: true,
        status: MovieStatus.viendo,
        seen: 4,
        runtime: 45,
      ),
    ], DateTime(2026, 12, 14, 21));
    expect(picks.first.item.id, 'serie');
    expect(picks.first.why, TonightWhy.nextEpisode);
    expect(picks.first.n, 5);
    expect(picks[1].why, TonightWhy.fits);
  });

  test('a series seen whole and back to Viendo has no next episode', () {
    Movie serie(int seen) => _m(
      'serie',
      series: true,
      status: MovieStatus.viendo,
      seen: seen,
      runtime: 45,
    ).copyWith(episodes: 10);
    final at = DateTime(2026, 12, 14, 21);
    expect(tonightMovies([serie(10)], at), isEmpty);
    expect(tonightMovies([serie(9)], at).single.n, 10);
  });

  test('what is wanted again takes the last place every other day, or the '
      'ones left', () {
    final again = _m(
      'again',
      status: MovieStatus.vista,
      runtime: 90,
    ).copyWith(again: true);
    final waiting = [for (var i = 0; i < 5; i++) _m('w$i', runtime: 90)];
    List<TonightWhy> on(int day, List<Movie> movies) => [
      for (final p in tonightMovies(movies, DateTime(2026, 12, day, 15))) p.why,
    ];
    expect(on(14, [...waiting, again]).last, TonightWhy.again);
    expect(on(14, [...waiting, again]), hasLength(3));
    expect(on(15, [...waiting, again]), isNot(contains(TonightWhy.again)));
    expect(on(15, [waiting.first, again]).last, TonightWhy.again);
    // Too long for what's left of the night.
    final late = tonightMovies([
      again.copyWith(runtime: 200),
    ], DateTime(2026, 12, 14, 23));
    expect(late, isEmpty);
  });

  test('late at night only what fits; by day anything', () {
    final movies = [_m('long', runtime: 170), _m('short', runtime: 85)];
    final late = tonightMovies(movies, DateTime(2026, 12, 14, 23));
    expect(late.map((p) => p.item.id), ['short']);
    final day = tonightMovies(movies, DateTime(2026, 12, 14, 15));
    expect(day, hasLength(2));
  });

  test('the genre most seen and the longest kept go ahead, with why', () {
    final now = DateTime(2026, 12, 14, 15);
    final picks = tonightMovies(
      [
        _m('a', runtime: 90),
        _m('b', runtime: 90, genres: ['comedia']),
        _m('c', runtime: 90, added: DateTime(2026, 3, 2)),
        _m('d', runtime: 90),
      ],
      now,
      topGenre: 'comedia',
      count: 2,
    );
    expect(picks.map((p) => p.item.id), ['b', 'c']);
    expect(picks[0].why, TonightWhy.genre);
    expect(picks[1].why, TonightWhy.waiting);
    expect(picks[1].since, DateTime(2026, 3, 2));
    // The same all day.
    expect(
      tonightMovies(
        [_m('x', runtime: 90), _m('y', runtime: 90), _m('z', runtime: 90)],
        now,
        count: 1,
      ).single.item.id,
      tonightMovies(
        [_m('x', runtime: 90), _m('y', runtime: 90), _m('z', runtime: 90)],
        now.add(const Duration(hours: 3)),
        count: 1,
      ).single.item.id,
    );
  });

  test('worlds: under way first, then the ones already owned', () {
    final at = DateTime(2026, 12, 1);
    Game g(String id, GameStatus s, {bool owned = false, int progress = 0}) =>
        Game(
          id: id,
          title: id,
          status: s,
          owned: owned,
          progress: progress,
          addedAt: at,
          updatedAt: at,
        );
    final picks = tonightGames(
      [
        g('wait', GameStatus.pendiente),
        g('mine', GameStatus.pendiente, owned: true),
        g('on', GameStatus.jugando, progress: 40),
        g('soon', GameStatus.pendiente, owned: true),
        g('done', GameStatus.terminado),
      ],
      DateTime(2026, 12, 14, 21),
      notYet: {'soon'},
    );
    expect(picks.map((p) => p.item.id), ['on', 'mine', 'wait']);
    expect(picks[0].why, TonightWhy.progress);
    expect(picks[0].n, 40);
    expect(picks[1].why, TonightWhy.owned);
  });

  test('the longest waiting, once it has waited two months', () {
    final now = DateTime(2026, 12, 14);
    final items = [DateTime(2026, 11, 1), DateTime(2026, 9, 1)];
    expect(longestWaiting(items, (d) => d, now), DateTime(2026, 9, 1));
    expect(longestWaiting([DateTime(2026, 11, 1)], (d) => d, now), isNull);
  });

  test('a series under way goes at night though its length is not known', () {
    final picks = tonightMovies([
      _m('serie', series: true, status: MovieStatus.viendo, seen: 4),
      _m('sin duracion'),
    ], DateTime(2026, 12, 14, 21));
    // What hasn't begun still has to fit.
    expect(picks.map((p) => p.item.id), ['serie']);
    expect(picks.single.n, 5);
  });
}
