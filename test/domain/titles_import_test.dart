import 'package:constelar/domain/sunny/csv.dart';
import 'package:constelar/domain/sunny/imdb.dart';
import 'package:constelar/domain/sunny/imported_title.dart';
import 'package:constelar/domain/sunny/letterboxd.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:flutter_test/flutter_test.dart';

const diary = '''Date,Name,Year,Letterboxd URI,Rating,Rewatch,Tags,Watched Date
2024-03-10,Dune: Part Two,2024,https://boxd.it/a1,4.5,,,2024-03-09
2024-06-02,"Crouching Tiger, Hidden Dragon",2000,https://boxd.it/a2,5,,,2024-06-01
2025-01-05,Dune: Part Two,2024,https://boxd.it/a3,5,Yes,,2025-01-04
''';

const watched = '''Date,Name,Year,Letterboxd URI
2023-01-02,Amélie,2001,https://boxd.it/f1
2024-03-10,Dune: Part Two,2024,https://boxd.it/f2
''';

const ratings = '''Date,Name,Year,Letterboxd URI,Rating
2023-01-02,Amélie,2001,https://boxd.it/f1,3.5
2024-03-10,Dune: Part Two,2024,https://boxd.it/f2,5
''';

const reviews =
    '''Date,Name,Year,Letterboxd URI,Rating,Rewatch,Review,Tags,Watched Date
2024-06-02,"Crouching Tiger, Hidden Dragon",2000,https://boxd.it/r1,5,,"Bamboo forest.
""Unforgettable""",,2024-06-01
''';

const watchlist = '''Date,Name,Year,Letterboxd URI
2022-05-05,Perfect Days,2023,https://boxd.it/w1
''';

void main() {
  group('CSV', () {
    test('quotes, commas and line breaks inside a field', () {
      final rows = Csv.parse('﻿a,b\r\n"x, y","1\n""2"""\n');
      expect(rows, [
        ['a', 'b'],
        ['x, y', '1\n"2"'],
      ]);
    });
  });

  group('Letterboxd export', () {
    final films = {
      for (final f in LetterboxdExport.parse({
        'letterboxd-user/diary.csv': diary,
        'watched.csv': watched,
        'ratings.csv': ratings,
        'reviews.csv': reviews,
        'watchlist.csv': watchlist,
        'deleted/diary.csv': 'Name,Year\nGhost,1990\n',
      }))
        f.name: f,
    };

    test('one film per name and year, from every file', () {
      expect(films.keys.toSet(), {
        'Dune: Part Two',
        'Crouching Tiger, Hidden Dragon',
        'Amélie',
        'Perfect Days',
      });
    });

    test('seen on its diary days, oldest first, the latest stars', () {
      final dune = films['Dune: Part Two']!;
      expect(dune.seenOn, [DateTime(2024, 3, 9, 21), DateTime(2025, 1, 4, 21)]);
      expect(dune.rating, 5);
    });

    test('without a diary entry: seen the day it was logged', () {
      final amelie = films['Amélie']!;
      expect(amelie.seenOn, [DateTime(2023, 1, 2, 21)]);
      expect(amelie.rating, 3.5, reason: 'its halves kept');
    });

    test('a review with commas, quotes and lines', () {
      expect(
        films['Crouching Tiger, Hidden Dragon']!.review,
        'Bamboo forest.\n"Unforgettable"',
      );
    });

    test('only in the watchlist: waiting', () {
      final p = films['Perfect Days']!;
      expect(p.seen, isFalse);
      expect(p.watchlist, isTrue);
    });

    test('a renamed CSV told by its columns', () {
      expect(LetterboxdExport.guess(diary), 'diary.csv');
      expect(LetterboxdExport.guess(reviews), 'reviews.csv');
      expect(LetterboxdExport.guess(ratings), 'ratings.csv');
      expect(LetterboxdExport.guess(watched), 'watched.csv');
      expect(LetterboxdExport.guess('a,b\n1,2\n'), isNull);
    });
  });

  group('IMDb export', () {
    const ratings =
        'Const,Your Rating,Date Rated,Title,Original Title,URL,Title Type,'
        'IMDb Rating,Runtime (mins),Year,Genres,Num Votes,Release Date,Directors\n'
        'tt1160419,9,2024-03-09,Dune,Dune: Part One,https://www.imdb.com/title/tt1160419,Movie,8.0,155,2021,"Action, Adventure",900000,2021-09-03,Denis Villeneuve\n'
        'tt0903747,10,2023-01-02,Breaking Bad,Breaking Bad,https://x,TV Series,9.5,45,2008,Crime,2000000,2008-01-20,\n'
        'tt2301451,10,2023-01-02,Ozymandias,Ozymandias,https://x,TV Episode,10,47,2013,Crime,200000,2013-09-15,Rian Johnson\n'
        'tt2140553,8,2023-01-02,The Last of Us,The Last of Us,https://x,Video Game,9.7,,2013,Action,70000,2013-06-14,\n';
    const watchlist =
        'Position,Const,Created,Modified,Description,Title,Original Title,URL,'
        'Title Type,IMDb Rating,Runtime (mins),Year,Genres,Num Votes,'
        'Release Date,Directors,Your Rating,Date Rated\n'
        '1,tt27503384,2024-05-05,2024-05-05,,Perfect Days,Perfect Days,https://x,Movie,7.9,124,2023,Drama,100000,2023-12-21,Wim Wenders,,\n'
        '2,tt1160419,2022-01-01,2022-01-01,,Dune,Dune,https://x,Movie,8.0,155,2021,Action,900000,2021-09-03,Denis Villeneuve,9,2024-03-09\n'
        '3,tt7366338,2022-02-02,2022-02-02,,Chernobyl,Chernobyl,https://x,TV Mini Series,9.3,330,2019,Drama,900000,2019-05-06,,,\n';

    test('told from Letterboxd by its columns, whatever its name', () {
      expect(ImdbExport.reads(ratings), isTrue);
      expect(ImdbExport.reads(watchlist), isTrue);
      expect(ImdbExport.reads(diary), isFalse);
      expect(ImdbExport.parse([diary]), isEmpty);
      expect(LetterboxdExport.parse({'ratings.csv': ratings}), isEmpty);
    });

    test('rated: seen that day, in halves; in the list: waiting', () {
      final all = {
        for (final t in ImdbExport.parse([ratings, watchlist])) t.imdbId: t,
      };
      expect(
        all.keys,
        unorderedEquals(['tt1160419', 'tt0903747', 'tt27503384', 'tt7366338']),
        reason: 'no episodes, no games, each once',
      );
      final dune = all['tt1160419']!;
      expect(dune.seenOn, [DateTime(2024, 3, 9, 21)]);
      expect(dune.rating, 4.5);
      expect(dune.added, DateTime(2022, 1, 1, 21));
      expect(dune.isSeries, isFalse);
      expect(all['tt0903747']!.isSeries, isTrue);
      expect(all['tt7366338']!.isSeries, isTrue);
      expect(all['tt7366338']!.seen, isFalse);
      expect(all['tt27503384']!.watchlist, isTrue);
    });

    test('an old one: other names, other dates', () {
      const old =
          '"position","const","created","modified","description","Title",'
          '"Title type","Directors","You rated","IMDb Rating","Runtime (mins)",'
          '"Year","Genres","Num. Votes","Release Date (month/day/year)","URL"\n'
          '"1","tt0133093","Sun Mar  4 00:00:00 2012","","","The Matrix",'
          '"Feature Film","","9","8.7","136","1999","action","900000","1999-03-31","http://x"\n';
      final m = ImdbExport.parse([old]).single;
      expect(m.seenOn, [DateTime(2012, 3, 4, 21)]);
      expect(m.rating, 4.5);
      expect(m.isSeries, isFalse);
    });
  });

  group('matching TMDB', () {
    final film = ImportedTitle(name: 'Amélie', year: 2001);
    test('the same title and year, in its own language', () {
      final r = film.pick(const [
        MovieResult(id: 1, title: 'Amélie', year: 2018),
        MovieResult(id: 2, title: 'Amélie', isSeries: true, year: 2001),
        MovieResult(
          id: 194,
          title: 'Amelie',
          originalTitle: 'Le Fabuleux Destin d\'Amélie Poulain',
          year: 2001,
        ),
      ]);
      expect(r?.id, 194);
    });

    test('a translated title: the one of its year', () {
      final r = ImportedTitle(name: 'Spirited Away', year: 2001).pick(const [
        MovieResult(id: 9, title: 'El viaje de Chihiro', year: 2001),
        MovieResult(id: 8, title: 'Spirited', year: 2022),
      ]);
      expect(r?.id, 9);
    });

    test('the best known of its year isn\'t it for being so', () {
      const known = [
        MovieResult(id: 1, title: 'Los juegos del hambre', year: 2012),
        MovieResult(id: 2, title: 'Los vengadores', year: 2012),
      ];
      final film = ImportedTitle(name: 'The Hunt', year: 2012);
      // Two of that year, neither called so: missing, rather than wrong.
      expect(film.pick(known), isNull);
      expect(
        film.pick(const [
          ...known,
          MovieResult(id: 3, title: 'The Hunt: Jagten', year: 2012),
        ])?.id,
        3,
      );
    });

    test('a title in another script: only its own', () {
      final seven = ImportedTitle(name: '七人の侍', year: 1954);
      expect(
        seven.pick(const [
          MovieResult(id: 1, title: 'Ikiru', originalTitle: '生きる', year: 1953),
        ]),
        isNull,
      );
      expect(
        seven.pick(const [
          MovieResult(
            id: 1,
            title: 'Godzilla',
            originalTitle: 'ゴジラ',
            year: 1954,
          ),
          MovieResult(
            id: 346,
            title: 'Los siete samuráis',
            originalTitle: '七人の侍',
            year: 1954,
          ),
        ])?.id,
        346,
      );
    });

    test('nothing of its year or alike: missing, not wrong', () {
      expect(
        film.pick(const [MovieResult(id: 5, title: 'Other', year: 1990)]),
        isNull,
      );
    });
  });

  group('into the library', () {
    final now = DateTime(2026, 12, 15, 12);
    const r = MovieResult(id: 438631, title: 'Dune: Parte dos', year: 2024);
    final film = ImportedTitle(name: 'Dune: Part Two', year: 2024)
      ..viewings.addAll([DateTime(2024, 3, 9, 21), DateTime(2025, 1, 4, 21)])
      ..stars = 4.5
      ..added = DateTime(2024, 3, 10, 21);

    test('new: seen on its days, rated, added when first seen', () {
      final m = film.toMovie(r, now: now)!;
      expect(m.id, 'tmdb:438631');
      expect(m.status, MovieStatus.vista);
      expect(m.viewings, film.viewings);
      expect(m.rating, 4.5);
      expect(m.addedAt, DateTime(2024, 3, 9, 21));
    });

    test('already there: gains days and stars, keeps its own', () {
      final owned = Movie(
        id: 'tmdb:438631',
        tmdbId: 438631,
        title: 'Dune: Parte dos',
        status: MovieStatus.vista,
        rating: 3,
        viewings: [DateTime(2024, 3, 9, 18)],
        addedAt: DateTime(2024, 3, 1),
        updatedAt: DateTime(2024, 3, 9),
      );
      final m = film.toMovie(null, owned: owned, now: now)!;
      expect(m.viewings, [DateTime(2024, 3, 9, 18), DateTime(2025, 1, 4, 21)]);
      expect(m.rating, 3, reason: 'its own stars stay');
      // Nothing new the second time.
      expect(film.toMovie(null, owned: m, now: now), isNull);
    });

    test('a day it was only logged adds none to one with its own', () {
      final logged = ImportedTitle(name: 'Dune: Part Two', year: 2024)
        ..logged = DateTime(2024, 3, 12, 21)
        ..stars = 4;
      final owned = Movie(
        id: 'tmdb:438631',
        title: 'Dune: Parte dos',
        status: MovieStatus.vista,
        viewings: [DateTime(2024, 3, 9, 18)],
        addedAt: DateTime(2024, 3, 1),
        updatedAt: DateTime(2024, 3, 9),
      );
      final m = logged.toMovie(null, owned: owned, now: now)!;
      expect(m.viewings, owned.viewings);
      expect(m.rating, 4);
      expect(logged.toMovie(null, owned: m, now: now), isNull);
    });

    test('a series: rated is finished, unless it is being watched', () {
      const show = MovieResult(id: 1396, title: 'Breaking Bad', isSeries: true);
      final rated =
          ImportedTitle(name: 'Breaking Bad', year: 2008, isSeries: true)
            ..logged = DateTime(2023, 1, 2, 21)
            ..stars = 5;
      final m = rated.toMovie(show, now: now)!;
      expect((m.id, m.isSeries), ('tv:1396', true));
      expect(m.status, MovieStatus.vista);
      expect(m.episodesAt, DateTime(2023, 1, 2, 21));
      Movie mine(MovieStatus s) => Movie(
        id: 'tv:1396',
        title: 'Breaking Bad',
        isSeries: true,
        episodes: 62,
        episodesSeen: s == MovieStatus.viendo ? 12 : 0,
        status: s,
        addedAt: DateTime(2022),
        updatedAt: DateTime(2022),
      );
      final going = rated.toMovie(
        null,
        owned: mine(MovieStatus.viendo),
        now: now,
      )!;
      expect((going.status, going.episodesSeen), (MovieStatus.viendo, 12));
      expect(going.viewings, isEmpty);
      expect(going.rating, 5);
      final done = rated.toMovie(
        null,
        owned: mine(MovieStatus.porVer),
        now: now,
      )!;
      expect((done.status, done.episodesSeen), (MovieStatus.vista, 62));
      expect(done.episodesAt, DateTime(2023, 1, 2, 21));
    });

    test('waiting in the library moves to seen', () {
      final owned = Movie(
        id: 'tmdb:438631',
        tmdbId: 438631,
        title: 'Dune: Parte dos',
        status: MovieStatus.porVer,
        addedAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );
      final m = film.toMovie(null, owned: owned, now: now)!;
      expect(m.status, MovieStatus.vista);
      expect(m.viewings, film.viewings);
    });

    test('seen today, brought before the evening: seen now', () {
      // Its day has no hour, and is read as that evening's.
      final today = ImportedTitle(name: 'Dune: Part Two', year: 2024)
        ..viewings.add(DateTime(2026, 12, 15, 21))
        ..stars = 4
        ..review = 'Enorme.';
      final m = today.toMovie(r, now: now)!;
      expect(m.status, MovieStatus.vista);
      expect(m.viewings, [now]);
      expect((m.rating, m.review), (4, 'Enorme.'));
      expect(m.updatedAt, now);
      // Brought again that night: the same viewing, not another.
      final night = DateTime(2026, 12, 15, 23);
      expect(today.toMovie(null, owned: m, now: night), isNull);
    });

    test('a day after now is not a viewing', () {
      final ahead = ImportedTitle(name: 'X', year: 2026)
        ..viewings.add(DateTime(2027, 1, 1, 21));
      expect(ahead.toMovie(r, now: now), isNull);
    });
  });
}
