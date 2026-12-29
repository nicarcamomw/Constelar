/// Matching that forgives typing, for the searches made on the phone (the
/// library, the cinema): "holow nite" finds Hollow Knight. The same rules
/// as the backend's (functions/src/fuzzy.ts), so both forgive alike.
library;

import 'dart:typed_data';

/// How alike words must be for a library search to count them a match.
const kFuzzyMatch = 0.8;

const _stop = {
  'the', 'of', 'a', 'an', 'and', 'de', 'del', 'la', 'el', 'los', 'las', //
  'y', 'en', 'to', 'in',
  // As written in a hurry ("señor d los").
  'd', 'q', 'dl', 'ls',
};

const _roman = {
  'ii': '2', 'iii': '3', 'iv': '4', 'v': '5', 'vi': '6', 'vii': '7', //
  'viii': '8', 'ix': '9', 'x': '10', 'xi': '11', 'xii': '12', 'xiii': '13',
  'xiv': '14', 'xv': '15', 'xvi': '16', 'xvii': '17', 'xviii': '18',
  'xix': '19', 'xx': '20',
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

final _silentStart = RegExp('^(kn|gn|pn)');
final _wrStart = RegExp('^wr');
final _softC = RegExp('c(?=[eiy])');
final _innerH = RegExp('(?<=.)h');
final _doubled = RegExp(r'(.)\1+');
final _finalE = RegExp(r'e$');

/// How a word sounds, roughly: "knight" and "nite" alike; b and v too.
String fuzzySound(String w) {
  var s = w
      .replaceFirst(_silentStart, 'n')
      .replaceFirst(_wrStart, 'r')
      .replaceAll('ph', 'f')
      .replaceAll('ck', 'k')
      .replaceAll('qu', 'k')
      .replaceAll('gh', '')
      .replaceAll(_softC, 's')
      .replaceAll('c', 'k')
      .replaceAll('x', 'ks')
      .replaceAll('z', 's')
      .replaceAll('y', 'i')
      .replaceAll('v', 'b')
      .replaceAll(_innerH, '');
  s = s.replaceAllMapped(_doubled, (m) => m[1]!);
  if (s.length > 3) s = s.replaceFirst(_finalE, '');
  return s;
}

// Rows reused by every [fuzzyDistance]: a search compares many words, and
// none of them makes a new list.
var _rowA = Int32List(64), _rowB = Int32List(64), _rowC = Int32List(64);

/// Letters to change, add, drop or swap to turn one word into the other.
int fuzzyDistance(String a, String b) {
  if (a == b) return 0;
  final m = a.length, n = b.length;
  if (m == 0) return n;
  if (n == 0) return m;
  if (_rowA.length <= n) {
    _rowA = Int32List(n * 2);
    _rowB = Int32List(n * 2);
    _rowC = Int32List(n * 2);
  }
  var prev2 = _rowA, prev = _rowB, cur = _rowC;
  for (var j = 0; j <= n; j++) {
    prev[j] = j;
  }
  for (var i = 1; i <= m; i++) {
    cur[0] = i;
    final ai = a.codeUnitAt(i - 1);
    for (var j = 1; j <= n; j++) {
      final bj = b.codeUnitAt(j - 1);
      var d = prev[j] + 1;
      final add = cur[j - 1] + 1;
      if (add < d) d = add;
      final change = prev[j - 1] + (ai == bj ? 0 : 1);
      if (change < d) d = change;
      if (i > 1 &&
          j > 1 &&
          ai == b.codeUnitAt(j - 2) &&
          a.codeUnitAt(i - 2) == bj) {
        final swap = prev2[j - 2] + 1;
        if (swap < d) d = swap;
      }
      cur[j] = d;
    }
    final t = prev2;
    prev2 = prev;
    prev = cur;
    cur = t;
  }
  return prev[n];
}

double _ratio(String a, String b) =>
    1 - fuzzyDistance(a, b) / (a.length > b.length ? a.length : b.length);

/// The most [_ratio] can be for words of these lengths.
double _lengthBound(String a, String b) {
  final longer = a.length > b.length ? a.length : b.length;
  if (longer == 0) return 1;
  return 1 - (a.length - b.length).abs() / longer;
}

/// A title taken apart once: its words that matter, how each sounds, and
/// its numbers.
class _Parts {
  _Parts(List<String> all, this.words)
    : letters = all.join().length,
      sounds = [for (final w in words) fuzzySound(w)],
      joined = words.join(),
      numbers = {
        for (final w in words)
          if (_digits.hasMatch(w)) w,
      };

  /// How many letters were typed, words that say little included.
  final int letters;
  final List<String> words;
  final List<String> sounds;
  final String joined;
  final Set<String> numbers;
}

/// Titles already taken apart: a library search asks for the same ones on
/// every letter typed. Forgotten all at once when it grows past a library.
final _parts = <String, _Parts>{};

_Parts _partsOf(String s) {
  final known = _parts[s];
  if (known != null) return known;
  if (_parts.length >= 4000) _parts.clear();
  final all = fuzzyWords(s);
  return _parts[s] = _Parts(all, _keyWords(all));
}

/// How alike a word still being typed, already with a typo ("intrest"), is
/// to the start of one ("interstellar"). Long enough to tell, and with its
/// first letter right.
double _halfTyped(String typed, String known) {
  final n = typed.length;
  if (n < 5 || known.length <= n || typed[0] != known[0]) return 0;
  var least = n;
  for (var i = n - 1; i <= n + 1; i++) {
    final d = fuzzyDistance(typed, known.substring(0, i));
    if (d < least) least = d;
  }
  return 1 - least / n;
}

/// "ll" and "y" are one sound in Spanish ("aniyos" for "anillos"), though not
/// in English ("hollow"): they're only taken as one where one word has the
/// first and the other the second.
double _llAsY(String a, String b) {
  if (!(a.contains('ll') && b.contains('y')) &&
      !(a.contains('y') && b.contains('ll'))) {
    return 0;
  }
  return _ratio(a.replaceAll('ll', 'y'), b.replaceAll('ll', 'y')) * 0.96;
}

double _wordScore(
  String typed,
  String typedSound,
  String known,
  String knownSound,
  bool partial,
) {
  if (typed == known) return 1;
  // A letter short ("ma" for "max"): likely, among other words that are
  // right.
  if (!partial &&
      typed.length == 2 &&
      known.length == 3 &&
      known.startsWith(typed) &&
      !_digits.hasMatch(known)) {
    return 0.7;
  }
  if (typed.length <= 2 ||
      known.length <= 2 ||
      _digits.hasMatch(typed) ||
      _digits.hasMatch(known)) {
    return partial && known.startsWith(typed) && !_digits.hasMatch(typed)
        ? 0.9
        : 0;
  }
  if (partial && typed.length >= 3 && known.startsWith(typed)) return 1;
  var letters = _ratio(typed, known);
  if (partial) {
    final half = _halfTyped(typed, known);
    if (half > letters) letters = half;
  }
  final spanish = _llAsY(typed, known);
  if (spanish > letters) letters = spanish;
  // Sounds can't beat letters if even a perfect match of them wouldn't.
  if (letters >= 0.96) return letters;
  final sounds = typedSound.isNotEmpty && knownSound.isNotEmpty
      ? _ratio(typedSound, knownSound) * 0.96
      : 0.0;
  return letters > sounds ? letters : sounds;
}

/// The most [_wordScore] can be, from lengths alone (no less than it is).
double _reach(
  String typed,
  String typedSound,
  String known,
  String knownSound,
  bool partial,
) {
  if (partial || typed.length <= 2 || known.length <= 2) return 1;
  final letters = _lengthBound(typed, known);
  final sounds = 0.96 * _lengthBound(typedSound, knownSound);
  return letters > sounds ? letters : sounds;
}

double _likeness(_Parts t, _Parts k) {
  if (t.words.isEmpty || k.words.isEmpty) return 0;
  var sum = 0.0;
  final used = <int>{};
  final last = t.words.length - 1;
  for (var i = 0; i <= last; i++) {
    var best = 0.0;
    var at = -1;
    final tw = t.words[i], ts = t.sounds[i];
    for (var j = 0; j < k.words.length; j++) {
      final kw = k.words[j], ks = k.sounds[j];
      // Lengths alone keep it below the best so far: not compared.
      if (best > 0 && _reach(tw, ts, kw, ks, i == last) < best) continue;
      final s = _wordScore(tw, ts, kw, ks, i == last);
      if (s > best ||
          (s == best && at >= 0 && used.contains(at) && !used.contains(j))) {
        best = s;
        at = j;
      }
    }
    if (at >= 0) used.add(at);
    sum += best;
  }
  final extra = k.words.length - used.length;
  final byWords =
      (sum / t.words.length) *
      (1 - 0.04 * (extra < 0 ? 0 : (extra > 5 ? 5 : extra)));
  final joined =
      t.words.length != k.words.length &&
          _lengthBound(t.joined, k.joined) > byWords
      ? _ratio(t.joined, k.joined)
      : 0.0;
  final score = byWords > joined ? byWords : joined;
  // A number typed is meant: "resident evil 3" is never Resident Evil 4.
  final numbersKept = t.words.every(
    (w) => !_digits.hasMatch(w) || k.numbers.contains(w),
  );
  return numbersKept ? score : (score < 0.5 ? score : 0.5);
}

/// How well what was typed matches a title, 0..1.
double fuzzyLikeness(String typed, String title) =>
    _likeness(_partsOf(typed), _partsOf(title));

/// Whether [typed] means [title], typos and all (three letters at least:
/// fewer would match too much).
bool fuzzyMatches(String typed, String title) {
  final t = _partsOf(typed);
  if (t.letters < 3) return false;
  return _likeness(t, _partsOf(title)) >= kFuzzyMatch;
}

/// Words a title often starts with, and that are as often left out.
const _articles = {'the', 'a', 'an', 'el', 'la', 'los', 'las', 'un', 'una'};

/// A title as it begins, without its first article: "guardianes de la
/// galaxia" for "Los Guardianes de la Galaxia".
String _opening(String s) {
  final all = fuzzyWords(s);
  return (all.length > 1 && _articles.contains(all.first) ? all.skip(1) : all)
      .join(' ');
}

/// Where a title goes among those found, by how well its [names] fit what
/// was [typed]: 3 for the title itself, 2 when it starts so, 1 when every
/// word that matters starts one of its own, 0 for the rest (a typo, a
/// genre, a director).
int fuzzyFit(String typed, Iterable<String> names) {
  final start = _opening(typed);
  if (start.isEmpty) return 0;
  final t = _partsOf(typed).words;
  var best = 0;
  for (final name in names) {
    final title = _opening(name);
    final int fit;
    if (title.replaceAll(' ', '') == start.replaceAll(' ', '')) {
      fit = 3;
    } else if (title.startsWith(start)) {
      fit = 2;
    } else {
      final k = _partsOf(name).words;
      bool begins(String w) =>
          k.any((x) => _digits.hasMatch(w) ? x == w : x.startsWith(w));
      fit = t.every(begins) ? 1 : 0;
    }
    if (fit > best) best = fit;
  }
  return best;
}

/// The title among [titles] that [typed] most likely meant, if one is close
/// enough and isn't simply what was typed (the backend's correction, for
/// the demo catalogs).
String? fuzzyCorrect(String typed, Iterable<String> titles) {
  final typedParts = _partsOf(typed);
  if (typedParts.letters < 3) return null;
  String? best;
  var top = 0.78;
  for (final t in titles) {
    final s = _likeness(typedParts, _partsOf(t));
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
