import 'library_query.dart' show normalize;

/// What could tell more than it should, worked out without asking anyone:
/// by where the Controller is in a series, and by the words a text uses.
abstract final class Spoilers {
  /// Whether episode [at] (counted from the series' first, 1-based) keeps
  /// its summary and picture under a veil, with [seen] episodes seen: every
  /// one after the next to see. That one is clear, to know what comes now:
  /// the first with none seen, the second once the first is, and so on.
  static bool episodeHidden({required int at, required int seen}) =>
      at > seen + 1;

  /// Whether a [summary] (of a film, a series, a world) seems to tell its
  /// ending or a twist. Words of an ending or a reveal only: a premise
  /// that starts with a death ("after his wife dies...") isn't a spoiler.
  static bool summaryTells(String? summary) =>
      summary != null && _reveal.hasMatch(normalize(summary));

  /// Whether an episode's [title] seems to give away what happens in it:
  /// a reveal, an ending, or someone's death.
  static bool titleTells(String? title) {
    if (title == null) return false;
    final t = normalize(title);
    return _reveal.hasMatch(t) || _fate.hasMatch(t);
  }

  // Spanish, English and Japanese (the app's languages), without accents:
  // [normalize] has taken them off.
  static final _reveal = RegExp(
    [
      // es
      r'\bal final\b', r'\ben el final\b', r'\bel final de\b',
      r'\bdesenlace\b', r'\bresulta (ser|que)\b', r'\bse revela\b',
      r'\brevela(ndo)? que\b', r'\bverdadera identidad\b',
      r'\bidentidad secreta\b', r'\bla verdad (sobre|detras)\b',
      r'\bera (el|la) (asesin[oa]|traidor[a]?|culpable)\b',
      r'\bgiro (final|inesperado)\b', r'\bspoiler',
      // en
      r'\bin the end\b', r'\bat the end\b', r'\bending\b', r'\bturns out\b',
      r'\bis revealed\b',
      r'\breveals? that\b',
      r'\bwas (the|a) (killer|traitor|mole)\b',
      r'\btrue identity\b', r'\bsecret identity\b', r'\bplot twist\b',
      r'\btwist ending\b', r'\bthe truth about\b',
      // ja, written as code points: words only matched, never drawn
      // (ketsumatsu, shoutai, shinsou, netabare, kuromaku).
      '\u{7d50}\u{672b}',
      '\u{6b63}\u{4f53}',
      '\u{771f}\u{76f8}',
      '\u{30cd}\u{30bf}\u{30d0}\u{30ec}',
      '\u{9ed2}\u{5e55}',
    ].join('|'),
  );

  static final _fate = RegExp(
    [
      // es
      r'\bmuer(e|te de|tos?)\b', r'\bmata(n)? a\b', r'\basesina(to|do|da)?\b',
      r'\bfallece\b', r'\bse suicida\b', r'\btraicion\b', r'\btraiciona\b',
      r'\bresucita\b', r'\bvuelve de la muerte\b', r'\badios a\b',
      r'\bdespedida de\b', r'\bla boda de\b', r'\bembarazada\b',
      // en
      r'\bdies\b', r'\bdeath of\b', r'\bkills?\b', r'\bkilled\b',
      r'\bmurder(s|ed)?\b', r'\bbetray(s|ed|al)?\b', r'\btraitor\b',
      r'\bresurrect', r'\bfarewell\b', r'\bgoodbye,? \w', r'\bwedding\b',
      r'\bpregnan',
      // ja, as code points (shisu, no shi, korosu, uragiri, fukkatsu,
      // wakare).
      '\u{6b7b}\u{3059}',
      '\u{306e}\u{6b7b}',
      '\u{6bba}',
      '\u{88cf}\u{5207}',
      '\u{5fa9}\u{6d3b}',
      '\u{5225}\u{308c}',
    ].join('|'),
  );
}
