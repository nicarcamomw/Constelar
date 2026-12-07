import '../entities/game_filters.dart' show GameEra, GameSort;
import 'movie_result.dart';

export '../entities/game_filters.dart' show GameEra, GameSort;

/// A streaming service, as Sunny's Plataforma filter offers it.
class Streamer {
  const Streamer({required this.id, required this.name, this.logo});

  /// TMDB's watch provider id (Netflix is 8).
  final int id;
  final String name;

  /// TMDB image path, see [MovieResult.image].
  final String? logo;

  factory Streamer.fromJson(Map<String, dynamic> j) => Streamer(
    id: j['id'] as int,
    name: j['name'] as String,
    logo: j['logo'] as String?,
  );

  @override
  bool operator ==(Object other) => other is Streamer && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Sunny's Buscar filters, besides the kind and the genre: when it came
/// out, the order, the least rating and where it streams.
class MovieFilters {
  const MovieFilters({this.era, this.sort, this.minRating, this.streamer});

  /// The ratings the filter offers (TMDB's 0-10 average).
  static const ratings = [6, 7, 8];

  final GameEra? era;

  /// Null: relevance with words, the most popular without.
  final GameSort? sort;

  /// The least TMDB average (0-10).
  final int? minRating;
  final Streamer? streamer;

  bool get isEmpty =>
      era == null && sort == null && minRating == null && streamer == null;

  /// How many are on.
  int get count =>
      [era, sort, minRating, streamer].where((x) => x != null).length;

  MovieFilters copyWith({
    GameEra? era,
    GameSort? sort,
    int? minRating,
    Streamer? streamer,
    bool clearEra = false,
    bool clearSort = false,
    bool clearRating = false,
    bool clearStreamer = false,
  }) => MovieFilters(
    era: clearEra ? null : era ?? this.era,
    sort: clearSort ? null : sort ?? this.sort,
    minRating: clearRating ? null : minRating ?? this.minRating,
    streamer: clearStreamer ? null : streamer ?? this.streamer,
  );

  /// The backend's parameters (functions/src/tmdb_browse.ts).
  Map<String, String> toQuery() => {
    if (era != null) 'era': era!.wire,
    if (sort != null) 'sort': sort!.name,
    if (minRating != null) 'min': '$minRating',
    if (streamer != null) 'provider': '${streamer!.id}',
  };

  /// Whether [r] fits, as far as the phone can tell (the demo catalog;
  /// where it streams it can't).
  bool admits(MovieResult r, int nowYear) {
    // A movie from this year can still be on its way: "upcoming" counts it.
    if (era != null && !era!.holds(r.year, nowYear - 1)) return false;
    if (minRating != null && (r.rating ?? -1) < minRating! * 10) return false;
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is MovieFilters &&
      other.era == era &&
      other.sort == sort &&
      other.minRating == minRating &&
      other.streamer == streamer;

  @override
  int get hashCode => Object.hash(era, sort, minRating, streamer);
}
