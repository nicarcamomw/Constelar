import '../ambiente/ambiente.dart';

/// What another app shared with Constelar (a link, a title), read as what
/// to look for: in which ambiente, by which words, or straight to a TMDB
/// title when the link names one.
class SharedLink {
  const SharedLink({this.ambiente, this.query = '', this.title});

  /// Where it belongs: Sunny for films and series, Tsuki for games, null
  /// when nothing says (then it's looked for where the app is).
  final Ambiente? ambiente;

  /// The words to search for ('' when [title] is known).
  final String query;

  /// A TMDB title's library id ("tmdb:603", "tv:1399"): opened as is.
  final String? title;

  static final _url = RegExp(r'https?://[^\s<>"“”«»]+', caseSensitive: false);

  /// Reads [text] (and the share's [subject], used when the text is only a
  /// link). Null when there's nothing to look for.
  static SharedLink? parse(String? text, {String? subject}) {
    final raw = (text ?? '').trim();
    final url = _url.firstMatch(raw)?.group(0);
    var words = raw.replaceAll(_url, ' ').trim();
    if (words.isEmpty) words = (subject ?? '').replaceAll(_url, ' ').trim();
    final uri = url == null ? null : Uri.tryParse(url);
    final host = (uri?.host ?? '').toLowerCase().replaceFirst('www.', '');
    final path = _path(uri);

    // TMDB names the title itself: no search needed.
    if (host.endsWith('themoviedb.org')) {
      for (var i = 0; i < path.length - 1; i++) {
        final kind = path[i];
        if (kind != 'movie' && kind != 'tv') continue;
        final id = RegExp(r'^\d+').stringMatch(path[i + 1]);
        if (id != null) {
          return SharedLink(
            ambiente: Ambiente.sunny,
            title: '${kind == 'tv' ? 'tv' : 'tmdb'}:$id',
          );
        }
      }
    }

    final site = _sites.where((s) => s.matches(host)).firstOrNull;
    final ambiente = site?.ambiente ?? _named(words);
    final query = titleOf(
      words,
      game: ambiente == Ambiente.tsuki,
    ).ifEmpty(() => site == null ? '' : unslug(site.slug(path)));
    if (query.length < 2) return null;
    return SharedLink(ambiente: ambiente, query: query);
  }

  /// The link's path, decoded. A link badly written (a loose "%") is read
  /// as it is.
  static List<String> _path(Uri? uri) {
    if (uri == null) return const [];
    List<String> parts;
    try {
      parts = uri.pathSegments;
    } on Object {
      parts = uri.path.split('/');
    }
    return [
      for (final s in parts)
        if (s.isNotEmpty) s,
    ];
  }

  /// The title in what an app writes around a link: "Mira «Dune» en
  /// Netflix", "Save 40% on Hades on Steam", "Dune (2021) – Letterboxd",
  /// "Dune: Part Two | Official Trailer 3". A [game] isn't watched: its
  /// "Watch Dogs" is its name.
  static String titleOf(String words, {bool game = false}) {
    var t = words.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.isEmpty) return '';
    final quoted =
        RegExp(r'[“«"]([^”»"]{2,})[”»"]').firstMatch(t) ??
        RegExp(r"(?:^|\s)[‘']([^’']{2,})[’'](?=$|[\s.,!:;])").firstMatch(t);
    if (quoted != null) return _tidy(quoted.group(1)!);
    // The site's name, after a bar always; after a dash only when it's
    // the site or a trailer ("Mission: Impossible - Dead Reckoning" stays).
    t = t.split(' | ').firstWhere((s) => s.trim().isNotEmpty, orElse: () => t);
    final parts = t.split(RegExp(r'\s+[-–—]\s+'));
    while (parts.length > 1 && _noise.hasMatch(parts.last)) {
      parts.removeLast();
    }
    t = parts.join(' - ');
    t = t
        .replaceFirst(game ? _gameLead : _lead, '')
        .replaceFirst(_onSite, '')
        .replaceFirst(_trailer, '');
    return _tidy(t);
  }

  /// The ambiente of a store named in the words ("… on Steam"), when
  /// there's no link to say it.
  static Ambiente? _named(String words) {
    final site = _onSite.firstMatch(words)?.group(1)?.toLowerCase();
    if (site == null || site == 'youtube') return null;
    return _stores.hasMatch(site) ? Ambiente.tsuki : Ambiente.sunny;
  }

  static final _stores = RegExp(
    r'^(?:steam|gog|epic|playstation|nintendo|xbox|itch|backloggd|igdb)',
  );

  static String _tidy(String t) => t
      .replaceAll(RegExp(r'\s*\([^)]*\b(19|20)\d\d\b[^)]*\)'), '')
      .replaceAll(RegExp(r'[\s.,:;!¡¿?]+$'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// "baldurs_gate_3", "dune-part-two-2021": words again (a year at the
  /// end and a platform tag are left out).
  static String unslug(String? slug) {
    if (slug == null) return '';
    // Decoded already, with its path: a "%" left in it is its own.
    final s = slug
        .replaceFirst(RegExp(r'\.html?$'), '')
        .replaceAll(RegExp(r'[-_+]+'), ' ')
        .replaceFirst(RegExp(r' (19|20)\d\d$'), '')
        .replaceFirst(
          RegExp(r' (switch|ps[45]|xbox)$', caseSensitive: false),
          '',
        )
        .trim();
    // Only ids ("81234", "tt0111161"): nothing to read.
    return RegExp(r'^[a-z]{0,2}\d+$', caseSensitive: false).hasMatch(s)
        ? ''
        : s;
  }

  static final _lead = RegExp(
    r'^(?:(?:check out|watch|watching|i.?m watching|look at|save \d+% on|'
    r'mira|ve|viendo|estoy viendo|echa un vistazo a|ahorra (?:un )?\d+% en)\s+)+',
    caseSensitive: false,
  );
  static final _gameLead = RegExp(
    r'^(?:(?:check out|look at|save \d+% on|mira|echa un vistazo a|'
    r'ahorra (?:un )?\d+% en)\s+)+',
    caseSensitive: false,
  );
  static final _onSite = RegExp(
    r'\s+(?:on|en)\s+(netflix|prime video|amazon prime video|disney\+?|'
    r'max|hbo max|apple tv\+?|crunchyroll|paramount\+?|star\+?|mubi|'
    r'justwatch|letterboxd|imdb|youtube|steam|gog(?:\.com)?|'
    r'epic games(?: store)?|playstation(?: store)?|nintendo(?: eshop)?|'
    r'xbox|itch\.io|backloggd|igdb)\b.*$',
    caseSensitive: false,
  );
  static final _trailer = RegExp(
    r'\s*[(\[]?\s*(?:official|oficial)?\s*(?:final\s+)?'
    r'(?:trailer|tráiler|teaser)\b.*$',
    caseSensitive: false,
  );
  static final _noise = RegExp(
    r'^(?:imdb|letterboxd|netflix|prime video|disney\+?|max|justwatch|'
    r'steam|gog\.com|epic games store|youtube|rotten tomatoes|trakt|'
    r'filmaffinity|mubi|igdb|backloggd|metacritic|howlongtobeat|'
    r'(?:official|oficial)?\s*(?:final\s+)?(?:trailer|tráiler|teaser).*)$',
    caseSensitive: false,
  );

  static final _sites = <_Site>[
    _Site.sunny(['imdb.com', 'filmaffinity.com']),
    _Site.sunny(['letterboxd.com', 'boxd.it'], after: 'film'),
    _Site.sunny(['trakt.tv'], after: {'movies', 'shows'}),
    _Site.sunny(['rottentomatoes.com'], after: {'m', 'tv'}),
    _Site.sunny(
      ['justwatch.com'],
      after: {'movie', 'pelicula', 'tv-show', 'serie', 'series'},
    ),
    _Site.sunny([
      'netflix.com',
      'primevideo.com',
      'disneyplus.com',
      'max.com',
      'hbomax.com',
      'tv.apple.com',
      'crunchyroll.com',
      'mubi.com',
      'paramountplus.com',
      'themoviedb.org',
    ]),
    _Site.tsuki(['store.steampowered.com', 'steamcommunity.com'], app: true),
    _Site.tsuki(['epicgames.com'], after: 'p'),
    _Site.tsuki(['gog.com'], after: 'game'),
    _Site.tsuki(
      ['igdb.com', 'backloggd.com', 'metacritic.com'],
      after: {'games', 'game'},
    ),
    _Site.tsuki(['nintendo.com'], after: 'products'),
    _Site.tsuki(['xbox.com'], after: 'store'),
    _Site.tsuki(['itch.io'], last: true),
    _Site.tsuki(['store.playstation.com', 'howlongtobeat.com']),
  ];
}

/// A site Constelar knows: where it belongs, and where its links keep the
/// title's slug.
class _Site {
  _Site._(this.hosts, this.ambiente, this.after, this.app, this.last);
  _Site.sunny(List<String> hosts, {Object? after})
    : this._(hosts, Ambiente.sunny, _set(after), false, false);
  _Site.tsuki(
    List<String> hosts, {
    Object? after,
    bool app = false,
    bool last = false,
  }) : this._(hosts, Ambiente.tsuki, _set(after), app, last);

  final List<String> hosts;
  final Ambiente ambiente;
  final Set<String> after;
  final bool app;
  final bool last;

  static Set<String> _set(Object? o) => switch (o) {
    null => const {},
    final String s => {s},
    final Set<String> s => s,
    _ => const {},
  };

  bool matches(String host) =>
      hosts.any((h) => host == h || host.endsWith('.$h'));

  /// The slug: after the segment that names it, or after Steam's app id.
  String? slug(List<String> path) {
    if (last) return path.lastOrNull;
    for (var i = 0; i < path.length - 1; i++) {
      final s = path[i].toLowerCase();
      if (app && s == 'app') return path.length > i + 2 ? path[i + 2] : null;
      if (after.contains(s)) return path[i + 1];
    }
    return null;
  }
}

extension on String {
  String ifEmpty(String Function() other) => isEmpty ? other() : this;
}
