import 'dart:math' as math;

import '../logic/library_query.dart' show normalize;
import 'movie.dart';
import 'movie_result.dart';
import '../logic/rating.dart';

/// A film as a Letterboxd export tells it: what was seen and when, the
/// stars, the review, or only that it waits in the watchlist. The files
/// tell the same film apart by name and year (each diary entry has its
/// own link, not the film's).
class LetterboxdFilm {
  LetterboxdFilm({required this.name, this.year});

  final String name;
  final int? year;

  /// Days it was seen (the diary's), oldest first, one per day.
  final viewings = <DateTime>[];

  /// When it was logged as seen, for a film seen without a diary entry.
  DateTime? logged;

  /// When it went into the watchlist (or was first logged at all).
  DateTime? added;

  /// Letterboxd's stars, 0.5..5.
  double? stars;
  String? review;
  bool watchlist = false;

  bool get seen => viewings.isNotEmpty || logged != null;

  /// Its stars as Sunny keeps them: the same, in halves.
  double? get rating => Rating.of(stars);

  /// The days it was seen: the diary's, or the day it was logged.
  List<DateTime> get seenOn => viewings.isNotEmpty ? viewings : [?logged];

  String get key => keyOf(name, year);

  static String keyOf(String name, int? year) =>
      '${normalize(name)}|${year ?? ''}';
}

/// A Letterboxd export (its CSV files, by name) read into films.
abstract final class LetterboxdExport {
  /// The files it reads, in the order they're read (the latest word last:
  /// a rating in ratings.csv is the film's rating now).
  static const files = [
    'watchlist.csv',
    'watched.csv',
    'diary.csv',
    'reviews.csv',
    'ratings.csv',
  ];

  /// Whether [name] (a path inside the ZIP, or a file) is one it reads.
  static bool reads(String name) => files.contains(_base(name));

  static bool _setAside(String path) {
    final p = path.toLowerCase().replaceAll('\\', '/');
    return p.contains('deleted/') || p.contains('orphaned/');
  }

  /// Which of its files [csv] is, by its columns; null if none.
  static String? guess(String csv) {
    final rows = Csv.parse(csv.length > 4000 ? csv.substring(0, 4000) : csv);
    if (rows.isEmpty) return null;
    final head = {for (final h in rows.first) h.trim().toLowerCase()};
    if (!head.contains('name') || !head.contains('letterboxd uri')) {
      return null;
    }
    if (head.contains('review')) return 'reviews.csv';
    if (head.contains('watched date')) return 'diary.csv';
    if (head.contains('rating')) return 'ratings.csv';
    return 'watched.csv';
  }

  static String _base(String name) =>
      name.split(RegExp(r'[/\\]')).last.toLowerCase();

  /// The films in [csvs] (file name → its text), watchlist and seen.
  /// Rows it can't read are skipped.
  static List<LetterboxdFilm> parse(Map<String, String> csvs) {
    final films = <String, LetterboxdFilm>{};
    // What Letterboxd keeps of deleted or orphaned entries, in their own
    // folders under the same names, is left out.
    final byFile = {
      for (final e in csvs.entries)
        if (!_setAside(e.key)) _base(e.key): e.value,
    };
    for (final file in files) {
      final text = byFile[file];
      if (text == null) continue;
      final rows = Csv.parse(text);
      if (rows.isEmpty) continue;
      final head = [for (final h in rows.first) h.trim().toLowerCase()];
      String? col(List<String> row, String name) {
        final i = head.indexOf(name);
        if (i < 0 || i >= row.length) return null;
        final v = row[i].trim();
        return v.isEmpty ? null : v;
      }

      for (final row in rows.skip(1)) {
        final name = col(row, 'name');
        if (name == null) continue;
        final year = int.tryParse(col(row, 'year') ?? '');
        final film = films.putIfAbsent(
          LetterboxdFilm.keyOf(name, year),
          () => LetterboxdFilm(name: name, year: year),
        );
        final date = _date(col(row, 'date'));
        if (date != null &&
            (film.added == null || date.isBefore(film.added!))) {
          film.added = date;
        }
        final stars = double.tryParse(col(row, 'rating') ?? '');
        switch (file) {
          case 'watchlist.csv':
            film.watchlist = true;
          case 'watched.csv':
            film.logged ??= date;
          case 'diary.csv' || 'reviews.csv':
            final watched = _date(col(row, 'watched date')) ?? date;
            if (watched != null) _addDay(film.viewings, watched);
            if (stars != null) film.stars = stars;
            final review = col(row, 'review');
            if (review != null) film.review = review;
          case 'ratings.csv':
            if (stars != null) film.stars = stars;
        }
      }
    }
    return films.values.toList();
  }

  static void _addDay(List<DateTime> days, DateTime d) {
    if (days.any((x) => x == d)) return;
    days
      ..add(d)
      ..sort();
  }

  /// `2024-03-09` as that day, in the evening (when films are seen; a
  /// Letterboxd day has no hour).
  static DateTime? _date(String? s) {
    if (s == null) return null;
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s);
    if (m == null) return null;
    return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), 21);
  }

  /// Of TMDB's [results] for [film]'s name, the one it is: the same title
  /// and year first, then the most popular of its year, then a near year
  /// with a title alike. Null when none is it (better missing than wrong).
  static MovieResult? pick(LetterboxdFilm film, List<MovieResult> results) {
    final movies = [
      for (final r in results)
        if (!r.isSeries) r,
    ];
    if (movies.isEmpty) return null;
    final name = _plain(film.name);
    bool titled(MovieResult r) =>
        [r.title, ?r.originalTitle].any((t) => _plain(t) == name);
    bool alike(MovieResult r) => [r.title, ?r.originalTitle].any((title) {
      final t = _plain(title);
      return name.isNotEmpty &&
          t.isNotEmpty &&
          (t.contains(name) || name.contains(t));
    });

    final year = film.year;
    if (year == null) {
      for (final r in movies) {
        if (titled(r)) return r;
      }
      return null;
    }
    for (final r in movies) {
      if (r.year == year && titled(r)) return r;
    }
    for (final r in movies) {
      if (r.year == year) return r;
    }
    for (final r in movies) {
      if (r.year != null && (r.year! - year).abs() <= 1 && alike(r)) return r;
    }
    return null;
  }

  /// Letters and digits only, of any script: "Amélie" is "amelie",
  /// "Se7en." is "se7en", "千と千尋の神隠し" stays. A title with none ("!!!")
  /// is itself.
  static String _plain(String s) {
    final n = normalize(s);
    final plain = n.replaceAll(_notText, '');
    return plain.isEmpty ? n : plain;
  }

  static final _notText = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);

  /// [film] as a movie of the library, from TMDB's [r]: seen on its days
  /// (or waiting), with its stars and review. [owned] is the same movie
  /// already in the library: it keeps what it has and gains what the
  /// export adds (days seen, stars and a review it lacked). Null when the
  /// export adds nothing to it.
  static Movie? toMovie(
    LetterboxdFilm film,
    MovieResult? r, {
    Movie? owned,
    required DateTime now,
  }) {
    final days = [
      for (final d in film.seenOn)
        if (!d.isAfter(now)) d,
    ];
    final seen = days.isNotEmpty;
    if (!seen && !film.watchlist) return null;
    if (owned != null) {
      final viewings = [...owned.viewings];
      var more = false;
      for (final d in days) {
        if (viewings.any((v) => _sameDay(v, d))) continue;
        viewings.add(d);
        more = true;
      }
      viewings.sort();
      final status = seen && !owned.status.isSeen
          ? MovieStatus.vista
          : owned.status;
      final rating = owned.rating ?? film.rating;
      final review = owned.review ?? film.review;
      if (!more &&
          status == owned.status &&
          rating == owned.rating &&
          review == owned.review) {
        return null;
      }
      return owned.copyWith(
        status: status,
        viewings: status.isSeen ? viewings : owned.viewings,
        rating: rating,
        review: review,
        updatedAt: now,
      );
    }
    if (r == null) return null;
    final added = [
      ?film.added,
      if (days.isNotEmpty) days.first,
    ].fold<DateTime?>(null, (a, d) => a == null || d.isBefore(a) ? d : a);
    final base = Movie.fromResult(
      r,
      status: seen ? MovieStatus.vista : MovieStatus.porVer,
      now: now,
    );
    final at = added == null || added.isAfter(now) ? now : added;
    return Movie(
      id: base.id,
      tmdbId: base.tmdbId,
      title: base.title,
      originalTitle: base.originalTitle,
      year: base.year,
      poster: base.poster,
      backdrop: base.backdrop,
      genres: base.genres,
      runtime: base.runtime,
      directors: base.directors,
      imdbId: base.imdbId,
      status: base.status,
      rating: film.rating,
      review: film.review,
      viewings: days,
      addedAt: at,
      updatedAt: seen ? days.last : at,
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// How long to wait before asking TMDB again after the [n]th refusal
  /// for going too fast.
  static Duration backoff(int n) =>
      Duration(seconds: math.min(30, 2 * (1 << math.min(n, 4))));
}

/// RFC 4180 CSV: fields in quotes may hold commas, line breaks and doubled
/// quotes (Letterboxd's reviews do).
abstract final class Csv {
  static List<List<String>> parse(String text) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var quoted = false;
    var i = 0;
    // A byte-order mark at the start is not part of the first header.
    if (text.startsWith('﻿')) i = 1;
    void endField() {
      row.add(field.toString());
      field.clear();
    }

    void endRow() {
      endField();
      if (row.length > 1 || row.first.isNotEmpty) rows.add(row);
      row = <String>[];
    }

    while (i < text.length) {
      final c = text[i];
      if (quoted) {
        if (c == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          field.write(c);
        }
      } else if (c == '"') {
        quoted = true;
      } else if (c == ',') {
        endField();
      } else if (c == '\n' || c == '\r') {
        if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        endRow();
      } else {
        field.write(c);
      }
      i++;
    }
    if (field.isNotEmpty || row.isNotEmpty) endRow();
    return rows;
  }
}
