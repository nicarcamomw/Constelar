import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sunny/cine_stats.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 7, 20);

Movie _m(
  String title, {
  MovieStatus status = MovieStatus.vista,
  int? year,
  int? runtime,
  List<String> genres = const [],
  List<String> directors = const [],
  List<DateTime>? viewings,
  double? rating,
  bool series = false,
  int episodesSeen = 0,
}) => Movie(
  id: title,
  title: title,
  status: status,
  year: year,
  runtime: runtime,
  genres: genres,
  directors: directors,
  viewings: viewings ?? (status.isSeen ? [DateTime(2026, 11, 3)] : const []),
  rating: rating,
  isSeries: series,
  episodes: series ? 10 : null,
  episodesSeen: episodesSeen,
  addedAt: DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 11, 3),
);

void main() {
  test('totals, months, genres, directors, decades and highlights', () {
    final movies = [
      _m(
        'Chihiro',
        year: 2001,
        runtime: 125,
        genres: ['animacion', 'fantasia'],
        directors: ['Hayao Miyazaki'],
        viewings: [DateTime(2026, 11, 3), DateTime(2026, 12, 1)],
        rating: 5,
      ),
      _m(
        'Totoro',
        year: 1988,
        runtime: 86,
        genres: ['animacion'],
        directors: ['Hayao Miyazaki'],
        rating: 4,
      ),
      _m('Dune', status: MovieStatus.porVer, year: 2021, runtime: 155),
      _m(
        'Breaking Bad',
        status: MovieStatus.viendo,
        series: true,
        year: 2008,
        runtime: 47,
        genres: ['drama'],
        directors: ['Vince Gilligan'],
        episodesSeen: 3,
        viewings: const [],
      ),
    ];
    final s = CineStats.of(movies, const [], _now);
    expect(s.works, 4);
    expect(s.moviesSeen, 2);
    expect(s.seriesFinished, 0);
    expect(s.episodesSeen, 3);
    expect(s.minutes, 125 * 2 + 86 + 47 * 3);
    expect(s.rewatches, 1);
    expect(s.isEmpty, isFalse);

    expect(s.viewingsByMonth, hasLength(12));
    expect(s.viewingsByMonth.last.label, '2026-12');
    expect(s.viewingsByMonth.last.value, 1);
    expect(s.viewingsByMonth[10].value, 2); // November: Chihiro and Totoro

    expect(s.minutesByGenre.first.label, 'animacion');
    expect(s.minutesByGenre.first.value, 125 * 2 + 86);
    expect(s.directors.first.label, 'Hayao Miyazaki');
    expect(s.directors.first.value, 2);
    // A series under way counts for who made it.
    expect(s.directors.map((b) => b.label), contains('Vince Gilligan'));
    expect(s.decades.map((b) => b.label), ['1980', '2000']);
    expect(s.decades.last.value, 2);

    expect(s.statuses[MovieStatus.porVer], 1);
    expect(s.statuses[MovieStatus.viendo], 1);
    expect(s.averageRating, 4.5);
    expect(s.favorite!.title, 'Chihiro');
    expect(s.longest!.title, 'Chihiro');
  });

  test('Solen by source ignores Seron, most first', () {
    SeronEntry e(SeronSource s, int amount) => SeronEntry(
      key: '${s.name}:x',
      source: s,
      amount: amount,
      title: 'x',
      at: _now,
    );
    final s = CineStats.of(const [], [
      e(SeronSource.solenObra, 10),
      e(SeronSource.solenVista, 225),
      e(SeronSource.solenObra, 10),
      e(SeronSource.horas, 500),
    ], _now);
    expect(s.isEmpty, isTrue);
    expect(s.solenBySource, [
      (SeronSource.solenVista, 225),
      (SeronSource.solenObra, 20),
    ]);
  });
}
