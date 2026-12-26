import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/stats/metas.dart';
import 'package:constelar/domain/stats/year_review.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const films = Meta(2027, MetaKind.peliculas, 50);

  test('kept as text and read back; what cannot be read is left out', () {
    final metas = const Metas()
        .withMeta(films)
        .withMeta(const Meta(2026, MetaKind.horas, 200, told: true));
    final back = Metas.parse(metas.encode());
    expect(back.all.toSet(), metas.all.toSet());
    // The order they were set in doesn't show.
    final other = const Metas()
        .withMeta(const Meta(2026, MetaKind.horas, 200, told: true))
        .withMeta(films);
    expect(other.encode(), metas.encode());

    for (final raw in [null, '', 'nada', '[]', '{"2027:peliculas": 50}']) {
      expect(Metas.parse(raw).isEmpty, isTrue, reason: '$raw');
    }
    final some = Metas.parse(
      '{"2027:peliculas":{"n":50},"2027:siestas":{"n":3},"x":{"n":1},'
      '"2027:series":{"n":0},"2027:horas":{"n":123456}}',
    );
    expect(some.all, [films, const Meta(2027, MetaKind.horas, Meta.most)]);
  });

  test('two phones: what each changed stays, a goal taken off too', () {
    final base = const Metas()
        .withMeta(films)
        .withMeta(const Meta(2027, MetaKind.series, 6));
    final mine = base.withMeta(const Meta(2027, MetaKind.horas, 100));
    final theirs = base
        .without(2027, MetaKind.series)
        .withMeta(const Meta(2027, MetaKind.peliculas, 60));
    expect(Metas.join(mine, base, theirs).all.toSet(), {
      const Meta(2027, MetaKind.horas, 100),
      const Meta(2027, MetaKind.peliculas, 60),
    });
  });

  test('told on one phone, changed on the other: the change stays', () {
    const kind = MetaKind.series;
    Metas one(int n, {bool told = false}) =>
        const Metas().withMeta(Meta(2027, kind, n, told: told));
    final base = one(12), told = one(12, told: true);
    // More asked for there, or let go.
    expect(Metas.join(told, base, one(24)).find(2027, kind), one(24).all.first);
    expect(Metas.join(told, base, const Metas()).isEmpty, isTrue);
    expect(Metas.join(const Metas(), base, told).isEmpty, isTrue);
    expect(Metas.join(one(24), base, told).find(2027, kind), one(24).all.first);
    // Not moved: said on either is said.
    for (final (a, b) in [(told, base), (base, told)]) {
      expect(Metas.join(a, base, b).find(2027, kind), told.all.first);
    }
  });

  test('which years: the next one from December, asked at its turn', () {
    const none = Metas();
    final dec = DateTime(2026, 12, 25), jan = DateTime(2027, 1, 5);
    expect(none.yearAt(dec, Ambiente.sunny), 2027);
    expect(none.yearsAt(dec, Ambiente.sunny), [2026, 2027]);
    final now = none.withMeta(const Meta(2026, MetaKind.series, 3));
    expect(now.yearAt(dec, Ambiente.sunny), 2026);
    // The other world has none.
    expect(now.yearAt(dec, Ambiente.tsuki), 2027);
    expect(now.yearsAt(jan, Ambiente.sunny), [2026, 2027]);
    expect(now.yearsAt(jan, Ambiente.tsuki), [2027]);
    expect(Metas.askedAt(DateTime(2026, 12, 19)), isNull);
    expect((Metas.askedAt(dec), Metas.askedAt(jan)), (2027, 2027));
    expect(Metas.askedAt(DateTime(2027, 1, 21)), isNull);
  });

  test('how it goes: the rhythm that gets there, from any day', () {
    MetaPace on(DateTime day, int value, [int target = 50]) =>
        MetaPace.of(Meta(2027, MetaKind.peliculas, target), value, day);
    final start = on(DateTime(2027), 0);
    expect((start.started, start.onPace, start.today), (true, true, 0));
    expect((start.every, start.n), (MetaEvery.month, 5));
    expect(on(DateTime(2026, 12, 31), 0).started, isFalse);

    // Half the year gone.
    final half = on(DateTime(2027, 7, 2), 24);
    expect(half.today, closeTo(0.5, 0.01));
    expect(half.onPace, isTrue);
    final slow = on(DateTime(2027, 7, 2), 10);
    expect((slow.onPace, slow.every, slow.n), (false, MetaEvery.week, 2));
    final late = on(DateTime(2027, 12), 0);
    expect((late.every, late.n), (MetaEvery.day, 2));
    // A bit over one a week isn't two: so many a month.
    final yearly = on(DateTime(2027), 0, 53);
    expect((yearly.every, yearly.n), (MetaEvery.month, 5));
    // Fewer than one a month.
    final rare = on(DateTime(2027), 0, 6);
    expect((rare.every, rare.n), (MetaEvery.months, 2));
    // The last month, or one to go: only how many.
    expect(on(DateTime(2027, 12, 2), 0).every, MetaEvery.left);
    final last = on(DateTime(2027, 12, 28), 47);
    expect((last.every, last.n), (MetaEvery.left, 3));
    expect(on(DateTime(2027, 3), 5, 6).every, MetaEvery.left);

    final done = on(DateTime(2027, 5), 51);
    expect((done.done, done.n), (true, 0));
    final over = on(DateTime(2028, 1, 3), 38);
    expect((over.ended, over.done, over.today), (true, false, 1));
  });

  test('the counts are the ones Tu año tells', () {
    DateTime d(int y, int m) => DateTime(y, m, 10, 20);
    final games = [
      for (final (i, at) in [d(2026, 3), d(2026, 9), d(2025, 5)].indexed)
        Game(
          id: 'g$i',
          title: 'g$i',
          igdbId: i,
          status: GameStatus.terminado,
          finishedAt: at,
          addedAt: d(2025, 1),
          updatedAt: at,
        ),
    ];
    Movie movie(String id, List<DateTime> seen, {bool series = false}) => Movie(
      id: id,
      title: id,
      isSeries: series,
      runtime: 100,
      status: MovieStatus.vista,
      viewings: seen,
      addedAt: d(2025, 1),
      updatedAt: seen.last,
    );
    final movies = [
      movie('a', [d(2026, 2), d(2026, 8)]),
      movie('b', [d(2025, 2)]),
      movie('c', [d(2025, 2), d(2026, 4)]),
      movie('s', [d(2026, 6)], series: true),
    ];
    SeronEntry e(String key, SeronSource s, int amount, DateTime at) =>
        SeronEntry(key: key, source: s, amount: amount, title: '', at: at);
    final ledger = [
      e(
        'horas:${SeronRules.worldKey(games[0])}',
        SeronSource.horas,
        SeronRules.perHour * 12,
        d(2026, 3),
      ),
      // Brought by the world as it came: not travelled this year.
      e(
        'horas:${SeronRules.worldKey(games[1])}',
        SeronSource.horas,
        SeronRules.perHour * 40,
        d(2025, 1),
      ),
      e('solenEpisodios:s', SeronSource.solenEpisodios, 320, d(2026, 6)),
    ];
    for (final year in [2025, 2026]) {
      final r = YearReview.of(
        year: year,
        games: games,
        movies: movies,
        ledger: ledger,
      );
      expect(MetaCount.mundos(year, games), r.stars.length);
      expect(MetaCount.horas(year, games, ledger), r.hours.floor());
      expect(MetaCount.peliculas(year, movies), r.moviesSeen);
      expect(MetaCount.series(year, movies), r.seriesFinished);
      expect(MetaCount.horasSunny(year, movies, ledger), r.minutes ~/ 60);
    }
    expect(MetaCount.horas(2026, games, ledger), 12);
    expect(MetaCount.peliculas(2026, movies), 2);
    expect(MetaCount.horasSunny(2026, movies, ledger), 10);
  });
}
