import 'dart:math' as math;

/// How much each genre of a library is liked: what was loved counts most,
/// what was finished counts, what was left or rated low counts against.
Map<String, int> tasteOf<T>(
  Iterable<T> items, {
  required List<String> Function(T) genres,
  required double? Function(T) rating,
  required bool Function(T) finished,
  required bool Function(T) dropped,
}) {
  final taste = <String, int>{};
  for (final x in items) {
    final r = rating(x);
    final weight = switch (r) {
      _ when dropped(x) => -2,
      null => finished(x) ? 1 : 0,
      >= 4.5 => 4,
      >= 4 => 3,
      >= 3 => 1,
      _ => -2,
    };
    if (weight == 0) continue;
    // The first ones say what it is; the rest, what it also has.
    for (final g in genres(x).take(2)) {
      taste[g] = (taste[g] ?? 0) + weight;
    }
  }
  return taste;
}

/// A genre from [taste], by luck: the more it's liked, the likelier, among
/// the [most] liked ones. Null when nothing is liked yet.
String? genreByLuck(Map<String, int> taste, math.Random luck, {int most = 5}) {
  final liked = [
    for (final e in taste.entries)
      if (e.value > 0) e,
  ]..sort((a, b) => b.value.compareTo(a.value));
  final top = liked.take(most).toList();
  if (top.isEmpty) return null;
  final all = top.fold(0, (sum, e) => sum + e.value);
  var at = luck.nextInt(all);
  for (final e in top) {
    at -= e.value;
    if (at < 0) return e.key;
  }
  return top.last.key;
}

/// What was picked, and the genre it was picked for (none: by luck alone).
typedef Surprise<T> = ({T title, String? genre});

/// Picks one title the Controller doesn't have: of a genre they like, well
/// thought of, from a different page each time. Never the same twice until
/// there's nothing else.
class Surprises<T> {
  Surprises({
    required this.taste,
    required this.ask,
    required this.keyOf,
    required this.isNew,
    math.Random? luck,
  }) : _luck = luck ?? math.Random();

  /// Asked each time: the library may have changed.
  final Map<String, int> Function() taste;

  /// Page [page] (from 0) of the best of [genre], or of all.
  final Future<List<T>> Function(String? genre, int page) ask;
  final Object Function(T) keyOf;
  final bool Function(T) isNew;
  final math.Random _luck;
  final _offered = <Object>{};

  static const _pages = 3;

  /// Null: nothing new was found. Throws what [ask] throws.
  Future<Surprise<T>?> next() async {
    final genre = genreByLuck(taste(), _luck);
    final page = _luck.nextInt(_pages);
    // From the luckiest to the surest: another page, the first, and the
    // best of everything.
    final ways = <(String?, int)>{
      (genre, page),
      (genre, 0),
      (null, page),
      (null, 0),
    };
    for (var again = 0; again < 2; again++) {
      for (final (g, p) in ways) {
        final found = [
          for (final x in await ask(g, p))
            if (isNew(x) && !_offered.contains(keyOf(x))) x,
        ];
        if (found.isEmpty) continue;
        final x = found[_luck.nextInt(found.length)];
        _offered.add(keyOf(x));
        return (title: x, genre: g);
      }
      // All of them were offered: from the start.
      if (_offered.isEmpty) break;
      _offered.clear();
    }
    return null;
  }
}
