import '../entities/game_filters.dart' show GameEra, GameSort;
import '../logic/festivity.dart';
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

/// Whether a service TMDB names on a title ([provider], e.g. "Netflix
/// Standard with Ads") is the [service] someone has ("Netflix"): the same
/// name, or a plan of it. A channel inside another service isn't, nor is
/// its "Plus" (Apple TV sells films; Apple TV Plus is another thing).
bool sameService(String provider, String service) {
  final p = provider.toLowerCase().trim();
  final s = service.toLowerCase().trim();
  if (p == s) return true;
  return p.startsWith('$s ') &&
      !p.startsWith('$s plus') &&
      !p.contains('channel');
}

/// Sunny's Buscar filters, besides the kind and the genre: when it came
/// out, a festivity, the great animation studios, the order, the least rating and where it streams.
class MovieFilters {
  const MovieFilters({
    this.era,
    this.festivity,
    this.cartoons = false,
    this.short = false,
    this.sort,
    this.minRating,
    this.streamers = const {},
  });

  /// The ratings the filter offers (TMDB's 0-10 average).
  static const ratings = [6, 7, 8];

  final GameEra? era;

  /// What belongs to a time of the year (Christmas, Halloween).
  final Festivity? festivity;

  /// Only what the great animation studios made (Disney, Pixar, DreamWorks
  /// and the like: functions/src/studios.ts). Explorar's rows ask it.
  final bool cartoons;

  /// Only what fits in an evening: films of up to [shortFilm] minutes,
  /// series whose episodes last up to [shortEpisode]. Explorar's row for
  /// tonight asks it.
  final bool short;

  /// As the backend has them (SHORT in functions/src/tmdb_browse.ts).
  static const shortFilm = 100, shortEpisode = 30;

  /// Null: relevance with words, the most popular without.
  final GameSort? sort;

  /// The least TMDB average (0-10).
  final int? minRating;

  /// What streams on any of these (none: anywhere).
  final Set<Streamer> streamers;

  bool get isEmpty =>
      era == null &&
      festivity == null &&
      !cartoons &&
      !short &&
      sort == null &&
      minRating == null &&
      streamers.isEmpty;

  /// How many are on (the services count as one).
  int get count =>
      [era, festivity, sort, minRating].where((x) => x != null).length +
      (cartoons ? 1 : 0) +
      (short ? 1 : 0) +
      (streamers.isEmpty ? 0 : 1);

  MovieFilters copyWith({
    GameEra? era,
    Festivity? festivity,
    bool? cartoons,
    bool? short,
    GameSort? sort,
    int? minRating,
    Set<Streamer>? streamers,
    bool clearEra = false,
    bool clearFestivity = false,
    bool clearSort = false,
    bool clearRating = false,
  }) => MovieFilters(
    era: clearEra ? null : era ?? this.era,
    festivity: clearFestivity ? null : festivity ?? this.festivity,
    cartoons: cartoons ?? this.cartoons,
    short: short ?? this.short,
    sort: clearSort ? null : sort ?? this.sort,
    minRating: clearRating ? null : minRating ?? this.minRating,
    streamers: streamers ?? this.streamers,
  );

  /// The backend's parameters (functions/src/tmdb_browse.ts): the services
  /// as their ids, "8|119" (any of them).
  Map<String, String> toQuery() => {
    if (era != null) 'era': era!.wire,
    if (festivity != null) 'occasion': festivity!.wire,
    if (cartoons) 'studios': 'animation',
    if (short) 'length': 'short',
    if (sort != null) 'sort': sort!.name,
    if (minRating != null) 'min': '$minRating',
    if (streamers.isNotEmpty)
      'provider': ([for (final s in streamers) s.id]..sort()).join('|'),
  };

  /// Whether [r] fits, as far as the phone can tell (the demo catalog;
  /// where it streams, who made it, and what time of the year it's for, it can't: with a
  /// festivity asked, none does).
  bool admits(MovieResult r, int nowYear) {
    if (festivity != null) return false;
    if (short && (r.runtime ?? 999) > (r.isSeries ? shortEpisode : shortFilm)) {
      return false;
    }
    // A movie from this year can still be on its way: "upcoming" counts it.
    if (era != null && !era!.holds(r.year, nowYear - 1)) return false;
    if (minRating != null && (r.rating ?? -1) < minRating! * 10) return false;
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is MovieFilters &&
      other.era == era &&
      other.festivity == festivity &&
      other.cartoons == cartoons &&
      other.short == short &&
      other.sort == sort &&
      other.minRating == minRating &&
      other.streamers.length == streamers.length &&
      other.streamers.containsAll(streamers);

  @override
  int get hashCode => Object.hash(
    era,
    festivity,
    cartoons,
    short,
    sort,
    minRating,
    Object.hashAllUnordered(streamers),
  );
}
