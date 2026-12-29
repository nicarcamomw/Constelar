/// Hands out what several rows found so that each title is in one of them
/// only: Explorar asks a dozen questions whose answers overlap (this week's
/// film is on Netflix, and among the decade's best too).
///
/// Who asks first gets it, and keeps it: a row already on the screen doesn't
/// lose a title because one above it came later, nor changes its order. Only
/// what a row found changing (another round, another library) deals its part
/// again.
class OnceEach {
  final _rows = <Object, ({List<Object> from, Set<Object> kept})>{};

  /// What of [came] goes in [row]: what no other row has, [most] at most.
  ///
  /// [whole]: all of it, whoever had it (a ranking with gaps isn't one): the
  /// others give it up. Left with fewer than [least] because of what others
  /// have, a row is better left out: it gives nothing, and takes nothing.
  List<T> share<T>(
    Object row,
    List<T> came,
    Object Function(T) keyOf, {
    int? most,
    int least = 3,
    bool whole = false,
  }) {
    final from = [for (final x in came) keyOf(x)];
    var had = _rows[row];
    if (had == null || !_same(had.from, from)) {
      _rows.remove(row);
      final kept = <Object>{};
      for (final k in from) {
        if (most != null && kept.length >= most) break;
        if (whole || !_rows.values.any((r) => r.kept.contains(k))) kept.add(k);
      }
      if (whole) {
        for (final r in _rows.values) {
          r.kept.removeAll(kept);
        }
      } else if (kept.length < least && kept.length < from.length) {
        kept.clear();
      }
      _rows[row] = had = (from: from, kept: kept);
    }
    // Twice in what came: once.
    final out = <Object, T>{};
    for (final (i, x) in came.indexed) {
      if (had.kept.contains(from[i])) out.putIfAbsent(from[i], () => x);
    }
    return out.values.toList();
  }

  /// Only [rows] are left: what the others had is free again.
  void only(Set<Object> rows) => _rows.removeWhere((r, _) => !rows.contains(r));

  /// Nothing dealt yet.
  bool get isEmpty => _rows.values.every((r) => r.kept.isEmpty);

  /// All of it dealt again.
  void clear() => _rows.clear();

  static bool _same(List<Object> a, List<Object> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
