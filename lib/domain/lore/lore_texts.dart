import '../usurpadores/usurpador.dart';
import 'cronica.dart';
import 'cronica_sunny.dart';
import 'duelos.dart';
import 'hermandades.dart';
import 'lazos.dart';

/// The lore's words in one language: the Crónica, each Usurpador's story,
/// the Lazos, the duels and the brotherhoods.
///
/// Spanish is the original and lives in the code. The translations come from
/// `assets/lore/<language>.json`, written by tool/lore/traducir.py, and
/// only hold words: what opens when, who is tied to whom and in what order is
/// always read from the original. Anything a translation lacks shows in
/// Spanish instead of leaving a hole.
class LoreTexts {
  const LoreTexts.spanish() : _json = null;
  const LoreTexts.translated(Map<String, dynamic> json) : _json = json;

  final Map<String, dynamic>? _json;

  String tomoTitle(Tomo t) => _tomo(t)?['title'] as String? ?? t.title;
  String tomoSubtitle(Tomo t) => _tomo(t)?['subtitle'] as String? ?? t.subtitle;

  StoryChapter chapter(CronicaChapter c) {
    final chapters = _tomo(c.tomo)?['chapters'] as List?;
    final i = c.tomo.chapters.indexOf(c.chapter);
    return _said(chapters?.elementAtOrNull(i), c.chapter);
  }

  String name(Usurpador u) => _usurpador(u)?['name'] as String? ?? u.name;
  String epithet(Usurpador u) =>
      _usurpador(u)?['epithet'] as String? ?? u.epithet;
  String hint(Usurpador u) => _usurpador(u)?['hint'] as String? ?? u.hint;

  List<StoryChapter> story(Usurpador u) {
    final said = _usurpador(u)?['story'] as List?;
    return [
      for (final (i, ch) in u.story.indexed)
        _said(said?.elementAtOrNull(i), ch),
    ];
  }

  StoryChapter lazo(Lazo z) =>
      _said((_json?['lazos'] as Map?)?[z.id], z.chapter);

  /// A duel and a brotherhood are kept as `{line, story: [title, p…]}`.
  StoryChapter duelo(Duelo d) =>
      _said(_piece('duelos', d.id)?['story'], d.chapter);
  String dueloWhy(Duelo d) =>
      _piece('duelos', d.id)?['line'] as String? ?? d.why;

  StoryChapter hermandad(Hermandad h) =>
      _said(_piece('hermandades', h.id)?['story'], h.chapter);
  String hermandadLine(Hermandad h) =>
      _piece('hermandades', h.id)?['line'] as String? ?? h.line;

  Map<String, dynamic>? _piece(String of, String id) =>
      (_json?[of] as Map?)?[id] as Map<String, dynamic>?;

  Map<String, dynamic>? _tomo(Tomo t) {
    var from = 'tomos', i = Cronica.tomos.indexOf(t);
    if (i < 0) (from, i) = ('sunny', CronicaSunny.tomos.indexOf(t));
    return (_json?[from] as List?)?.elementAtOrNull(i) as Map<String, dynamic>?;
  }

  Map<String, dynamic>? _usurpador(Usurpador u) =>
      (_json?['usurpadores'] as Map?)?[u.id] as Map<String, dynamic>?;

  /// A chapter as the file keeps it: its title, then its paragraphs.
  static StoryChapter _said(Object? raw, StoryChapter original) {
    if (raw is! List || raw.length < 2) return original;
    final words = raw.cast<String>();
    return StoryChapter(
      words.first,
      words.sublist(1),
      after: original.after,
      afterSunny: original.afterSunny,
    );
  }
}
