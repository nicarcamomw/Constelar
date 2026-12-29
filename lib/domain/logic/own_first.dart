import 'fuzzy.dart';

/// Of [all], what [typed] names, the best fit first: from two letters, the
/// ones whose words begin so; from three, those meant by a typo too. [names]
/// are a title's own; [makers], who's behind it, from four letters and after
/// the titles.
List<T> namedBy<T>(
  String typed,
  Iterable<T> all, {
  required Iterable<String> Function(T) names,
  Iterable<String> Function(T)? makers,
}) {
  final words = typed.trim();
  if (words.length < 2) return const [];
  final found = <(int, int, T)>[];
  for (final (i, t) in all.indexed) {
    final own = names(t);
    var fit = fuzzyFit(words, own) * 2;
    if (fit == 0 && own.any((n) => fuzzyMatches(words, n))) fit = 1;
    if (fit == 0 &&
        words.length >= 4 &&
        makers != null &&
        fuzzyFit(words, makers(t)) > 0) {
      fit = -1;
    }
    if (fit != 0) found.add((fit, i, t));
  }
  found.sort((a, b) {
    final c = b.$1.compareTo(a.$1);
    return c != 0 ? c : a.$2.compareTo(b.$2);
  });
  return [for (final f in found) f.$3];
}

/// Whether [names] are what [typed] asks for, and not just something the
/// words brought along.
bool answers(String typed, Iterable<String> names) =>
    fuzzyFit(typed, names) > 0 || names.any((n) => fuzzyMatches(typed, n));
