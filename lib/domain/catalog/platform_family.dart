/// The console families a game can be on, for the small icons under a
/// cover: PS4 and PS5 are one PlayStation, the three Xbox one Xbox. In the
/// order they're shown.
enum PlatformFamily {
  playstation,
  xbox,
  nintendo,
  pc,
  steamDeck,
  mobile,
  retro;

  /// The family of a platform: Constelar's own names ("PlayStation 5",
  /// "Switch 2", "Móvil") or IGDB's ("Nintendo Switch", "PC (Windows)",
  /// "iOS"). Null for what fits none (an old handheld, "Otra").
  static PlatformFamily? of(String name) {
    final n = name.toLowerCase();
    if (n.startsWith('playstation') || n.startsWith('ps ')) return playstation;
    if (n.startsWith('xbox')) return xbox;
    if (n.contains('switch')) return nintendo;
    if (n.startsWith('steam deck')) return steamDeck;
    if (n == 'pc' ||
        n.startsWith('pc ') ||
        n.startsWith('mac') ||
        n == 'linux' ||
        n == 'dos') {
      return pc;
    }
    if (n == 'móvil' || n == 'ios' || n == 'android') return mobile;
    if (n == 'retro') return retro;
    return null;
  }

  /// The families of [platforms], each once, in the order above.
  static List<PlatformFamily> ofAll(Iterable<String> platforms) {
    final found = {for (final p in platforms) ?of(p)};
    return [
      for (final f in values)
        if (found.contains(f)) f,
    ];
  }

  /// How it's called, for screen readers.
  String get label => switch (this) {
    playstation => 'PlayStation',
    xbox => 'Xbox',
    nintendo => 'Switch',
    pc => 'PC',
    steamDeck => 'Steam Deck',
    mobile => 'iOS / Android',
    retro => 'Retro',
  };
}

/// IGDB's name for a platform as one of Constelar's own (the list a world's
/// platform is picked from), as the backend maps them: "Nintendo Switch"
/// is "Switch", a PSP is "Retro". Null for what fits none.
String? catalogPlatform(String igdbName) {
  final n = igdbName.trim().toLowerCase();
  if (n == 'nintendo switch 2') return 'Switch 2';
  if (n == 'nintendo switch') return 'Switch';
  if (n == 'playstation 5') return 'PlayStation 5';
  if (n == 'playstation 4') return 'PlayStation 4';
  if (n.startsWith('xbox series')) return 'Xbox Series X';
  if (n == 'xbox one') return 'Xbox One';
  if (n == 'steamdeck' || n == 'steam deck') return 'Steam Deck';
  if (n == 'pc (microsoft windows)' ||
      n == 'pc' ||
      n == 'mac' ||
      n == 'linux') {
    return 'PC';
  }
  if (n == 'android' || n == 'ios') return 'Móvil';
  if (RegExp(
    r'nintendo entertainment system|famicom|family computer|\bs?nes\b|'
    r'nintendo 64|gamecube|wii|game ?boy|playstation( 2| 3)?$|'
    r'playstation portable|playstation vita|ps vita|xbox( 360)?$|dreamcast|'
    r'genesis|mega drive|saturn|atari|arcade|neo geo|nintendo ds|'
    r'nintendo 3ds',
  ).hasMatch(n)) {
    return 'Retro';
  }
  return null;
}
