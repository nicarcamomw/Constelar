/// One person in a movie's cast.
class CastMember {
  const CastMember({required this.name, this.character, this.photo});

  final String name;
  final String? character;

  /// TMDB image path, see [MovieResult.image].
  final String? photo;

  factory CastMember.fromJson(Map<String, dynamic> j) => CastMember(
    name: j['name'] as String,
    character: j['character'] as String?,
    photo: j['photo'] as String?,
  );
}

/// A movie found in TMDB, through Constelar's backend (functions/src/tmdb.ts).
/// Lists carry the first fields; /movie adds the details.
class MovieResult {
  const MovieResult({
    required this.id,
    required this.title,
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
  });

  /// TMDB id: what ties a library movie to its TMDB entry.
  final int id;
  final String title;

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

  /// Minutes.
  final int? runtime;
  final String? tagline;
  final List<String> directors;
  final List<CastMember> cast;

  /// tt1234567
  final String? imdbId;

  /// 0..10, from IMDb (through OMDb).
  final double? imdbRating;
  final int? imdbVotes;

  /// A TMDB image at [size] (w185, w342, w500, w780, w1280, original).
  static String? image(String? path, [String size = 'w342']) =>
      path == null ? null : 'https://image.tmdb.org/t/p/$size$path';

  String? get posterUrl => image(poster);
  String? get backdropUrl => image(backdrop, 'w780');

  String? get imdbUrl =>
      imdbId == null ? null : 'https://www.imdb.com/title/$imdbId/';

  factory MovieResult.fromJson(Map<String, dynamic> j) => MovieResult(
    id: j['id'] as int,
    title: j['title'] as String,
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
  );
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
}
