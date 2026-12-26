import 'csv.dart';
import 'imported_title.dart';

/// An IMDb export: one CSV for what was rated, another for each list (the
/// watchlist too). Its columns have changed names over the years, and only
/// the id is in all of them.
abstract final class ImdbExport {
  static const _ids = 'const';
  static const _rated = ['your rating', 'you rated'];
  static const _ratedOn = ['date rated', 'date added', 'created'];
  static const _created = ['created', 'date added', 'date rated'];

  /// Whether [csv] is one, by its columns.
  static bool reads(String csv) {
    final rows = Csv.parse(csv.length > 4000 ? csv.substring(0, 4000) : csv);
    if (rows.isEmpty) return false;
    final head = _head(rows.first);
    return head.contains(_ids) && head.contains('title');
  }

  static List<String> _head(List<String> row) => [
    for (final h in row) h.trim().toLowerCase(),
  ];

  /// The films and series in [csvs], each once: rated, it's seen (the day
  /// it was rated, as IMDb doesn't tell another); only in a list, it waits.
  /// Episodes on their own and games are left out.
  static List<ImportedTitle> parse(Iterable<String> csvs) {
    final titles = <String, ImportedTitle>{};
    for (final csv in csvs) {
      if (!reads(csv)) continue;
      final rows = Csv.parse(csv);
      final head = _head(rows.first);
      for (final row in rows.skip(1)) {
        String? col(Iterable<String> names) {
          for (final name in names) {
            final i = head.indexOf(name);
            if (i < 0 || i >= row.length) continue;
            final v = row[i].trim();
            if (v.isNotEmpty) return v;
          }
          return null;
        }

        final id = col(const [_ids]);
        final name = col(const ['title']);
        if (id == null || !id.startsWith('tt') || name == null) continue;
        final series = _isSeries(col(const ['title type']));
        if (series == null) continue;
        final title = titles.putIfAbsent(
          id,
          () => ImportedTitle(
            name: name,
            originalName: col(const ['original title']),
            year: int.tryParse(col(const ['year']) ?? ''),
            imdbId: id,
            isSeries: series,
          ),
        );
        final created = _date(col(_created));
        if (created != null &&
            (title.added == null || created.isBefore(title.added!))) {
          title.added = created;
        }
        final stars = double.tryParse(col(_rated) ?? '');
        if (stars != null && stars > 0) {
          title
            ..stars = stars / 2
            ..logged = _date(col(_ratedOn)) ?? title.logged ?? created;
        } else {
          title.watchlist = true;
        }
      }
    }
    return titles.values.toList();
  }

  /// "TV Mini Series", "tvSeries": true. "Movie", "TV Movie", "Short":
  /// false. Null for what isn't a title of its own here.
  static bool? _isSeries(String? type) {
    final t = (type ?? '').toLowerCase().replaceAll(RegExp('[^a-z]'), '');
    if (t.contains('episode') || t.contains('game') || t.contains('podcast')) {
      return null;
    }
    if (t == 'musicvideo') return null;
    return t.contains('series');
  }

  static const _months = [
    'jan', 'feb', 'mar', 'apr', 'may', 'jun', //
    'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
  ];

  /// `2024-03-09`, or as old exports wrote it, `Sat Mar  9 00:00:00 2024`:
  /// that day, in the evening.
  static DateTime? _date(String? s) {
    if (s == null) return null;
    if (RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s) case final m?) {
      return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), 21);
    }
    final m = RegExp(r'^\w{3} (\w{3}) +(\d{1,2}) .*?(\d{4})$').firstMatch(s);
    final month = _months.indexOf(m?[1]?.toLowerCase() ?? '');
    if (m == null || month < 0) return null;
    return DateTime(int.parse(m[3]!), month + 1, int.parse(m[2]!), 21);
  }
}
