import '../catalog/platform_family.dart';
import '../entities/game_filters.dart' show GameEra, GameSort;
import 'festivity.dart';
import 'fuzzy.dart' show fuzzyDistance;
import 'library_query.dart' show normalize;

/// What a phrase typed in Buscar describes, when it describes something
/// rather than naming it: "películas de navidad", "juegos de terror para
/// switch", "best 90s comedies".
///
/// The catalogs only search names: those phrases found nothing, or odd
/// titles that happened to hold the words. Read here, they become filters.
///
/// Read strictly: every word has to mean something, or the phrase is taken
/// for a name and searched as always. And a phrase that could well be a
/// title ("Halloween", "terror") is still searched: what it might mean is
/// only offered beside ([explores] is false).
class SearchIntent {
  const SearchIntent._({
    this.festivity,
    this.genre,
    this.era,
    this.sort,
    this.families = const {},
    this.series,
    this.service,
    required this.named,
    required this.explores,
  });

  final Festivity? festivity;

  /// A genre of the world searched: the games' catalog's ("Terror") or
  /// one of Sunny's keys ("terror").
  final String? genre;
  final GameEra? era;
  final GameSort? sort;

  /// The consoles named (Tsuki).
  final Set<PlatformFamily> families;

  /// Only series, or only movies (Sunny).
  final bool? series;

  /// The streaming service named (Sunny), as TMDB calls it.
  final String? service;

  /// It says what it looks for ("juegos", "series"): which world it's for.
  final bool named;

  /// Clear enough to show at once what it describes. If not, it's only
  /// offered beside the names found.
  final bool explores;

  /// What [query] describes among the games, or null: it's a name.
  static SearchIntent? forGames(String query) => _read(query, _games);

  /// What [query] describes among movies and series, or null.
  static SearchIntent? forMovies(String query) => _read(query, _movies);

  static SearchIntent? _read(String query, Map<String, List<Object>> words) {
    if (query.length > 80) return null;
    final text = normalize(query).replaceAll(_notWord, ' ').trim();
    if (text.isEmpty || _titles.contains(text)) return null;
    final read = _readText(text, words);
    if (read != null) return read;
    // Mistyped ("peliculas de teror"): only for what says it describes,
    // since a name is often a letter away from one of these words.
    final spelled = _spelled(text, words);
    if (spelled == null || _titles.contains(spelled)) return null;
    final meant = _readText(spelled, words);
    return meant != null && meant.named ? meant : null;
  }

  /// [text] with each unknown word as the known one it's a slip away from;
  /// null if there's none, or one is like nothing known.
  static String? _spelled(String text, Map<String, List<Object>> words) {
    final known = _vocabulary[words] ??= {
      for (final phrase in words.keys) ...phrase.split(' '),
      ..._filler,
    };
    var changed = false;
    final out = <String>[];
    for (final w in text.split(' ')) {
      if (known.contains(w)) {
        out.add(w);
        continue;
      }
      // Short ones are a letter away from too many others.
      if (w.length < 5) return null;
      var least = w.length >= 9 ? 3 : 2;
      String? best;
      for (final k in known) {
        // The first letter is hardly ever the wrong one.
        if (k.length < 5 || k[0] != w[0]) continue;
        if ((k.length - w.length).abs() >= least) continue;
        final d = fuzzyDistance(w, k);
        if (d < least) (least, best) = (d, k);
      }
      if (best == null) return null;
      out.add(best);
      changed = true;
    }
    return changed ? out.join(' ') : null;
  }

  /// Every word of each table, once worked out.
  static final _vocabulary =
      Map<Map<String, List<Object>>, Set<String>>.identity();

  static SearchIntent? _readText(String text, Map<String, List<Object>> words) {
    Festivity? festivity;
    String? genre;
    GameEra? era;
    GameSort? sort;
    bool? series;
    String? service;
    final families = <PlatformFamily>{};
    var named = false, title = false;

    // From left to right, always the longest phrase known. Two different
    // genres (or eras...) in one phrase is more than the filters can say.
    for (var at = 0; at < text.length;) {
      if (text[at] == ' ') {
        at++;
        continue;
      }
      final end = _match(text, at, words);
      if (end == null) return null;
      for (final m in words[text.substring(at, end)] ?? const <Object>[]) {
        switch (m) {
          case Festivity() when festivity == null || festivity == m:
            festivity = m;
          case _Genre(:final key) when genre == null || genre == key:
            genre = key;
          case GameEra() when era == null || era == m:
            era = m;
          case GameSort() when sort == null || sort == m:
            sort = m;
          case PlatformFamily():
            families.add(m);
          case _Kind(series: final s) when series == null || series == s:
            named = true;
            series = s;
          case _Service(:final name) when service == null || service == name:
            service = name;
          case _Mark.title:
            title = true;
          default:
            return null;
        }
      }
      at = end;
    }

    final about = [
      festivity,
      genre,
      era,
      families.isEmpty ? null : families,
      service,
    ].nonNulls.length;
    // "Juegos", "lo mejor": nothing in particular.
    if (about == 0) return null;
    return SearchIntent._(
      festivity: festivity,
      genre: genre,
      era: era,
      sort: sort,
      families: families,
      series: series,
      service: service,
      named: named,
      explores:
          named || about > 1 || sort != null || (festivity != null && !title),
    );
  }

  /// Where the longest known phrase starting at [at] ends.
  static int? _match(String text, int at, Map<String, List<Object>> words) {
    final most = at + _longest < text.length ? at + _longest : text.length;
    for (var end = most; end > at; end--) {
      // Words are written apart, but not in Japanese.
      final apart =
          end == text.length ||
          text[end] == ' ' ||
          _japanese(text.codeUnitAt(end - 1)) ||
          _japanese(text.codeUnitAt(end));
      if (!apart) continue;
      final phrase = text.substring(at, end);
      if (words.containsKey(phrase) || _filler.contains(phrase)) return end;
    }
    return null;
  }

  static bool _japanese(int unit) => unit >= 0x3000 && unit <= 0x9FFF;

  static final _notWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  /// Titles made only of words known here.
  static const _titles = {
    'scary movie',
    'una historia de navidad',
    'historia de navidad',
    'horror movie',
    'nintendo switch sports',
    'switch sports',
    'new year s eve',
    'valentine s day',
    'action movie',
    'indie game',
    'indie game the movie',
  };

  /// What joins the words and says nothing by itself.
  static const _filler = {
    // Spanish
    'de', 'del', 'la', 'las', 'el', 'los', 'lo', 'para', 'por', 'en', 'con', //
    'y', 'e', 'que', 'sobre', 'un', 'una', 'unos', 'unas', 'al', 'a', 'ver',
    'jugar', 'algo', 'quiero', 'busco', 'mas', 'muy', 'sean', 'son',
    // English
    'the', 'of', 'for', 'in', 'on', 'about', 'an', 'to', 'with', 'and', //
    'some', 'watch', 'play', 'from', 'at', 'set', 'during',
    // Japanese
    'の', 'な', 'で', 'に', 'を', 'が', 'と', 'は', 'も', 'する', 'できる',
    '観たい', '見たい', '遊べる', '遊びたい', 'おすすめ',
  };

  static final _games = _expand({..._common, ..._gameWords});
  static final _movies = _expand({..._common, ..._movieWords});

  static final _longest = [
    ..._games.keys,
    ..._movies.keys,
  ].fold(0, (n, k) => k.length > n ? k.length : n);

  /// The tables below hold several spellings a line, apart by commas.
  static Map<String, List<Object>> _expand(Map<String, List<Object>> table) => {
    for (final MapEntry(:key, :value) in table.entries)
      for (final phrase in key.split(',')) phrase.trim(): value,
  };

  // Written as [normalize] leaves them: lowercase and without accents, and
  // an apostrophe as a space.
  static const _common = <String, List<Object>>{
    'navidad, navidades, navideno, navidena, navidenos, navidenas, nochebuena, '
        'christmas, xmas, クリスマス': [
      Festivity.christmas,
    ],
    'ano nuevo, fin de ano, nochevieja, new years, 正月, お正月, 年越し, 大晦日': [
      Festivity.newYear,
    ],
    'new year, new year s, new year s eve, new years eve': [
      Festivity.newYear,
      _Mark.title,
    ],
    'san valentin, dia de los enamorados, dia del amor, 14 de febrero, '
        'valentines, バレンタイン, バレンタインデー': [
      Festivity.valentine,
    ],
    'valentine, valentine s day, valentines day': [
      Festivity.valentine,
      _Mark.title,
    ],
    'noche de brujas, halloweens, ハロウィン, ハロウィーン': [Festivity.halloween],
    'halloween': [Festivity.halloween, _Mark.title],

    'proximos, proximas, por salir, que vienen, por venir, upcoming, '
        'coming soon, これから出る, 発売予定, 公開予定': [
      GameEra.upcoming,
    ],
    'esta decada, anos 20, los 2020, 2020s, 2020 s, 2020年代': [GameEra.y2020s],
    'los 2010, anos 2010, 2010s, 2010 s, 2010年代': [GameEra.y2010s],
    'los 2000, anos 2000, 2000s, 2000 s, 00s, dos mil, 2000年代': [
      GameEra.y2000s,
    ],
    'los 90, anos 90, 90s, 90 s, 1990s, 1990 s, noventas, noventeros, '
        'noventeras, noventero, noventera, 90年代, 1990年代': [
      GameEra.y1990s,
    ],
    'clasicos, clasicas, clasico, clasica, antiguos, antiguas, viejos, viejas, '
        'los 80, anos 80, 80s, 80 s, ochenteros, ochenteras, los 70, anos 70, '
        '70s, 70 s, classic, classics, old, 80年代, 70年代, 古い, 昔': [
      GameEra.classic,
    ],

    'mejor, mejores, mejor valorados, mejor valoradas, mejor puntuados, '
        'mejor puntuadas, best, best rated, top rated, top, 名作, 最高, 高評価': [
      GameSort.rating,
    ],
    'nuevo, nueva, nuevos, nuevas, reciente, recientes, ultimos, ultimas, '
        'este ano, new, newest, latest, recent, this year, 新しい, 最新, 新作': [
      GameSort.newest,
    ],
    'popular, populares, famosos, famosas, mas jugados, mas vistas, mas vistos, '
        'most played, most watched, famous, 人気': [
      GameSort.popular,
    ],
  };

  static const _gameWords = <String, List<Object>>{
    'juego, juegos, videojuego, videojuegos, mundos, game, games, video games, '
        'videogames, ゲーム': [
      _Kind(null),
    ],
    'accion, action, アクション': [_Genre('Acción')],
    'aventura, aventuras, adventure, adventures, アドベンチャー, 冒険': [
      _Genre('Aventura'),
    ],
    'rpg, rpgs, rol, juegos de rol, role playing, ロールプレイング': [_Genre('RPG')],
    'metroidvania, metroidvanias, メトロイドヴァニア': [_Genre('Metroidvania')],
    'soulslike, soulslikes, souls like, souls, ソウルライク': [_Genre('Soulslike')],
    'plataformas, plataforma, platformer, platformers, プラットフォーマー': [
      _Genre('Plataformas'),
    ],
    'shooter, shooters, disparos, tiros, fps, シューティング, シューター': [
      _Genre('Shooter'),
    ],
    'terror, miedo, horror, scary, survival horror, ホラー, 怖い': [
      _Genre('Terror'),
    ],
    'roguelike, roguelikes, roguelite, roguelites, ローグライク': [
      _Genre('Roguelike'),
    ],
    'estrategia, strategy, ストラテジー, 戦略': [_Genre('Estrategia')],
    'puzzle, puzzles, rompecabezas, acertijos, パズル': [_Genre('Puzzle')],
    'lucha, pelea, peleas, fighting, 格闘': [_Genre('Lucha')],
    'carreras, autos, coches, racing, レース, レーシング': [_Genre('Carreras')],
    'deportes, deportivos, futbol, sports, スポーツ': [_Genre('Deportes')],
    'simulacion, simulador, simuladores, simulation, simulator, simulators, '
        'シミュレーション': [
      _Genre('Simulación'),
    ],
    'mundo abierto, open world, オープンワールド': [_Genre('Mundo abierto')],
    'narrativo, narrativos, narrativa, historia, story driven, narrative, '
        'ノベル, ストーリー': [
      _Genre('Narrativo'),
    ],
    'sandbox, サンドボックス': [_Genre('Sandbox')],
    'indie, indies, independientes, インディー': [_Genre('Indie')],
    'multijugador, cooperativos, cooperativo, coop, co op, multiplayer, '
        'jugar con amigos, con amigos, with friends, マルチプレイ, 協力': [
      _Genre('Multijugador'),
    ],

    'playstation, ps5, ps4, playstation 5, playstation 4, プレステ, '
        'プレイステーション': [
      PlatformFamily.playstation,
    ],
    'xbox, xbox one, xbox series': [PlatformFamily.xbox],
    'switch, nintendo, nintendo switch, switch 2, スイッチ, 任天堂': [
      PlatformFamily.nintendo,
    ],
    'pc, computador, computadora, ordenador, steam, パソコン': [PlatformFamily.pc],
    'movil, moviles, celular, celulares, telefono, android, iphone, ios, '
        'mobile, phone, スマホ': [
      PlatformFamily.mobile,
    ],
    'retro, レトロ': [PlatformFamily.retro],
  };

  static const _movieWords = <String, List<Object>>{
    'pelicula, peliculas, peli, pelis, film, films, movie, movies, cine, 映画': [
      _Kind(false),
    ],
    'serie, series, show, shows, tv show, tv shows, ドラマ, シリーズ': [_Kind(true)],
    'accion, action, アクション': [_Genre('accion')],
    'aventura, aventuras, adventure, adventures, 冒険, アドベンチャー': [
      _Genre('aventura'),
    ],
    'animacion, animadas, animados, animada, dibujos animados, animation, '
        'animated, anime, animes, caricaturas, monitos, monitos animados, '
        'cartoon, cartoons, アニメーション, アニメ': [
      _Genre('animacion'),
    ],
    'comedia, comedias, comicas, comica, comicos, comico, comedy, comedies, funny, risa, reir, コメディ':
        [_Genre('comedia')],
    'crimen, crimenes, policiales, policial, policiacas, policiaca, '
        'policiacos, policiaco, mafia, crime, 犯罪, クライム': [
      _Genre('crimen'),
    ],
    'documental, documentales, documentary, documentaries, ドキュメンタリー': [
      _Genre('documental'),
    ],
    'drama, dramas': [_Genre('drama')],
    'familia, familiares, familiar, infantiles, ninos, family, kids, 家族, '
        'ファミリー, 子供': [
      _Genre('familia'),
    ],
    'fantasia, fantasy, ファンタジー': [_Genre('fantasia')],
    'historia, historica, historicas, historico, historicos, history, '
        'historical, 歴史': [
      _Genre('historia'),
    ],
    'terror, miedo, horror, scary, ホラー, 怖い': [_Genre('terror')],
    'musicales, musical, musicals, ミュージカル, 音楽': [_Genre('musica')],
    'misterio, mystery, mysteries, ミステリー': [_Genre('misterio')],
    // A romantic comedy is a romance first: the filter takes one genre.
    'romance, romances, romanticas, romanticos, romantica, romantico, amor, '
        'comedia romantica, comedias romanticas, romantic, romantic comedy, '
        'romantic comedies, romcom, romcoms, rom com, 恋愛, ラブコメ, ロマンス': [
      _Genre('romance'),
    ],
    'ciencia ficcion, scifi, sci fi, science fiction, sf': [
      _Genre('cienciaFiccion'),
    ],
    'suspenso, suspense, thriller, thrillers, スリラー, サスペンス': [
      _Genre('suspenso'),
    ],
    'guerra, belicas, belica, belicos, belico, war, 戦争': [_Genre('belica')],
    'western, westerns, vaqueros, 西部劇': [_Genre('western')],

    'netflix, ネットフリックス, ネトフリ': [_Service('Netflix')],
    'disney, disney plus, ディズニープラス': [_Service('Disney Plus')],
    'prime, prime video, amazon prime, amazon prime video, amazon, アマプラ': [
      _Service('Prime Video'),
    ],
    'max, hbo, hbo max': [_Service('Max')],
    'apple tv, apple tv plus': [_Service('Apple TV')],
    'crunchyroll, クランチロール': [_Service('Crunchyroll')],
    'paramount, paramount plus': [_Service('Paramount Plus')],
  };
}

/// A genre, by the key of the world it's from.
class _Genre {
  const _Genre(this.key);
  final String key;
}

/// The word for what's looked for ("juegos", "series"): it says the phrase
/// describes, and in Sunny which kind.
class _Kind {
  const _Kind(this.series);
  final bool? series;
}

class _Service {
  const _Service(this.name);
  final String name;
}

/// Also how films are called ("Halloween"): alone, it's still searched.
enum _Mark { title }
