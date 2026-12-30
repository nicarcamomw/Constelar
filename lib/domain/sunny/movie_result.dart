import '../entities/media.dart';

/// One person in a movie's cast.
class CastMember {
  const CastMember({required this.name, this.id, this.character, this.photo});

  /// TMDB's person id: their titles are a tap away.
  final int? id;
  final String name;
  final String? character;

  /// TMDB image path, see [MovieResult.image].
  final String? photo;

  factory CastMember.fromJson(Map<String, dynamic> j) => CastMember(
    id: j['id'] as int?,
    name: j['name'] as String,
    character: j['character'] as String?,
    photo: j['photo'] as String?,
  );
}

/// A streaming, rental or store service.
class WatchProvider {
  const WatchProvider({required this.name, this.logo});
  final String name;

  /// TMDB image path, see [MovieResult.image].
  final String? logo;

  factory WatchProvider.fromJson(Map<String, dynamic> j) =>
      WatchProvider(name: j['name'] as String, logo: j['logo'] as String?);
}

/// Where a movie can be watched in one country (JustWatch's data, via TMDB).
class WatchOptions {
  const WatchOptions({
    required this.region,
    this.link,
    this.stream = const [],
    this.free = const [],
    this.rent = const [],
    this.buy = const [],
  });

  /// Two letters: CL, MX, ES...
  final String region;

  /// TMDB's page that links on to each service.
  final String? link;
  final List<WatchProvider> stream;
  final List<WatchProvider> free;
  final List<WatchProvider> rent;
  final List<WatchProvider> buy;

  bool get isEmpty =>
      stream.isEmpty && free.isEmpty && rent.isEmpty && buy.isEmpty;

  static List<WatchProvider> _list(Object? raw) => [
    for (final p in raw as List? ?? const [])
      WatchProvider.fromJson(p as Map<String, dynamic>),
  ];

  factory WatchOptions.fromJson(Map<String, dynamic> j) => WatchOptions(
    region: j['region'] as String? ?? '',
    link: j['link'] as String?,
    stream: _list(j['stream']),
    free: _list(j['free']),
    rent: _list(j['rent']),
    buy: _list(j['buy']),
  );
}

/// Which TMDB title: movies and series have separate ids.
typedef TitleRef = ({int id, bool series});

/// What Buscar shows under a poster besides the year: a movie's length in
/// minutes, or how many episodes a series has. Either may be unknown.
typedef TitleFacts = ({int? runtime, int? episodes});

/// One episode of a series that has aired: its day and number.
class AiredEpisode {
  const AiredEpisode({required this.date, this.season, this.episode});

  final DateTime date;
  final int? season;
  final int? episode;

  /// Null when TMDB's day can't be read.
  static AiredEpisode? fromJson(Map<String, dynamic> j) {
    final date = DateTime.tryParse(j['date'] as String? ?? '');
    if (date == null) return null;
    return AiredEpisode(
      date: date,
      season: j['season'] as int?,
      episode: j['episode'] as int?,
    );
  }
}

/// One season of a series: its number, name and how many episodes.
class SeasonInfo {
  const SeasonInfo({
    required this.number,
    required this.episodes,
    this.name,
    this.airDate,
    this.poster,
  });

  final int number;
  final String? name;

  /// How many episodes it has (so far).
  final int episodes;
  final DateTime? airDate;
  final String? poster;

  static SeasonInfo? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final n = raw['number'];
    final e = raw['episodes'];
    if (n is! int || e is! int || e <= 0) return null;
    return SeasonInfo(
      number: n,
      episodes: e,
      name: raw['name'] as String?,
      airDate: DateTime.tryParse(raw['airDate'] as String? ?? ''),
      poster: raw['poster'] as String?,
    );
  }
}

/// One episode of a season, with its name.
class EpisodeInfo {
  const EpisodeInfo({
    required this.number,
    this.name,
    this.airDate,
    this.runtime,
    this.still,
    this.overview,
  });

  final int number;
  final String? name;
  final DateTime? airDate;

  /// Minutes.
  final int? runtime;
  final String? still;
  final String? overview;

  static List<EpisodeInfo> listFromJson(Object? raw) => [
    for (final e in raw is List ? raw : const [])
      if (e is Map && e['number'] is int)
        EpisodeInfo(
          number: e['number'] as int,
          name: e['name'] as String?,
          airDate: DateTime.tryParse(e['airDate'] as String? ?? ''),
          runtime: e['runtime'] as int?,
          still: e['still'] as String?,
          overview: e['overview'] as String?,
        ),
  ];
}

/// A saga a movie is of: its movies are asked apart.
class MovieSaga {
  const MovieSaga({required this.id, required this.name});

  /// The backend's: TMDB's collection by its number, or one of ours by its
  /// key (functions/src/sagas.ts).
  final String id;

  /// Whole, as it's shown: "Saga Rocky", "Spider-Man de Tom Holland".
  final String name;

  static List<MovieSaga> listFromJson(Object? raw) => [
    for (final s in raw is List ? raw : const [])
      if (s case {'id': final String id, 'name': final String name})
        MovieSaga(id: id, name: name),
  ];
}

/// A movie or series found in TMDB, through Constelar's backend
/// (functions/src/tmdb.ts). Lists carry the first fields; /movie and /tv add
/// the details.
class MovieResult {
  const MovieResult({
    required this.id,
    required this.title,
    this.isSeries = false,
    this.seasons,
    this.episodes,
    this.lastAired,
    this.nextAir,
    this.seasonList = const [],
    this.originalTitle,
    this.year,
    this.poster,
    this.backdrop,
    this.genres = const [],
    this.rating,
    this.summary,
    this.releaseDate,
    this.runtime,
    this.tagline,
    this.directors = const [],
    this.cast = const [],
    this.imdbId,
    this.imdbRating,
    this.imdbVotes,
    this.watch,
    this.role,
    this.makers = const [],
    this.videos = const [],
    this.images = const [],
    this.basedOnGame = false,
    this.sagas = const [],
    this.phase,
  });

  /// TMDB id: what ties a library movie to its TMDB entry. Movies and
  /// series have separate ids (the same number can be one of each).
  final int id;
  final String title;

  /// A series, not a movie.
  final bool isSeries;

  /// Series only, from the details: seasons and episodes so far.
  final int? seasons;
  final int? episodes;

  /// Series only, from the details: the latest episode out, and the day
  /// the next one airs (null when none is announced).
  final AiredEpisode? lastAired;
  final DateTime? nextAir;

  /// Series only: its seasons in order (specials left out).
  final List<SeasonInfo> seasonList;

  /// The title in its own language, when it differs.
  final String? originalTitle;
  final int? year;

  /// TMDB image paths, see [image].
  final String? poster;
  final String? backdrop;

  /// Sunny genre keys (see MovieGenres).
  final List<String> genres;

  /// 0..100, from TMDB's votes.
  final int? rating;
  final String? summary;

  // Details only.
  final DateTime? releaseDate;

  /// Minutes (a series: one episode's).
  final int? runtime;
  final String? tagline;

  /// A series': its creators.
  final List<String> directors;
  final List<CastMember> cast;

  /// tt1234567
  final String? imdbId;

  /// 0..10, from IMDb (its own daily data, or OMDb).
  final double? imdbRating;
  final int? imdbVotes;

  /// Where to watch it in the app's country; null when nowhere (or unknown).
  final WatchOptions? watch;

  /// In someone's titles: the character they played or their job.
  final String? role;

  /// Details only: the [directors] (a series': its creators) with their
  /// TMDB ids, so their names lead to their titles.
  final List<CastMember> makers;

  /// Details only: trailers and teasers, the app's language first.
  final List<MediaVideo> videos;

  /// Details only: TMDB paths of stills, see [image].
  final List<String> images;

  /// Details only: TMDB says it's made from a game, so Tsuki may know it.
  final bool basedOnGame;

  /// Details only: the sagas it's of, the closest first (its own, then the
  /// universe it belongs to). Series have none.
  final List<MovieSaga> sagas;

  /// Among a saga's movies: its phase, when the saga goes by them (Marvel's).
  final int? phase;

  /// A TMDB image at [size] (w185, w342, w500, w780, w1280, original).
  static String? image(String? path, [String size = 'w342']) =>
      path == null ? null : 'https://image.tmdb.org/t/p/$size$path';

  /// The smallest of TMDB's poster sizes at least [px] wide.
  static String posterSize(double px) => switch (px) {
    <= 342 => 'w342',
    <= 500 => 'w500',
    <= 780 => 'w780',
    _ => 'original',
  };

  /// The smallest of TMDB's backdrop sizes at least [px] wide.
  static String backdropSize(double px) => switch (px) {
    <= 780 => 'w780',
    <= 1280 => 'w1280',
    _ => 'original',
  };

  TitleRef get ref => (id: id, series: isSeries);

  String? get posterUrl => image(poster);
  String? get backdropUrl => image(backdrop, 'w780');

  String? get imdbUrl =>
      imdbId == null ? null : 'https://www.imdb.com/title/$imdbId/';

  /// The same title with its people known by id (the demo catalog's).
  MovieResult withPeople({
    required List<CastMember> makers,
    required List<CastMember> cast,
  }) => MovieResult(
    id: id,
    title: title,
    isSeries: isSeries,
    seasons: seasons,
    episodes: episodes,
    lastAired: lastAired,
    nextAir: nextAir,
    seasonList: seasonList,
    originalTitle: originalTitle,
    year: year,
    poster: poster,
    backdrop: backdrop,
    genres: genres,
    rating: rating,
    summary: summary,
    releaseDate: releaseDate,
    runtime: runtime,
    tagline: tagline,
    directors: directors,
    cast: cast,
    imdbId: imdbId,
    imdbRating: imdbRating,
    imdbVotes: imdbVotes,
    watch: watch,
    role: role,
    makers: makers,
    videos: videos,
    images: images,
    basedOnGame: basedOnGame,
    sagas: sagas,
    phase: phase,
  );

  factory MovieResult.fromJson(Map<String, dynamic> j) => MovieResult(
    id: j['id'] as int,
    title: j['title'] as String,
    isSeries: j['kind'] == 'tv',
    seasons: j['seasons'] as int?,
    episodes: j['episodes'] as int?,
    lastAired: j['lastAired'] == null
        ? null
        : AiredEpisode.fromJson(j['lastAired'] as Map<String, dynamic>),
    nextAir: DateTime.tryParse(j['nextAir'] as String? ?? ''),
    seasonList: [
      for (final x in j['seasonList'] as List? ?? const [])
        ?SeasonInfo.fromJson(x),
    ],
    originalTitle: j['originalTitle'] as String?,
    year: j['year'] as int?,
    poster: j['poster'] as String?,
    backdrop: j['backdrop'] as String?,
    genres: [for (final g in j['genres'] as List? ?? const []) g as String],
    rating: j['rating'] as int?,
    summary: j['summary'] as String?,
    releaseDate: DateTime.tryParse(j['releaseDate'] as String? ?? ''),
    runtime: j['runtime'] as int?,
    tagline: j['tagline'] as String?,
    directors: [
      for (final d in j['directors'] as List? ?? const []) d as String,
    ],
    cast: [
      for (final c in j['cast'] as List? ?? const [])
        CastMember.fromJson(c as Map<String, dynamic>),
    ],
    imdbId: j['imdbId'] as String?,
    imdbRating: (j['imdbRating'] as num?)?.toDouble(),
    imdbVotes: j['imdbVotes'] as int?,
    watch: j['watch'] == null
        ? null
        : WatchOptions.fromJson(j['watch'] as Map<String, dynamic>),
    role: j['role'] as String?,
    makers: [
      for (final c in j['makers'] as List? ?? const [])
        CastMember.fromJson(c as Map<String, dynamic>),
    ],
    videos: MediaVideo.listFromJson(j['videos']),
    images: [
      for (final i in j['images'] as List? ?? const [])
        if (i is String) i,
    ],
    basedOnGame: j['basedOnGame'] == true,
    sagas: MovieSaga.listFromJson(j['sagas']),
    phase: j['phase'] as int?,
  );
}

/// An actor, actress, director... found in TMDB.
class PersonResult {
  const PersonResult({
    required this.id,
    required this.name,
    this.photo,
    this.department,
    this.knownFor = const [],
  });

  final int id;
  final String name;

  /// TMDB image path, see [MovieResult.image].
  final String? photo;

  /// What they're known for: acting, directing, writing... (TMDB's word,
  /// lowercase).
  final String? department;

  /// Titles they're known for, the most known first.
  final List<String> knownFor;

  factory PersonResult.fromJson(Map<String, dynamic> j) => PersonResult(
    id: j['id'] as int,
    name: j['name'] as String,
    photo: j['photo'] as String?,
    department: j['department'] as String?,
    knownFor: [for (final t in j['knownFor'] as List? ?? const []) t as String],
  );
}

/// Someone and their titles, the most seen first.
class PersonWorks {
  const PersonWorks({required this.person, required this.works});
  final PersonResult person;
  final List<MovieResult> works;
}

/// One page of a list that goes on: what came, and how many there are.
class ResultPage<T> {
  const ResultPage(
    this.items, {
    this.page = 1,
    this.totalPages = 1,
    this.total,
    this.people = const [],
    this.corrected,
    this.soon = false,
  });

  final List<T> items;

  /// The words were mistyped: what the backend searched instead.
  final String? corrected;

  /// The backend was still waking up and answered with less than it knows:
  /// asked again soon, it does better.
  final bool soon;

  /// A search of movies and series together also finds people ("nolan"):
  /// on its first page, shown over the titles.
  final List<PersonResult> people;
  final int page;
  final int totalPages;

  /// How many there are in all, when the backend knows.
  final int? total;

  bool get hasMore => page < totalPages;
}

/// Sunny's movie genres: the keys the backend sends, in the order filters
/// show them.
abstract final class MovieGenres {
  static const all = [
    'accion',
    'aventura',
    'animacion',
    'comedia',
    'crimen',
    'documental',
    'drama',
    'familia',
    'fantasia',
    'historia',
    'terror',
    'musica',
    'misterio',
    'romance',
    'cienciaFiccion',
    'suspenso',
    'belica',
    'western',
    'telefilme',
  ];

  /// What Explorar offers, the most looked for first.
  static const explore = [
    'accion',
    'comedia',
    'drama',
    'terror',
    'cienciaFiccion',
    'animacion',
    'romance',
    'suspenso',
    'aventura',
    'fantasia',
    'crimen',
    'misterio',
    'documental',
    'familia',
    'historia',
    'musica',
    'belica',
    'western',
  ];

  /// The ones TMDB also has for series.
  static const series = {
    'accion',
    'aventura',
    'animacion',
    'comedia',
    'crimen',
    'documental',
    'drama',
    'familia',
    'misterio',
    'cienciaFiccion',
    'fantasia',
    'belica',
    'western',
  };
}
