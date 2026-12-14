/// Matching that forgives typing, for the searches made on the phone (the
/// library, the cinema): "holow nite" finds Hollow Knight. The same rules
/// as the backend's (functions/src/fuzzy.ts), so both forgive alike.
library;

/// How alike words must be for a library search to count them a match.
const kFuzzyMatch = 0.8;

const _stop = {
  'the', 'of', 'a', 'an', 'and', 'de', 'del', 'la', 'el', 'los', 'las', //
  'y', 'en', 'to', 'in',
};

const _roman = {
  'ii': '2', 'iii': '3', 'iv': '4', 'v': '5', 'vi': '6', 'vii': '7', //
  'viii': '8', 'ix': '9', 'x': '10', 'xi': '11', 'xii': '12', 'xiii': '13',
  'xiv': '14', 'xv': '15', 'xvi': '16',
};

const _accents = 'áàäâãåéèëêíìïîóòöôõúùüûñçý';
const _plain = 'aaaaaaeeeeiiiiooooouuuuncy';

final _apostrophes = RegExp('[\'’`´]');
final _notWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
final _digits = RegExp(r'^\d+$');

/// The words of a title, bare: lowercase, no accents nor punctuation, and
/// numbers as digits ("VII" is "7").
List<String> fuzzyWords(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = _accents.indexOf(ch);
    b.write(i >= 0 ? _plain[i] : ch);
  }
  final bare = b
      .toString()
      .replaceAll('&', ' and ')
      .replaceAll(_apostrophes, '')
      .replaceAll(_notWord, ' ')
      .trim();
  if (bare.isEmpty) return const [];
  return [for (final w in bare.split(' ')) _roman[w] ?? w];
}

List<String> _keyWords(List<String> all) {
  final kept = [
    for (final w in all)
      if (!_stop.contains(w)) w,
  ];
  return kept.isEmpty ? all : kept;
}

/// How a word sounds, roughly: "knight" and "nite" alike; b and v too.
String fuzzySound(String w) {
  var s = w
      .replaceFirst(RegExp('^(kn|gn|pn)'), 'n')
      .replaceFirst(RegExp('^wr'), 'r')
      .replaceAll('ph', 'f')
      .replaceAll('ck', 'k')
      .replaceAll('qu', 'k')
      .replaceAll('gh', '')
      .replaceAll(RegExp('c(?=[eiy])'), 's')
      .replaceAll('c', 'k')
      .replaceAll('x', 'ks')
      .replaceAll('z', 's')
      .replaceAll('y', 'i')
      .replaceAll('v', 'b')
      .replaceAll(RegExp('(?<=.)h'), '');
  s = s.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
  if (s.length > 3) s = s.replaceFirst(RegExp(r'e$'), '');
  return s;
}

/// Letters to change, add, drop or swap to turn one word into the other.
int fuzzyDistance(String a, String b) {
  if (a == b) return 0;
  final m = a.length, n = b.length;
  if (m == 0) return n;
  if (n == 0) return m;
  var prev2 = <int>[];
  var prev = List<int>.generate(n + 1, (j) => j);
  for (var i = 1; i <= m; i++) {
    final cur = <int>[i];
    for (var j = 1; j <= n; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      var d = [
        prev[j] + 1,
        cur[j - 1] + 1,
        prev[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
      if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
        final t = prev2[j - 2] + 1;
        if (t < d) d = t;
      }
      cur.add(d);
    }
    prev2 = prev;
    prev = cur;
  }
  return prev[n];
}

double _ratio(String a, String b) =>
    1 - fuzzyDistance(a, b) / (a.length > b.length ? a.length : b.length);

double _wordLikeness(String typed, String known, bool partial) {
  if (typed == known) return 1;
  if (typed.length <= 2 ||
      known.length <= 2 ||
      _digits.hasMatch(typed) ||
      _digits.hasMatch(known)) {
    return partial && known.startsWith(typed) && !_digits.hasMatch(typed)
        ? 0.9
        : 0;
  }
  if (partial && typed.length >= 3 && known.startsWith(typed)) return 1;
  final letters = _ratio(typed, known);
  final st = fuzzySound(typed), sk = fuzzySound(known);
  final sounds = st.isNotEmpty && sk.isNotEmpty ? _ratio(st, sk) * 0.96 : 0.0;
  return letters > sounds ? letters : sounds;
}

/// How well what was typed matches a title, 0..1.
double fuzzyLikeness(String typed, String title) {
  final t = _keyWords(fuzzyWords(typed));
  final k = _keyWords(fuzzyWords(title));
  if (t.isEmpty || k.isEmpty) return 0;
  var sum = 0.0;
  final used = <int>{};
  for (var i = 0; i < t.length; i++) {
    var best = 0.0;
    var at = -1;
    for (var j = 0; j < k.length; j++) {
      final s = _wordLikeness(t[i], k[j], i == t.length - 1);
      if (s > best ||
          (s == best && at >= 0 && used.contains(at) && !used.contains(j))) {
        best = s;
        at = j;
      }
    }
    if (at >= 0) used.add(at);
    sum += best;
  }
  final extra = k.length - used.length;
  final byWords =
      (sum / t.length) * (1 - 0.04 * (extra < 0 ? 0 : (extra > 5 ? 5 : extra)));
  final joined = t.length != k.length ? _ratio(t.join(), k.join()) : 0.0;
  final score = byWords > joined ? byWords : joined;
  // A number typed is meant: "resident evil 3" is never Resident Evil 4.
  final numbers = {
    for (final w in k)
      if (_digits.hasMatch(w)) w,
  };
  final numbersKept = t.every(
    (w) => !_digits.hasMatch(w) || numbers.contains(w),
  );
  return numbersKept ? score : (score < 0.5 ? score : 0.5);
}

/// Whether [typed] means [title], typos and all (three letters at least:
/// fewer would match too much).
bool fuzzyMatches(String typed, String title) {
  final t = fuzzyWords(typed);
  if (t.join().length < 3) return false;
  return fuzzyLikeness(typed, title) >= kFuzzyMatch;
}

/// The title among [titles] that [typed] most likely meant, if one is close
/// enough and isn't simply what was typed (the backend's correction, for
/// the demo catalogs).
String? fuzzyCorrect(String typed, Iterable<String> titles) {
  if (fuzzyWords(typed).join().length < 3) return null;
  String? best;
  var top = 0.78;
  for (final t in titles) {
    final s = fuzzyLikeness(typed, t);
    if (s >= top && (best == null || s > top)) {
      best = t;
      top = s;
    }
  }
  if (best == null || best.toLowerCase() == typed.trim().toLowerCase()) {
    return null;
  }
  return best;
}
