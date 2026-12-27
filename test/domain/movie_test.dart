import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_query.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 12, 1, 21);
  final t1 = DateTime(2026, 12, 3, 22);
  const dune = MovieResult(
    id: 438631,
    title: 'Dune',
    year: 2021,
    poster: '/p.jpg',
    genres: ['cienciaFiccion', 'aventura'],
  );

  group('Movie', () {
    test('from a result: seen counts its first viewing, to-watch none', () {
      final seen = Movie.fromResult(dune, status: MovieStatus.vista, now: t0);
      expect(seen.id, 'tmdb:438631');
      expect(seen.viewings, [t0]);
      expect(seen.posterUrl, 'https://image.tmdb.org/t/p/w342/p.jpg');
      final later = Movie.fromResult(dune, status: MovieStatus.porVer, now: t0);
      expect(later.viewings, isEmpty);
    });

    test('becoming seen stamps one viewing; leaving keeps them', () {
      final m = Movie.fromResult(dune, status: MovieStatus.porVer, now: t0);
      final seen = m.withStatus(MovieStatus.vista, t1);
      expect(seen.viewings, [t1]);
      expect(seen.withStatus(MovieStatus.abandonada, t1).viewings, [t1]);
      // Back to seen does not count again.
      final again = seen
          .withStatus(MovieStatus.abandonada, t1)
          .withStatus(MovieStatus.vista, t1);
      expect(again.viewings, [t1]);
    });

    test('a step taken back leaves what was done since', () {
      final before = Movie.fromResult(
        dune,
        status: MovieStatus.porVer,
        now: t0,
      );
      final moved = before.withStatus(MovieStatus.vista, t1);
      // Nothing done since: just as it was.
      expect(moved.takenBack(before, moved, t1), before);
      final back = moved
          .copyWith(rating: 4, review: 'Arena')
          .takenBack(before, moved, t1);
      expect(back.status, MovieStatus.porVer);
      expect(back.viewings, isEmpty);
      expect(back.rating, 4);
      expect(back.review, 'Arena');
      expect(back.updatedAt, t1);
    });

    test('rewatches add up, sorted, and minutes follow them', () {
      final m = Movie.fromResult(
        dune,
        status: MovieStatus.vista,
        now: t1,
      ).copyWith(runtime: 155);
      final twice = m.seenAgain(t0);
      expect(twice.viewings, [t0, t1]);
      expect(twice.seenAt, t0);
      expect(twice.minutesWatched, 310);
      final once = twice.withoutViewing(t0, t1);
      expect(once.viewings, [t1]);
      // The last viewing of a seen movie stays.
      expect(once.withoutViewing(t1, t1).viewings, [t1]);
    });

    test('to see again: a mark for what is seen, off once seen or moved', () {
      final waiting = Movie.fromResult(
        dune,
        status: MovieStatus.porVer,
        now: t0,
      );
      expect(waiting.wantedAgain(true, t1), waiting);
      final seen = waiting.withStatus(MovieStatus.vista, t0);
      final wanted = seen.wantedAgain(true, t1);
      expect(wanted.again, isTrue);
      expect(wanted.seenAgain(t1).again, isFalse);
      final dropped = wanted.withStatus(MovieStatus.abandonada, t1);
      expect(dropped.again, isFalse);
      // The way back brings the mark back.
      expect(dropped.takenBack(wanted, dropped, t1), wanted);
    });

    test('what is said of a viewing stays with it, and goes with it', () {
      final m = Movie.fromResult(
        dune,
        status: MovieStatus.vista,
        now: t0,
      ).seenAgain(t1);
      final noted = m
          .withViewingNote(t0, ' En el cine ', t1)
          .withViewingNote(t1, 'Con mi hermana', t1);
      expect(
        (noted.noteOf(t0), noted.noteOf(t1)),
        ('En el cine', 'Con mi hermana'),
      );
      // A day it wasn't seen has nothing to say.
      expect(noted.withViewingNote(DateTime(2020), 'x', t1), noted);
      expect(noted.withViewingNote(t0, '  ', t1).noteOf(t0), isNull);
      final left = noted.withoutViewing(t0, t1);
      expect(left.viewingNotes, {t1.millisecondsSinceEpoch: 'Con mi hermana'});
      // And comes back with it.
      expect(left.withViewingBack(t0, noted.noteOf(t0), t1), noted);
    });

    test('details fill in only what is missing', () {
      final m = Movie.fromResult(dune, status: MovieStatus.porVer, now: t0);
      const d = MovieResult(
        id: 438631,
        title: 'Dune',
        runtime: 155,
        directors: ['Denis Villeneuve'],
        imdbId: 'tt1160419',
        genres: ['drama'],
      );
      final next = m.enrichedWith(d, t1)!;
      expect(next.runtime, 155);
      expect(next.directors, ['Denis Villeneuve']);
      expect(next.imdbUrl, 'https://www.imdb.com/title/tt1160419/');
      expect(next.genres, ['cienciaFiccion', 'aventura'], reason: 'kept');
      expect(next.enrichedWith(d, t1), isNull, reason: 'nothing new');
    });
  });

  group('MovieQuery and MovieStats', () {
    Movie movie(
      String title,
      MovieStatus s, {
      int? year,
      double? rating,
      List<String> genres = const [],
      List<String> directors = const [],
      int runtime = 100,
      DateTime? updated,
    }) => Movie(
      id: title,
      title: title,
      status: s,
      year: year,
      rating: rating,
      genres: genres,
      directors: directors,
      runtime: runtime,
      viewings: s.isSeen ? [t0] : const [],
      addedAt: t0,
      updatedAt: updated ?? t0,
    );
    final all = [
      movie(
        'Él',
        MovieStatus.vista,
        year: 2013,
        rating: 5,
        genres: ['romance', 'drama'],
        directors: ['Spike Jonze'],
        updated: t1,
      ),
      movie(
        'Alien',
        MovieStatus.porVer,
        year: 1979,
        genres: ['terror', 'cienciaFiccion'],
      ),
      movie(
        'Contacto',
        MovieStatus.vista,
        year: 1997,
        rating: 3,
        genres: ['cienciaFiccion', 'drama'],
      ),
    ];

    test('filters by status, genre and search (accents, director, year)', () {
      expect(const MovieQuery(status: MovieStatus.vista).apply(all).length, 2);
      expect(const MovieQuery(genres: {'cienciaFiccion'}).apply(all).length, 2);
      // Several genres: a title with any of them.
      expect(
        const MovieQuery(genres: {'romance', 'terror'}).apply(all).length,
        2,
      );
      expect(const MovieQuery(search: 'el').apply(all).single.title, 'Él');
      expect(const MovieQuery(search: 'jonze').apply(all).single.title, 'Él');
      expect(const MovieQuery(search: '1979').apply(all).single.title, 'Alien');
    });

    test('sorts', () {
      List<String> by(MovieSort s) =>
          MovieQuery(sort: s).apply(all).map((m) => m.title).toList();
      expect(by(MovieSort.recientes).first, 'Él');
      expect(by(MovieSort.titulo), ['Alien', 'Contacto', 'Él']);
      expect(by(MovieSort.anio), ['Él', 'Contacto', 'Alien']);
      expect(by(MovieSort.nota), ['Él', 'Contacto', 'Alien']);
    });

    test('the shortest first: by what is left to watch', () {
      Movie of(
        String title,
        int? runtime, {
        bool series = false,
        int? episodes,
        int seen = 0,
      }) => Movie(
        id: title,
        title: title,
        status: MovieStatus.porVer,
        isSeries: series,
        runtime: runtime,
        episodes: episodes,
        episodesSeen: seen,
        addedAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );
      final sorted = const MovieQuery(sort: MovieSort.corto).apply([
        of('sin duración', null),
        of('serie larga', 50, series: true, episodes: 20),
        of('por terminar', 50, series: true, episodes: 20, seen: 18),
        of('película', 120),
        of('corta', 80),
        of('sin capítulos', 20, series: true),
      ]);
      expect(sorted.map((m) => m.title), [
        'corta',
        'por terminar',
        'película',
        'serie larga',
        'sin capítulos',
        'sin duración',
      ]);
    });

    test('stats', () {
      final s = MovieStats.of(all);
      expect(s.total, 3);
      expect(s.seen, 2);
      expect(s.toSee, 1);
      expect(s.viewings, 2);
      expect(s.minutes, 200);
      expect(s.topGenre, 'drama');
    });
  });

  test('a /movie answer parses with its details', () {
    final m = MovieResult.fromJson({
      'id': 129,
      'title': 'El viaje de Chihiro',
      'originalTitle': '千と千尋の神隠し',
      'year': 2001,
      'poster': '/c.jpg',
      'backdrop': null,
      'genres': ['animacion'],
      'rating': 85,
      'summary': 'Chihiro…',
      'releaseDate': '2001-07-20',
      'runtime': 125,
      'tagline': null,
      'directors': ['Hayao Miyazaki'],
      'cast': [
        {'name': 'Rumi Hiiragi', 'character': 'Chihiro', 'photo': null},
      ],
      'imdbId': 'tt0245429',
      'imdbRating': 8.6,
      'imdbVotes': 900000,
      'watch': {
        'region': 'CL',
        'link': 'https://www.themoviedb.org/movie/129/watch?locale=CL',
        'stream': [
          {'name': 'Max', 'logo': '/max.jpg'},
        ],
        'free': <Object>[],
        'rent': [
          {'name': 'Apple TV', 'logo': null},
        ],
        'buy': <Object>[],
      },
    });
    expect(m.watch!.stream.single.name, 'Max');
    expect(m.watch!.rent.single.logo, isNull);
    expect(m.watch!.isEmpty, isFalse);
    expect(m.originalTitle, '千と千尋の神隠し');
    expect(m.releaseDate, DateTime(2001, 7, 20));
    expect(m.cast.single.character, 'Chihiro');
    expect(m.imdbRating, 8.6);
    expect(m.backdropUrl, isNull);
  });
}
