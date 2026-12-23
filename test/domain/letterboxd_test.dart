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

  group('matching TMDB', () {
    final film = LetterboxdFilm(name: 'Amélie', year: 2001);
    test('the same title and year, in its own language', () {
      final r = LetterboxdExport.pick(film, const [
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
      final r = LetterboxdExport.pick(
        LetterboxdFilm(name: 'Spirited Away', year: 2001),
        const [
          MovieResult(id: 9, title: 'El viaje de Chihiro', year: 2001),
          MovieResult(id: 8, title: 'Spirited', year: 2022),
        ],
      );
      expect(r?.id, 9);
    });

    test('a title in another script: only its own', () {
      final seven = LetterboxdFilm(name: '七人の侍', year: 1954);
      expect(
        LetterboxdExport.pick(seven, const [
          MovieResult(id: 1, title: 'Ikiru', originalTitle: '生きる', year: 1953),
        ]),
        isNull,
      );
      expect(
        LetterboxdExport.pick(seven, const [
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
        LetterboxdExport.pick(film, const [
          MovieResult(id: 5, title: 'Other', year: 1990),
        ]),
        isNull,
      );
    });
  });

  group('into the library', () {
    final now = DateTime(2026, 12, 15, 12);
    const r = MovieResult(id: 438631, title: 'Dune: Parte dos', year: 2024);
    final film = LetterboxdFilm(name: 'Dune: Part Two', year: 2024)
      ..viewings.addAll([DateTime(2024, 3, 9, 21), DateTime(2025, 1, 4, 21)])
      ..stars = 4.5
      ..added = DateTime(2024, 3, 10, 21);

    test('new: seen on its days, rated, added when first seen', () {
      final m = LetterboxdExport.toMovie(film, r, now: now)!;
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
      final m = LetterboxdExport.toMovie(film, null, owned: owned, now: now)!;
      expect(m.viewings, [DateTime(2024, 3, 9, 18), DateTime(2025, 1, 4, 21)]);
      expect(m.rating, 3, reason: 'its own stars stay');
      // Nothing new the second time.
      expect(LetterboxdExport.toMovie(film, null, owned: m, now: now), isNull);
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
      final m = LetterboxdExport.toMovie(film, null, owned: owned, now: now)!;
      expect(m.status, MovieStatus.vista);
      expect(m.viewings, film.viewings);
    });

    test('a day after now is not a viewing', () {
      final ahead = LetterboxdFilm(name: 'X', year: 2026)
        ..viewings.add(DateTime(2027, 1, 1, 21));
      expect(LetterboxdExport.toMovie(ahead, r, now: now), isNull);
    });
  });
}
