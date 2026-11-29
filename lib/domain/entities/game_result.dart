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
  );
}
