import '../logic/library_query.dart' show normalize;
import '../logic/fuzzy.dart';
import 'movie_result.dart';

/// The words of [query] worth searching alone when the whole of it found
/// no one like it ("morgan freman" → morgan, freman): two at least, of
/// three letters or more.
List<String> peopleRetryWords(String query) {
  final words = [
    for (final w in query.trim().split(RegExp(r'\s+')))
      if (w.length >= 3) w,
  ];
  return words.length >= 2 ? words : const [];
}

/// Whether [found] holds someone whose name is what [query] meant.
bool peopleFound(String query, List<PersonResult> found) =>
    found.any((p) => fuzzyLikeness(query, p.name) >= kFuzzyMatch);

/// Everyone in [lists] once, the names most like [query] first; those too
/// far from it left out (unless no one is near: then all, as they came).
List<PersonResult> rankPeople(String query, List<List<PersonResult>> lists) {
  final seen = <int>{};
  final all = [
    for (final list in lists)
      for (final p in list)
        if (seen.add(p.id)) p,
  ];
  final scored = [
    for (final (i, p) in all.indexed) (i, p, fuzzyLikeness(query, p.name)),
  ];
  final near = scored.where((s) => s.$3 >= 0.6).toList()
    ..sort((a, b) {
      final by = b.$3.compareTo(a.$3);
      return by != 0 ? by : a.$1.compareTo(b.$1);
    });
  return near.isEmpty ? all : [for (final s in near) s.$2];
}

/// Of the people a search of titles found, the ones who go by [query] (or
/// begin to: "tom han"), to show over them. The service names many no one
/// knows: only those with a photo.
List<PersonResult> peopleNamed(String query, List<PersonResult> found) {
  final typed = normalize(query).split(' ').where((w) => w.isNotEmpty);
  bool begins(String name) {
    final words = normalize(name).split(' ');
    return typed.every((t) => words.any((w) => w.startsWith(t)));
  }

  return [
    for (final p in found)
      if (p.photo != null &&
          (begins(p.name) || fuzzyLikeness(query, p.name) >= kFuzzyMatch))
        p,
  ];
}
