import 'csv.dart';
import 'imported_title.dart';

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
  static List<ImportedTitle> parse(Map<String, String> csvs) {
    final films = <String, ImportedTitle>{};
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
          ImportedTitle.keyOf(name, year),
          () => ImportedTitle(name: name, year: year),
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
}
