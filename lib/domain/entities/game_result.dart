import '../logic/release_day.dart';
import 'media.dart';

/// One platform's launch: an exact day, or IGDB's words when it isn't
/// known yet ("Q4 2026", "TBD").
class GameRelease {
  const GameRelease({required this.platform, this.date, this.label, this.said});

  /// The platform's real name ("PlayStation 5", "PC (Windows)").
  final String platform;
  final DateTime? date;
  final String? label;

  /// How well the store says [date] is known, if it did.
  final DatePrecision? said;

  DatePrecision get precision => gamePrecision(date, said);

  factory GameRelease.fromJson(Map<String, dynamic> j) => GameRelease(
    platform: j['platform'] as String,
    date: DateTime.tryParse(j['date'] as String? ?? ''),
    label: j['label'] as String?,
    said: DatePrecision.byName(j['precision']),
  );
}

/// How long a game takes, in hours: the main story alone, the story with
/// side content, and all of it (100 %). Any may be unknown.
class TimeToBeat {
  const TimeToBeat({this.main, this.extras, this.complete, this.count = 0});

  final double? main;
  final double? extras;
  final double? complete;

  /// How many players reported it.
  final int count;

  static TimeToBeat? fromJson(Object? j) {
    if (j is! Map) return null;
    double? h(Object? v) => v is num && v > 0 ? v.toDouble() : null;
    final t = TimeToBeat(
      main: h(j['main']),
      extras: h(j['extras']),
      complete: h(j['complete']),
      count: (j['count'] as num?)?.toInt() ?? 0,
    );
    return t.main == null && t.extras == null && t.complete == null ? null : t;
  }
}

/// A game found in IGDB, not yet in the library.
class GameResult {
  const GameResult({
    required this.id,
    required this.name,
    this.year,
    this.coverId,
    this.genres = const [],
    this.platforms = const [],
    this.rating,
    this.summary,
    this.releaseDate,
    this.said,
    this.platformNames = const [],
    this.releases = const [],
    this.screenshots = const [],
    this.videos = const [],
    this.summaryLang,
    this.storyline,
    this.storylineLang,
    this.developers = const [],
    this.publishers = const [],
    this.companyIds = const {},
    this.modes = const [],
    this.onlineOnly = false,
    this.timeToBeat,
    this.extras = const [],
    this.franchises = const [],
    this.stores = const [],
  });

  /// IGDB id: what ties a library game to its IGDB entry.
  final int id;
  final String name;
  final int? year;

  /// IGDB image id, see [coverUrl].
  final String? coverId;

  /// Already mapped onto Catalog.genres by the backend.
  final List<String> genres;

  /// Already mapped onto Catalog.platforms by the backend.
  final List<String> platforms;

  /// 0..100.
  final int? rating;
  final String? summary;

  /// The day it first came out (asked game by game, see
  /// GameSearchService.game). Null in search lists and while unknown.
  final DateTime? releaseDate;

  /// How well the store says [releaseDate] is known, if it did.
  final DatePrecision? said;

  DatePrecision get precision => gamePrecision(releaseDate, said);

  /// Every platform it's on, by its real name (details only).
  final List<String> platformNames;

  /// Each platform's first launch, earliest first (details only).
  final List<GameRelease> releases;

  /// IGDB image ids of screenshots and artworks (details only), see
  /// [screenshotUrl].
  final List<String> screenshots;

  /// Trailers first (details only).
  final List<MediaVideo> videos;

  /// The language [summary] is in ("en" when it couldn't be translated);
  /// null in lists, which keep IGDB's English.
  final String? summaryLang;

  /// The story it tells, apart from what the game is (details only).
  final String? storyline;

  /// The language [storyline] is in, like [summaryLang].
  final String? storylineLang;

  /// Who made it and who brought it out (details only).
  final List<String> developers;
  final List<String> publishers;

  /// Each of those companies' IGDB id, by its name: its page of worlds.
  final Map<String, int> companyIds;

  /// How it's played (details only): 'single', 'multi', 'coop', 'split',
  /// 'mmo', 'royale'.
  final List<String> modes;

  /// Only played with others online: there's no story to finish.
  final bool onlineOnly;

  /// How long it takes, from players' reports (details only).
  final TimeToBeat? timeToBeat;

  /// Its DLCs, expansions and other versions, oldest first (details only).
  final List<GameExtra> extras;

  /// Its franchises and series ("Resident Evil"), details only: how its
  /// movies and series are found.
  final List<String> franchises;

  /// Its pages on stores, one per store (details only).
  final List<GameStore> stores;

  /// A screenshot: t_screenshot_big is cut to 889 × 500; t_720p and
  /// t_1080p keep the whole picture (fit inside 1280 × 720 / 1920 × 1080).
  static String screenshotUrl(String id, {String size = 't_screenshot_big'}) =>
      'https://images.igdb.com/igdb/image/upload/$size/$id.jpg';

  /// IGDB serves covers in fixed sizes; cover_big is 264×374.
  String? coverUrl({String size = 't_cover_big'}) => coverId == null
      ? null
      : 'https://images.igdb.com/igdb/image/upload/$size/$coverId.jpg';

  /// A library world as an IGDB result: [Game.igdbId] must be set. The
  /// cover id is read back from the cover's URL.
  static GameResult fromLibrary({
    required int igdbId,
    required String title,
    String? coverUrl,
    List<String> genres = const [],
  }) => GameResult(
    id: igdbId,
    name: title,
    genres: genres,
    coverId: coverUrl == null
        ? null
        : RegExp(r'/([A-Za-z0-9_]+)\.(?:jpg|png|webp)$')
              .firstMatch(coverUrl)
              ?.group(1),
  );

  factory GameResult.fromJson(Map<String, dynamic> j) => GameResult(
    id: (j['id'] as num).toInt(),
    name: j['name'] as String,
    year: (j['year'] as num?)?.toInt(),
    coverId: j['coverId'] as String?,
    genres: [for (final g in (j['genres'] as List? ?? const [])) g as String],
    platforms: [
      for (final p in (j['platforms'] as List? ?? const [])) p as String,
    ],
    rating: (j['rating'] as num?)?.toInt(),
    summary: j['summary'] as String?,
    releaseDate: DateTime.tryParse(j['releaseDate'] as String? ?? ''),
    said: DatePrecision.byName(j['releasePrecision']),
    platformNames: [
      for (final p in (j['platformNames'] as List? ?? const [])) p as String,
    ],
    releases: [
      for (final r in (j['releases'] as List? ?? const []))
        GameRelease.fromJson(r as Map<String, dynamic>),
    ],
    screenshots: [
      for (final s in (j['screenshots'] as List? ?? const []))
        if (s is String) s,
    ],
    videos: MediaVideo.listFromJson(j['videos']),
    summaryLang: j['summaryLang'] as String?,
    storyline: j['storyline'] as String?,
    storylineLang: j['storylineLang'] as String?,
    developers: [
      for (final d in (j['developers'] as List? ?? const []))
        if (d is String) d,
    ],
    publishers: [
      for (final p in (j['publishers'] as List? ?? const []))
        if (p is String) p,
    ],
    companyIds: {
      for (final MapEntry(:key, :value)
          in (j['companyIds'] as Map? ?? const {}).entries)
        if (key is String && value is num) key: value.toInt(),
    },
    modes: [
      for (final m in (j['modes'] as List? ?? const []))
        if (m is String) m,
    ],
    onlineOnly: j['onlineOnly'] == true,
    timeToBeat: TimeToBeat.fromJson(j['timeToBeat']),
    extras: GameExtra.listFromJson(j['extras']),
    franchises: [
      for (final f in (j['franchises'] as List? ?? const []))
        if (f is String) f,
    ],
    stores: GameStore.listFromJson(j['stores']),
  );
}

/// The stores a world's page can be on.
enum StoreKind {
  steam,
  epic,
  gog,
  nintendo,
  playstation,
  xbox,
  apple,
  google,
  itch,
}

/// A world's page on a store: where to get it.
class GameStore {
  const GameStore({required this.store, required this.url});

  final StoreKind store;
  final Uri url;

  /// Unknown stores and links that aren't https are left out.
  static List<GameStore> listFromJson(Object? j) => [
    if (j is List)
      for (final e in j)
        if (e case {'store': final String name, 'url': final String link})
          if ((StoreKind.values.asNameMap()[name], Uri.tryParse(link))
              case (final store?, final url?)
              when url.scheme == 'https' && url.host.isNotEmpty)
            GameStore(store: store, url: url),
  ];
}

/// What a game's extra is, as IGDB groups them.
enum ExtraKind { dlc, expansion, standalone, remake, remaster }

/// A DLC, an expansion or another version of a game: an IGDB game of its
/// own, so it opens like any search result.
class GameExtra {
  const GameExtra({required this.game, required this.kind});

  final GameResult game;
  final ExtraKind kind;

  static List<GameExtra> listFromJson(Object? j) => [
    if (j is List)
      for (final e in j)
        if (e is Map<String, dynamic> &&
            e['id'] is num &&
            e['name'] is String &&
            ExtraKind.values.any((k) => k.name == e['kind']))
          GameExtra(
            game: GameResult.fromJson(e),
            kind: ExtraKind.values.byName(e['kind'] as String),
          ),
  ];
}

/// The worlds of a world's series (or franchise), oldest first.
class GameSaga {
  const GameSaga({required this.name, required this.games});
  final String name;
  final List<GameResult> games;
}

/// A studio, and the best known worlds it made, newest first.
class GameStudio {
  const GameStudio({
    required this.id,
    required this.name,
    this.logoId,
    this.games = const [],
  });
  final int id;
  final String name;

  /// IGDB image id of its logo.
  final String? logoId;
  final List<GameResult> games;

  String? logoUrl({String size = 't_logo_med'}) => logoId == null
      ? null
      : 'https://images.igdb.com/igdb/image/upload/$size/$logoId.png';
}
